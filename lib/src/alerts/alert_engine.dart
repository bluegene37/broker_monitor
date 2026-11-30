import '../models/broker_row.dart';
import '../rules/rule.dart';
import '../rules/rule_evaluator.dart';

enum AlertKind {
  /// A broker that was not matching this rule on the previous poll is now.
  newFailure,

  /// Still matching after the rule's (or global) cooldown has passed.
  stillFailing,

  /// A broker that was matching is no longer listed.
  recovered,

  /// The monitor page could not be fetched several times in a row.
  unreachable,

  /// The monitor page is reachable again after an unreachable alert.
  reachable,
}

/*
class AlertEvent {
  const AlertEvent(this.kind, this.rows, {this.rule, this.detail = ''});

  final AlertKind kind;
  final List<BrokerRow> rows;

  /// Null for unreachable / reachable, which are not rule-driven.
  final Rule? rule;
  final String detail;

  @override
  String toString() =>
      '$kind${rule == null ? '' : ' [${rule!.name}]'} ${rows.map((r) => r.toString()).join('; ')}';
}
*/
// Gene - Nov, 24, 2026: Added AppAlertSummary and multi-rule AlertEvent grouping helpers for 1-alert-per-App notifications.
class AppAlertSummary {
  AppAlertSummary._({
    required this.key,
    required this.app,
    required this.rows,
    required this.programs,
    required this.servers,
    required this.statuses,
    required this.tables,
    required this.minElapse,
    required this.maxElapse,
    required this.totalOccurrences,
  });

  factory AppAlertSummary.fromRows(List<BrokerRow> rows) {
    assert(rows.isNotEmpty);
    String appName = '';
    final programs = <String>[];
    final seenPrograms = <String>{};
    final servers = <String>[];
    final seenServers = <String>{};
    final statuses = <String>[];
    final seenStatuses = <String>{};
    final tables = <String>[];
    final seenTables = <String>{};
    int? minElapse;
    int? maxElapse;
    var totalOccurrences = 0;

    void addUnique(String raw, List<String> target, Set<String> seen) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return;
      if (seen.add(trimmed.toLowerCase())) {
        target.add(trimmed);
      }
    }

    for (final row in rows) {
      if (appName.isEmpty && row.app.trim().isNotEmpty) {
        appName = row.app.trim();
      }
      addUnique(row.program, programs, seenPrograms);
      addUnique(row.server, servers, seenServers);
      addUnique(row.status, statuses, seenStatuses);
      addUnique(row.tableTitle, tables, seenTables);

      final elapse = row.elapse;
      if (elapse != null) {
        if (minElapse == null || elapse < minElapse) minElapse = elapse;
        if (maxElapse == null || elapse > maxElapse) maxElapse = elapse;
      }
      totalOccurrences += row.occurrences > 0 ? row.occurrences : 1;
    }

    return AppAlertSummary._(
      key: AlertEngine.appKeyFor(rows.first),
      app: appName,
      rows: List.unmodifiable(rows),
      programs: List.unmodifiable(programs),
      servers: List.unmodifiable(servers),
      statuses: List.unmodifiable(statuses),
      tables: List.unmodifiable(tables),
      minElapse: minElapse,
      maxElapse: maxElapse,
      totalOccurrences: totalOccurrences,
    );
  }

  final String key;
  final String app;
  final List<BrokerRow> rows;
  final List<String> programs;
  final List<String> servers;
  final List<String> statuses;
  final List<String> tables;
  final int? minElapse;
  final int? maxElapse;
  final int totalOccurrences;

  String get elapseLabel {
    if (minElapse == null) return '?';
    if (minElapse == maxElapse) return '$minElapse';
    return '$minElapse-$maxElapse';
  }

  String programsLabel({int maxShown = 5}) {
    if (programs.isEmpty) return '';
    if (programs.length <= maxShown) return programs.join(', ');
    final shown = programs.take(maxShown).join(', ');
    return '$shown (+${programs.length - maxShown} more)';
  }

  String get serversLabel => servers.join(', ');
  String get statusesLabel => statuses.join(', ');
  String get tablesLabel => tables.join(', ');

  BrokerRow get summaryRow => BrokerRow(
        tableIndex: rows.first.tableIndex,
        tableTitle: tablesLabel,
        app: app,
        program: programsLabel(),
        server: serversLabel,
        time: rows.first.time,
        elapse: minElapse,
        status: statusesLabel,
        occurrences: totalOccurrences,
      );
}

