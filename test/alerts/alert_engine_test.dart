import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/models/broker_row.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rule_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

const failedRule = Rule(id: 'failed', name: 'Failed broker');
const timeoutRule = Rule(id: 'timeout', name: 'Timeouts', severity: Severity.warning, cooldownMinutes: 2);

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

void main() {
  const engine = AlertEngine(cooldown: Duration(minutes: 15), unreachableAfter: 3);
  final t0 = DateTime(2026, 9, 15, 10);

  group('AlertEngine.onPoll', () {
    test('alerts once for a new failure and names the rule', () {
      final r = engine.onPoll(const AlertState(), [match('A')], t0);
      expect(r.events.single.kind, AlertKind.newFailure);
      expect(r.events.single.rule, failedRule);
      expect(r.events.single.rows.single.program, 'A');
      expect(r.state.active.keys, [match('A').key]);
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

    test('a rule-level cooldown overrides the global one', () {
      var r = engine.onPoll(const AlertState(), [match('A', rule: timeoutRule)], t0);
      r = engine.onPoll(r.state, [match('A', rule: timeoutRule)], t0.add(const Duration(minutes: 2)));
      expect(r.events.single.kind, AlertKind.stillFailing);
    });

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

    test('same program on a different server is a separate broker', () {
      var r = engine.onPoll(const AlertState(), [match('A')], t0);
      r = engine.onPoll(r.state, [match('A'), match('A', server: 'WEB3')], t0);
      expect(r.events.single.rows.single.server, 'WEB3');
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
      expect(failed.state.active.keys, [match('A').key]);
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
