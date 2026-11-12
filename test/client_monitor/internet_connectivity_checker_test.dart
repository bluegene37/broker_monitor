import 'dart:async';
import 'dart:io';

import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:flutter_test/flutter_test.dart';
// Gene - Nov, 12, 2026: Added http/testing imports to verify HTTPS + DNS + payload canary checks and captive-portal rejection.
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeSocket implements Socket {
  bool destroyed = false;

  @override
  void destroy() {
    destroyed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('InternetConnectivityChecker', () {
    test('returns true when primary target (1.1.1.1:53) connects', () async {
      final fakeSocket = _FakeSocket();
      final calls = <String>[];

      final checker = InternetConnectivityChecker(
        connector: (host, port, {timeout}) async {
          calls.add('$host:$port');
          return fakeSocket;
        },
      );

      final isAlive = await checker.isInternetAlive();

      expect(isAlive, isTrue);
      expect(calls, ['1.1.1.1:53']);
      expect(fakeSocket.destroyed, isTrue);
    });

    test('falls back to 8.8.8.8:53 when primary target fails', () async {
      final fakeSocket = _FakeSocket();
      final calls = <String>[];

      final checker = InternetConnectivityChecker(
        connector: (host, port, {timeout}) async {
          calls.add('$host:$port');
          if (host == '1.1.1.1') {
            throw const SocketException('Connection refused');
          }
          return fakeSocket;
        },
      );

      final isAlive = await checker.isInternetAlive();

      expect(isAlive, isTrue);
      expect(calls, ['1.1.1.1:53', '8.8.8.8:53']);
      expect(fakeSocket.destroyed, isTrue);
    });

    test('returns false when both primary and fallback targets fail', () async {
      final calls = <String>[];

      final checker = InternetConnectivityChecker(
        connector: (host, port, {timeout}) async {
          calls.add('$host:$port');
          throw const SocketException('Network unreachable');
        },
      );

      final isAlive = await checker.isInternetAlive();

      expect(isAlive, isFalse);
      expect(calls, ['1.1.1.1:53', '8.8.8.8:53']);
    });

    test('returns false on timeout exception', () async {
      final checker = InternetConnectivityChecker(
        connector: (host, port, {timeout}) async {
          throw TimeoutException('Timed out');
        },
      );

      final isAlive = await checker.isInternetAlive();
      expect(isAlive, isFalse);
    });

    // Gene - Nov, 12, 2026: Added HTTPS + DNS + payload canary tests including captive-portal HTML login rejection.
    test('HTTPS canary returns true on 204 empty response from gstatic', () async {
      final visited = <String>[];
      final mockClient = MockClient((req) async {
        visited.add(req.url.toString());
        return http.Response('', 204);
      });

      final checker = InternetConnectivityChecker(httpClient: mockClient);
      expect(await checker.isInternetAlive(), isTrue);
      expect(visited, ['https://www.gstatic.com/generate_204']);
    });

    test('HTTPS canary falls back to Cloudflare trace and Microsoft connecttest', () async {
      final visited = <String>[];
      final mockClient = MockClient((req) async {
        visited.add(req.url.host);
        if (req.url.host.contains('gstatic')) {
          throw const SocketException('DNS lookup failed');
        }
        if (req.url.host.contains('cloudflare')) {
          return http.Response('fl=21f\nts=1700000000.123\nip=1.2.3.4\n', 200);
        }
        return http.Response('Microsoft Connect Test', 200);
      });

      final checker = InternetConnectivityChecker(httpClient: mockClient);
      expect(await checker.isInternetAlive(), isTrue);
      expect(visited, ['www.gstatic.com', 'cloudflare.com']);
    });

    test('HTTPS canary rejects captive portal HTTP 200 HTML login intercepts', () async {
      final mockClient = MockClient((req) async {
        return http.Response(
          '<html><body><h1>Welcome Wi-Fi Captive Portal - Sign In</h1></body></html>',
          200,
        );
      });

      final checker = InternetConnectivityChecker(httpClient: mockClient);
      expect(await checker.isInternetAlive(), isFalse);
    });
  });
}