class AlertEvent {
  /*
  const AlertEvent(
    this.kind,
    this.rows, {
    this.rule,
    this.detail = '',
    this.groupedRules = const [],
    this.ruleNameByAppKey = const {},
  });

  final AlertKind kind;
  final List<BrokerRow> rows;

  /// Null for unreachable / reachable, which are not rule-driven.
  final Rule? rule;
  final String detail;
  final List<Rule> groupedRules;
  final Map<String, String> ruleNameByAppKey;
  */
  // Gene - Nov, 24, 2026: Added optional clientUrlStatusByAppKey and copyWith so URL-gated rules include base URL verification status in notifications.
  /*
  const AlertEvent(
    this.kind,
    this.rows, {
    this.rule,
    this.detail = '',
    this.groupedRules = const [],
    this.ruleNameByAppKey = const {},
    this.clientUrlStatusByAppKey = const {},
  });

  final AlertKind kind;
  final List<BrokerRow> rows;

  /// Null for unreachable / reachable, which are not rule-driven.
  final Rule? rule;
  final String detail;
  final List<Rule> groupedRules;
  final Map<String, String> ruleNameByAppKey;
  final Map<String, String> clientUrlStatusByAppKey;

  AlertEvent copyWith({
    Map<String, String>? clientUrlStatusByAppKey,
  }) =>
      AlertEvent(
        kind,
        rows,
        rule: rule,
        detail: detail,
        groupedRules: groupedRules,
        ruleNameByAppKey: ruleNameByAppKey,
        clientUrlStatusByAppKey:
            clientUrlStatusByAppKey ?? this.clientUrlStatusByAppKey,
      );
  */
  // Gene - Nov, 30, 2026: Added ruleByAppKey map on AlertEvent so multi-rule grouped notifications preserve per-App rule configuration.
  const AlertEvent(
    this.kind,
    this.rows, {
    this.rule,
    this.detail = '',
    this.groupedRules = const [],
    this.ruleNameByAppKey = const {},
    this.ruleByAppKey = const {},
    this.clientUrlStatusByAppKey = const {},
  });

  final AlertKind kind;
  final List<BrokerRow> rows;

  /// Null for unreachable / reachable, which are not rule-driven.
  final Rule? rule;
  final String detail;
  final List<Rule> groupedRules;
  final Map<String, String> ruleNameByAppKey;
  final Map<String, Rule> ruleByAppKey;
  final Map<String, String> clientUrlStatusByAppKey;

  AlertEvent copyWith({
    Map<String, String>? clientUrlStatusByAppKey,
  }) =>
      AlertEvent(
        kind,
        rows,
        rule: rule,
        detail: detail,
        groupedRules: groupedRules,
        ruleNameByAppKey: ruleNameByAppKey,
        ruleByAppKey: ruleByAppKey,
        clientUrlStatusByAppKey:
            clientUrlStatusByAppKey ?? this.clientUrlStatusByAppKey,
      );

