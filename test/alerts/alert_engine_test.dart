import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/models/broker_row.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rule_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

const failedRule = Rule(id: 'failed', name: 'Failed broker');
const timeoutRule = Rule(id: 'timeout', name: 'Timeouts', severity: Severity.warning, cooldownMinutes: 2);

/*
BrokerRow row(String program, {String server = 'WEB2', int elapse = 0}) => BrokerRow(
      tableIndex: 0,
      tableTitle: 'Failed',
      app: 'App',
      program: program,
      server: server,
      time: '10:00:00',
      elapse: elapse,
      status: 'FAIL',
    );

RuleMatch match(String program, {String server = 'WEB2', Rule rule = failedRule}) =>
    RuleMatch(rule, row(program, server: server));
*/
// Gene - Nov, 24, 2026: Allow customizing app and tableIndex in AlertEngine test helpers.
BrokerRow row(
  String program, {
  String app = 'App',
  String server = 'WEB2',
  int tableIndex = 0,
  int elapse = 0,
}) =>
    BrokerRow(
      tableIndex: tableIndex,
      tableTitle: 'Failed',
      app: app,
      program: program,
      server: server,
      time: '10:00:00',
      elapse: elapse,
      status: 'FAIL',
    );

RuleMatch match(
  String program, {
  String app = 'App',
  String server = 'WEB2',
  int tableIndex = 0,
  Rule rule = failedRule,
}) =>
    RuleMatch(rule, row(program, app: app, server: server, tableIndex: tableIndex));

