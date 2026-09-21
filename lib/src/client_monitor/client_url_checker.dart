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
      );
    } on SocketException catch (e) {
      stopwatch.stop();
      return ClientCheckResult(
        endpoint: endpoint,
        isUp: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        error: 'Connection error: ${e.message}',
        checkedAt: now,
      );
    } catch (e) {
      stopwatch.stop();
      return ClientCheckResult(
        endpoint: endpoint,
        isUp: false,
        latencyMs: stopwatch.elapsedMilliseconds,
        error: e.toString().replaceFirst('Exception: ', ''),
        checkedAt: now,
      );
    }
  }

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
}
