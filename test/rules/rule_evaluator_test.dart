import 'package:broker_monitor/src/models/broker_row.dart';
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
}