  /// Groups rule-driven events that share the same [AlertKind] into a single
  /// combined event while preserving first-seen order and passing
  /// [AlertKind.unreachable] / [AlertKind.reachable] through untouched.
  static List<AlertEvent> groupByKind(List<AlertEvent> events) {
    if (events.length <= 1) return events;

    final buckets = <AlertKind, List<AlertEvent>>{};
    for (final event in events) {
      if (event.kind == AlertKind.unreachable ||
          event.kind == AlertKind.reachable) {
        continue;
      }
      buckets.putIfAbsent(event.kind, () => []).add(event);
    }

    final emittedKinds = <AlertKind>{};
    final out = <AlertEvent>[];
    for (final event in events) {
      if (event.kind == AlertKind.unreachable ||
          event.kind == AlertKind.reachable) {
        out.add(event);
        continue;
      }
      if (!emittedKinds.add(event.kind)) continue;
      final group = buckets[event.kind]!;
      if (group.length == 1) {
        out.add(group.first);
        continue;
      }

      Rule? primaryRule;
      for (final item in group) {
        final r = item.rule;
        if (r == null) continue;
        if (primaryRule == null || r.severity.index < primaryRule.severity.index) {
          primaryRule = r;
        }
      }

      final distinctRules = <Rule>[];
      final seenRuleIds = <String>{};
      if (primaryRule != null && seenRuleIds.add(primaryRule.id)) {
        distinctRules.add(primaryRule);
      }
      for (final item in group) {
        final r = item.rule;
        if (r != null && seenRuleIds.add(r.id)) {
          distinctRules.add(r);
        }
      }

      final combinedRows = <BrokerRow>[];
      final seenRowKeys = <String>{};
      final bestRuleByAppKey = <String, Rule>{};
      final details = <String>[];
      final seenDetails = <String>{};
      // Gene - Nov, 24, 2026: Merge clientUrlStatusByAppKey across grouped events.
      final mergedClientUrlStatus = <String, String>{};

      for (final item in group) {
        mergedClientUrlStatus.addAll(item.clientUrlStatusByAppKey);
        if (item.detail.isNotEmpty && seenDetails.add(item.detail)) {
          details.add(item.detail);
        }
        for (final row in item.rows) {
          if (seenRowKeys.add(row.key)) {
            combinedRows.add(row);
          }
          final itemRule = item.rule;
          if (itemRule != null) {
            final appKey = AlertEngine.appKeyFor(row);
            final prevRule = bestRuleByAppKey[appKey];
            if (prevRule == null ||
                itemRule.severity.index < prevRule.severity.index) {
              bestRuleByAppKey[appKey] = itemRule;
            }
          }
        }
      }

      final hasMultipleRules = distinctRules.length > 1;
      /*
      out.add(
        AlertEvent(
          event.kind,
          List.unmodifiable(combinedRows),
          rule: primaryRule,
          detail: details.join('; '),
          groupedRules:
              hasMultipleRules ? List.unmodifiable(distinctRules) : const [],
          ruleNameByAppKey: hasMultipleRules
              ? Map.unmodifiable({
                  for (final entry in bestRuleByAppKey.entries)
                    entry.key: entry.value.name,
                })
              : const {},
        ),
      );
      */
      /*
      // Gene - Nov, 24, 2026: Preserve merged clientUrlStatusByAppKey on combined AlertEvents.
      out.add(
        AlertEvent(
          event.kind,
          List.unmodifiable(combinedRows),
          rule: primaryRule,
          detail: details.join('; '),
          groupedRules:
              hasMultipleRules ? List.unmodifiable(distinctRules) : const [],
          ruleNameByAppKey: hasMultipleRules
              ? Map.unmodifiable({
                  for (final entry in bestRuleByAppKey.entries)
                    entry.key: entry.value.name,
                })
              : const {},
          clientUrlStatusByAppKey: mergedClientUrlStatus.isEmpty
              ? const {}
              : Map.unmodifiable(mergedClientUrlStatus),
        ),
      );
      */
      // Gene - Nov, 30, 2026: Preserve per-App Rule instances in ruleByAppKey alongside ruleNameByAppKey on combined AlertEvents.
      out.add(
        AlertEvent(
          event.kind,
          List.unmodifiable(combinedRows),
          rule: primaryRule,
          detail: details.join('; '),
          groupedRules:
              hasMultipleRules ? List.unmodifiable(distinctRules) : const [],
          ruleNameByAppKey: hasMultipleRules
              ? Map.unmodifiable({
                  for (final entry in bestRuleByAppKey.entries)
                    entry.key: entry.value.name,
                })
              : const {},
          ruleByAppKey: hasMultipleRules
              ? Map.unmodifiable(bestRuleByAppKey)
              : const {},
          clientUrlStatusByAppKey: mergedClientUrlStatus.isEmpty
              ? const {}
              : Map.unmodifiable(mergedClientUrlStatus),
        ),
      );
    }
    return out;
  }

  @override
  String toString() =>
      '$kind${rule == null ? '' : ' [${rule!.name}]'} ${rows.map((r) => r.toString()).join('; ')}';
}

/// Immutable snapshot of what the engine remembers between polls.
class AlertState {
  const AlertState({
    this.active = const {},
    this.lastAlertedAt = const {},
    this.consecutiveFetchFailures = 0,
    this.unreachableAlertedAt,
  });

  /// Matches seen on the last successful poll, by [RuleMatch.key].
  final Map<String, RuleMatch> active;

  /// When each active match was last alerted on.
  final Map<String, DateTime> lastAlertedAt;

  final int consecutiveFetchFailures;
  final DateTime? unreachableAlertedAt;
}

class AlertResult {
  const AlertResult(this.state, this.events);

  final AlertState state;
  final List<AlertEvent> events;
}

/// Pure decision logic: given what the poll matched, which alerts fire.
class AlertEngine {
  const AlertEngine({
    required this.cooldown,
    this.unreachableAfter = 3,
    this.repeatOngoing = true,
  });

