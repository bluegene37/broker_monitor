import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/broker_row.dart';
import '../rules/rule.dart';
import '../rules/rule_evaluator.dart';
import 'alert_engine.dart';

/// Remembers which failures have already been alerted so a restart does
/// not announce them again. Only the active matches and when each was
/// last alerted are kept; fetch-failure counters start fresh.
class AlertStateStore {
  static const key = 'broker_monitor.alertState';

  /// The page only lists the last hour, so anything older is stale.
  static const maxAge = Duration(hours: 2);

  /*
  static String encode(AlertState state) => jsonEncode({
        'version': 1,
        'active': [
          for (final m in state.active.values)
            {
              'ruleId': m.rule.id,
              'row': m.row.toJson(),
              'alertedAt': state.lastAlertedAt[m.key]?.toIso8601String(),
            },
        ],
      });
  */
  // Gene - Nov, 24, 2026: Look up lastAlertedAt by active map key (per-App key) rather than RuleMatch.key.
  static String encode(AlertState state) => jsonEncode({
        'version': 1,
        'active': [
          for (final entry in state.active.entries)
            {
              'ruleId': entry.value.rule.id,
              'row': entry.value.row.toJson(),
              'alertedAt': state.lastAlertedAt[entry.key]?.toIso8601String(),
            },
        ],
      });

  /// Rebuilds the state against the current [rules]. Entries whose rule no
  /// longer exists, or that were alerted more than [maxAge] before [now],
  /// are dropped. Throws [FormatException] on unreadable input.
  static AlertState decode(String text, List<Rule> rules, DateTime now) {
    final decoded = jsonDecode(text);
    if (decoded is! Map) throw const FormatException('not an object');
    final raw = decoded['active'];
    if (raw is! List) throw const FormatException('"active" missing');
    final byId = {for (final r in rules) r.id: r};
    final active = <String, RuleMatch>{};
    final alerted = <String, DateTime>{};
    for (final item in raw) {
      if (item is! Map) continue;
      final rule = byId[item['ruleId']];
      final row = item['row'];
      final at = DateTime.tryParse(item['alertedAt'] as String? ?? '');
      if (rule == null || row is! Map || at == null) continue;
      if (now.difference(at) > maxAge) continue;
      final match = RuleMatch(rule, BrokerRow.fromJson(row.cast<String, Object?>()));
      /*
      active[match.key] = match;
      alerted[match.key] = at;
      */
      // Gene - Nov, 24, 2026: Key persisted active state by canonical per-App key and merge legacy multi-row entries per App.
      final alertKey = AlertEngine.appKeyFor(match.row);
      final existing = active[alertKey];
      if (existing == null ||
          match.rule.severity.index < existing.rule.severity.index) {
        active[alertKey] = match;
      }
      final existingAt = alerted[alertKey];
      if (existingAt == null || at.isAfter(existingAt)) {
        alerted[alertKey] = at;
      }
    }
    return AlertState(active: active, lastAlertedAt: alerted);
  }

  Future<AlertState> load(List<Rule> rules, DateTime now) async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(key);
    if (text == null) return const AlertState();
    try {
      return decode(text, rules, now);
    } on FormatException {
      return const AlertState();
    }
  }

  Future<void> save(AlertState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, encode(state));
  }
}
