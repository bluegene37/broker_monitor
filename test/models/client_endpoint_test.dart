import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientEndpoint', () {
    test('extracts subdomain correctly from various URL formats', () {
      expect(
        ClientEndpoint.extractSubdomain('https://allstate.myflo.com.au/'),
        'allstate',
      );
      expect(
        ClientEndpoint.extractSubdomain('https://allaspects.myflo.com.au/'),
        'allaspects',
      );
      expect(
        ClientEndpoint.extractSubdomain('https://austfumi.myflo.com.au/app/login'),
        'austfumi',
      );
      expect(
        ClientEndpoint.extractSubdomain('http://client.company.com:8080'),
        'client',
      );
      expect(
        ClientEndpoint.extractSubdomain('https://www.myflo.com.au'),
        'myflo',
      );
      expect(
        ClientEndpoint.extractSubdomain('allstate.myflo.com.au'),
        'allstate',
      );
    });

    test('constructor assigns auto-extracted subdomain if not specified', () {
      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      expect(endpoint.subdomain, 'allstate');
      expect(endpoint.isEnabled, isTrue);
    });

    test('custom subdomain can override default extraction', () {
      final endpoint = ClientEndpoint(
        url: 'https://allstate.myflo.com.au/',
        subdomain: 'CustomName',
      );
      expect(endpoint.subdomain, 'CustomName');
    });

    test('serializes to and from JSON', () {
      final endpoint = ClientEndpoint(
        url: 'https://austfumi.myflo.com.au/',
        subdomain: 'austfumi',
        isEnabled: false,
      );
      final json = endpoint.toJson();
      final recovered = ClientEndpoint.fromJson(json);

      expect(recovered.url, endpoint.url);
      expect(recovered.subdomain, endpoint.subdomain);
      expect(recovered.isEnabled, isFalse);
    });

    // Gene - Nov, 24, 2026: Verify App-to-ClientEndpoint matching handles case-insensitive exact, normalized separators, enabled preference, and avoids substring collisions.
    test('matchForApp resolves broker App names accurately without substring collisions', () {
      final endpoints = [
        ClientEndpoint(url: 'https://mitsubishi.example.com/'),
        ClientEndpoint(url: 'https://mitsubishirail.example.com/'),
        ClientEndpoint(url: 'https://ets-dec.example.com/'),
        ClientEndpoint(url: 'https://ets-east.example.com/'),
        ClientEndpoint(url: 'https://waterbrothers.example.com/'),
        ClientEndpoint(url: 'https://propest.example.com/', isEnabled: false),
        ClientEndpoint(url: 'https://propest-alt.example.com/', subdomain: 'ProPest', isEnabled: true),
      ];

      expect(ClientEndpoint.matchForApp('Mitsubishi', endpoints)?.subdomain, 'mitsubishi');
      expect(ClientEndpoint.matchForApp('mitsubishirail', endpoints)?.subdomain, 'mitsubishirail');
      expect(ClientEndpoint.matchForApp('Water Brothers', endpoints)?.subdomain, 'waterbrothers');
      expect(ClientEndpoint.matchForApp('ETS_EAST', endpoints)?.subdomain, 'ets-east');
      expect(ClientEndpoint.matchForApp('ets-dec.example.com', endpoints)?.subdomain, 'ets-dec');

      // Prefer enabled endpoint over disabled when both share a matching name.
      expect(ClientEndpoint.matchForApp('ProPest', endpoints)?.url, 'https://propest-alt.example.com/');

      // Must NOT false-match substrings like "dec" -> "ets-dec" or "res" -> "waterbrothers".
      expect(ClientEndpoint.matchForApp('dec', endpoints), isNull);
      expect(ClientEndpoint.matchForApp('res', endpoints), isNull);
      expect(ClientEndpoint.matchForApp('   ', endpoints), isNull);
      expect(ClientEndpoint.matchForApp('unknown', endpoints), isNull);

      // Falls back to disabled endpoint if it is the only match.
      expect(
        ClientEndpoint.matchForApp('ProPest', [ClientEndpoint(url: 'https://propest.example.com/', isEnabled: false)])?.url,
        'https://propest.example.com/',
      );
    });
  });
}
