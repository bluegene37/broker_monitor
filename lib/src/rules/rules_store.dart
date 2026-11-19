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

// Gene - Nov, 19, 2026: Default 2-rule set distinguishing multi-program Critical broker failures from single-program Warnings.
List<Rule> defaultRules({int threshold = 0}) => [
      defaultRule(threshold),
      defaultSameProgramRule(threshold),
    ];

/// Persists the rule list as one JSON string in shared_preferences.
class RulesStore {
  static const key = 'broker_monitor.rules';
  static const legacyThresholdKey = 'broker_monitor.elapseThreshold';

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
        // Gene - Nov, 19, 2026: Upgrade untouched legacy default-failed rule on load to separate same-program Warnings from multi-program Critical alerts.
        final loaded = decodeRules(text);
        final upgraded = _upgradeLegacyDefaultRules(loaded);
        if (upgraded != null) {
          await save(upgraded);
          lastLoadNote =
              'Upgraded default failed broker rule to distinguish same-program vs different-program failures';
          return upgraded;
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
    // Gene - Nov, 19, 2026: Seed both Critical multi-program and Warning same-program default rules.
    final seeded = defaultRules(threshold: prefs.getInt(legacyThresholdKey) ?? 0);
    await save(seeded);
    return seeded;
  }

  // Gene - Nov, 19, 2026: Returns upgraded rule list if [rules] contains an untouched legacy default-failed rule without default-failed-same-program; otherwise null.
  static List<Rule>? _upgradeLegacyDefaultRules(List<Rule> rules) {
    if (rules.any((r) => r.id == 'default-failed-same-program')) return null;
    final legacyIndex = rules.indexWhere(_isUntouchedLegacyDefault);
    if (legacyIndex < 0) return null;

    final legacy = rules[legacyIndex];
    final upgradedCritical = defaultRule(0).copyWith(
      enabled: legacy.enabled,
      desktop: legacy.desktop,
      sound: legacy.sound,
      teams: legacy.teams,
      cooldownMinutes: () => legacy.cooldownMinutes,
    );
    return [
      for (var i = 0; i < rules.length; i++)
        if (i == legacyIndex) ...[
          upgradedCritical,
          defaultSameProgramRule(0),
        ] else
          rules[i],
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
