import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('encode/decode round-trip with version header', () {
    final rules = [defaultRule(1), const Rule(id: 'x', name: 'X', kind: RuleKind.ignore)];
    final text = encodeRules(rules);
    expect(text, contains('"version": 1'));
    final back = decodeRules(text);
    expect(back.map((r) => r.id), ['default-failed', 'x']);
    expect(back.last.kind, RuleKind.ignore);
  });

  test('decode rejects garbage, wrong shape, and newer versions', () {
    expect(() => decodeRules('not json'), throwsFormatException);
    expect(() => decodeRules('[]'), throwsFormatException);
    expect(() => decodeRules('{"version":1}'), throwsFormatException);
    expect(() => decodeRules('{"version":99,"rules":[]}'), throwsFormatException);
    expect(() => decodeRules('{"version":1,"rules":[{"name":"no id"}]}'), throwsFormatException);
  });

  test('defaultRule encodes the legacy threshold', () {
    final r = defaultRule(3);
    expect(r.name, 'Failed broker - restart needed');
    expect(r.severity, Severity.critical);
    expect(r.conditions[0].describe(), "Table contains 'failed'");
    expect(r.conditions[1].describe(), 'Elapse is at or below 3');
    expect(r.desktop && r.sound && r.teams, isTrue);
    expect(r.cooldownMinutes, isNull);
  });

  group('RulesStore', () {
    test('seeds from the legacy threshold when nothing is stored, and persists it', () async {
      SharedPreferences.setMockInitialValues({'broker_monitor.elapseThreshold': 2});
      final store = RulesStore();
      final rules = await store.load();
      expect(rules.single.conditions[1].value, '2');
      expect(store.lastLoadNote, contains('seeded'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(RulesStore.key), contains('default-failed'));
    });

    test('seeds with threshold 1 when no legacy value exists', () async {
      SharedPreferences.setMockInitialValues({});
      final rules = await RulesStore().load();
      expect(rules.single.conditions[1].value, '1');
    });

    test('loads what save wrote', () async {
      SharedPreferences.setMockInitialValues({});
      final store = RulesStore();
      await store.save([const Rule(id: 'a', name: 'A'), const Rule(id: 'b', name: 'B')]);
      expect((await store.load()).map((r) => r.id), ['a', 'b']);
      expect(store.lastLoadNote, isNull);
    });

    test('falls back to the default rule when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({RulesStore.key: '{broken'});
      final store = RulesStore();
      final rules = await store.load();
      expect(rules.single.id, 'default-failed');
      expect(store.lastLoadNote, contains('corrupt'));
    });
  });
}
