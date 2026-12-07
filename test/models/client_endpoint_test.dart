import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientEndpoint', () {
    test('extracts subdomain correctly from various URL formats', () {
      expect(
        ClientEndpoint.extractSubdomain('https://alpha.example.com/'),
        'alpha',
      );
      expect(
        ClientEndpoint.extractSubdomain('https://beta.example.com/'),
        'beta',
      );
      expect(
        ClientEndpoint.extractSubdomain('https://gamma.example.com/app/login'),
        'gamma',
      );
      expect(
        ClientEndpoint.extractSubdomain('http://client.company.com:8080'),
        'client',
      );
      expect(
        ClientEndpoint.extractSubdomain('https://www.portal.example.com'),
        'portal',
      );
      expect(
        ClientEndpoint.extractSubdomain('alpha.example.com'),
        'alpha',
      );
    });

    test('constructor assigns auto-extracted subdomain if not specified', () {
      final endpoint = ClientEndpoint(url: 'https://alpha.example.com/');
      expect(endpoint.subdomain, 'alpha');
      expect(endpoint.isEnabled, isTrue);
    });

    test('custom subdomain can override default extraction', () {
      final endpoint = ClientEndpoint(
        url: 'https://alpha.example.com/',
        subdomain: 'CustomName',
      );
      expect(endpoint.subdomain, 'CustomName');
    });

    test('serializes to and from JSON', () {
      final endpoint = ClientEndpoint(
        url: 'https://gamma.example.com/',
        subdomain: 'gamma',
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
        ClientEndpoint(url: 'https://contoso.example.com/'),
        ClientEndpoint(url: 'https://contosorail.example.com/'),
        ClientEndpoint(url: 'https://ops-dec.example.com/'),
        ClientEndpoint(url: 'https://ops-east.example.com/'),
        ClientEndpoint(url: 'https://northwind.example.com/'),
        ClientEndpoint(url: 'https://acme.example.com/', isEnabled: false),
        ClientEndpoint(url: 'https://acme-alt.example.com/', subdomain: 'AcmeApp', isEnabled: true),
      ];

      expect(ClientEndpoint.matchForApp('Contoso', endpoints)?.subdomain, 'contoso');
      expect(ClientEndpoint.matchForApp('contosorail', endpoints)?.subdomain, 'contosorail');
      expect(ClientEndpoint.matchForApp('Northwind', endpoints)?.subdomain, 'northwind');
      expect(ClientEndpoint.matchForApp('OPS_EAST', endpoints)?.subdomain, 'ops-east');
      expect(ClientEndpoint.matchForApp('ops-dec.example.com', endpoints)?.subdomain, 'ops-dec');

      // Prefer enabled endpoint over disabled when both share a matching name.
      expect(ClientEndpoint.matchForApp('AcmeApp', endpoints)?.url, 'https://acme-alt.example.com/');

      // Must NOT false-match substrings like "dec" -> "ops-dec" or "win" -> "northwind".
      expect(ClientEndpoint.matchForApp('dec', endpoints), isNull);
      expect(ClientEndpoint.matchForApp('win', endpoints), isNull);
      expect(ClientEndpoint.matchForApp('   ', endpoints), isNull);
      expect(ClientEndpoint.matchForApp('unknown', endpoints), isNull);

      // Falls back to disabled endpoint if it is the only match.
      expect(
        ClientEndpoint.matchForApp('Acme', [ClientEndpoint(url: 'https://acme.example.com/', isEnabled: false)])?.url,
        'https://acme.example.com/',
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
