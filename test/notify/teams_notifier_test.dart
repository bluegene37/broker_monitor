import 'dart:convert';

import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/models/broker_row.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const sample = BrokerRow(
  tableIndex: 0,
  tableTitle: 'Last hour Failed requests',
  app: 'ProPest',
  program: 'SaveJobPortal',
  server: 'WEB2',
  time: '13:08:54',
  elapse: 0,
  status: 'FAIL',
);

const failedRule = Rule(id: 'r', name: 'Failed broker - restart needed');

List<dynamic> bodyOf(Map<String, Object?> card) =>
    (((card['attachments'] as List).single as Map)['content'] as Map)['body'] as List;

void main() {
  final now = DateTime(2026, 9, 15, 13, 9, 5);

  test('buildTeamsCard produces an Adaptive Card message with one fact set per row', () {
    final card = buildTeamsCard(
      const AlertEvent(AlertKind.newFailure, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    expect(card['type'], 'message');
    final attachment = (card['attachments'] as List).single as Map;
    expect(attachment['contentType'], 'application/vnd.microsoft.card.adaptive');
    final content = attachment['content'] as Map;
    expect(content['type'], 'AdaptiveCard');
    final body = content['body'] as List;
    expect((body[0] as Map)['text'], 'Failed broker - restart needed');
    expect((body[0] as Map)['color'], 'Attention');
    expect((body[1] as Map)['text'], '2026-09-15 13:09:05');
    final facts = ((body[2] as Map)['facts'] as List).cast<Map>();
    expect(facts.map((f) => f['value']),
        ['SaveJobPortal', 'WEB2', 'ProPest', '0', 'FAIL', 'Last hour Failed requests']);
    expect(jsonEncode(card), isNotEmpty, reason: 'must be JSON-serialisable');
  });

  test('title and colour follow the rule and event kind', () {
    const warn = Rule(id: 'w', name: 'Slow requests', severity: Severity.warning);
    String title(AlertEvent e) =>
        (bodyOf(buildTeamsCard(e, monitorUrl: 'http://x/', now: now))[0] as Map)['text'] as String;
    String colour(AlertEvent e) =>
        (bodyOf(buildTeamsCard(e, monitorUrl: 'http://x/', now: now))[0] as Map)['color'] as String;
    expect(title(const AlertEvent(AlertKind.newFailure, [sample], rule: warn)), 'Slow requests');
    expect(colour(const AlertEvent(AlertKind.newFailure, [sample], rule: warn)), 'Warning');
    expect(title(const AlertEvent(AlertKind.stillFailing, [sample], rule: warn)),
        'Slow requests (still failing)');
    expect(title(const AlertEvent(AlertKind.recovered, [sample], rule: warn)),
        'Recovered: Slow requests');
    expect(colour(const AlertEvent(AlertKind.recovered, [sample], rule: warn)), 'Good');
    expect(title(const AlertEvent(AlertKind.unreachable, [])), 'Broker monitor unreachable');
  });

  test('unreachable event carries its detail text', () {
    final card = buildTeamsCard(
      const AlertEvent(AlertKind.unreachable, [], detail: 'timeout after 90s'),
      monitorUrl: 'http://x/',
      now: now,
    );
    expect((bodyOf(card).last as Map)['text'], 'timeout after 90s');
  });

  test('TeamsNotifier posts JSON and throws on a non-2xx response', () async {
    http.Request? seen;
    final ok = TeamsNotifier(client: MockClient((req) async {
      seen = req;
      return http.Response('1', 202);
    }));
    await ok.send('https://example.test/hook', {'a': 1});
    expect(seen!.method, 'POST');
    expect(seen!.headers['Content-Type'], startsWith('application/json'));
    expect(seen!.body, '{"a":1}');

    final bad = TeamsNotifier(client: MockClient((_) async => http.Response('nope', 400)));
    expect(() => bad.send('https://example.test/hook', {}), throwsException);
  });
}
