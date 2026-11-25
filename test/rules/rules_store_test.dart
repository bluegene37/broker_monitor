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
    // Gene - Nov, 19, 2026: Assert new status and distinctPrograms >= 2 conditions on defaultRule.
    expect(r.conditions[2].describe(), "Status contains 'fail'");
    expect(r.conditions[3].describe(), 'Distinct programs (App) is at or above 2');
    expect(r.desktop && r.sound && r.teams, isTrue);
    expect(r.cooldownMinutes, isNull);

    /*
    // Gene - Nov, 19, 2026: Verify defaultRules(threshold: 0) creates both Critical multi-program and Warning same-program rules.
    final pair = defaultRules();
    expect(pair.length, 2);
    expect(pair[0].conditions[1].describe(), 'Elapse is exactly 0');
    expect(pair[1].id, 'default-failed-same-program');
    expect(pair[1].name, 'Failed requests (same program)');
    expect(pair[1].severity, Severity.warning);
    expect(pair[1].conditions[1].describe(), 'Elapse is exactly 0');
    expect(pair[1].conditions[2].describe(), "Status contains 'fail'");
    expect(pair[1].conditions[3].describe(), 'Distinct programs (App) is exactly 1');
    */
    /*
    // Gene - Nov, 19, 2026: Verify defaultRules() returns all 3 rules including defaultRepeatedAppRule().
    final allDefaults = defaultRules();
    expect(allDefaults.length, 3);
    expect(allDefaults[0].conditions[1].describe(), 'Elapse is exactly 0');
    expect(allDefaults[1].id, 'default-failed-repeated-app');
    expect(allDefaults[1].name, 'Failed broker (repeated) - restart needed');
    expect(allDefaults[1].severity, Severity.critical);
    expect(allDefaults[1].conditions[0].describe(), "Table contains 'failed'");
    expect(allDefaults[1].conditions[1].describe(), "Status contains 'fail'");
    expect(allDefaults[1].conditions[2].describe(), 'App count (repeated) is at or above 5');
    expect(allDefaults[1].conditions[3].describe(), 'Distinct programs (App) is at or above 2');
    expect(allDefaults[2].id, 'default-failed-same-program');
    expect(allDefaults[2].name, 'Failed requests (same program)');
    expect(allDefaults[2].severity, Severity.warning);
    expect(allDefaults[2].conditions[1].describe(), 'Elapse is exactly 0');
    expect(allDefaults[2].conditions[2].describe(), "Status contains 'fail'");
    expect(allDefaults[2].conditions[3].describe(), 'Distinct programs (App) is exactly 1');
    */
    // Gene - Nov, 25, 2026: Verify defaultRules() returns all 4 rules including defaultLongRequestRule().
    final allDefaults = defaultRules();
    expect(allDefaults.length, 4);
    expect(allDefaults[0].conditions[1].describe(), 'Elapse is exactly 0');
    expect(allDefaults[1].id, 'default-failed-repeated-app');
    expect(allDefaults[1].name, 'Failed broker (repeated) - restart needed');
    expect(allDefaults[1].severity, Severity.critical);
    expect(allDefaults[1].conditions[0].describe(), "Table contains 'failed'");
    expect(allDefaults[1].conditions[1].describe(), "Status contains 'fail'");
    expect(allDefaults[1].conditions[2].describe(), 'App count (repeated) is at or above 5');
    expect(allDefaults[1].conditions[3].describe(), 'Distinct programs (App) is at or above 2');
    expect(allDefaults[2].id, 'default-failed-same-program');
    expect(allDefaults[2].name, 'Failed requests (same program)');
    expect(allDefaults[2].severity, Severity.warning);
    expect(allDefaults[2].conditions[1].describe(), 'Elapse is exactly 0');
    expect(allDefaults[2].conditions[2].describe(), "Status contains 'fail'");
    expect(allDefaults[2].conditions[3].describe(), 'Distinct programs (App) is exactly 1');
    expect(allDefaults[3].id, 'default-long-request');
    expect(allDefaults[3].name, 'Long request stuck (10m+)');
    expect(allDefaults[3].severity, Severity.warning);
    expect(allDefaults[3].conditions[0].describe(), "Table contains 'long'");
    expect(allDefaults[3].conditions[1].describe(), "Status contains 'IN_PROGRESS'");
    expect(allDefaults[3].conditions[2].describe(), 'Elapse is at or above 600');
  });

  group('RulesStore', () {
    test('seeds from the legacy threshold when nothing is stored, and persists it', () async {
      SharedPreferences.setMockInitialValues({'broker_monitor.elapseThreshold': 2});
      final store = RulesStore();
      final rules = await store.load();
      /*
      // Gene - Nov, 19, 2026: Expect all 3 default rules seeded when legacy threshold exists.
      expect(rules.length, 3);
      expect(rules[0].conditions[1].value, '2');
      expect(rules[1].id, 'default-failed-repeated-app');
      expect(rules[2].conditions[1].value, '2');
      expect(store.lastLoadNote, contains('seeded'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(RulesStore.key), contains('default-failed'));
      expect(prefs.getString(RulesStore.key), contains('default-failed-repeated-app'));
      expect(prefs.getString(RulesStore.key), contains('default-failed-same-program'));
      */
      // Gene - Nov, 25, 2026: Expect all 4 default rules seeded when legacy threshold exists.
      expect(rules.length, 4);
      expect(rules[0].conditions[1].value, '2');
      expect(rules[1].id, 'default-failed-repeated-app');
      expect(rules[2].conditions[1].value, '2');
      expect(rules[3].id, 'default-long-request');
      expect(store.lastLoadNote, contains('seeded'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(RulesStore.key), contains('default-failed'));
      expect(prefs.getString(RulesStore.key), contains('default-failed-repeated-app'));
      expect(prefs.getString(RulesStore.key), contains('default-failed-same-program'));
      expect(prefs.getString(RulesStore.key), contains('default-long-request'));
    });

    /*
    test('seeds with threshold 1 when no legacy value exists', () async {
      SharedPreferences.setMockInitialValues({});
      final rules = await RulesStore().load();
      expect(rules.single.conditions[1].value, '1');
    });
    */
    // Gene - Nov, 19, 2026: Updated fresh install seed test to verify threshold 0 and all 3 default rules.
    test('seeds with threshold 0 and all 4 default rules when no legacy value exists', () async {
      SharedPreferences.setMockInitialValues({});
      final rules = await RulesStore().load();
      expect(
        rules.map((r) => r.id),
        [
          'default-failed',
          'default-failed-repeated-app',
          'default-failed-same-program',
          'default-long-request',
        ],
      );
      expect(rules[0].conditions[1].op, ConditionOp.equalTo);
      expect(rules[0].conditions[1].value, '0');
      expect(rules[2].conditions[1].op, ConditionOp.equalTo);
      expect(rules[2].conditions[1].value, '0');
    });

    test('loads what save wrote', () async {
      SharedPreferences.setMockInitialValues({});
      final store = RulesStore();
      await store.save([const Rule(id: 'a', name: 'A'), const Rule(id: 'b', name: 'B')]);
      expect((await store.load()).map((r) => r.id), ['a', 'b']);
      expect(store.lastLoadNote, isNull);
    });

    test('falls back to the default rules when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({RulesStore.key: '{broken'});
      final store = RulesStore();
      final rules = await store.load();
      // Gene - Nov, 25, 2026: Corrupt fallback now restores all 4 default rules.
      expect(
        rules.map((r) => r.id),
        [
          'default-failed',
          'default-failed-repeated-app',
          'default-failed-same-program',
          'default-long-request',
        ],
      );
      expect(store.lastLoadNote, contains('corrupt'));
    });

    // Gene - Nov, 19, 2026: Migration tests for untouched legacy default-failed vs 2-rule installs vs user-customized rules.
    test('migrates untouched legacy default-failed rule while preserving user rules and settings', () async {
      final legacyRule = Rule(
        id: 'default-failed',
        name: 'Failed broker - restart needed',
        enabled: true,
        desktop: false,
        sound: true,
        teams: true,
        cooldownMinutes: 10,
        conditions: const [
          Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
          Condition(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '1'),
        ],
      );
      const customIgnore = Rule(
        id: 'mute-web9',
        name: 'Mute WEB9',
        kind: RuleKind.ignore,
        conditions: [
          Condition(field: RuleField.server, op: ConditionOp.equals, value: 'WEB9'),
        ],
      );
      SharedPreferences.setMockInitialValues({
        RulesStore.key: encodeRules([legacyRule, customIgnore]),
      });

      final store = RulesStore();
      final loaded = await store.load();

      expect(
        loaded.map((r) => r.id),
        [
          'default-failed',
          'default-failed-repeated-app',
          'default-failed-same-program',
          'default-long-request',
          'mute-web9',
        ],
      );
      expect(loaded[0].severity, Severity.critical);
      expect(loaded[0].desktop, isFalse);
      expect(loaded[0].cooldownMinutes, 10);
      expect(loaded[0].conditions.last.field, RuleField.distinctPrograms);
      expect(loaded[0].conditions.last.op, ConditionOp.greaterOrEqual);
      expect(loaded[0].conditions.last.value, '2');
      expect(loaded[1].severity, Severity.critical);
      expect(loaded[2].severity, Severity.warning);
      expect(loaded[2].conditions.last.op, ConditionOp.equalTo);
      expect(loaded[2].conditions.last.value, '1');
      expect(loaded[3].severity, Severity.warning);
      expect(store.lastLoadNote, contains('Upgraded'));
    });

    test('migrates existing 2-rule store once to add repeated-App and Long Request rules and does not re-add after user deletion', () async {
      SharedPreferences.setMockInitialValues({
        RulesStore.key: encodeRules([defaultRule(), defaultSameProgramRule()]),
      });

      final store = RulesStore();
      final firstLoad = await store.load();
      expect(
        firstLoad.map((r) => r.id),
        [
          'default-failed',
          'default-failed-repeated-app',
          'default-failed-same-program',
          'default-long-request',
        ],
      );
      expect(store.lastLoadNote, contains('repeated-App'));

      // User deletes default-failed-repeated-app and default-long-request and saves.
      await store.save([defaultRule(), defaultSameProgramRule()]);
      final secondLoad = await store.load();
      expect(
        secondLoad.map((r) => r.id),
        ['default-failed', 'default-failed-same-program'],
      );
      expect(store.lastLoadNote, isNull);
    });

    // Gene - Nov, 25, 2026: Verify existing 3-rule installs receive defaultLongRequestRule() once and respect subsequent user deletion.
    test('migrates existing 3-rule store once to add default-long-request and does not re-add after user deletion', () async {
      SharedPreferences.setMockInitialValues({
        RulesStore.key: encodeRules([
          defaultRule(),
          defaultRepeatedAppRule(),
          defaultSameProgramRule(),
        ]),
        RulesStore.repeatedAppMigrationKey: true,
      });

      final store = RulesStore();
      final firstLoad = await store.load();
      expect(
        firstLoad.map((r) => r.id),
        [
          'default-failed',
          'default-failed-repeated-app',
          'default-failed-same-program',
          'default-long-request',
        ],
      );
      expect(store.lastLoadNote, contains('Long Request'));

      // User deletes default-long-request and saves.
      await store.save([
        defaultRule(),
        defaultRepeatedAppRule(),
        defaultSameProgramRule(),
      ]);
      final secondLoad = await store.load();
      expect(
        secondLoad.map((r) => r.id),
        [
          'default-failed',
          'default-failed-repeated-app',
          'default-failed-same-program',
        ],
      );
      expect(store.lastLoadNote, isNull);
    });

    test('does not overwrite a user-customized default-failed rule on load', () async {
      const customized = Rule(
        id: 'default-failed',
        name: 'Failed broker - restart needed',
        conditions: [
          Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
          Condition(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '5'),
        ],
      );
      SharedPreferences.setMockInitialValues({
        RulesStore.key: encodeRules([customized]),
      });

      final store = RulesStore();
      final loaded = await store.load();
      expect(loaded.length, 1);
      expect(loaded.single.conditions[1].value, '5');
      expect(store.lastLoadNote, isNull);
    });
  });
}
