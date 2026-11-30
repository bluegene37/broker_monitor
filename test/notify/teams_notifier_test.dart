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
    /*
    expect(textBlocks, contains('Please verify ProPest on WEB2'));
    expect(textBlocks, contains('Please verify ProPest on WEB3'));
    expect(textBlocks, contains('Please verify ClientTwo on WEB4'));
    */
    // Gene - Nov, 24, 2026: Verify grouped ProPest rows render 1 combined copy-paste description per App.
    expect(textBlocks, contains('Please verify ProPest on WEB2, WEB3'));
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

  // Gene - Nov, 24, 2026: Verify single-App multi-program burst renders 1 FactSet with capped program list, elapse range, summed occurrences, and 1 copy line.
  test('buildTeamsCard groups many failing programs for one App into 1 FactSet and 1 copy line', () {
    final rows = [
      for (var i = 1; i <= 9; i++)
        BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: 'WaterBrothers',
          program: 'Prog$i',
          server: 'myfloweb19',
          time: '13:48:0$i',
          elapse: i <= 5 ? 10 : 11,
          status: 'FAILED',
          occurrences: i == 1 ? 20 : 10,
        ),
    ];
    final card = buildTeamsCard(
      AlertEvent(AlertKind.newFailure, rows, rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final body = bodyOf(card).cast<Map>().toList();
    final factSets = body.where((b) => b['type'] == 'FactSet').toList();
    expect(factSets.length, 1);

    final facts = (factSets.single['facts'] as List).cast<Map>();
    expect(facts, [
      {'title': 'Programs', 'value': 'Prog1, Prog2, Prog3, Prog4, Prog5 (+4 more)'},
      {'title': 'Server', 'value': 'myfloweb19'},
      {'title': 'App', 'value': 'WaterBrothers'},
      {'title': 'Elapse', 'value': '10-11'},
      {'title': 'Status', 'value': 'FAILED'},
      {'title': 'Table', 'value': 'Last hour Failed requests'},
      {'title': 'Occurrences', 'value': '100'},
    ]);

    final copyLines = body
        .where((b) =>
            b['type'] == 'TextBlock' &&
            (b['text'] as String).contains('Can anyone check'))
        .toList();
    expect(copyLines.length, 1);
    expect(copyLines.single['text'], 'Can anyone check WaterBrothers if down?');
  });

  // Gene - Nov, 24, 2026: Verify multiple failing Apps and grouped multi-rule events produce 1 FactSet per App with Rule fact and combined title.
  test('buildTeamsCard renders 1 FactSet per App and includes Rule + combined title for grouped multi-rule events', () {
    const critRule = Rule(
      id: 'crit',
      name: 'Critical (Multiple Program)',
      severity: Severity.critical,
    );
    const warnRule = Rule(
      id: 'warn',
      name: 'Warning (Single Program)',
      severity: Severity.warning,
    );
    final grouped = AlertEvent.groupByKind([
      AlertEvent(
        AlertKind.newFailure,
        [
          const BrokerRow(
            tableIndex: 0,
            tableTitle: 'Last hour Failed requests',
            app: 'WaterBrothers',
            program: 'GetFormSummary',
            server: 'myfloweb19',
            time: '13:48:35',
            elapse: 10,
            status: 'FAILED',
            occurrences: 5,
          ),
          const BrokerRow(
            tableIndex: 0,
            tableTitle: 'Last hour Failed requests',
            app: 'WaterBrothers',
            program: 'DisplayJobImage',
            server: 'myfloweb19',
            time: '13:48:21',
            elapse: 11,
            status: 'FAILED',
            occurrences: 7,
          ),
        ],
        rule: critRule,
      ),
      AlertEvent(
        AlertKind.newFailure,
        [sample],
        rule: warnRule,
      ),
    ]).single;

    final card = buildTeamsCard(
      grouped,
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final body = bodyOf(card).cast<Map>().toList();
    expect(body[0]['text'], 'Critical (Multiple Program) (+1 rule)');
    expect(body[0]['color'], 'Attention');

    final factSets = body.where((b) => b['type'] == 'FactSet').toList();
    expect(factSets.length, 2);

    final waterFacts = (factSets[0]['facts'] as List).cast<Map>();
    expect(waterFacts.first, {'title': 'Rule', 'value': 'Critical (Multiple Program)'});
    expect(waterFacts.any((f) => f['title'] == 'App' && f['value'] == 'WaterBrothers'), isTrue);
    expect(waterFacts.any((f) => f['title'] == 'Occurrences' && f['value'] == '12'), isTrue);

    final proPestFacts = (factSets[1]['facts'] as List).cast<Map>();
    expect(proPestFacts.first, {'title': 'Rule', 'value': 'Warning (Single Program)'});
    expect(proPestFacts.any((f) => f['title'] == 'App' && f['value'] == 'ProPest'), isTrue);

    final copyTexts = body
        .where((b) =>
            b['type'] == 'TextBlock' &&
            (b['text'] as String).contains('Can anyone check'))
        .map((b) => b['text'])
        .toList();
    expect(copyTexts, [
      'Can anyone check WaterBrothers if down?',
      'Can anyone check ProPest if down?',
    ]);
  });

  // Gene - Nov, 24, 2026: Verify DesktopNotifier.describe formats 1 concise line per App and handles multi-rule grouped titles.
  test('DesktopNotifier.describe produces 1 line per App and formats grouped rule titles', () {
    const critRule = Rule(
      id: 'crit',
      name: 'Failed broker - restart needed',
      severity: Severity.critical,
    );
    const warnRule = Rule(
      id: 'warn',
      name: 'Slow requests',
      severity: Severity.warning,
    );
    final grouped = AlertEvent.groupByKind([
      AlertEvent(
        AlertKind.newFailure,
        [
          const BrokerRow(
            tableIndex: 0,
            tableTitle: 'Last hour Failed requests',
            app: 'WaterBrothers',
            program: 'GetFormSummary',
            server: 'myfloweb19',
            time: '13:48:35',
            elapse: 10,
            status: 'FAILED',
            occurrences: 4,
          ),
          const BrokerRow(
            tableIndex: 0,
            tableTitle: 'Last hour Failed requests',
            app: 'WaterBrothers',
            program: 'DisplayJobImage',
            server: 'myfloweb19',
            time: '13:48:21',
            elapse: 11,
            status: 'FAILED',
            occurrences: 6,
          ),
        ],
        rule: critRule,
      ),
      AlertEvent(
        AlertKind.newFailure,
        [sample.copyWith(occurrences: 3)],
        rule: warnRule,
      ),
    ]).single;

    final (title, body) = DesktopNotifier.describe(grouped);
    expect(title, 'Failed broker - restart needed (+1 rule)');
    expect(
      body,
      'WaterBrothers: 2 programs on myfloweb19 (10 failures, elapse 10-11)\n'
      'ProPest: SaveJobPortal on WEB2 (3x, elapse 0)',
    );

    final recoveredTitle = DesktopNotifier.titleFor(
      AlertEvent(
        AlertKind.recovered,
        grouped.rows,
        rule: critRule,
        groupedRules: const [critRule, warnRule],
      ),
    );
    expect(recoveredTitle, 'Recovered: Failed broker (+1 rule)');
  });

  // Gene - Nov, 24, 2026: Verify Client URL verification status is preserved across AlertEvent.groupByKind and surfaced in Teams & Desktop alerts.
  test('Client URL status renders in Teams card FactSet, Desktop summary, and survives AlertEvent.groupByKind', () {
    const rule = Rule(
      id: 'gated',
      name: 'Critical gated',
      severity: Severity.critical,
      checkClientUrlDown: true,
    );
    final e1 = AlertEvent(
      AlertKind.newFailure,
      [sample],
      rule: rule,
      clientUrlStatusByAppKey: const {
        'app:propest': 'DOWN — HTTP 503 (https://propest.example.com/)',
      },
    );
    final e2 = AlertEvent(
      AlertKind.newFailure,
      [
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: 'WaterBrothers',
          program: 'GetFormSummary',
          server: 'WEB19',
          time: '13:48:35',
          elapse: 0,
          status: 'FAIL',
        ),
      ],
      rule: const Rule(id: 'other', name: 'Other', severity: Severity.warning),
      clientUrlStatusByAppKey: const {
        'app:waterbrothers': 'DOWN — Timed out (https://waterbrothers.example.com/)',
      },
    );

    final grouped = AlertEvent.groupByKind([e1, e2]).single;
    expect(grouped.clientUrlStatusByAppKey, {
      'app:propest': 'DOWN — HTTP 503 (https://propest.example.com/)',
      'app:waterbrothers': 'DOWN — Timed out (https://waterbrothers.example.com/)',
    });

    final card = buildTeamsCard(
      grouped,
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final body = bodyOf(card).cast<Map>().toList();
    final factSets = body.where((b) => b['type'] == 'FactSet').toList();
    expect(factSets.length, 2);
    final propestFacts = (factSets[0]['facts'] as List).cast<Map>();
    expect(
      propestFacts.any(
        (f) =>
            f['title'] == 'Client URL' &&
            f['value'] == 'DOWN — HTTP 503 (https://propest.example.com/)',
      ),
      isTrue,
    );

    final (_, desktopBody) = DesktopNotifier.describe(grouped);
    expect(
      desktopBody,
      contains('[DOWN — HTTP 503 (https://propest.example.com/)]'),
    );
    expect(
      desktopBody,
      contains('[DOWN — Timed out (https://waterbrothers.example.com/)]'),
    );
  });

  // Gene - Nov, 24, 2026: Verify buildTeamsCard includes Action.ShowCard "Copy message" with pre-filled Input.Text on failures and omits it on recovery, unreachable, and blank template.
  test('buildTeamsCard adds Copy message Action.ShowCard on failures and omits it on non-failure or blank template', () {
    List<Map> actionsOf(Map<String, Object?> card) =>
        ((((card['attachments'] as List).single as Map)['content'] as Map)['actions']
                as List)
            .cast<Map>();

    final newFailCard = buildTeamsCard(
      const AlertEvent(AlertKind.newFailure, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final newActions = actionsOf(newFailCard);
    expect(newActions.length, 2);
    expect(newActions[0]['type'], 'Action.OpenUrl');
    expect(newActions[0]['title'], 'Open monitor');
    expect(newActions[1]['type'], 'Action.ShowCard');
    expect(newActions[1]['title'], 'Copy message');
    final copyCardBody = ((newActions[1]['card'] as Map)['body'] as List).cast<Map>();
    expect(copyCardBody.single['type'], 'Input.Text');
    expect(copyCardBody.single['value'], 'Can anyone check ProPest if down?');
    expect(copyCardBody.single['isMultiline'], isTrue);

    final stillCard = buildTeamsCard(
      const AlertEvent(AlertKind.stillFailing, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    expect(actionsOf(stillCard).length, 2);

    // Multi-App failure joins lines cleanly inside Copy message Input.Text.
    final multiCard = buildTeamsCard(
      AlertEvent(
        AlertKind.newFailure,
        [
          sample,
          const BrokerRow(
            tableIndex: 0,
            tableTitle: 'Last hour Failed requests',
            app: 'WaterBrothers',
            program: 'GetFormSummary',
            server: 'WEB19',
            time: '13:48:35',
            elapse: 0,
            status: 'FAIL',
          ),
        ],
        rule: failedRule,
      ),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    final multiCopyBody =
        ((actionsOf(multiCard)[1]['card'] as Map)['body'] as List).cast<Map>();
    expect(
      multiCopyBody.single['value'],
      'Can anyone check ProPest if down?\nCan anyone check WaterBrothers if down?',
    );

    // Omitted on recovery, unreachable, and blank descriptionTemplate.
    final recoveredCard = buildTeamsCard(
      const AlertEvent(AlertKind.recovered, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    expect(actionsOf(recoveredCard).length, 1);

    final unreachableCard = buildTeamsCard(
      const AlertEvent(AlertKind.unreachable, [], detail: 'timeout'),
      monitorUrl: 'http://monitor.example/',
      now: now,
    );
    expect(actionsOf(unreachableCard).length, 1);

    final blankDescCard = buildTeamsCard(
      const AlertEvent(AlertKind.newFailure, [sample], rule: failedRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
      descriptionTemplate: '   ',
    );
    expect(actionsOf(blankDescCard).length, 1);
  });

  // Gene - Nov, 30, 2026: Verify {elapse} and {table} placeholders and per-rule Teams alert description overrides & on/off toggles including grouped multi-rule events.
  test('formatTeamsAlertDescription supports {elapse} & {table} and buildTeamsCard resolves descriptions per rule', () {
    List<Map> actionsOf(Map<String, Object?> card) =>
        ((((card['attachments'] as List).single as Map)['content'] as Map)['actions']
                as List)
            .cast<Map>();

    expect(
      formatTeamsAlertDescription(
        '{appname} stuck in {table} for {elapse}s ({status})',
        const BrokerRow(
          tableIndex: 1,
          tableTitle: 'Long Requests (>10 secs)',
          app: 'ProPest',
          program: 'SaveJobPortal',
          server: 'WEB2',
          time: '13:08:54',
          elapse: 650,
          status: 'IN_PROGRESS',
        ),
      ),
      'ProPest stuck in Long Requests (>10 secs) for 650s (IN_PROGRESS)',
    );

    // Per-rule custom template overrides global template (and works even if global is blank).
    final customRule = failedRule.copyWith(
      teamsAlertDescription: () => 'Long job on {appname} ({server}, {elapse}s)',
    );
    final customCard = buildTeamsCard(
      AlertEvent(AlertKind.newFailure, [sample], rule: customRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
      descriptionTemplate: '   ',
    );
    final customTexts = bodyOf(customCard)
        .cast<Map>()
        .where((b) => b['type'] == 'TextBlock')
        .map((b) => b['text'])
        .toList();
    expect(customTexts, contains('Long job on ProPest (WEB2, 0s)'));
    expect(actionsOf(customCard).length, 2);
    expect(
      (((actionsOf(customCard)[1]['card'] as Map)['body'] as List).single
          as Map)['value'],
      'Long job on ProPest (WEB2, 0s)',
    );

    // Per-rule toggle OFF omits description TextBlock and Copy message action even with custom & global set.
    final disabledRule = customRule.copyWith(teamsAlertDescriptionEnabled: false);
    final disabledCard = buildTeamsCard(
      AlertEvent(AlertKind.newFailure, [sample], rule: disabledRule),
      monitorUrl: 'http://monitor.example/',
      now: now,
      descriptionTemplate: 'Global {appname}',
    );
    expect(
      bodyOf(disabledCard)
          .cast<Map>()
          .where((b) =>
              b['type'] == 'TextBlock' &&
              ((b['text'] as String).contains('Long job') ||
                  (b['text'] as String).contains('Global'))),
      isEmpty,
    );
    expect(actionsOf(disabledCard).length, 1);

    // Multi-rule grouped event: Rule 1 custom ON, Rule 2 OFF, Rule 3 default/global ON.
    const ruleCustomOn = Rule(
      id: 'r1',
      name: 'Rule Custom',
      severity: Severity.critical,
      teamsAlertDescriptionEnabled: true,
      teamsAlertDescription: 'Custom alert for {appname}',
    );
    const ruleOff = Rule(
      id: 'r2',
      name: 'Rule Off',
      severity: Severity.warning,
      teamsAlertDescriptionEnabled: false,
      teamsAlertDescription: 'Should not appear for {appname}',
    );
    const ruleDefaultOn = Rule(
      id: 'r3',
      name: 'Rule Default',
      severity: Severity.info,
      teamsAlertDescriptionEnabled: true,
    );

    const rowApp2 = BrokerRow(
      tableIndex: 0,
      tableTitle: 'Last hour Failed requests',
      app: 'WaterBrothers',
      program: 'SaveJobPortal',
      server: 'WEB3',
      time: '13:08:54',
      elapse: 0,
      status: 'FAIL',
    );
    const rowApp3 = BrokerRow(
      tableIndex: 0,
      tableTitle: 'Last hour Failed requests',
      app: 'ClientThree',
      program: 'SaveJobPortal',
      server: 'WEB4',
      time: '13:08:54',
      elapse: 0,
      status: 'FAIL',
    );

    final grouped = AlertEvent.groupByKind([
      AlertEvent(AlertKind.newFailure, [sample], rule: ruleCustomOn),
      AlertEvent(AlertKind.newFailure, [rowApp2], rule: ruleOff),
      AlertEvent(AlertKind.newFailure, [rowApp3], rule: ruleDefaultOn),
    ]).single;

    final groupedCard = buildTeamsCard(
      grouped,
      monitorUrl: 'http://monitor.example/',
      now: now,
      descriptionTemplate: 'Global check {appname}',
    );
    final groupedTexts = bodyOf(groupedCard)
        .cast<Map>()
        .where((b) => b['type'] == 'TextBlock')
        .map((b) => b['text'])
        .toList();
    expect(groupedTexts, contains('Custom alert for ProPest'));
    expect(groupedTexts, contains('Global check ClientThree'));
    expect(
      groupedTexts.any((t) => (t as String).contains('WaterBrothers')),
      isFalse,
    );
    final groupedCopyBody =
        ((actionsOf(groupedCard)[1]['card'] as Map)['body'] as List).cast<Map>();
    expect(
      groupedCopyBody.single['value'],
      'Custom alert for ProPest\nGlobal check ClientThree',
    );

    // Grouped event where all rules have description OFF omits description and Copy message button.
    final allOffGrouped = AlertEvent.groupByKind([
      AlertEvent(
        AlertKind.newFailure,
        [sample],
        rule: ruleCustomOn.copyWith(teamsAlertDescriptionEnabled: false),
      ),
      AlertEvent(AlertKind.newFailure, [rowApp2], rule: ruleOff),
    ]).single;
    final allOffCard = buildTeamsCard(
      allOffGrouped,
      monitorUrl: 'http://monitor.example/',
      now: now,
      descriptionTemplate: 'Global check {appname}',
    );
    expect(actionsOf(allOffCard).length, 1);
    expect(
      bodyOf(allOffCard).cast<Map>().where((b) =>
          b['type'] == 'TextBlock' &&
          ((b['text'] as String).contains('Custom alert') ||
              (b['text'] as String).contains('Global check') ||
              (b['text'] as String).contains('Should not appear'))),
      isEmpty,
    );
  });
}
