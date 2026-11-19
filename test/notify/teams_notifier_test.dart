import 'dart:convert';

import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/models/broker_row.dart';
// Gene - Nov, 19, 2026: Imported DesktopNotifier to verify recovery title formatting.
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rule.dart';
// Gene - Nov, 19, 2026: Imported RulesStore to verify recovery title formatting for defaultRepeatedAppRule.
import 'package:broker_monitor/src/rules/rules_store.dart';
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

  // Gene - Nov, 19, 2026: Tests for recovery title stripping "- restart needed" and copy-pasteable Teams description formatting.
  test('DesktopNotifier.titleFor removes "- restart needed" when recovered', () {
    expect(
      DesktopNotifier.titleFor(
        const AlertEvent(AlertKind.newFailure, [sample], rule: failedRule),
      ),
      'Failed broker - restart needed',
    );
    expect(
      DesktopNotifier.titleFor(
        const AlertEvent(AlertKind.stillFailing, [sample], rule: failedRule),
      ),
      'Failed broker - restart needed (still failing)',
    );
    expect(
      DesktopNotifier.titleFor(
        const AlertEvent(AlertKind.recovered, [sample], rule: failedRule),
      ),
      'Recovered: Failed broker',
    );
    // Gene - Nov, 19, 2026: Verify recovery title strips "- restart needed" from defaultRepeatedAppRule() as well.
    expect(
      DesktopNotifier.titleFor(
        AlertEvent(AlertKind.recovered, [sample], rule: defaultRepeatedAppRule()),
      ),
      'Recovered: Failed broker (repeated)',
    );
    const warn = Rule(id: 'w', name: 'Slow requests', severity: Severity.warning);
    expect(
      DesktopNotifier.titleFor(
        const AlertEvent(AlertKind.recovered, [sample], rule: warn),
      ),
      'Recovered: Slow requests',
    );
  });

  test('buildTeamsCard appends default copy-paste description on failures and omits it on recovery', () {
    final failCard = buildTeamsCard(
      const AlertEvent(AlertKind.newFailure, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final failBody = bodyOf(failCard);
    expect((failBody.last as Map)['text'], 'Can anyone check ProPest if down?');
    expect((failBody.last as Map)['separator'], isTrue);

    final stillCard = buildTeamsCard(
      const AlertEvent(AlertKind.stillFailing, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    expect(
      (bodyOf(stillCard).last as Map)['text'],
      'Can anyone check ProPest if down?',
    );

    final recoveredCard = buildTeamsCard(
      const AlertEvent(AlertKind.recovered, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final recoveredBody = bodyOf(recoveredCard);
    expect((recoveredBody[0] as Map)['text'], 'Recovered: Failed broker');
    expect(
      recoveredBody.where((b) =>
          (b as Map)['text']?.toString().contains('Can anyone check') ?? false),
      isEmpty,
    );
  });

  test('formatTeamsAlertDescription and custom template handle placeholders, deduplication, fallback, and blank omission', () {
    const secondSameApp = BrokerRow(
      tableIndex: 0,
      tableTitle: 'Last hour Failed requests',
      app: 'ProPest',
      program: 'OtherProg',
      server: 'WEB3',
      time: '13:09:00',
      elapse: 1,
      status: 'FAIL',
    );
    const otherApp = BrokerRow(
      tableIndex: 0,
      tableTitle: 'Last hour Failed requests',
      app: 'ClientTwo',
      program: 'MainProg',
      server: 'WEB4',
      time: '13:09:05',
      elapse: 0,
      status: 'FAIL',
    );
    const emptyApp = BrokerRow(
      tableIndex: 0,
      tableTitle: 'Last hour Failed requests',
      app: '',
      program: 'FallbackProg',
      server: 'WEB5',
      time: '13:09:10',
      elapse: 0,
      status: 'FAIL',
    );

    expect(
      formatTeamsAlertDescription(
        'Check {appName} ({app}) - {program} on {server} [{status}]',
        sample,
      ),
      'Check ProPest (ProPest) - SaveJobPortal on WEB2 [FAIL]',
    );
    expect(
      formatTeamsAlertDescription('Can anyone check {appname} if down?', emptyApp),
      'Can anyone check FallbackProg if down?',
    );

    final dedupedCard = buildTeamsCard(
      const AlertEvent(
        AlertKind.newFailure,
        [sample, secondSameApp, otherApp],
        rule: failedRule,
      ),
      monitorUrl: 'http://monitor.example/',
      now: now,
      descriptionTemplate: 'Please verify {appname} on {server}',
    );
    final textBlocks = bodyOf(dedupedCard)
        .cast<Map>()
        .where((b) => b['type'] == 'TextBlock')
        .map((b) => b['text'])
        .toList();
    expect(textBlocks, contains('Please verify ProPest on WEB2'));
    expect(textBlocks, contains('Please verify ProPest on WEB3'));
    expect(textBlocks, contains('Please verify ClientTwo on WEB4'));

    final sameTemplateCard = buildTeamsCard(
      const AlertEvent(
        AlertKind.newFailure,
        [sample, secondSameApp, otherApp],
        rule: failedRule,
      ),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final sameAppBlocks = bodyOf(sameTemplateCard)
        .cast<Map>()
        .where((b) => b['text'] == 'Can anyone check ProPest if down?')
        .toList();
    expect(sameAppBlocks.length, 1);
    expect(
      bodyOf(sameTemplateCard).cast<Map>().any(
          (b) => b['text'] == 'Can anyone check ClientTwo if down?'),
      isTrue,
    );

    final blankDescCard = buildTeamsCard(
      const AlertEvent(AlertKind.newFailure, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
      descriptionTemplate: '   ',
    );
    expect(bodyOf(blankDescCard).length, 3);
  });

  // Gene - Nov, 19, 2026: Verify buildTeamsCard includes Occurrences fact only when row.occurrences > 1.
  test('buildTeamsCard includes Occurrences fact when row.occurrences > 1 and omits it when 1', () {
    final singleCard = buildTeamsCard(
      const AlertEvent(AlertKind.newFailure, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final singleFacts =
        ((bodyOf(singleCard)[2] as Map)['facts'] as List).cast<Map>();
    expect(singleFacts.any((f) => f['title'] == 'Occurrences'), isFalse);

    final repeatedRow = sample.copyWith(occurrences: 6);
    final repeatedCard = buildTeamsCard(
      AlertEvent(AlertKind.newFailure, [repeatedRow], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final repeatedFacts =
        ((bodyOf(repeatedCard)[2] as Map)['facts'] as List).cast<Map>();
    expect(
      repeatedFacts.last,
      {'title': 'Occurrences', 'value': '6'},
    );
  });
}
