import '../models/broker_row.dart';
import 'rule.dart';

/// A row that satisfied an alert rule.
class RuleMatch {
  const RuleMatch(this.rule, this.row);

  final Rule rule;
  final BrokerRow row;

  /// Identity used by the alert engine: one alert per rule per broker.
  String get key => '${rule.id}|${row.key}';

  @override
  String toString() => '${rule.name}: $row';
}

/// Applies a rule set to parsed rows. Ignore rules run first and drop the
/// row; every enabled alert rule that matches yields a [RuleMatch].
class RuleEvaluator {
  RuleEvaluator(List<Rule> rules) {
    for (final rule in rules) {
      if (!rule.enabled) continue;
      final error = rule.validationError;
      if (error != null) {
        invalid[rule.id] = error;
        continue;
      }
      (rule.kind == RuleKind.ignore ? _ignore : _alert).add(_Compiled(rule));
    }
  }

  /// Enabled rules that could not be compiled, by rule id, with the reason.
  final Map<String, String> invalid = {};

  final List<_Compiled> _ignore = [];
  final List<_Compiled> _alert = [];

  bool get hasAlertRules => _alert.isNotEmpty;

  List<RuleMatch> evaluate(List<BrokerRow> rows) {
    final out = <RuleMatch>[];
    for (final row in rows) {
      if (_ignore.any((c) => c.matches(row))) continue;
      for (final c in _alert) {
        if (c.matches(row)) out.add(RuleMatch(c.rule, row));
      }
    }
    return out;
  }

  /// Rows one rule matches on its own (no ignore rules). Empty when the
  /// rule is invalid. Used by the editor's test panel.
  static List<BrokerRow> rowsMatching(Rule rule, List<BrokerRow> rows) {
    if (!rule.isValid) return const [];
    final compiled = _Compiled(rule);
    return rows.where(compiled.matches).toList();
  }

  static String textOf(BrokerRow row, RuleField field) => switch (field) {
        RuleField.table => row.tableTitle,
        RuleField.app => row.app,
        RuleField.program => row.program,
        RuleField.server => row.server,
        RuleField.time => row.time,
        RuleField.status => row.status,
        RuleField.elapse => row.elapse?.toString() ?? '',
      };
}

class _Compiled {
  _Compiled(this.rule)
      : _regex = [
          for (final c in rule.conditions)
            c.op == ConditionOp.regex ? RegExp(c.value, caseSensitive: false) : null,
        ];

  final Rule rule;
  final List<RegExp?> _regex;

  bool matches(BrokerRow row) {
    for (var i = 0; i < rule.conditions.length; i++) {
      if (!_test(i, row)) return false;
    }
    return true;
  }

  bool _test(int i, BrokerRow row) {
    final c = rule.conditions[i];
    if (c.field.isNumeric) {
      final v = row.elapse;
      if (c.op == ConditionOp.isEmpty) return v == null;
      if (v == null) return false;
      final n = int.parse(c.value.trim());
      return switch (c.op) {
        ConditionOp.lessOrEqual => v <= n,
        ConditionOp.less => v < n,
        ConditionOp.equalTo => v == n,
        ConditionOp.greaterOrEqual => v >= n,
        ConditionOp.greater => v > n,
        _ => false,
      };
    }
    final text = RuleEvaluator.textOf(row, c.field).trim().toLowerCase();
    final want = c.value.trim().toLowerCase();
    return switch (c.op) {
      ConditionOp.contains => text.contains(want),
      ConditionOp.notContains => !text.contains(want),
      ConditionOp.equals => text == want,
      ConditionOp.notEquals => text != want,
      ConditionOp.startsWith => text.startsWith(want),
      ConditionOp.regex => _regex[i]!.hasMatch(text),
      _ => false,
    };
  }
}
