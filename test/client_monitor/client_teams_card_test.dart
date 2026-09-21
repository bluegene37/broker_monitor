import 'package:broker_monitor/src/client_monitor/client_teams_card.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildClientTeamsCard', () {
    final now = DateTime(2026, 9, 21, 10, 0, 0);

    test('builds Adaptive Card for down event with Attention color', () {
      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      final result = ClientCheckResult(
        endpoint: endpoint,
        isUp: false,
        statusCode: 502,
        latencyMs: 350,
        error: 'HTTP 502 Bad Gateway',
        checkedAt: now,
      );

      final card = buildClientTeamsCard(
        result: result,
        isRecovery: false,
        timestamp: now,
      );

      expect(card['type'], 'message');
      final attachment = (card['attachments'] as List).single as Map;
      expect(attachment['contentType'], 'application/vnd.microsoft.card.adaptive');
      final content = attachment['content'] as Map;
      final body = content['body'] as List;

      // Title block
      final titleBlock = body[0] as Map;
      expect(titleBlock['text'], 'Client Down: allstate');
      expect(titleBlock['color'], 'Attention');

      // Fact set
      final factSet = body[2] as Map;
      final facts = factSet['facts'] as List;
      expect(facts.any((f) => f['title'] == 'Client' && f['value'] == 'allstate'), isTrue);
      expect(facts.any((f) => f['title'] == 'Status' && f['value'] == 'HTTP 502 Bad Gateway'), isTrue);

      // Open URL action
      final actions = content['actions'] as List;
      final openAction = actions[0] as Map;
      expect(openAction['url'], 'https://allstate.myflo.com.au/');
    });

    test('builds Adaptive Card for recovery event with Good color', () {
      final endpoint = ClientEndpoint(url: 'https://austfumi.myflo.com.au/');
      final result = ClientCheckResult(
        endpoint: endpoint,
        isUp: true,
        statusCode: 200,
        latencyMs: 120,
        checkedAt: now,
      );

      final card = buildClientTeamsCard(
        result: result,
        isRecovery: true,
        timestamp: now,
      );

      final content = ((card['attachments'] as List).single as Map)['content'] as Map;
      final body = content['body'] as List;
      final titleBlock = body[0] as Map;

      expect(titleBlock['text'], 'Client Recovered: austfumi');
      expect(titleBlock['color'], 'Good');
    });
  });
}
