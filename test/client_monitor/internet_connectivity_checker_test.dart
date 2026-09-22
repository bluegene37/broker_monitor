import 'dart:async';
import 'dart:io';

import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:flutter_test/flutter_test.dart';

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
  });
}
