import 'package:broker_monitor/src/models/broker_row.dart';
// Gene - Nov, 19, 2026: Imported BrokerPageParser for end-to-end repeated-App rule evaluation test.
import 'package:broker_monitor/src/parser/broker_page_parser.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rule_evaluator.dart';
// Gene - Nov, 19, 2026: Imported RulesStore helpers to test default 2-rule distinctPrograms behavior.
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:flutter_test/flutter_test.dart';

BrokerRow row({
  String table = 'Last hour Failed requests',
  String app = 'ProPest',
  String program = 'SaveJobPortal',
  String server = 'WEB2',
  int? elapse = 0,
  String status = 'FAIL',
}) =>
    BrokerRow(
      tableIndex: 0,
      tableTitle: table,
      app: app,
      program: program,
      server: server,
      time: '10:00:00',
      elapse: elapse,
      status: status,
    );

Rule rule(String id, List<Condition> conditions, {RuleKind kind = RuleKind.alert, bool enabled = true}) =>
    Rule(id: id, name: id, kind: kind, enabled: enabled, conditions: conditions);

const c = Condition.new;

void main() {
  group('text operators', () {
    final r = row(server: 'WEB2');
    bool m(ConditionOp op, String value) => RuleEvaluator.rowsMatching(
          rule('t', [c(field: RuleField.server, op: op, value: value)]),
          [r],
        ).isNotEmpty;

    test('contains / notContains are case-insensitive and trimmed', () {
      expect(m(ConditionOp.contains, ' web '), isTrue);
      expect(m(ConditionOp.notContains, 'web'), isFalse);
      expect(m(ConditionOp.notContains, 'web9'), isTrue);
    });
    test('equals / notEquals / startsWith', () {
      expect(m(ConditionOp.equals, 'web2'), isTrue);
      expect(m(ConditionOp.equals, 'web'), isFalse);
      expect(m(ConditionOp.notEquals, 'web2'), isFalse);
      expect(m(ConditionOp.startsWith, 'WE'), isTrue);
      expect(m(ConditionOp.startsWith, 'B'), isFalse);
    });
    test('regex', () {
      expect(m(ConditionOp.regex, r'^web\d$'), isTrue);
      expect(m(ConditionOp.regex, r'^web\d\d$'), isFalse);
    });
  });

  group('numeric operators on elapse', () {
    bool m(ConditionOp op, String value, int? elapse) => RuleEvaluator.rowsMatching(
          rule('n', [c(field: RuleField.elapse, op: op, value: value)]),
          [row(elapse: elapse)],
        ).isNotEmpty;

    test('comparisons', () {
      expect(m(ConditionOp.lessOrEqual, '1', 1), isTrue);
      expect(m(ConditionOp.lessOrEqual, '1', 2), isFalse);
      expect(m(ConditionOp.less, '1', 0), isTrue);
      expect(m(ConditionOp.less, '1', 1), isFalse);
      expect(m(ConditionOp.equalTo, '5', 5), isTrue);
      expect(m(ConditionOp.greaterOrEqual, '5', 5), isTrue);
      expect(m(ConditionOp.greater, '5', 5), isFalse);
      expect(m(ConditionOp.greater, '5', 6), isTrue);
    });
    test('null elapse only matches isEmpty', () {
      expect(m(ConditionOp.lessOrEqual, '1', null), isFalse);
      expect(m(ConditionOp.isEmpty, '', null), isTrue);
      expect(m(ConditionOp.isEmpty, '', 0), isFalse);
    });
  });

  group('RuleEvaluator.evaluate', () {
    final failed = rule('failed', [
      c(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
      c(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '1'),
    ]);
    final timeout = rule('timeout', [c(field: RuleField.status, op: ConditionOp.equals, value: 'TIMEOUT')]);
    final muteWeb3 = rule('mute', [c(field: RuleField.server, op: ConditionOp.equals, value: 'WEB3')], kind: RuleKind.ignore);

    test('all conditions must match', () {
      final ev = RuleEvaluator([failed]);
      expect(ev.evaluate([row(elapse: 0)]).length, 1);
      expect(ev.evaluate([row(elapse: 5)]), isEmpty);
      expect(ev.evaluate([row(table: 'In Progress Requests', elapse: 0)]), isEmpty);
    });

    test('a row can match several rules, each producing its own match', () {
      final ev = RuleEvaluator([failed, timeout]);
      final matches = ev.evaluate([row(elapse: 0, status: 'TIMEOUT')]);
      expect(matches.map((m) => m.rule.id), ['failed', 'timeout']);
      expect(matches.first.key, 'failed|${row().key}');
    });

    test('ignore rules drop the row before alert rules run', () {
      final ev = RuleEvaluator([failed, muteWeb3]);
      expect(ev.evaluate([row(server: 'WEB3'), row(server: 'WEB2')]).map((m) => m.row.server), ['WEB2']);
    });

    test('disabled rules and empty condition lists', () {
      expect(RuleEvaluator([rule('off', [], enabled: false)]).evaluate([row()]), isEmpty);
      expect(RuleEvaluator([rule('all', [])]).evaluate([row(), row(server: 'X')]).length, 2);
    });

    test('invalid rules are reported and skipped, valid ones still run', () {
      final bad = rule('bad', [c(field: RuleField.app, op: ConditionOp.regex, value: '(')]);
      final ev = RuleEvaluator([bad, failed]);
      expect(ev.invalid, {'bad': startsWith('condition 1: bad regex')});
      expect(ev.evaluate([row()]).single.rule.id, 'failed');
    });

    test('rowsMatching returns nothing for an invalid rule', () {
      final bad = rule('bad', [c(field: RuleField.app, op: ConditionOp.regex, value: '(')]);
      expect(RuleEvaluator.rowsMatching(bad, [row()]), isEmpty);
    });
  });

  test('textOf maps every field', () {
    final r = row(elapse: 7);
    expect(RuleEvaluator.textOf(r, RuleField.table), 'Last hour Failed requests');
    expect(RuleEvaluator.textOf(r, RuleField.app), 'ProPest');
    expect(RuleEvaluator.textOf(r, RuleField.program), 'SaveJobPortal');
    expect(RuleEvaluator.textOf(r, RuleField.server), 'WEB2');
    expect(RuleEvaluator.textOf(r, RuleField.time), '10:00:00');
    expect(RuleEvaluator.textOf(r, RuleField.status), 'FAIL');
    expect(RuleEvaluator.textOf(r, RuleField.elapse), '7');
    expect(RuleEvaluator.textOf(row(elapse: null), RuleField.elapse), '');
    // Gene - Nov, 19, 2026: Verify distinctPrograms maps to empty string in textOf.
    expect(RuleEvaluator.textOf(r, RuleField.distinctPrograms), '');
  });

  // Gene - Nov, 19, 2026: Tests for per-App distinctPrograms rule evaluation with defaultRules().
  group('distinctPrograms per-App evaluation', () {
    test('same App with repeated same program (even across servers/tables/casing) matches Warning only', () {
      final ev = RuleEvaluator(defaultRules());
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'SaveJobPortal', server: 'WEB2', elapse: 0, status: 'FAIL'),
        row(app: 'propest', program: 'savejobportal', server: 'WEB3', elapse: 0, status: 'FAILED'),
        const BrokerRow(
          tableIndex: 1,
          tableTitle: 'Last hour Failed App In Use requests',
          app: 'ProPest',
          program: 'SaveJobPortal',
          server: 'WEB4',
          time: '10:01:00',
          elapse: 0,
          status: 'FAIL',
        ),
      ]);
      expect(matches.length, 3);
      expect(
        matches.every((m) =>
            m.rule.id == 'default-failed-same-program' &&
            m.rule.severity == Severity.warning),
        isTrue,
      );
    });

    test('same App with 2+ distinct programs (elapse 0, status fail) matches Critical only', () {
      final ev = RuleEvaluator(defaultRules());
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'SaveJobPortal', server: 'WEB2', elapse: 0, status: 'FAIL'),
        row(app: 'ProPest', program: 'GetJobs', server: 'WEB3', elapse: 0, status: 'FAILED'),
      ]);
      expect(matches.length, 2);
      expect(
        matches.every((m) =>
            m.rule.id == 'default-failed' &&
            m.rule.severity == Severity.critical),
        isTrue,
      );
    });

    test('non-matching rows (elapse > 0 or non-fail status) do not inflate distinct program count', () {
      final ev = RuleEvaluator(defaultRules());
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'SaveJobPortal', server: 'WEB2', elapse: 0, status: 'FAIL'),
        row(app: 'ProPest', program: 'SlowQuery', server: 'WEB2', elapse: 15, status: 'FAIL'),
        row(app: 'ProPest', program: 'TimedOutProg', server: 'WEB2', elapse: 0, status: 'TIMEOUT'),
      ]);
      expect(matches.length, 1);
      expect(matches.single.row.program, 'SaveJobPortal');
      expect(matches.single.rule.id, 'default-failed-same-program');
      expect(matches.single.rule.severity, Severity.warning);
    });

    test('evaluates distinct programs independently per App', () {
      final ev = RuleEvaluator(defaultRules());
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'SaveJobPortal', server: 'WEB2', elapse: 0, status: 'FAIL'),
        row(app: 'ProPest', program: 'GetJobs', server: 'WEB3', elapse: 0, status: 'FAIL'),
        row(app: 'Acme', program: 'SyncJobs', server: 'WEB2', elapse: 0, status: 'FAIL'),
      ]);
      expect(matches.length, 3);
      final proPestMatches = matches.where((m) => m.row.app == 'ProPest');
      final acmeMatches = matches.where((m) => m.row.app == 'Acme');
      expect(proPestMatches.every((m) => m.rule.id == 'default-failed'), isTrue);
      expect(acmeMatches.single.rule.id, 'default-failed-same-program');
    });

    test('two different Apps with 1 program each both match Warning and not Critical', () {
      final ev = RuleEvaluator(defaultRules());
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'SaveJobPortal', elapse: 0, status: 'FAIL'),
        row(app: 'Acme', program: 'SyncJobs', elapse: 0, status: 'FAIL'),
      ]);
      expect(matches.length, 2);
      expect(
        matches.every((m) => m.rule.id == 'default-failed-same-program'),
        isTrue,
      );
    });

    test('ignore rule dropping one of two programs downgrades remaining row to Warning', () {
      final muteGetJobs = rule(
        'ignore-getjobs',
        [c(field: RuleField.program, op: ConditionOp.equals, value: 'GetJobs')],
        kind: RuleKind.ignore,
      );
      final ev = RuleEvaluator([...defaultRules(), muteGetJobs]);
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'SaveJobPortal', elapse: 0, status: 'FAIL'),
        row(app: 'ProPest', program: 'GetJobs', elapse: 0, status: 'FAIL'),
      ]);
      expect(matches.length, 1);
      expect(matches.single.row.program, 'SaveJobPortal');
      expect(matches.single.rule.id, 'default-failed-same-program');
    });

    test('rowsMatching evaluates distinctPrograms accurately for rule editor test panel', () {
      final rows = [
        row(app: 'ProPest', program: 'SaveJobPortal', elapse: 0, status: 'FAIL'),
        row(app: 'ProPest', program: 'GetJobs', elapse: 0, status: 'FAIL'),
        row(app: 'Acme', program: 'SyncJobs', elapse: 0, status: 'FAIL'),
      ];
      expect(
        RuleEvaluator.rowsMatching(defaultRule(), rows).map((r) => r.app),
        ['ProPest', 'ProPest'],
      );
      expect(
        RuleEvaluator.rowsMatching(defaultSameProgramRule(), rows).map((r) => r.app),
        ['Acme'],
      );
    });
  });

  // Gene - Nov, 19, 2026: Tests for RuleField.distinctApps aggregate evaluation across failing rows of any elapse.
  group('distinctApps evaluation', () {
    final multiAppRule = rule('multi-apps', [
      c(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
      c(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      c(field: RuleField.distinctApps, op: ConditionOp.greater, value: '2'),
    ]);

    test('textOf maps distinctApps to empty string', () {
      expect(RuleEvaluator.textOf(row(), RuleField.distinctApps), '');
    });

    test('triggers across multiple distinct Apps even when elapse is not 0', () {
      final ev = RuleEvaluator([multiAppRule]);
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'ProgA', elapse: 5, status: 'FAIL'),
        row(app: 'Acme', program: 'ProgB', elapse: 12, status: 'FAILED'),
        row(app: 'Somerville', program: 'ProgC', elapse: 8, status: 'FAIL'),
      ]);
      expect(matches.length, 3);
      expect(matches.map((m) => m.row.app), ['ProPest', 'Acme', 'Somerville']);
    });

    test('does not trigger when distinct App count is at or below threshold even with repeated rows', () {
      final ev = RuleEvaluator([multiAppRule]);
      final matches = ev.evaluate([
        row(app: 'ProPest', program: 'ProgA', server: 'WEB1', elapse: 5, status: 'FAIL'),
        row(app: ' propest ', program: 'ProgB', server: 'WEB2', elapse: 10, status: 'FAIL'),
        row(app: 'PROPEST', program: 'ProgC', server: 'WEB3', elapse: 15, status: 'FAIL'),
        row(app: 'Acme', program: 'ProgD', server: 'WEB1', elapse: 7, status: 'FAIL'),
      ]);
      expect(matches, isEmpty);
    });

    test('ignores blank app names, non-matching rows, and ignored rows when counting distinct Apps', () {
      final muteAcme = rule(
        'ignore-acme',
        [c(field: RuleField.app, op: ConditionOp.equals, value: 'Acme')],
        kind: RuleKind.ignore,
      );
      final ev = RuleEvaluator([multiAppRule, muteAcme]);
      final rows = [
        row(app: 'ProPest', program: 'ProgA', elapse: 5, status: 'FAIL'),
        row(app: 'Somerville', program: 'ProgB', elapse: 10, status: 'FAIL'),
        // Ignored by muteAcme:
        row(app: 'Acme', program: 'ProgC', elapse: 7, status: 'FAIL'),
        // Blank app must not count as a distinct App:
        row(app: '   ', program: 'ProgD', elapse: 4, status: 'FAIL'),
        // Wrong table:
        row(table: 'In Progress Requests', app: 'TagTeam', program: 'ProgE', elapse: 2, status: 'FAIL'),
        // Non-fail status:
        row(app: 'AllState', program: 'ProgF', elapse: 2, status: 'TIMEOUT'),
      ];
      expect(ev.evaluate(rows), isEmpty);

      // Adding a third eligible non-ignored App triggers the rule for all 3 eligible rows.
      final withThird = [
        ...rows,
        row(app: 'AllState', program: 'ProgG', elapse: 9, status: 'FAIL'),
      ];
      final matches = ev.evaluate(withThird);
      /*
      expect(matches.map((m) => m.row.app), ['ProPest', 'Somerville', 'AllState']);
      */
      // Gene - Nov, 19, 2026: Once 3 named Apps qualify, all Phase-1-matching rows (including the uncounted blank-app FAIL row) match the rule.
      expect(
        matches.map((m) => m.row.app),
        ['ProPest', 'Somerville', '   ', 'AllState'],
      );
    });

    test('rowsMatching evaluates distinctApps accurately for rule editor test panel', () {
      final rows = [
        row(app: 'ProPest', elapse: 5, status: 'FAIL'),
        row(app: 'Acme', elapse: 9, status: 'FAIL'),
        row(app: 'Somerville', elapse: 14, status: 'FAIL'),
      ];
      expect(
        RuleEvaluator.rowsMatching(multiAppRule, rows).map((r) => r.app),
        ['ProPest', 'Acme', 'Somerville'],
      );
    });

    test('can combine distinctApps with distinctPrograms and evaluate aggregate ignore rules', () {
      final combined = rule('combined', [
        c(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        c(field: RuleField.distinctApps, op: ConditionOp.greaterOrEqual, value: '2'),
        c(field: RuleField.distinctPrograms, op: ConditionOp.greaterOrEqual, value: '2'),
      ]);
      final rows = [
        row(app: 'ProPest', program: 'P1', elapse: 5, status: 'FAIL'),
        row(app: 'ProPest', program: 'P2', elapse: 8, status: 'FAIL'),
        row(app: 'Acme', program: 'P3', elapse: 9, status: 'FAIL'),
      ];
      // Distinct apps = 2 (ProPest, Acme), but only ProPest has >= 2 distinct programs.
      expect(
        RuleEvaluator([combined]).evaluate(rows).map((m) => '${m.row.app}:${m.row.program}'),
        ['ProPest:P1', 'ProPest:P2'],
      );

      final ignoreSmallOutage = rule(
        'ignore-small',
        [c(field: RuleField.distinctApps, op: ConditionOp.lessOrEqual, value: '2')],
        kind: RuleKind.ignore,
      );
      final alertAll = rule('alert-all', [
        c(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
      ]);
      expect(
        RuleEvaluator([ignoreSmallOutage, alertAll]).evaluate(rows),
        isEmpty,
      );
    });
  });

  // Gene - Nov, 19, 2026: Tests for RuleField.appCount (repeated App name threshold) across parser occurrences, multiple programs/servers, ignores, and blanks.
  group('appCount (repeated App) evaluation', () {
    final repeatedRule = rule('repeated-app', [
      c(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
      c(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      c(field: RuleField.appCount, op: ConditionOp.greater, value: '5'),
    ]);

    test('textOf maps appCount to empty string', () {
      expect(RuleEvaluator.textOf(row(), RuleField.appCount), '');
    });

    test('counts repeated duplicate HTML rows parsed via BrokerPageParser even when elapse != 0', () {
      const html = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>10:00:01</td><td>10</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>10:00:02</td><td>10</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>10:00:03</td><td>10</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>10:00:04</td><td>10</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>10:00:05</td><td>10</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>10:00:06</td><td>10</td><td>FAIL</td></tr>
    <tr><td>Acme</td><td>ImportJobs</td><td>WEB7</td><td>10:00:07</td><td>10</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
      final parsedRows = const BrokerPageParser().parse(html);
      expect(parsedRows.length, 2);
      expect(parsedRows.first.occurrences, 6);

      final matches = RuleEvaluator([repeatedRule]).evaluate(parsedRows);
      expect(matches.length, 1);
      expect(matches.single.row.app, 'ProPest');
      expect(matches.single.row.occurrences, 6);
    });

    test('sums occurrences across programs, servers, tables, and case variants per App', () {
      final rows = [
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: 'ProPest',
          program: 'P1',
          server: 'WEB1',
          time: '10:00:00',
          elapse: 5,
          status: 'FAIL',
          occurrences: 3,
        ),
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: ' propest ',
          program: 'P2',
          server: 'WEB2',
          time: '10:00:01',
          elapse: 8,
          status: 'FAILED',
          occurrences: 2,
        ),
        const BrokerRow(
          tableIndex: 1,
          tableTitle: 'Last hour Failed App In Use requests',
          app: 'PROPEST',
          program: 'P3',
          server: 'WEB3',
          time: '10:00:02',
          elapse: 12,
          status: 'FAIL',
          occurrences: 2,
        ),
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: 'Acme',
          program: 'P4',
          server: 'WEB1',
          time: '10:00:03',
          elapse: 5,
          status: 'FAIL',
          occurrences: 2,
        ),
      ];

      final matches = RuleEvaluator([repeatedRule]).evaluate(rows);
      expect(matches.length, 3);
      expect(
        matches.every((m) => m.row.app.trim().toLowerCase() == 'propest'),
        isTrue,
      );
    });

    test('excludes non-matching rows, ignored rows, and blank app rows from appCount', () {
      final ignoreWeb9 = rule(
        'ignore-web9',
        [c(field: RuleField.server, op: ConditionOp.equals, value: 'WEB9')],
        kind: RuleKind.ignore,
      );
      final rows = [
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: 'ProPest',
          program: 'P1',
          server: 'WEB1',
          time: '10:00:00',
          elapse: 5,
          status: 'FAIL',
          occurrences: 4,
        ),
        // Dropped by ignoreWeb9 -> must not count toward ProPest.
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: 'ProPest',
          program: 'P2',
          server: 'WEB9',
          time: '10:00:01',
          elapse: 5,
          status: 'FAIL',
          occurrences: 3,
        ),
        // Wrong status -> must not count toward ProPest.
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: 'ProPest',
          program: 'P3',
          server: 'WEB2',
          time: '10:00:02',
          elapse: 5,
          status: 'TIMEOUT',
          occurrences: 3,
        ),
        // Blank app with high occurrences must evaluate as 0.
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Last hour Failed requests',
          app: '   ',
          program: 'P4',
          server: 'WEB2',
          time: '10:00:03',
          elapse: 5,
          status: 'FAIL',
          occurrences: 10,
        ),
      ];

      expect(RuleEvaluator([repeatedRule, ignoreWeb9]).evaluate(rows), isEmpty);
      expect(
        RuleEvaluator.rowsMatching(
          repeatedRule,
          [
            const BrokerRow(
              tableIndex: 0,
              tableTitle: 'Last hour Failed requests',
              app: 'ProPest',
              program: 'P1',
              server: 'WEB1',
              time: '10:00:00',
              elapse: 5,
              status: 'FAIL',
              occurrences: 6,
            ),
          ],
        ).map((r) => r.app),
        ['ProPest'],
      );
    });

    // Gene - Nov, 19, 2026: End-to-end screenshot regression test (LPS, 13 ELA-10 FAILED rows across master & DisplayJobImage triggers Critical defaultRepeatedAppRule only).
    test('defaultRules triggers Critical defaultRepeatedAppRule on ELA-10 multi-program burst like LPS screenshot', () {
      const screenshotHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>ELA</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>LPS</td><td>master</td><td>myfloweb17</td><td>17:25:01</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>master</td><td>myfloweb17</td><td>17:24:58</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>master</td><td>myfloweb17</td><td>17:24:34</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>master</td><td>myfloweb17</td><td>17:24:12</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>master</td><td>myfloweb17</td><td>17:23:13</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>DisplayJobImage</td><td>myfloweb17</td><td>17:22:42</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>master</td><td>myfloweb17</td><td>17:22:41</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>DisplayJobImage</td><td>myfloweb17</td><td>17:22:37</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>DisplayJobImage</td><td>myfloweb17</td><td>17:22:31</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>DisplayJobImage</td><td>myfloweb17</td><td>17:22:13</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>DisplayJobImage</td><td>myfloweb17</td><td>17:22:13</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>DisplayJobImage</td><td>myfloweb17</td><td>17:22:13</td><td>10</td><td>FAILED</td></tr>
    <tr><td>LPS</td><td>DisplayJobImage</td><td>myfloweb17</td><td>17:22:13</td><td>10</td><td>FAILED</td></tr>
  </tbody>
</table>
</body></html>
''';
      final parsed = const BrokerPageParser().parse(screenshotHtml);
      expect(parsed.length, 2);
      expect(parsed[0].occurrences + parsed[1].occurrences, 13);

      final matches = RuleEvaluator(defaultRules()).evaluate(parsed);
      expect(matches.length, 2);
      expect(
        matches.every(
          (m) =>
              m.rule.id == 'default-failed-repeated-app' &&
              m.rule.severity == Severity.critical,
        ),
        isTrue,
      );

      // Single program burst with ELA 10 (13 rows of master only) does not trigger default-failed-repeated-app.
      final singleProgRows = [
        parsed.first.copyWith(occurrences: 13),
      ];
      expect(RuleEvaluator(defaultRules()).evaluate(singleProgRows), isEmpty);
    });

    // Gene - Nov, 25, 2026: End-to-end regression test for LONG REQUESTS (>10 SECS) screenshot (Chips ELA 2924 IN_PROGRESS matches Warning rule; WaterBrothers ELA 17 does not).
    test('defaultRules triggers Warning defaultLongRequestRule on stuck IN_PROGRESS Long Request rows (>= 600s)', () {
      const longRequestsHtml = '''
<html><body>
<h5>LONG REQUESTS (&gt;10 SECS)</h5>
<h6>Count: 2</h6>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>ELA</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>WaterBrothers</td><td>master</td><td>myfloweb19</td><td>16:40:38</td><td>17</td><td>IN_PROGRESS</td></tr>
    <tr><td>Chips</td><td>DisplayJobImage</td><td>myfloweb18</td><td>15:52:06</td><td>2924</td><td>IN_PROGRESS</td></tr>
  </tbody>
</table>
</body></html>
''';
      final parsed = const BrokerPageParser().parse(longRequestsHtml);
      expect(parsed.length, 2);

      final ev = RuleEvaluator(defaultRules());
      final matches = ev.evaluate(parsed);
      expect(matches.length, 1);
      expect(matches.single.rule.id, 'default-long-request');
      expect(matches.single.rule.severity, Severity.warning);
      expect(matches.single.row.app, 'Chips');
      expect(matches.single.row.program, 'DisplayJobImage');
      expect(matches.single.row.elapse, 2924);

      // Boundary checks: 599s does not trigger, 600s triggers, COMPLETED does not trigger.
      const baseRow = BrokerRow(
        tableIndex: 3,
        tableTitle: 'Long Requests (>10 secs)',
        app: 'Chips',
        program: 'DisplayJobImage',
        server: 'myfloweb18',
        time: '15:52:06',
        elapse: 599,
        status: 'IN_PROGRESS',
      );
      expect(ev.evaluate([baseRow]), isEmpty);
      expect(
        ev.evaluate([baseRow.copyWith(elapse: 600)]).single.rule.id,
        'default-long-request',
      );
      expect(
        ev.evaluate([baseRow.copyWith(elapse: 2924, status: 'COMPLETED')]),
        isEmpty,
      );
    });
  });
}
