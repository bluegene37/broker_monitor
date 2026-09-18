import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/alerts/alert_state_store.dart';
import 'package:broker_monitor/src/models/broker_row.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rule_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const rule = Rule(id: 'failed', name: 'Failed broker');
const row = BrokerRow(
  tableIndex: 0,
  tableTitle: 'Last hour Failed requests',
  app: 'ProPest',
  program: 'SaveJobPortal',
  server: 'WEB2',
  time: '10:00:00',
  elapse: 0,
  status: 'FAIL',
);

void main() {
  final t0 = DateTime(2026, 9, 18, 12);
  final match = RuleMatch(rule, row);
  final state = AlertState(active: {match.key: match}, lastAlertedAt: {match.key: t0});

  test('BrokerRow round-trips through JSON', () {
    final back = BrokerRow.fromJson(row.toJson());
    expect(back.key, row.key);
    expect(back.elapse, 0);
    expect(back.time, '10:00:00');
    expect(BrokerRow.fromJson(row.toJson()..['elapse'] = null).elapse, isNull);
  });

  test('encode/decode keeps active matches and alert times', () {
    final back = AlertStateStore.decode(AlertStateStore.encode(state), [rule], t0.add(const Duration(minutes: 30)));
    expect(back.active.keys, [match.key]);
    expect(back.active[match.key]!.rule, rule);
    expect(back.active[match.key]!.row.program, 'SaveJobPortal');
    expect(back.lastAlertedAt[match.key], t0);
    expect(back.consecutiveFetchFailures, 0);
  });

  test('a restored match is not alerted again by the engine', () {
    final back = AlertStateStore.decode(AlertStateStore.encode(state), [rule], t0.add(const Duration(minutes: 30)));
    const engine = AlertEngine(cooldown: Duration(minutes: 15), repeatOngoing: false);
    final r = engine.onPoll(back, [match], t0.add(const Duration(minutes: 31)));
    expect(r.events, isEmpty);
  });

  test('drops entries for rules that no longer exist', () {
    final back = AlertStateStore.decode(AlertStateStore.encode(state), const [], t0);
    expect(back.active, isEmpty);
  });

  test('drops entries older than maxAge', () {
    final back = AlertStateStore.decode(
      AlertStateStore.encode(state),
      [rule],
      t0.add(AlertStateStore.maxAge + const Duration(minutes: 1)),
    );
    expect(back.active, isEmpty);
  });

  test('decode rejects garbage', () {
    expect(() => AlertStateStore.decode('nope', [rule], t0), throwsFormatException);
    expect(() => AlertStateStore.decode('[]', [rule], t0), throwsFormatException);
  });

  test('store saves and loads through shared_preferences, empty when unset or corrupt', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AlertStateStore();
    expect((await store.load([rule], t0)).active, isEmpty);
    await store.save(state);
    expect((await store.load([rule], t0)).active.keys, [match.key]);
    SharedPreferences.setMockInitialValues({AlertStateStore.key: '{broken'});
    expect((await AlertStateStore().load([rule], t0)).active, isEmpty);
  });
}
