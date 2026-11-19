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
