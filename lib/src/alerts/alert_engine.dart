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
