import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/client_endpoint.dart';

/// Performs fast concurrent HTTP health checks on client endpoints.
class ClientUrlChecker {
  ClientUrlChecker({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Checks a single endpoint and returns its [ClientCheckResult].
  Future<ClientCheckResult> check(
    ClientEndpoint endpoint, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final now = DateTime.now();
    final stopwatch = Stopwatch()..start();

    try {
      final uri = Uri.parse(endpoint.url);
      final response = await _client.get(
        uri,
        headers: {
          'User-Agent': 'BrokerMonitor-HealthChecker/1.0',
          'Accept': '*/*',
        },
      ).timeout(timeout);

      stopwatch.stop();
      final latency = stopwatch.elapsedMilliseconds;
      final status = response.statusCode;

      // Consider 2xx and 3xx as UP
      if (status >= 200 && status < 400) {
        return ClientCheckResult(
          endpoint: endpoint,
          isUp: true,
          statusCode: status,
          latencyMs: latency,
          checkedAt: now,
        );
      } else {
        return ClientCheckResult(
          endpoint: endpoint,
          isUp: false,
          statusCode: status,
          latencyMs: latency,
          error: 'HTTP $status ${response.reasonPhrase ?? ''}'.trim(),
          checkedAt: now,
        );
      }
      } on TimeoutException {
      stopwatch.stop();
      return ClientCheckResult(
        endpoint: endpoint,
        isUp: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        error: 'Timed out after ${timeout.inSeconds}s',
        checkedAt: now,
        // Gene - Nov, 12, 2026: Mark transport-level timeout without HTTP response as network error.
        isNetworkError: true,
      );
    } on SocketException catch (e) {
      stopwatch.stop();
      return ClientCheckResult(
        endpoint: endpoint,
        isUp: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        error: 'Connection error: ${e.message}',
        checkedAt: now,
        // Gene - Nov, 12, 2026: Mark socket/DNS lookup failure as network error.
        isNetworkError: true,
      );
    } catch (e) {
      stopwatch.stop();
      return ClientCheckResult(
        endpoint: endpoint,
        isUp: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        error: e.toString().replaceFirst('Exception: ', ''),
        checkedAt: now,
        // Gene - Nov, 12, 2026: Mark non-HTTP client/TLS transport exception as network error.
        isNetworkError: true,
      );
    }
  }

  /*
  /// Checks all enabled [endpoints] concurrently.
  Future<List<ClientCheckResult>> checkAll(
    List<ClientEndpoint> endpoints, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final enabled = endpoints.where((e) => e.isEnabled).toList();
    if (enabled.isEmpty) return const [];

    return Future.wait(
      enabled.map((endpoint) => check(endpoint, timeout: timeout)),
    );
  }
  */
  // Gene - Nov, 12, 2026: Replaced unbounded Future.wait burst with a bounded concurrency worker pool (default 8) to prevent local DNS/TLS socket exhaustion and false timeout spikes.
  Future<List<ClientCheckResult>> checkAll(
    List<ClientEndpoint> endpoints, {
    Duration timeout = const Duration(seconds: 10),
    int maxConcurrency = 8,
  }) async {
    final enabled = endpoints.where((e) => e.isEnabled).toList();
    if (enabled.isEmpty) return const [];

    final limit = maxConcurrency < 1 ? 1 : maxConcurrency;
    final results = List<ClientCheckResult?>.filled(enabled.length, null);
    var nextIndex = 0;

    Future<void> worker() async {
      while (true) {
        final current = nextIndex++;
        if (current >= enabled.length) return;
        results[current] = await check(enabled[current], timeout: timeout);
      }
    }

    final workerCount = enabled.length < limit ? enabled.length : limit;
    await Future.wait([
      for (var i = 0; i < workerCount; i++) worker(),
    ]);

    return results.whereType<ClientCheckResult>().toList();
  }

  // Gene - Nov, 12, 2026: Added dispose helper to cleanly close the underlying HTTP client.
  void close() {
    _client.close();
  }
}