  /// Global cooldown; a rule's own `cooldownMinutes` overrides it.
  final Duration cooldown;
  final int unreachableAfter;

  /// When false an ongoing failure alerts once and never again until it
  /// recovers and fails afresh. The cooldown is then unused for rows.
  final bool repeatOngoing;

  // Gene - Nov, 24, 2026: Canonical per-App tracking key (falling back to row key for blank App names) and App summary grouping helper.
  static String appKeyFor(BrokerRow row) {
    final app = row.app.trim().toLowerCase();
    return app.isNotEmpty ? 'app:$app' : 'row:${row.key}';
  }

  static List<AppAlertSummary> groupRowsByApp(List<BrokerRow> rows) {
    final grouped = <String, List<BrokerRow>>{};
    for (final row in rows) {
      grouped.putIfAbsent(appKeyFor(row), () => []).add(row);
    }
    return [
      for (final group in grouped.values) AppAlertSummary.fromRows(group),
    ];
  }

  /*
  AlertResult onPoll(AlertState prev, List<RuleMatch> matches, DateTime now) {
    final events = <AlertEvent>[];
    final nextActive = <String, RuleMatch>{};
    final nextAlerted = Map<String, DateTime>.from(prev.lastAlertedAt);

    final fresh = <RuleMatch>[];
    final stale = <RuleMatch>[];
    for (final m in matches) {
      nextActive[m.key] = m;
      final last = prev.lastAlertedAt[m.key];
      if (!prev.active.containsKey(m.key) || last == null) {
        fresh.add(m);
        nextAlerted[m.key] = now;
      } else if (repeatOngoing &&
          now.difference(last) >= (m.rule.cooldown ?? cooldown)) {
        stale.add(m);
        nextAlerted[m.key] = now;
      }
    }

    /*
    final recovered =
        prev.active.values.where((m) => !nextActive.containsKey(m.key)).toList();
    */
    // Gene - Nov, 19, 2026: Suppress false recovery alerts when a row escalates to a higher-severity active rule (e.g. same-program Warning -> multi-program Critical).
    final bestActiveSeverityByRow = <String, int>{};
    for (final m in nextActive.values) {
      final prevBest = bestActiveSeverityByRow[m.row.key];
      if (prevBest == null || m.rule.severity.index < prevBest) {
        bestActiveSeverityByRow[m.row.key] = m.rule.severity.index;
      }
    }
    final recovered = prev.active.values.where((m) {
      if (nextActive.containsKey(m.key)) return false;
      final activeSeverity = bestActiveSeverityByRow[m.row.key];
      if (activeSeverity != null && activeSeverity < m.rule.severity.index) {
        return false;
      }
      return true;
    }).toList();
    nextAlerted.removeWhere((key, _) => !nextActive.containsKey(key));

    _emit(events, AlertKind.newFailure, fresh);
    _emit(events, AlertKind.stillFailing, stale);
    _emit(events, AlertKind.recovered, recovered);
    if (prev.unreachableAlertedAt != null) {
      events.add(const AlertEvent(AlertKind.reachable, []));
    }

