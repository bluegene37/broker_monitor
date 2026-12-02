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

    // Gene - Dec, 2, 2026: Verify brokerAppAliases normalization, serialization, equality, and App matching priority.
    test('normalizes, parses, compares, and serializes brokerAppAliases', () {
      expect(
        ClientEndpoint.normalizeAliases(['  AcmePortal ', '', 'acmeportal', 'Acme_Prod']),
        ['AcmePortal', 'Acme_Prod'],
      );
      expect(
        ClientEndpoint.parseAliasText('AcmePortal, Acme_Prod; acmeportal\nAcme West'),
        ['AcmePortal', 'Acme_Prod', 'Acme West'],
      );

      final withAliases = ClientEndpoint(
        url: 'https://myacme.example.com/',
        brokerAppAliases: const [' AcmePortal ', 'Acme_Prod', 'acmeportal'],
      );
      expect(withAliases.brokerAppAliases, ['AcmePortal', 'Acme_Prod']);
      expect(withAliases.toJson()['brokerAppAliases'], ['AcmePortal', 'Acme_Prod']);

      final roundTripped = ClientEndpoint.fromJson(withAliases.toJson());
      expect(roundTripped, withAliases);
      expect(roundTripped.hashCode, withAliases.hashCode);

      final modified = withAliases.copyWith(brokerAppAliases: ['AcmePortal']);
      expect(modified, isNot(withAliases));
      expect(withAliases.copyWith(isEnabled: false).brokerAppAliases, ['AcmePortal', 'Acme_Prod']);

      final noAliases = ClientEndpoint(url: 'https://site.example.com/');
      expect(noAliases.toJson().containsKey('brokerAppAliases'), isFalse);
      expect(
        ClientEndpoint.fromJson({'url': 'https://site.example.com/', 'isEnabled': true}).brokerAppAliases,
        isEmpty,
      );
      expect(
        ClientEndpoint.fromJson({
          'url': 'https://site.example.com/',
          'brokerAppAliases': 'SiteA, SiteB',
        }).brokerAppAliases,
        ['SiteA', 'SiteB'],
      );
    });

    test('matchForApp resolves explicit brokerAppAliases with enabled priority and overrides subdomain match', () {
      final acmeDirect = ClientEndpoint(url: 'https://acme.example.com/');
      final myAcmeDisabled = ClientEndpoint(
        url: 'https://myacme-disabled.example.com/',
        isEnabled: false,
        brokerAppAliases: const ['Acme', 'AcmePortal', '---'],
      );
      final myAcmeEnabled = ClientEndpoint(
        url: 'https://myacme.example.com/',
        isEnabled: true,
        brokerAppAliases: const ['Acme', 'Acme_Prod'],
      );

      // Explicit alias matches exact case-insensitive and separator-normalized names.
      expect(
        ClientEndpoint.matchForApp('acme_prod', [acmeDirect, myAcmeEnabled])?.url,
        'https://myacme.example.com/',
      );
      expect(
        ClientEndpoint.matchForApp('Acme Prod', [acmeDirect, myAcmeEnabled])?.url,
        'https://myacme.example.com/',
      );

      // Explicit alias overrides default subdomain match (acmeDirect).
      expect(
        ClientEndpoint.matchForApp('Acme', [acmeDirect, myAcmeEnabled])?.url,
        'https://myacme.example.com/',
      );

      // Enabled endpoint beats disabled endpoint when both declare the alias.
      expect(
        ClientEndpoint.matchForApp('Acme', [myAcmeDisabled, myAcmeEnabled])?.url,
        'https://myacme.example.com/',
      );

      // Falls back to disabled endpoint when only it has the alias.
      expect(
        ClientEndpoint.matchForApp('AcmePortal', [myAcmeDisabled, myAcmeEnabled])?.url,
        'https://myacme-disabled.example.com/',
      );

      // Punctuation-only App names never match non-empty aliases, and punctuation-only aliases do not hijack normal Apps.
      expect(ClientEndpoint.matchForApp('___', [myAcmeDisabled, myAcmeEnabled]), isNull);
    });
  });
}
