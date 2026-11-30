import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'rule.dart';

const rulesFormatVersion = 1;

String encodeRules(List<Rule> rules) => const JsonEncoder.withIndent('  ').convert({
      'version': rulesFormatVersion,
      'rules': [for (final r in rules) r.toJson()],
    });

/// Throws [FormatException] when [text] is not a rules document this
/// version understands.
List<Rule> decodeRules(String text) {
  final Object? decoded = jsonDecode(text);
  if (decoded is! Map) throw const FormatException('top level is not an object');
  final version = decoded['version'];
  if (version is! int || version > rulesFormatVersion) {
    throw FormatException('unsupported rules version $version');
  }
  final raw = decoded['rules'];
  if (raw is! List) throw const FormatException('"rules" list is missing');
  return [
    for (final item in raw)
      if (item is Map)
        Rule.fromJson(item.cast<String, Object?>())
      else
        throw const FormatException('rule is not an object'),
  ];
}

// Gene - Nov, 19, 2026: Helper building the Elapse condition (exact 0 by default, or at-or-below legacy threshold when migrated).
Condition _elapseCondition(int threshold) => threshold <= 0
    ? const Condition(field: RuleField.elapse, op: ConditionOp.equalTo, value: '0')
    : Condition(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '$threshold');

/// The rule every install starts with; mirrors the old threshold setting.
/*
Rule defaultRule(int threshold) => Rule(
      id: 'default-failed',
      name: 'Failed broker - restart needed',
      conditions: [
        const Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '$threshold'),
      ],
    );
*/
// Gene - Nov, 19, 2026: Critical rule requires 2+ distinct failing programs per App with 0 elapse and FAIL status.
Rule defaultRule([int threshold = 0]) => Rule(
      id: 'default-failed',
      name: 'Failed broker - restart needed',
      severity: Severity.critical,
      conditions: [
        const Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        _elapseCondition(threshold),
        const Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        const Condition(
          field: RuleField.distinctPrograms,
          op: ConditionOp.greaterOrEqual,
          value: '2',
        ),
      ],
    );

// Gene - Nov, 19, 2026: Non-critical Warning rule for repeated 0-elapse FAIL requests under the same Program in an App.
Rule defaultSameProgramRule([int threshold = 0]) => Rule(
      id: 'default-failed-same-program',
      name: 'Failed requests (same program)',
      severity: Severity.warning,
      conditions: [
        const Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        _elapseCondition(threshold),
        const Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        const Condition(
          field: RuleField.distinctPrograms,
          op: ConditionOp.equalTo,
          value: '1',
        ),
      ],
    );

// Gene - Nov, 19, 2026: Critical rule for repeated failures on the same App across 2+ distinct programs at any Elapse (e.g. ELA 10 bursts).
Rule defaultRepeatedAppRule() => const Rule(
      id: 'default-failed-repeated-app',
      name: 'Failed broker (repeated) - restart needed',
      severity: Severity.critical,
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        Condition(
          field: RuleField.appCount,
          op: ConditionOp.greaterOrEqual,
          value: '5',
        ),
        Condition(
          field: RuleField.distinctPrograms,
          op: ConditionOp.greaterOrEqual,
          value: '2',
        ),
      ],
    );

// Gene - Nov, 25, 2026: Warning rule for stuck IN_PROGRESS requests in the Long Requests (>10 secs) table (10+ minutes).
Rule defaultLongRequestRule() => const Rule(
      id: 'default-long-request',
      name: 'Long request stuck (10m+)',
      severity: Severity.warning,
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'long'),
        Condition(
          field: RuleField.status,
          op: ConditionOp.contains,
          value: 'IN_PROGRESS',
        ),
        Condition(
          field: RuleField.elapse,
          op: ConditionOp.greaterOrEqual,
          value: '600',
        ),
      ],
    );

/*
// Gene - Nov, 19, 2026: Default 2-rule set distinguishing multi-program Critical broker failures from single-program Warnings.
List<Rule> defaultRules({int threshold = 0}) => [
      defaultRule(threshold),
      defaultSameProgramRule(threshold),
    ];
*/
/*
// Gene - Nov, 19, 2026: Default 3-rule set adding Critical repeated-App burst detection (any Elapse) alongside 0-elapse Critical and Warning rules.
List<Rule> defaultRules({int threshold = 0}) => [
      defaultRule(threshold),
      defaultRepeatedAppRule(),
      defaultSameProgramRule(threshold),
    ];
*/
// Gene - Nov, 25, 2026: Default 4-rule set adding Warning rule for stuck IN_PROGRESS Long Requests (>= 600s).
List<Rule> defaultRules({int threshold = 0}) => [
      defaultRule(threshold),
      defaultRepeatedAppRule(),
      defaultSameProgramRule(threshold),
      defaultLongRequestRule(),
    ];

