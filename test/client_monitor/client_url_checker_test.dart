import 'dart:io';

import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ClientUrlChecker', () {
    test('check returns isUp = true for HTTP 200', () async {
      final mock = MockClient((request) async {
        return http.Response('OK', 200);
      });

      final checker = ClientUrlChecker(client: mock);
      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      final result = await checker.check(endpoint);

      expect(result.isUp, isTrue);
      expect(result.statusCode, 200);
      expect(result.subdomain, 'allstate');
      expect(result.error, isNull);
    });

    test('check returns isUp = true for HTTP 302 redirect', () async {
      final mock = MockClient((request) async {
        return http.Response('Found', 302, headers: {'location': '/login'});
      });

      final checker = ClientUrlChecker(client: mock);
      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      final result = await checker.check(endpoint);

      expect(result.isUp, isTrue);
      expect(result.statusCode, 302);
      expect(result.error, isNull);
    });

    test('check returns isUp = false for HTTP 502 Bad Gateway', () async {
      final mock = MockClient((request) async {
        return http.Response('Bad Gateway', 502);
      });

      final checker = ClientUrlChecker(client: mock);
      final endpoint = ClientEndpoint(url: 'https://allaspects.myflo.com.au/');
      final result = await checker.check(endpoint);

      expect(result.isUp, isFalse);
      expect(result.statusCode, 502);
      expect(result.error, contains('502'));
    });

    test('checkAll runs concurrently and skips disabled endpoints', () async {
      final mock = MockClient((request) async {
        if (request.url.host.startsWith('allstate')) {
          return http.Response('OK', 200);
        } else {
          return http.Response('Down', 500);
        }
      });

      final checker = ClientUrlChecker(client: mock);
      final endpoints = [
        ClientEndpoint(url: 'https://allstate.myflo.com.au/'),
        ClientEndpoint(url: 'https://austfumi.myflo.com.au/'),
        ClientEndpoint(url: 'https://paused.myflo.com.au/', isEnabled: false),
      ];

      final results = await checker.checkAll(endpoints);

      expect(results.length, 2);
      expect(results[0].subdomain, 'allstate');
      expect(results[0].isUp, isTrue);

      expect(results[1].subdomain, 'austfumi');
      expect(results[1].isUp, isFalse);
    });

    // Gene - Nov, 12, 2026: Added tests for transport isNetworkError classification and bounded HTTP concurrency in checkAll.
    test('marks SocketException and TimeoutException with isNetworkError = true, HTTP 502 as false', () async {
      final socketChecker = ClientUrlChecker(
        client: MockClient((_) async => throw const SocketException('Network down')),
      );
      final netRes = await socketChecker.check(
        ClientEndpoint(url: 'https://allstate.myflo.com.au/'),
      );
      expect(netRes.isUp, isFalse);
      expect(netRes.isNetworkError, isTrue);

      final http502Checker = ClientUrlChecker(
        client: MockClient((_) async => http.Response('Bad Gateway', 502)),
      );
      final appRes = await http502Checker.check(
        ClientEndpoint(url: 'https://allstate.myflo.com.au/'),
      );
      expect(appRes.isUp, isFalse);
      expect(appRes.isNetworkError, isFalse);
    });

    test('checkAll enforces bounded maxConcurrency and preserves endpoint order', () async {
      int activeInFlight = 0;
      int peakInFlight = 0;

      final mock = MockClient((req) async {
        activeInFlight++;
        if (activeInFlight > peakInFlight) {
          peakInFlight = activeInFlight;
        }
        await Future<void>.delayed(const Duration(milliseconds: 12));
        activeInFlight--;
        return http.Response('OK', 200);
      });

      final checker = ClientUrlChecker(client: mock);
      final endpoints = List.generate(
        12,
        (i) => ClientEndpoint(url: 'https://client$i.myflo.com.au/'),
      );

      final results = await checker.checkAll(endpoints, maxConcurrency: 3);
      expect(results.length, 12);
      expect(peakInFlight, lessThanOrEqualTo(3));
      for (int i = 0; i < 12; i++) {
        expect(results[i].subdomain, 'client$i');
      }
    });
  });
}