    return AlertResult(
      AlertState(active: nextActive, lastAlertedAt: nextAlerted),
      events,
    );
  }

  /// One event per rule, rows in the order they were matched.
  static void _emit(List<AlertEvent> events, AlertKind kind, List<RuleMatch> matches) {
    final byRule = <String, List<RuleMatch>>{};
    for (final m in matches) {
      byRule.putIfAbsent(m.rule.id, () => []).add(m);
    }
    for (final group in byRule.values) {
      events.add(AlertEvent(kind, [for (final m in group) m.row], rule: group.first.rule));
    }
  }
  */
  // Gene - Nov, 24, 2026: Track alerts once per App (collapsing overlapping rules and multiple programs/servers/tables) and group multi-App events by rule.
  AlertResult onPoll(AlertState prev, List<RuleMatch> matches, DateTime now) {
    final events = <AlertEvent>[];
    final nextActive = <String, RuleMatch>{};
    final nextAlerted = Map<String, DateTime>.from(prev.lastAlertedAt);

    final matchesByApp = <String, List<RuleMatch>>{};
    for (final m in matches) {
      matchesByApp.putIfAbsent(appKeyFor(m.row), () => []).add(m);
    }

    final fresh = <({Rule rule, List<BrokerRow> rows})>[];
    final stale = <({Rule rule, List<BrokerRow> rows})>[];
    final recovered = <({Rule rule, List<BrokerRow> rows})>[];

    for (final entry in matchesByApp.entries) {
      final appKey = entry.key;
      final appMatches = entry.value;

      var bestSeverityIndex = appMatches.first.rule.severity.index;
      for (final m in appMatches) {
        if (m.rule.severity.index < bestSeverityIndex) {
          bestSeverityIndex = m.rule.severity.index;
        }
      }
      final bestMatches = [
        for (final m in appMatches)
          if (m.rule.severity.index == bestSeverityIndex) m,
      ];

      final prevMatch = prev.active[appKey];
      var winningRule = bestMatches.first.rule;
      if (prevMatch != null) {
        for (final m in bestMatches) {
          if (m.rule.id == prevMatch.rule.id) {
            winningRule = m.rule;
            break;
          }
        }
      }

      final appRows = <BrokerRow>[];
      final seenRowKeys = <String>{};
      for (final m in appMatches) {
        if (m.rule.id == winningRule.id && seenRowKeys.add(m.row.key)) {
          appRows.add(m.row);
        }
      }

      nextActive[appKey] = RuleMatch(winningRule, appRows.first);

      final last = prev.lastAlertedAt[appKey];
      if (prevMatch == null || last == null) {
        fresh.add((rule: winningRule, rows: appRows));
        nextAlerted[appKey] = now;
      } else if (winningRule.severity.index < prevMatch.rule.severity.index) {
        fresh.add((rule: winningRule, rows: appRows));
        nextAlerted[appKey] = now;
      } else if (winningRule.severity.index > prevMatch.rule.severity.index) {
        recovered.add((rule: prevMatch.rule, rows: [prevMatch.row]));
        fresh.add((rule: winningRule, rows: appRows));
        nextAlerted[appKey] = now;
      } else if (repeatOngoing &&
          now.difference(last) >= (winningRule.cooldown ?? cooldown)) {
        stale.add((rule: winningRule, rows: appRows));
        nextAlerted[appKey] = now;
      } else {
        nextAlerted[appKey] = last;
      }
    }

    for (final entry in prev.active.entries) {
      if (!nextActive.containsKey(entry.key)) {
        recovered.add((rule: entry.value.rule, rows: [entry.value.row]));
      }
    }

    nextAlerted.removeWhere((key, _) => !nextActive.containsKey(key));

    _emitGrouped(events, AlertKind.newFailure, fresh);
    _emitGrouped(events, AlertKind.stillFailing, stale);
    _emitGrouped(events, AlertKind.recovered, recovered);
    if (prev.unreachableAlertedAt != null) {
      events.add(const AlertEvent(AlertKind.reachable, []));
    }

    return AlertResult(
      AlertState(active: nextActive, lastAlertedAt: nextAlerted),
      events,
    );
  }

  /// One event per rule, combining rows across Apps in matched order.
  static void _emitGrouped(
    List<AlertEvent> events,
    AlertKind kind,
    List<({Rule rule, List<BrokerRow> rows})> entries,
  ) {
    final byRule = <String, ({Rule rule, List<BrokerRow> rows, Set<String> seenKeys})>{};
    for (final entry in entries) {
      final bucket = byRule.putIfAbsent(
        entry.rule.id,
        () => (rule: entry.rule, rows: <BrokerRow>[], seenKeys: <String>{}),
      );
      for (final row in entry.rows) {
        if (bucket.seenKeys.add(row.key)) {
          bucket.rows.add(row);
        }
      }
    }
    for (final group in byRule.values) {
      events.add(AlertEvent(kind, List.unmodifiable(group.rows), rule: group.rule));
    }
  }

  AlertResult onFetchFailure(AlertState prev, DateTime now, String error) {
    final failures = prev.consecutiveFetchFailures + 1;
    final events = <AlertEvent>[];
    var alertedAt = prev.unreachableAlertedAt;
    final due = alertedAt == null || now.difference(alertedAt) >= cooldown;
    if (failures >= unreachableAfter && due) {
      events.add(AlertEvent(AlertKind.unreachable, const [], detail: error));
      alertedAt = now;
    }
    return AlertResult(
      AlertState(
        active: prev.active,
        lastAlertedAt: prev.lastAlertedAt,
        consecutiveFetchFailures: failures,
        unreachableAlertedAt: alertedAt,
      ),
      events,
    );
  }
}
