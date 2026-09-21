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
  });
}
