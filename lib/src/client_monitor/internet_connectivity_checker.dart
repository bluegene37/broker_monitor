import 'dart:async';
import 'dart:io';

// Gene - Nov, 12, 2026: Added http package import for real HTTPS + DNS + payload internet canary verification.
import 'package:http/http.dart' as http;

/// Function signature for creating socket connections, allowing dependency injection in tests.
typedef SocketConnector = Future<Socket> Function(
  dynamic host,
  int port, {
  Duration? timeout,
});

// Gene - Nov, 12, 2026: Added HTTPS canary endpoint descriptor to validate DNS, TLS, status code, and payload (preventing router port-53 proxy & captive portal false positives).
class _HttpsCanary {
  const _HttpsCanary({
    required this.url,
    required this.expectedStatus,
    this.requiredBodyToken,
    this.requireEmptyBody = false,
  });

  final String url;
  final int expectedStatus;
  final String? requiredBodyToken;
  final bool requireEmptyBody;

  bool matches(http.Response response) {
    if (response.statusCode != expectedStatus) return false;
    final trimmed = response.body.trim();
    if (requireEmptyBody && trimmed.isNotEmpty) return false;
    if (requiredBodyToken != null && !trimmed.contains(requiredBodyToken!)) {
      return false;
    }
    return true;
  }
}

/// Verifies whether the local machine has active internet connectivity
/// by probing independent HTTPS canary endpoints (validating DNS, TLS, status,
/// and payload so captive portals and local router port-53 proxies cannot spoof online state),
/// with optional socket-connector injection preserved for unit tests.
class InternetConnectivityChecker {
  /*
  InternetConnectivityChecker({SocketConnector? connector})
      : _connector = connector ?? Socket.connect;

  final SocketConnector _connector;
  */
  // Gene - Nov, 12, 2026: Upgraded InternetConnectivityChecker to support real HTTPS + DNS + payload probes alongside injectable httpClient and legacy SocketConnector for tests.
  InternetConnectivityChecker({
    SocketConnector? connector,
    http.Client? httpClient,
  })  : _connector = connector ?? Socket.connect,
        _hasCustomConnector = connector != null,
        _httpClient = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  final SocketConnector _connector;
  final bool _hasCustomConnector;
  final http.Client _httpClient;
  final bool _ownsClient;

  /// Primary anycast IP (Cloudflare DNS).
  static const String primaryHost = '1.1.1.1';

  /// Fallback anycast IP (Google DNS).
  static const String fallbackHost = '8.8.8.8';

  /// Standard TCP DNS port (virtually always permitted by firewalls).
  static const int checkPort = 53;

  // Gene - Nov, 12, 2026: Independent global HTTPS canaries with strict status/payload checks to defeat router DNS relays and captive portals.
  static const List<_HttpsCanary> _httpsCanaries = [
    _HttpsCanary(
      url: 'https://www.gstatic.com/generate_204',
      expectedStatus: 204,
      requireEmptyBody: true,
    ),
    _HttpsCanary(
      url: 'https://cloudflare.com/cdn-cgi/trace',
      expectedStatus: 200,
      requiredBodyToken: 'ts=',
    ),
    _HttpsCanary(
      url: 'https://www.msftconnecttest.com/connecttest.txt',
      expectedStatus: 200,
      requiredBodyToken: 'Microsoft Connect Test',
    ),
  ];

  void dispose() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  /// Returns `true` if genuine WAN internet connectivity is verified within [timeout].
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    /*
    // 1. Try primary (1.1.1.1)
    try {
      final socket = await _connector(
        primaryHost,
        checkPort,
        timeout: timeout,
      );
      socket.destroy();
      return true;
    } catch (_) {
      // Primary attempt failed or timed out; proceed to fallback.
    }

    // 2. Try fallback (8.8.8.8)
    try {
      final socket = await _connector(
        fallbackHost,
        checkPort,
        timeout: timeout,
      );
      socket.destroy();
      return true;
    } catch (_) {
      // Both targets unreachable; local internet is likely down.
      return false;
    }
    */
    // Gene - Nov, 12, 2026: Preserve custom socket connector behavior when explicitly injected in legacy unit tests; otherwise perform real HTTPS + DNS + payload verification across multiple independent providers.
    if (_hasCustomConnector && _ownsClient) {
      return _checkTcpCanaries(timeout: timeout);
    }

    for (final canary in _httpsCanaries) {
      try {
        final response = await _httpClient
            .get(
              Uri.parse(canary.url),
              headers: const {
                'Cache-Control': 'no-cache, no-store, must-revalidate',
                'Pragma': 'no-cache',
                'User-Agent': 'BrokerMonitor-Canary/2.0',
              },
            )
            .timeout(timeout);
        if (canary.matches(response)) {
          return true;
        }
      } catch (_) {
        // Proceed to next independent HTTPS canary provider.
      }
    }

    return false;
  }

  Future<bool> _checkTcpCanaries({required Duration timeout}) async {
    try {
      final socket = await _connector(
        primaryHost,
        checkPort,
        timeout: timeout,
      );
      socket.destroy();
      return true;
    } catch (_) {}

    try {
      final socket = await _connector(
        fallbackHost,
        checkPort,
        timeout: timeout,
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }
}