void main() {
  const engine = AlertEngine(cooldown: Duration(minutes: 15), unreachableAfter: 3);
  final t0 = DateTime(2026, 9, 15, 10);

  group('AlertEngine.onPoll', () {
    test('alerts once for a new failure and names the rule', () {
      final r = engine.onPoll(const AlertState(), [match('A')], t0);
      expect(r.events.single.kind, AlertKind.newFailure);
      expect(r.events.single.rule, failedRule);
      expect(r.events.single.rows.single.program, 'A');
      /*
      expect(r.state.active.keys, [match('A').key]);
      */
      // Gene - Nov, 24, 2026: Active state is keyed per App rather than per row/rule.
      expect(r.state.active.keys, [AlertEngine.appKeyFor(row('A'))]);
    });

    test('stays quiet while the same failure is inside the cooldown', () {
      var r = engine.onPoll(const AlertState(), [match('A')], t0);
      r = engine.onPoll(r.state, [match('A')], t0.add(const Duration(minutes: 5)));
      expect(r.events, isEmpty);
    });

    test('re-alerts as stillFailing once the cooldown has passed', () {
      var r = engine.onPoll(const AlertState(), [match('A')], t0);
      r = engine.onPoll(r.state, [match('A')], t0.add(const Duration(minutes: 15)));
      expect(r.events.single.kind, AlertKind.stillFailing);
      r = engine.onPoll(r.state, [match('A')], t0.add(const Duration(minutes: 16)));
      expect(r.events, isEmpty, reason: 'cooldown restarts after re-alert');
    });

    /*
    test('with repeatOngoing off an ongoing failure never re-alerts', () {
      const quiet = AlertEngine(cooldown: Duration(minutes: 15), repeatOngoing: false);
      var r = quiet.onPoll(const AlertState(), [match('A')], t0);
      expect(r.events.single.kind, AlertKind.newFailure);
      r = quiet.onPoll(r.state, [match('A')], t0.add(const Duration(hours: 3)));
      expect(r.events, isEmpty);
      r = quiet.onPoll(r.state, [match('A'), match('B')], t0.add(const Duration(hours: 4)));
      expect(r.events.single.rows.map((x) => x.program), ['B'], reason: 'new ones still alert');
      r = quiet.onPoll(r.state, [], t0.add(const Duration(hours: 5)));
      expect(r.events.single.kind, AlertKind.recovered);
      r = quiet.onPoll(r.state, [match('A')], t0.add(const Duration(hours: 6)));
      expect(r.events.single.kind, AlertKind.newFailure, reason: 'fails afresh after recovery');
    });
    */
    // Gene - Nov, 24, 2026: Verify repeatOngoing=false stays silent for an ongoing App while a new failing App still alerts.
    test('with repeatOngoing off an ongoing failure never re-alerts', () {
      const quiet = AlertEngine(cooldown: Duration(minutes: 15), repeatOngoing: false);
      var r = quiet.onPoll(const AlertState(), [match('A', app: 'AppA')], t0);
      expect(r.events.single.kind, AlertKind.newFailure);
      r = quiet.onPoll(r.state, [match('A', app: 'AppA')], t0.add(const Duration(hours: 3)));
      expect(r.events, isEmpty);
      r = quiet.onPoll(
        r.state,
        [match('A', app: 'AppA'), match('B', app: 'AppB')],
        t0.add(const Duration(hours: 4)),
      );
      expect(r.events.single.rows.map((x) => x.app), ['AppB'], reason: 'new failing App still alerts');
      r = quiet.onPoll(r.state, [], t0.add(const Duration(hours: 5)));
      expect(r.events.single.kind, AlertKind.recovered);
      r = quiet.onPoll(r.state, [match('A', app: 'AppA')], t0.add(const Duration(hours: 6)));
      expect(r.events.single.kind, AlertKind.newFailure, reason: 'fails afresh after recovery');
    });

    test('a rule-level cooldown overrides the global one', () {
      var r = engine.onPoll(const AlertState(), [match('A', rule: timeoutRule)], t0);
      r = engine.onPoll(r.state, [match('A', rule: timeoutRule)], t0.add(const Duration(minutes: 2)));
      expect(r.events.single.kind, AlertKind.stillFailing);
    });

    /*
    test('a second broker joining alerts only for the new one', () {
      var r = engine.onPoll(const AlertState(), [match('A')], t0);
      r = engine.onPoll(r.state, [match('A'), match('B')], t0.add(const Duration(minutes: 1)));
      expect(r.events.single.kind, AlertKind.newFailure);
      expect(r.events.single.rows.map((x) => x.program), ['B']);
    });

    test('the same row under two rules is two alerts, one event per rule', () {
      final r = engine.onPoll(const AlertState(), [match('A'), match('A', rule: timeoutRule)], t0);
      expect(r.events.length, 2);
      expect(r.events.map((e) => e.rule!.id), ['failed', 'timeout']);
      expect(r.state.active.length, 2);
    });

    test('three brokers under one rule produce one event with three rows', () {
      final r = engine.onPoll(const AlertState(), [match('A'), match('B'), match('C')], t0);
      expect(r.events.single.rows.length, 3);
    });
    */
    // Gene - Nov, 24, 2026: Updated tests for per-App deduplication across rules/programs and grouping across distinct Apps.
    test('a second App joining alerts only for the new App', () {
      var r = engine.onPoll(const AlertState(), [match('A', app: 'AppA')], t0);
      r = engine.onPoll(
        r.state,
        [match('A', app: 'AppA'), match('B', app: 'AppB')],
        t0.add(const Duration(minutes: 1)),
      );
      expect(r.events.single.kind, AlertKind.newFailure);
      expect(r.events.single.rows.map((x) => x.app), ['AppB']);
    });

    test('distinct Apps matching two different rules produce one event per rule', () {
      final r = engine.onPoll(
        const AlertState(),
        [match('A', app: 'AppA'), match('B', app: 'AppB', rule: timeoutRule)],
        t0,
      );
      expect(r.events.length, 2);
      expect(r.events.map((e) => e.rule!.id), ['failed', 'timeout']);
      expect(r.state.active.length, 2);
    });

    test('multiple distinct Apps failing under one rule produce one grouped event', () {
      final r = engine.onPoll(
        const AlertState(),
        [
          match('A', app: 'AppA'),
          match('B', app: 'AppB'),
          match('C', app: 'AppC'),
        ],
        t0,
      );
      expect(r.events.length, 1);
      expect(r.events.single.rows.map((x) => x.app), ['AppA', 'AppB', 'AppC']);
    });

    test('reports recovery with the rule and forgets it', () {
      var r = engine.onPoll(const AlertState(), [match('A')], t0);
      r = engine.onPoll(r.state, [], t0.add(const Duration(minutes: 1)));
      expect(r.events.single.kind, AlertKind.recovered);
      expect(r.events.single.rule, failedRule);
      expect(r.state.active, isEmpty);
      expect(r.state.lastAlertedAt, isEmpty);
      r = engine.onPoll(r.state, [match('A')], t0.add(const Duration(minutes: 2)));
      expect(r.events.single.kind, AlertKind.newFailure, reason: 'coming back is new again');
    });

    /*
    test('same program on a different server is a separate broker', () {
      var r = engine.onPoll(const AlertState(), [match('A')], t0);
      r = engine.onPoll(r.state, [match('A'), match('A', server: 'WEB3')], t0);
      expect(r.events.single.rows.single.server, 'WEB3');
    });
    */
    // Gene - Nov, 24, 2026: Multiple programs/servers/tables for the same App alert only once across polls, while blank-app rows still track per row.
    test('multiple programs, servers, and tables for the same App alert only once until full App recovery', () {
      var r = engine.onPoll(
        const AlertState(),
        [
          match('GetFormSummary', app: 'WaterBrothers', server: 'myfloweb19', tableIndex: 0),
          match('DisplayJobImage', app: 'WaterBrothers', server: 'myfloweb19', tableIndex: 0),
        ],
        t0,
      );
      expect(r.events.length, 1);
      expect(r.events.single.kind, AlertKind.newFailure);
      expect(r.events.single.rows.map((x) => x.program), ['GetFormSummary', 'DisplayJobImage']);

      // Additional programs/servers/tables for WaterBrothers on subsequent polls do not re-alert.
      r = engine.onPoll(
        r.state,
        [
          match('GetFormSummary', app: 'WaterBrothers', server: 'myfloweb19', tableIndex: 0),
          match('GetNotes', app: 'WaterBrothers', server: 'myfloweb20', tableIndex: 1),
          match('WebTimeOnSite', app: 'WaterBrothers', server: 'myfloweb21', tableIndex: 1),
        ],
        t0.add(const Duration(minutes: 1)),
      );
      expect(r.events, isEmpty);

      // Partial recovery (only 1 program left) emits no recovery alert.
      r = engine.onPoll(
        r.state,
        [match('WebTimeOnSite', app: 'WaterBrothers', server: 'myfloweb21', tableIndex: 1)],
        t0.add(const Duration(minutes: 2)),
      );
      expect(r.events, isEmpty);

      // Full App recovery emits 1 recovered event.
      r = engine.onPoll(r.state, [], t0.add(const Duration(minutes: 3)));
      expect(r.events.length, 1);
      expect(r.events.single.kind, AlertKind.recovered);
    });

    test('same App matching two overlapping rules produces only 1 alert (highest severity wins)', () {
      const repeatedCritRule = Rule(
        id: 'default-failed-repeated-app',
        name: 'Failed broker (repeated) - restart needed',
        severity: Severity.critical,
      );
      final r = engine.onPoll(
        const AlertState(),
        [
          match('SaveJobPortal', app: 'ProPest', rule: failedRule),
          match('SaveJobPortal', app: 'ProPest', rule: repeatedCritRule),
          match('GetJobs', app: 'ProPest', rule: timeoutRule),
        ],
        t0,
      );
      expect(r.events.length, 1);
      expect(r.events.single.rule!.id, 'failed');
      expect(r.state.active.length, 1);
    });

    test('blank app rows still track independently by row.key', () {
      var r = engine.onPoll(const AlertState(), [match('A', app: '', server: 'WEB2')], t0);
      expect(r.state.active.keys.single, startsWith('row:'));
      r = engine.onPoll(
        r.state,
        [match('A', app: '', server: 'WEB2'), match('A', app: '', server: 'WEB3')],
        t0.add(const Duration(minutes: 1)),
      );
      expect(r.events.single.rows.single.server, 'WEB3');
    });

    test('AlertEvent.groupByKind merges same-kind multi-rule events while preserving unreachable/reachable', () {
      const critRule = Rule(id: 'crit', name: 'Critical Rule', severity: Severity.critical);
      const warnRule = Rule(id: 'warn', name: 'Warning Rule', severity: Severity.warning);
      final grouped = AlertEvent.groupByKind([
        AlertEvent(
          AlertKind.newFailure,
          [row('P1', app: 'AppOne')],
          rule: warnRule,
          detail: 'd1',
        ),
        const AlertEvent(AlertKind.unreachable, [], detail: 'timeout'),
        AlertEvent(
          AlertKind.newFailure,
          [row('P2', app: 'AppTwo')],
          rule: critRule,
          detail: 'd2',
        ),
      ]);

      expect(grouped.length, 2);
      expect(grouped[0].kind, AlertKind.newFailure);
      expect(grouped[0].rule!.id, 'crit');
      expect(grouped[0].groupedRules.map((r) => r.id), ['crit', 'warn']);
      expect(grouped[0].ruleNameByAppKey, {
        'app:appone': 'Warning Rule',
        'app:apptwo': 'Critical Rule',
      });
      expect(grouped[0].rows.map((r) => r.app), ['AppOne', 'AppTwo']);
      expect(grouped[0].detail, 'd1; d2');
      expect(grouped[1].kind, AlertKind.unreachable);
    });
  });

  group('AlertEngine.onFetchFailure', () {
    test('alerts only after the configured number of consecutive failures', () {
      var r = engine.onFetchFailure(const AlertState(), t0, 'timeout');
      expect(r.events, isEmpty);
      r = engine.onFetchFailure(r.state, t0, 'timeout');
      expect(r.events, isEmpty);
      r = engine.onFetchFailure(r.state, t0, 'timeout');
      expect(r.events.single.kind, AlertKind.unreachable);
      expect(r.events.single.rule, isNull);
      expect(r.events.single.detail, 'timeout');
      expect(r.state.consecutiveFetchFailures, 3);
    });

    test('does not repeat the unreachable alert inside the cooldown', () {
      var s = const AlertState();
      for (var i = 0; i < 3; i++) {
        s = engine.onFetchFailure(s, t0, 'x').state;
      }
      expect(engine.onFetchFailure(s, t0.add(const Duration(minutes: 5)), 'x').events, isEmpty);
      expect(engine.onFetchFailure(s, t0.add(const Duration(minutes: 15)), 'x').events.single.kind,
          AlertKind.unreachable);
    });

    test('a successful poll resets the failure count and reports reachable', () {
      var s = const AlertState();
      for (var i = 0; i < 3; i++) {
        s = engine.onFetchFailure(s, t0, 'x').state;
      }
      final r = engine.onPoll(s, [], t0.add(const Duration(minutes: 1)));
      expect(r.events.single.kind, AlertKind.reachable);
      expect(r.state.consecutiveFetchFailures, 0);
      expect(r.state.unreachableAlertedAt, isNull);
    });

    test('keeps active failures across an outage', () {
      var r = engine.onPoll(const AlertState(), [match('A')], t0);
      final failed = engine.onFetchFailure(r.state, t0, 'x');
      /*
      expect(failed.state.active.keys, [match('A').key]);
      */
      // Gene - Nov, 24, 2026: Active failures remain keyed per App across outages.
      expect(failed.state.active.keys, [AlertEngine.appKeyFor(row('A'))]);
      r = engine.onPoll(failed.state, [match('A')], t0.add(const Duration(minutes: 1)));
      expect(r.events, isEmpty, reason: 'still inside cooldown, not a new failure');
    });

    // Gene - Nov, 19, 2026: Verify Warning -> Critical escalation suppresses false recovery, whereas Critical -> Warning reports recovery.
    test('escalating same row from Warning to Critical suppresses false recovery event', () {
      const warnRule = Rule(
        id: 'warn-same',
        name: 'Failed requests (same program)',
        severity: Severity.warning,
      );
      const critRule = Rule(
        id: 'crit-diff',
        name: 'Failed broker - restart needed',
        severity: Severity.critical,
      );

      var r = engine.onPoll(
        const AlertState(),
        [match('A', rule: warnRule)],
        t0,
      );
      expect(r.events.single.kind, AlertKind.newFailure);
      expect(r.events.single.rule!.id, 'warn-same');

      // Escalate row A from Warning to Critical (e.g., second program B fails in same App).
      r = engine.onPoll(
        r.state,
        [match('A', rule: critRule), match('B', rule: critRule)],
        t0.add(const Duration(minutes: 1)),
      );
      expect(
        r.events.where((e) => e.kind == AlertKind.recovered),
        isEmpty,
        reason: 'escalating to Critical must not emit a false recovery for Warning',
      );
      expect(r.events.single.kind, AlertKind.newFailure);
      expect(r.events.single.rule!.id, 'crit-diff');

      // De-escalate row A back from Critical to Warning when B recovers.
      r = engine.onPoll(
        r.state,
        [match('A', rule: warnRule)],
        t0.add(const Duration(minutes: 2)),
      );
      expect(
        r.events.where((e) => e.kind == AlertKind.recovered && e.rule!.id == 'crit-diff').length,
        1,
      );
      expect(
        r.events.where((e) => e.kind == AlertKind.newFailure && e.rule!.id == 'warn-same').length,
        1,
      );
    });
  });
}
