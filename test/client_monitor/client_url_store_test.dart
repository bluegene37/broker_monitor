import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientUrlStore', () {
    test('parseMultiline parses valid URLs and strips comments / blanks', () {
      const input = '''
# Monitored client list
https://alpha.example.com/

// backup client
https://beta.example.com/
gamma.example.com
https://alpha.example.com/
''';

      final endpoints = ClientUrlStore.parseMultiline(input);

      expect(endpoints.length, 3);
      expect(endpoints[0].url, 'https://alpha.example.com/');
      expect(endpoints[0].subdomain, 'alpha');

      expect(endpoints[1].url, 'https://beta.example.com/');
      expect(endpoints[1].subdomain, 'beta');

      expect(endpoints[2].url, 'https://gamma.example.com');
      expect(endpoints[2].subdomain, 'gamma');
    });

    test('toMultiline formats endpoints back to lines', () {
      final list = [
        ClientEndpoint(url: 'https://alpha.example.com/'),
        ClientEndpoint(url: 'https://beta.example.com/'),
      ];

      final text = ClientUrlStore.toMultiline(list);
      expect(text, 'https://alpha.example.com/\nhttps://beta.example.com/');
    });

    test('defaultUrls is empty for public builds', () {
      expect(ClientUrlStore.defaultUrls, isEmpty);
    });

    // Gene - Nov, 12, 2026: Added tests for mergeMultiline state preservation and JSON/TXT import-export helpers.
    test('mergeMultiline preserves paused (isEnabled: false) state of existing URLs', () {
      final existing = [
        ClientEndpoint(url: 'https://alpha.example.com/', isEnabled: false),
        ClientEndpoint(url: 'https://beta.example.com/', isEnabled: true),
      ];

      final merged = ClientUrlStore.mergeMultiline(
        'https://alpha.example.com/\nhttps://beta.example.com/\nhttps://brandnew.example.com/',
        existing,
      );

      expect(merged.length, 3);
      expect(merged[0].url, 'https://alpha.example.com/');
      expect(merged[0].isEnabled, isFalse);
      expect(merged[1].isEnabled, isTrue);
      expect(merged[2].url, 'https://brandnew.example.com/');
      expect(merged[2].isEnabled, isTrue);
    });

    test('encodeEndpointsJson and decodeImportContent round-trip JSON and plain text', () {
      final original = [
        ClientEndpoint(url: 'https://alpha.example.com/', isEnabled: false),
        ClientEndpoint(url: 'https://gamma.example.com/', isEnabled: true),
      ];

      final jsonStr = ClientUrlStore.encodeEndpointsJson(original);
      final fromJson = ClientUrlStore.decodeImportContent(jsonStr);
      expect(fromJson.length, 2);
      expect(fromJson[0].isEnabled, isFalse);
      expect(fromJson[1].isEnabled, isTrue);

      final fromTxt = ClientUrlStore.decodeImportContent(
        'https://alpha.example.com/\nhttps://newsite.example.com/',
        existing: original,
      );
      expect(fromTxt.length, 2);
      expect(fromTxt[0].isEnabled, isFalse);
      expect(fromTxt[1].isEnabled, isTrue);
    });

    // Gene - Dec, 2, 2026: Verify multiline "url | Alias1, Alias2" parsing, formatting, merge behavior, and JSON/TXT round-tripping.
    test('parseMultiline and toMultiline support optional broker App aliases', () {
      const input = '''
https://myacme.example.com/ | AcmePortal, Acme_Prod
https://site.example.com/ |
https://plain.example.com/
| OrphanAlias
''';
      final parsed = ClientUrlStore.parseMultiline(input);
      expect(parsed.length, 3);
      expect(parsed[0].url, 'https://myacme.example.com/');
      expect(parsed[0].brokerAppAliases, ['AcmePortal', 'Acme_Prod']);
      expect(parsed[1].url, 'https://site.example.com/');
      expect(parsed[1].brokerAppAliases, isEmpty);
      expect(parsed[2].url, 'https://plain.example.com/');
      expect(parsed[2].brokerAppAliases, isEmpty);

      expect(
        ClientUrlStore.toMultiline(parsed),
        'https://myacme.example.com/ | AcmePortal, Acme_Prod\n'
        'https://site.example.com/\n'
        'https://plain.example.com/',
      );
    });

    test('mergeMultiline preserves or clears aliases based on preserveAliasesWhenOmitted', () {
      final existing = [
        ClientEndpoint(
          url: 'https://myacme.example.com/',
          isEnabled: false,
          brokerAppAliases: const ['AcmePortal'],
        ),
        ClientEndpoint(
          url: 'https://site.example.com/',
          isEnabled: true,
          brokerAppAliases: const ['SiteApp'],
        ),
      ];

      // Omitting "| ..." keeps existing aliases when preserveAliasesWhenOmitted is true (e.g. plain TXT import).
      final preserved = ClientUrlStore.mergeMultiline(
        'https://myacme.example.com/\nhttps://site.example.com/ |',
        existing,
      );
      expect(preserved[0].isEnabled, isFalse);
      expect(preserved[0].brokerAppAliases, ['AcmePortal']);
      expect(preserved[1].brokerAppAliases, isEmpty);

      // Live editor mode clears omitted aliases while still preserving paused state.
      final cleared = ClientUrlStore.mergeMultiline(
        'https://myacme.example.com/\nhttps://site.example.com/ | SiteApp2',
        existing,
        preserveAliasesWhenOmitted: false,
      );
      expect(cleared[0].isEnabled, isFalse);
      expect(cleared[0].brokerAppAliases, isEmpty);
      expect(cleared[1].brokerAppAliases, ['SiteApp2']);
    });

    test('encodeEndpointsJson and decodeImportContent preserve brokerAppAliases', () {
      final original = [
        ClientEndpoint(
          url: 'https://myacme.example.com/',
          isEnabled: false,
          brokerAppAliases: const ['AcmePortal', 'Acme_Prod'],
        ),
      ];

      final jsonText = ClientUrlStore.encodeEndpointsJson(original);
      final fromJson = ClientUrlStore.decodeImportContent(jsonText);
      expect(fromJson, original);

      final fromPlainTxt = ClientUrlStore.decodeImportContent(
        'https://myacme.example.com/',
        existing: original,
      );
      expect(fromPlainTxt, original);
    });
  });
}
