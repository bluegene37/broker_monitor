import 'dart:async';
import 'dart:io';

/// Function signature for creating socket connections, allowing dependency injection in tests.
typedef SocketConnector = Future<Socket> Function(
  dynamic host,
  int port, {
  Duration? timeout,
});

/// Verifies whether the local machine has active internet connectivity
/// by attempting low-latency TCP connections directly to Anycast DNS IP addresses
/// (Cloudflare 1.1.1.1 and Google 8.8.8.8 on port 53).
///
/// Bypasses local DNS resolution and avoids spawning external OS `ping` processes.
class InternetConnectivityChecker {
  InternetConnectivityChecker({SocketConnector? connector})
      : _connector = connector ?? Socket.connect;

  final SocketConnector _connector;

  /// Primary anycast IP (Cloudflare DNS).
  static const String primaryHost = '1.1.1.1';

  /// Fallback anycast IP (Google DNS).
  static const String fallbackHost = '8.8.8.8';

  /// Standard TCP DNS port (virtually always permitted by firewalls).
  static const int checkPort = 53;

  /// Returns `true` if either the primary or fallback destination can establish a TCP connection
  /// within [timeout].
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 2),
  }) async {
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
  }
}
