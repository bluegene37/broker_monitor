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

/// The rule every install starts with; mirrors the old threshold setting.
Rule defaultRule(int threshold) => Rule(
      id: 'default-failed',
      name: 'Failed broker - restart needed',
      conditions: [
        const Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '$threshold'),
      ],
    );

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
        lastLoadNote = null;
        return decodeRules(text);
      } on FormatException catch (e) {
        lastLoadNote = 'Stored rules were corrupt (${e.message}); reset to the default rule';
      }
    } else {
      lastLoadNote = 'No rules stored; seeded the default rule';
    }
    final seeded = [defaultRule(prefs.getInt(legacyThresholdKey) ?? 1)];
    await save(seeded);
    return seeded;
  }

  Future<void> save(List<Rule> rules) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, encodeRules(rules));
  }
}
