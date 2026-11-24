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

      // Gene - Nov, 24, 2026: Verify down Client URL card appends description TextBlock and "Copy message" Action.ShowCard.
      expect((body.last as Map)['text'], 'Can anyone check allstate if down?');
      expect(actions.length, 2);
      final copyAction = actions[1] as Map;
      expect(copyAction['type'], 'Action.ShowCard');
      expect(copyAction['title'], 'Copy message');
      final copyBody = ((copyAction['card'] as Map)['body'] as List).cast<Map>();
      expect(copyBody.single['type'], 'Input.Text');
      expect(copyBody.single['value'], 'Can anyone check allstate if down?');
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

      // Gene - Nov, 24, 2026: Verify recovery Client URL card omits check-app description and Copy message action.
      expect(
        body.any((b) => (b as Map)['text']?.toString().contains('Can anyone check') ?? false),
        isFalse,
      );
      expect((content['actions'] as List).length, 1);
    });

    // Gene - Nov, 24, 2026: Verify formatClientTeamsAlertDescription placeholders, custom template, and blank template omission.
    test('formatClientTeamsAlertDescription expands placeholders and buildClientTeamsCard honors custom or blank templates', () {
      final endpoint = ClientEndpoint(url: 'https://exampleclient.example.com/');
      final result = ClientCheckResult(
        endpoint: endpoint,
        isUp: false,
        statusCode: 503,
        latencyMs: 410,
        error: 'HTTP 503 Service Unavailable',
        checkedAt: now,
      );

      expect(
        formatClientTeamsAlertDescription(
          'Team: check {client} ({url}) — {status} on {server}',
          result,
        ),
        'Team: check exampleclient (https://exampleclient.example.com/) — HTTP 503 Service Unavailable on exampleclient.example.com',
      );

      final customCard = buildClientTeamsCard(
        result: result,
        isRecovery: false,
        timestamp: now,
        descriptionTemplate: 'Please check {appname} ({url})',
      );
      final customContent =
          ((customCard['attachments'] as List).single as Map)['content'] as Map;
      final customBody = customContent['body'] as List;
      final customActions = customContent['actions'] as List;
      expect((customBody.last as Map)['text'], 'Please check exampleclient (https://exampleclient.example.com/)');
      expect(customActions.length, 2);
      final copyInput = (((customActions[1] as Map)['card'] as Map)['body'] as List).single as Map;
      expect(copyInput['value'], 'Please check exampleclient (https://exampleclient.example.com/)');

      final blankCard = buildClientTeamsCard(
        result: result,
        isRecovery: false,
        timestamp: now,
        descriptionTemplate: '   ',
      );
      final blankContent =
          ((blankCard['attachments'] as List).single as Map)['content'] as Map;
      expect((blankContent['actions'] as List).length, 1);
      expect((blankContent['body'] as List).length, 3);
    });
  });
}
