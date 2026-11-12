import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientUrlStore', () {
    test('parseMultiline parses valid URLs and strips comments / blanks', () {
      const input = '''
# Monitored client list
https://allstate.myflo.com.au/

// backup client
https://allaspects.myflo.com.au/
austfumi.myflo.com.au
https://allstate.myflo.com.au/
''';

      final endpoints = ClientUrlStore.parseMultiline(input);

      expect(endpoints.length, 3);
      expect(endpoints[0].url, 'https://allstate.myflo.com.au/');
      expect(endpoints[0].subdomain, 'allstate');

      expect(endpoints[1].url, 'https://allaspects.myflo.com.au/');
      expect(endpoints[1].subdomain, 'allaspects');

      expect(endpoints[2].url, 'https://austfumi.myflo.com.au');
      expect(endpoints[2].subdomain, 'austfumi');
    });

    test('toMultiline formats endpoints back to lines', () {
      final list = [
        ClientEndpoint(url: 'https://allstate.myflo.com.au/'),
        ClientEndpoint(url: 'https://allaspects.myflo.com.au/'),
      ];

      final text = ClientUrlStore.toMultiline(list);
      expect(text, 'https://allstate.myflo.com.au/\nhttps://allaspects.myflo.com.au/');
    });

    test('defaultUrls contains verified unique URLs', () {
      expect(ClientUrlStore.defaultUrls.length, 37);
      final set = ClientUrlStore.defaultUrls.toSet();
      expect(set.length, 37);
      expect(ClientUrlStore.defaultUrls.every((u) => u.startsWith('https://') && u.endsWith('/')), isTrue);
    });

    // Gene - Nov, 12, 2026: Added tests for mergeMultiline state preservation and JSON/TXT import-export helpers.
    test('mergeMultiline preserves paused (isEnabled: false) state of existing URLs', () {
      final existing = [
        ClientEndpoint(url: 'https://allstate.myflo.com.au/', isEnabled: false),
        ClientEndpoint(url: 'https://allaspects.myflo.com.au/', isEnabled: true),
      ];

      final merged = ClientUrlStore.mergeMultiline(
        'https://allstate.myflo.com.au/\nhttps://allaspects.myflo.com.au/\nhttps://brandnew.myflo.com.au/',
        existing,
      );

      expect(merged.length, 3);
      expect(merged[0].url, 'https://allstate.myflo.com.au/');
      expect(merged[0].isEnabled, isFalse);
      expect(merged[1].isEnabled, isTrue);
      expect(merged[2].url, 'https://brandnew.myflo.com.au/');
      expect(merged[2].isEnabled, isTrue);
    });

    test('encodeEndpointsJson and decodeImportContent round-trip JSON and plain text', () {
      final original = [
        ClientEndpoint(url: 'https://allstate.myflo.com.au/', isEnabled: false),
        ClientEndpoint(url: 'https://austfumi.myflo.com.au/', isEnabled: true),
      ];

      final jsonStr = ClientUrlStore.encodeEndpointsJson(original);
      final fromJson = ClientUrlStore.decodeImportContent(jsonStr);
      expect(fromJson.length, 2);
      expect(fromJson[0].isEnabled, isFalse);
      expect(fromJson[1].isEnabled, isTrue);

      final fromTxt = ClientUrlStore.decodeImportContent(
        'https://allstate.myflo.com.au/\nhttps://newsite.myflo.com.au/',
        existing: original,
      );
      expect(fromTxt.length, 2);
      expect(fromTxt[0].isEnabled, isFalse);
      expect(fromTxt[1].isEnabled, isTrue);
    });
  });
}
