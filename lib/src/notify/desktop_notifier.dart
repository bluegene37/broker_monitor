import 'package:local_notifier/local_notifier.dart';

import '../alerts/alert_engine.dart';

/// Shows native OS notifications through local_notifier.
class DesktopNotifier {
  Future<void> setup() async {
    await localNotifier.setup(appName: 'Broker Monitor');
  }

  Future<void> showNotification({required String title, required String body}) async {
    final notification = LocalNotification(title: title, body: body);
    await notification.show();
  }

  Future<void> show(AlertEvent event) async {
    final (title, body) = describe(event);
    await showNotification(title: title, body: body);
  }

  /*
  /// Plain-text title and body for an event; also used by Teams.
  static (String, String) describe(AlertEvent event) {
    final lines = event.rows
        .map((r) => '${r.program} on ${r.server} (elapse ${r.elapse ?? '?'})')
        .join('\n');
    return (
      titleFor(event),
      switch (event.kind) {
        AlertKind.unreachable =>
          event.detail.isEmpty ? 'The monitor page is not responding.' : event.detail,
        AlertKind.reachable => '',
        _ => lines,
      },
    );
  }

  /// Title named after the rule so the reader knows what fired.
  static String titleFor(AlertEvent event) {
    final name = event.rule?.name ?? 'Broker';
    return switch (event.kind) {
      AlertKind.newFailure => name,
      AlertKind.stillFailing => '$name (still failing)',
      /*
      AlertKind.recovered => 'Recovered: $name',
      */
      // Gene - Nov, 19, 2026: Omit "- restart needed" once a failed broker has already recovered.
      AlertKind.recovered => 'Recovered: ${_recoveredRuleName(name)}',
      AlertKind.unreachable => 'Broker monitor unreachable',
      AlertKind.reachable => 'Broker monitor reachable again',
    };
  }
  */
  // Gene - Nov, 24, 2026: Summarize desktop notifications as 1 line per App and format combined titles when multiple rules are grouped.
  /// Plain-text title and body for an event; also used by Teams.
  static (String, String) describe(AlertEvent event) {
    final groups = AlertEngine.groupRowsByApp(event.rows);
    /*
    final lines = groups.map((g) {
      final prefix = g.app.isNotEmpty ? '${g.app}: ' : '';
      if (g.programs.length > 1) {
        final serverPart = g.servers.isEmpty ? '' : ' on ${g.serversLabel}';
        return '$prefix${g.programs.length} programs$serverPart '
            '(${g.totalOccurrences} failures, elapse ${g.elapseLabel})';
      }
      final program = g.programs.isNotEmpty ? g.programs.first : g.rows.first.program;
      final occPart = g.totalOccurrences > 1 ? '${g.totalOccurrences}x, ' : '';
      return '$prefix$program on ${g.serversLabel} (${occPart}elapse ${g.elapseLabel})';
    }).join('\n');
    */
    // Gene - Nov, 24, 2026: Append per-App Client URL verification status in Desktop notification summary when present.
    final lines = groups.map((g) {
      final prefix = g.app.isNotEmpty ? '${g.app}: ' : '';
      final urlStatus = event.clientUrlStatusByAppKey[g.key];
      final urlSuffix =
          urlStatus != null && urlStatus.isNotEmpty ? ' [$urlStatus]' : '';
      if (g.programs.length > 1) {
        final serverPart = g.servers.isEmpty ? '' : ' on ${g.serversLabel}';
        return '$prefix${g.programs.length} programs$serverPart '
            '(${g.totalOccurrences} failures, elapse ${g.elapseLabel})$urlSuffix';
      }
      final program = g.programs.isNotEmpty ? g.programs.first : g.rows.first.program;
      final occPart = g.totalOccurrences > 1 ? '${g.totalOccurrences}x, ' : '';
      return '$prefix$program on ${g.serversLabel} (${occPart}elapse ${g.elapseLabel})$urlSuffix';
    }).join('\n');
    /*
    return (
      titleFor(event),
      switch (event.kind) {
        AlertKind.unreachable =>
          event.detail.isEmpty ? 'The monitor page is not responding.' : event.detail,
        AlertKind.reachable => '',
        _ => lines,
      },
    );
    */
    // Gene - Dec, 9, 2026: include clear fallback and recovery text for unreachable/reachable alerts
    return (
      titleFor(event),
      switch (event.kind) {
        AlertKind.unreachable => event.detail.isEmpty
            ? 'The broker monitor URL is not responding.'
            : event.detail,
        AlertKind.reachable => event.detail.isEmpty
            ? 'The broker monitor URL is responding again.'
            : event.detail,
        _ => lines,
      },
    );
  }

  /// Title named after the rule (or primary rule + count when grouped) so the reader knows what fired.
  static String titleFor(AlertEvent event) {
    if (event.groupedRules.length > 1) {
      final distinctNames = <String>[];
      final seen = <String>{};
      void addName(String? raw) {
        final trimmed = raw?.trim() ?? '';
        if (trimmed.isNotEmpty && seen.add(trimmed)) {
          distinctNames.add(trimmed);
        }
      }

      addName(event.rule?.name);
      for (final r in event.groupedRules) {
        addName(r.name);
      }
      if (distinctNames.length > 1) {
        final extra = distinctNames.length - 1;
        final suffix = ' (+$extra ${extra == 1 ? 'rule' : 'rules'})';
        final primary = distinctNames.first;
        return switch (event.kind) {
          AlertKind.newFailure => '$primary$suffix',
          AlertKind.stillFailing => '$primary$suffix (still failing)',
          AlertKind.recovered => 'Recovered: ${_recoveredRuleName(primary)}$suffix',
          AlertKind.unreachable => 'Broker monitor unreachable',
          AlertKind.reachable => 'Broker monitor reachable again',
        };
      }
    }
    final name = event.rule?.name ?? 'Broker';
    return switch (event.kind) {
      AlertKind.newFailure => name,
      AlertKind.stillFailing => '$name (still failing)',
      AlertKind.recovered => 'Recovered: ${_recoveredRuleName(name)}',
      AlertKind.unreachable => 'Broker monitor unreachable',
      AlertKind.reachable => 'Broker monitor reachable again',
    };
  }

  // Gene - Nov, 19, 2026: Strip "- restart needed" from rule names when building recovery titles.
  static String _recoveredRuleName(String name) {
    final cleaned = name
        .replaceFirst(
          RegExp(r'\s*[-–—]\s*restart needed\b', caseSensitive: false),
          '',
        )
        .trim();
    return cleaned.isEmpty ? name : cleaned;
  }
}
