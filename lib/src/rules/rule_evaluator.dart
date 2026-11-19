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
    /*
    final out = <RuleMatch>[];
    for (final row in rows) {
      if (_ignore.any((c) => c.matches(row))) continue;
      for (final c in _alert) {
        if (c.matches(row)) out.add(RuleMatch(c.rule, row));
      }
    }
    return out;
    */
    /*
    // Gene - Nov, 19, 2026: Two-phase evaluation so ignore rules drop rows first and aggregate conditions (distinctPrograms per App) evaluate over surviving rows.
    final eligible = <BrokerRow>[
      for (final row in rows)
        if (!_ignore.any((c) => c.matchesRow(row))) row,
    ];
    */
    // Gene - Nov, 19, 2026: Run full aggregate-aware matchedIndexSet for ignore rules too so ignore rules can also filter using distinctPrograms / distinctApps.
    final ignoredIndexes = <int>{};
    for (final c in _ignore) {
      ignoredIndexes.addAll(c.matchedIndexSet(rows));
    }
    final eligible = <BrokerRow>[
      for (var i = 0; i < rows.length; i++)
        if (!ignoredIndexes.contains(i)) rows[i],
    ];
    final matchedByRule = <Set<int>>[
      for (final c in _alert) c.matchedIndexSet(eligible),
    ];
    final out = <RuleMatch>[];
    for (var i = 0; i < eligible.length; i++) {
      for (var r = 0; r < _alert.length; r++) {
        if (matchedByRule[r].contains(i)) {
          out.add(RuleMatch(_alert[r].rule, eligible[i]));
        }
      }
    }
    return out;
  }

  /// Rows one rule matches on its own (no ignore rules). Empty when the
  /// rule is invalid. Used by the editor's test panel.
  static List<BrokerRow> rowsMatching(Rule rule, List<BrokerRow> rows) {
    if (!rule.isValid) return const [];
    final compiled = _Compiled(rule);
    /*
    return rows.where(compiled.matches).toList();
    */
    // Gene - Nov, 19, 2026: Evaluate single-rule preview using aggregate-aware matchRows.
    return compiled.matchRows(rows);
  }

  static String textOf(BrokerRow row, RuleField field) => switch (field) {
        RuleField.table => row.tableTitle,
        RuleField.app => row.app,
        RuleField.program => row.program,
        RuleField.server => row.server,
        RuleField.time => row.time,
        RuleField.status => row.status,
        RuleField.elapse => row.elapse?.toString() ?? '',
        // Gene - Nov, 19, 2026: Exhaustive branch for aggregate numeric field distinctPrograms.
        RuleField.distinctPrograms => '',
        // Gene - Nov, 19, 2026: Exhaustive branch for aggregate numeric field distinctApps.
        RuleField.distinctApps => '',
        // Gene - Nov, 19, 2026: Exhaustive branch for aggregate numeric field appCount.
        RuleField.appCount => '',
      };
}

class _Compiled {
  _Compiled(this.rule)
      : _regex = [
          for (final c in rule.conditions)
            c.op == ConditionOp.regex ? RegExp(c.value, caseSensitive: false) : null,
        ],
        /*
        _hasAggregateCondition = rule.conditions.any(
          (c) => c.field == RuleField.distinctPrograms,
        );
        */
        // Gene - Nov, 19, 2026: Detect any aggregate rule condition (distinctPrograms or distinctApps).
        _hasAggregateCondition = rule.conditions.any((c) => c.field.isAggregate);

  final Rule rule;
  final List<RegExp?> _regex;
  // Gene - Nov, 19, 2026: Cached flag indicating whether this rule uses aggregate evaluation.
  final bool _hasAggregateCondition;

  /*
  bool matches(BrokerRow row) {
    for (var i = 0; i < rule.conditions.length; i++) {
      if (!_test(i, row)) return false;
    }
    return true;
  }
  */
  // Gene - Nov, 19, 2026: Phase-1 per-row condition check excluding aggregate conditions (distinctPrograms / distinctApps).
  bool matchesRow(BrokerRow row) {
    for (var i = 0; i < rule.conditions.length; i++) {
      /*
      if (rule.conditions[i].field == RuleField.distinctPrograms) continue;
      */
      if (rule.conditions[i].field.isAggregate) continue;
      if (!_test(i, row)) return false;
    }
    return true;
  }

  // Gene - Nov, 19, 2026: Returns matched indexes across [rows], evaluating aggregate fields (distinctPrograms per App and distinctApps) only across Phase-1-matching rows.
  Set<int> matchedIndexSet(List<BrokerRow> rows) {
    final rowMatched = <int>[];
    for (var i = 0; i < rows.length; i++) {
      if (matchesRow(rows[i])) rowMatched.add(i);
    }
    if (!_hasAggregateCondition || rowMatched.isEmpty) {
      return rowMatched.toSet();
    }

    final programsByApp = <String, Set<String>>{};
    final distinctApps = <String>{};
    // Gene - Nov, 19, 2026: Track summed row occurrences per App across Phase-1-matching rows.
    final appCountByApp = <String, int>{};
    for (final i in rowMatched) {
      final row = rows[i];
      final appKey = row.app.trim().toLowerCase();
      final progKey = row.program.trim().toLowerCase();
      programsByApp.putIfAbsent(appKey, () => <String>{}).add(progKey);
      final rowCount = row.occurrences > 0 ? row.occurrences : 1;
      if (appKey.isNotEmpty) {
        distinctApps.add(appKey);
        appCountByApp[appKey] = (appCountByApp[appKey] ?? 0) + rowCount;
      }
    }
    final distinctAppCount = distinctApps.length;

    final out = <int>{};
    for (final i in rowMatched) {
      final appKey = rows[i].app.trim().toLowerCase();
      final distinctProgCount = programsByApp[appKey]?.length ?? 0;
      var ok = true;
      for (final c in rule.conditions) {
        if (!c.field.isAggregate) continue;
        final count = switch (c.field) {
          RuleField.distinctPrograms => distinctProgCount,
          RuleField.distinctApps => distinctAppCount,
          // Gene - Nov, 19, 2026: Evaluate appCount against total repeated occurrences for this row's App (0 for blank app).
          RuleField.appCount =>
            appKey.isEmpty ? 0 : (appCountByApp[appKey] ?? 0),
          _ => 0,
        };
        if (!_testNumeric(c, count)) {
          ok = false;
          break;
        }
      }
      if (ok) out.add(i);
    }
    return out;
  }

  // Gene - Nov, 19, 2026: Convenience helper preserving input row order for RuleEvaluator.rowsMatching.
  List<BrokerRow> matchRows(List<BrokerRow> rows) {
    final matched = matchedIndexSet(rows);
    return [
      for (var i = 0; i < rows.length; i++)
        if (matched.contains(i)) rows[i],
    ];
  }

  bool _test(int i, BrokerRow row) {
    final c = rule.conditions[i];
    if (c.field.isNumeric) {
      /*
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
      */
      // Gene - Nov, 19, 2026: Delegate numeric comparisons to shared _testNumeric helper.
      return _testNumeric(c, row.elapse);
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

  // Gene - Nov, 19, 2026: Shared numeric comparator for both Elapse and Distinct programs (App).
  bool _testNumeric(Condition c, int? v) {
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
}
