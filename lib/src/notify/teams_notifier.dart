import 'dart:convert';

import 'package:http/http.dart' as http;

import '../alerts/alert_engine.dart';
// Gene - Nov, 19, 2026: Imported BrokerRow and Settings for copy-pasteable alert description formatting.
import '../models/broker_row.dart';
import '../models/settings.dart';
import '../rules/rule.dart';
import 'desktop_notifier.dart';

// Gene - Nov, 19, 2026: Expand copy-paste description placeholders ({appname}, {app}, {program}, {server}, {status}) for a failing broker row.
String formatTeamsAlertDescription(String template, BrokerRow row) {
  final trimmed = template.trim();
  if (trimmed.isEmpty) return '';
  final appName = row.app.trim().isNotEmpty
      ? row.app.trim()
      : (row.program.trim().isNotEmpty ? row.program.trim() : 'broker');
  return trimmed
      .replaceAll(RegExp(r'\{appname\}|\{app\}', caseSensitive: false), appName)
      .replaceAll(RegExp(r'\{program\}', caseSensitive: false), row.program.trim())
      .replaceAll(RegExp(r'\{server\}', caseSensitive: false), row.server.trim())
      .replaceAll(RegExp(r'\{status\}', caseSensitive: false), row.status.trim());
}

/// Builds the JSON body a Teams Workflows webhook expects: a message with a
/// single Adaptive Card attachment. Title is the rule name; colour follows
/// the rule's severity.
/*
Map<String, Object?> buildTeamsCard(
  AlertEvent event, {
  required String monitorUrl,
  required DateTime now,
}) {
*/
// Gene - Nov, 19, 2026: Added optional modifiable descriptionTemplate for copy-pasteable Teams alert text on failure cards.
Map<String, Object?> buildTeamsCard(
  AlertEvent event, {
  required String monitorUrl,
  required DateTime now,
  String descriptionTemplate = Settings.defaultTeamsAlertDescription,
}) {
  final title = DesktopNotifier.titleFor(event);
  final colour = switch (event.kind) {
    AlertKind.newFailure || AlertKind.stillFailing =>
      switch (event.rule?.severity ?? Severity.critical) {
        Severity.critical => 'Attention',
        Severity.warning => 'Warning',
        Severity.info => 'Accent',
      },
    AlertKind.recovered || AlertKind.reachable => 'Good',
    AlertKind.unreachable => 'Warning',
  };

  final body = <Map<String, Object?>>[
    {
      'type': 'TextBlock',
      'text': title,
      'weight': 'Bolder',
      'size': 'Large',
      'color': colour,
      'wrap': true,
    },
    {
      'type': 'TextBlock',
      'text': _stamp(now),
      'isSubtle': true,
      'spacing': 'None',
    },
  ];

  for (final row in event.rows) {
    body.add({
      'type': 'FactSet',
      'separator': true,
      'facts': [
        {'title': 'Program', 'value': row.program},
        {'title': 'Server', 'value': row.server},
        {'title': 'App', 'value': row.app},
        {'title': 'Elapse', 'value': '${row.elapse ?? '?'}'},
        {'title': 'Status', 'value': row.status},
        {'title': 'Table', 'value': row.tableTitle},
        // Gene - Nov, 19, 2026: Include Occurrences fact on Teams cards whenever identical row entries appeared more than once.
        if (row.occurrences > 1)
          {'title': 'Occurrences', 'value': '${row.occurrences}'},
      ],
    });
  }
  // Gene - Nov, 19, 2026: Append copy-pasteable description line(s) on failure alerts only (omitted on recovery/unreachable or when blank).
  final isFailure =
      event.kind == AlertKind.newFailure || event.kind == AlertKind.stillFailing;
  if (isFailure && descriptionTemplate.trim().isNotEmpty && event.rows.isNotEmpty) {
    final copyMessages = <String>{
      for (final row in event.rows)
        formatTeamsAlertDescription(descriptionTemplate, row),
    }..removeWhere((m) => m.isEmpty);
    var first = true;
    for (final message in copyMessages) {
      body.add({
        'type': 'TextBlock',
        'text': message,
        'wrap': true,
        if (first) 'separator': true else 'spacing': 'Small',
      });
      first = false;
    }
  }
  if (event.detail.isNotEmpty) {
    body.add({'type': 'TextBlock', 'text': event.detail, 'wrap': true});
  }

  return {
    'type': 'message',
    'attachments': [
      {
        'contentType': 'application/vnd.microsoft.card.adaptive',
        'contentUrl': null,
        'content': {
          r'$schema': 'http://adaptivecards.io/schemas/adaptive-card.json',
          'type': 'AdaptiveCard',
          'version': '1.4',
          'msteams': {'width': 'Full'},
          'body': body,
          'actions': [
            {'type': 'Action.OpenUrl', 'title': 'Open monitor', 'url': monitorUrl},
          ],
        },
      },
    ],
  };
}

String _stamp(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} '
      '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}

class TeamsNotifier {
  TeamsNotifier({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {
    final response = await _client
        .post(
          Uri.parse(webhookUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Teams webhook returned ${response.statusCode}: ${response.body}',
      );
    }
  }
}