/// Persists the rule list as one JSON string in shared_preferences.
class RulesStore {
  static const key = 'broker_monitor.rules';
  static const legacyThresholdKey = 'broker_monitor.elapseThreshold';
  // Gene - Nov, 19, 2026: One-time migration flag so deleting the repeated-App default rule will not auto-reseed it on subsequent launches.
  static const repeatedAppMigrationKey = 'broker_monitor.rules.v2RepeatedAppSeeded';
  // Gene - Nov, 25, 2026: One-time migration flag so deleting the default Long Request rule will not auto-reseed it on subsequent launches.
  static const longRequestMigrationKey = 'broker_monitor.rules.v3LongRequestSeeded';

  /// Set by [load] when it had to seed or reset; null on a clean load.
  String? lastLoadNote;

  Future<List<Rule>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(key);
    if (text != null) {
      try {
        /*
        lastLoadNote = null;
        return decodeRules(text);
        */
        /*
        // Gene - Nov, 19, 2026: Upgrade untouched legacy default-failed rule or 2-rule installs on load to include the repeated-App Critical rule once.
        final loaded = decodeRules(text);
        final upgraded = _upgradeLegacyDefaultRules(loaded);
        if (upgraded != null) {
          await save(upgraded);
          await prefs.setBool(repeatedAppMigrationKey, true);
          lastLoadNote =
              'Upgraded default failed broker rule to distinguish same-program vs different-program failures';
          return upgraded;
        }
        final withRepeated = _addRepeatedAppDefaultIfNeeded(
          loaded,
          prefs.getBool(repeatedAppMigrationKey) == true,
        );
        if (withRepeated != null) {
          await save(withRepeated);
          await prefs.setBool(repeatedAppMigrationKey, true);
          lastLoadNote =
              'Added default repeated-App Critical rule (5+ failures across 2+ programs at any Elapse)';
          return withRepeated;
        }
        lastLoadNote = null;
        return loaded;
        */
        // Gene - Nov, 25, 2026: Upgrade legacy, 2-rule, or 3-rule default installs once to include defaultLongRequestRule().
        final loaded = decodeRules(text);
        final upgraded = _upgradeLegacyDefaultRules(loaded);
        if (upgraded != null) {
          await save(upgraded);
          await prefs.setBool(repeatedAppMigrationKey, true);
          await prefs.setBool(longRequestMigrationKey, true);
          lastLoadNote =
              'Upgraded default failed broker rule to distinguish same-program vs different-program failures';
          return upgraded;
        }
        final withRepeated = _addRepeatedAppDefaultIfNeeded(
          loaded,
          prefs.getBool(repeatedAppMigrationKey) == true,
        );
        final withLong = _addLongRequestDefaultIfNeeded(
          withRepeated ?? loaded,
          prefs.getBool(longRequestMigrationKey) == true,
        );
        if (withRepeated != null || withLong != null) {
          final result = withLong ?? withRepeated!;
          await save(result);
          if (withRepeated != null) {
            await prefs.setBool(repeatedAppMigrationKey, true);
          }
          if (withLong != null) {
            await prefs.setBool(longRequestMigrationKey, true);
          }
          lastLoadNote = switch ((withRepeated != null, withLong != null)) {
            (true, true) =>
              'Added default repeated-App Critical rule and Long Request Warning rule',
            (true, false) =>
              'Added default repeated-App Critical rule (5+ failures across 2+ programs at any Elapse)',
            (false, true) =>
              'Added default Long Request Warning rule (IN_PROGRESS >= 600s)',
            (false, false) => null,
          };
          return result;
        }
        lastLoadNote = null;
        return loaded;
      } on FormatException catch (e) {
        lastLoadNote = 'Stored rules were corrupt (${e.message}); reset to the default rules';
      }
    } else {
      lastLoadNote = 'No rules stored; seeded the default rules';
    }
    /*
    final seeded = [defaultRule(prefs.getInt(legacyThresholdKey) ?? 1)];
    */
    /*
    // Gene - Nov, 19, 2026: Seed Critical 0-elapse, Critical repeated-App, and Warning same-program default rules and mark migration complete.
    final seeded = defaultRules(threshold: prefs.getInt(legacyThresholdKey) ?? 0);
    await save(seeded);
    await prefs.setBool(repeatedAppMigrationKey, true);
    return seeded;
    */
    // Gene - Nov, 25, 2026: Seed all 4 default rules and mark both one-time migrations complete.
    final seeded = defaultRules(threshold: prefs.getInt(legacyThresholdKey) ?? 0);
    await save(seeded);
    await prefs.setBool(repeatedAppMigrationKey, true);
    await prefs.setBool(longRequestMigrationKey, true);
    return seeded;
  }

  // Gene - Nov, 19, 2026: Returns upgraded rule list if [rules] contains an untouched legacy default-failed rule without default-failed-same-program; otherwise null.
  static List<Rule>? _upgradeLegacyDefaultRules(List<Rule> rules) {
    if (rules.any((r) => r.id == 'default-failed-same-program')) return null;
    final legacyIndex = rules.indexWhere(_isUntouchedLegacyDefault);
    if (legacyIndex < 0) return null;

    final legacy = rules[legacyIndex];
    /*
    final upgradedCritical = defaultRule(0).copyWith(
      enabled: legacy.enabled,
      desktop: legacy.desktop,
      sound: legacy.sound,
      teams: legacy.teams,
      cooldownMinutes: () => legacy.cooldownMinutes,
    );
    */
    // Gene - Nov, 30, 2026: Preserve per-rule Teams alert description settings when upgrading legacy default rules.
    final upgradedCritical = defaultRule(0).copyWith(
      enabled: legacy.enabled,
      desktop: legacy.desktop,
      sound: legacy.sound,
      teams: legacy.teams,
      cooldownMinutes: () => legacy.cooldownMinutes,
      teamsAlertDescriptionEnabled: legacy.teamsAlertDescriptionEnabled,
      teamsAlertDescription: () => legacy.teamsAlertDescription,
    );
    /*
    return [
      for (var i = 0; i < rules.length; i++)
        if (i == legacyIndex) ...[
          upgradedCritical,
          if (!rules.any((r) => r.id == 'default-failed-repeated-app'))
            defaultRepeatedAppRule(),
          defaultSameProgramRule(0),
        ] else
          rules[i],
    ];
    */
    // Gene - Nov, 25, 2026: Also include defaultLongRequestRule() when upgrading untouched legacy default-failed installs.
    return [
      for (var i = 0; i < rules.length; i++)
        if (i == legacyIndex) ...[
          upgradedCritical,
          if (!rules.any((r) => r.id == 'default-failed-repeated-app'))
            defaultRepeatedAppRule(),
          defaultSameProgramRule(0),
          if (!rules.any((r) => r.id == 'default-long-request'))
            defaultLongRequestRule(),
        ] else
          rules[i],
    ];
  }

  // Gene - Nov, 19, 2026: Inserts defaultRepeatedAppRule() once for existing 2-rule installs unless already migrated or custom-only.
  static List<Rule>? _addRepeatedAppDefaultIfNeeded(
    List<Rule> rules,
    bool alreadySeeded,
  ) {
    if (alreadySeeded ||
        rules.any((r) => r.id == 'default-failed-repeated-app')) {
      return null;
    }
    final defaultIdx = rules.indexWhere((r) => r.id == 'default-failed');
    final hasSameProgram =
        rules.any((r) => r.id == 'default-failed-same-program');
    if (defaultIdx < 0 || !hasSameProgram) return null;

    return [
      for (var i = 0; i < rules.length; i++)
        if (i == defaultIdx) ...[
          rules[i],
          defaultRepeatedAppRule(),
        ] else
          rules[i],
    ];
  }

  // Gene - Nov, 25, 2026: Appends defaultLongRequestRule() once for existing default-rule installs unless already migrated or custom-only.
  static List<Rule>? _addLongRequestDefaultIfNeeded(
    List<Rule> rules,
    bool alreadySeeded,
  ) {
    if (alreadySeeded || rules.any((r) => r.id == 'default-long-request')) {
      return null;
    }
    final hasDefault = rules.any((r) => r.id == 'default-failed');
    final hasSameProgram =
        rules.any((r) => r.id == 'default-failed-same-program');
    if (!hasDefault || !hasSameProgram) return null;

    return [
      ...rules,
      defaultLongRequestRule(),
    ];
  }

  // Gene - Nov, 19, 2026: Matches the untouched pre-upgrade default-failed rule shape so user-customized rules are preserved intact.
  static bool _isUntouchedLegacyDefault(Rule r) {
    if (r.id != 'default-failed' ||
        r.kind != RuleKind.alert ||
        r.severity != Severity.critical ||
        r.conditions.length != 2) {
      return false;
    }
    final c0 = r.conditions[0];
    final c1 = r.conditions[1];
    final matchesTable = c0.field == RuleField.table &&
        c0.op == ConditionOp.contains &&
        c0.value.trim().toLowerCase() == 'failed';
    final v1 = c1.value.trim();
    final matchesElapse = c1.field == RuleField.elapse &&
        ((c1.op == ConditionOp.lessOrEqual && (v1 == '0' || v1 == '1')) ||
            (c1.op == ConditionOp.equalTo && v1 == '0'));
    return matchesTable && matchesElapse;
  }

  Future<void> save(List<Rule> rules) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, encodeRules(rules));
  }
}
