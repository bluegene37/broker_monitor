import 'dart:convert';

import 'package:http/http.dart' as http;

import '../alerts/alert_engine.dart';
// Gene - Nov, 19, 2026: Imported BrokerRow and Settings for copy-pasteable alert description formatting.
import '../models/broker_row.dart';
import '../models/settings.dart';
import '../rules/rule.dart';
import 'desktop_notifier.dart';

/*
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
*/
// Gene - Nov, 30, 2026: Support {elapse} and {table} placeholders alongside {appname}, {app}, {program}, {server}, {status} in Teams alert descriptions.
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
      .replaceAll(RegExp(r'\{status\}', caseSensitive: false), row.status.trim())
      .replaceAll(
        RegExp(r'\{elapse\}', caseSensitive: false),
        row.elapse != null ? '${row.elapse}' : '?',
      )
      .replaceAll(
        RegExp(r'\{table\}', caseSensitive: false),
        row.tableTitle.trim(),
      );
}

// Gene - Nov, 30, 2026: Resolve the winning Rule for a given App key across grouped or single-rule AlertEvents.
Rule? _ruleForApp(AlertEvent event, String appKey) {
  final byApp = event.ruleByAppKey[appKey];
  if (byApp != null) return byApp;
  final ruleName = event.ruleNameByAppKey[appKey];
  if (ruleName != null && ruleName.isNotEmpty) {
    for (final r in event.groupedRules) {
      if (r.name == ruleName) return r;
    }
  }
  return event.rule;
}

// Gene - Nov, 24, 2026: Shared Adaptive Card Action.ShowCard expanding a pre-filled selectable text box so Teams users can copy alert descriptions to paste into other groups/emails.
Map<String, Object?> buildTeamsCopyMessageAction(String text) => {
      'type': 'Action.ShowCard',
      'title': 'Copy message',
      'card': {
        'type': 'AdaptiveCard',
        'body': [
          {
            'type': 'Input.Text',
            'id': 'copyAlertMessage',
            'label': 'Select all & copy (Ctrl/Cmd+A, Ctrl/Cmd+C):',
            'value': text,
            'isMultiline': true,
          },
        ],
      },
    };

// Gene - Dec, 8, 2026: share Teams alert description formatting between card building and sent history
List<String> extractTeamsAlertDescriptions(
  AlertEvent event, {
  String descriptionTemplate = Settings.defaultTeamsAlertDescription,
}) {
  final isFailure =
      event.kind == AlertKind.newFailure || event.kind == AlertKind.stillFailing;
  if (!isFailure) return const [];
  final groups = AlertEngine.groupRowsByApp(event.rows);
  if (groups.isEmpty) return const [];
  final copyMessages = <String>{};
  for (final group in groups) {
    final effectiveRule = _ruleForApp(event, group.key);
    final effectiveTemplate = effectiveRule != null
        ? effectiveRule.resolveTeamsAlertDescription(descriptionTemplate)
        : descriptionTemplate.trim();
    if (effectiveTemplate.isEmpty) continue;
    final formatted = formatTeamsAlertDescription(
      effectiveTemplate,
      group.summaryRow,
    );
    if (formatted.isNotEmpty) {
      copyMessages.add(formatted);
    }
  }
  return List.unmodifiable(copyMessages);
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
  /*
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
  */
  // Gene - Dec, 9, 2026: treat unreachable broker URL cards as Attention so outages match down alerts
  final colour = switch (event.kind) {
    AlertKind.newFailure || AlertKind.stillFailing =>
      switch (event.rule?.severity ?? Severity.critical) {
        Severity.critical => 'Attention',
        Severity.warning => 'Warning',
        Severity.info => 'Accent',
      },
    AlertKind.recovered || AlertKind.reachable => 'Good',
    AlertKind.unreachable => 'Attention',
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

  /*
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
  */
  // Gene - Nov, 24, 2026: Group Teams Adaptive Card FactSets and copy-paste description lines to 1 entry per App.
  final groups = AlertEngine.groupRowsByApp(event.rows);
  for (final group in groups) {
    final ruleName = event.groupedRules.length > 1
        ? event.ruleNameByAppKey[group.key]
        : null;
    // Gene - Nov, 24, 2026: Include Client URL verification status fact when present for an App.
    final clientUrlStatus = event.clientUrlStatusByAppKey[group.key];
    body.add({
      'type': 'FactSet',
      'separator': true,
      'facts': [
        if (ruleName != null && ruleName.isNotEmpty)
          {'title': 'Rule', 'value': ruleName},
        {
          'title': group.programs.length > 1 ? 'Programs' : 'Program',
          'value': group.programs.length > 1
              ? group.programsLabel()
              : (group.programs.isNotEmpty
                  ? group.programs.first
                  : group.rows.first.program),
        },
        {
          'title': group.servers.length > 1 ? 'Servers' : 'Server',
          'value': group.serversLabel,
        },
        {'title': 'App', 'value': group.app},
        {'title': 'Elapse', 'value': group.elapseLabel},
        {'title': 'Status', 'value': group.statusesLabel},
        {'title': 'Table', 'value': group.tablesLabel},
        if (group.totalOccurrences > 1)
          {'title': 'Occurrences', 'value': '${group.totalOccurrences}'},
        if (clientUrlStatus != null && clientUrlStatus.isNotEmpty)
          {'title': 'Client URL', 'value': clientUrlStatus},
      ],
    });
  }
  // Gene - Dec, 9, 2026: include broker URL and status facts on unreachable/reachable Teams cards
  if (event.kind == AlertKind.unreachable || event.kind == AlertKind.reachable) {
    body.add({
      'type': 'FactSet',
      'separator': true,
      'facts': [
        if (monitorUrl.trim().isNotEmpty)
          {'title': 'Broker URL', 'value': monitorUrl.trim()},
        {
          'title': 'Status',
          'value': event.kind == AlertKind.unreachable
              ? 'Unreachable / Down'
              : 'Reachable',
        },
      ],
    });
  }
  /*
  final isFailure =
      event.kind == AlertKind.newFailure || event.kind == AlertKind.stillFailing;
  if (isFailure && descriptionTemplate.trim().isNotEmpty && groups.isNotEmpty) {
    final copyMessages = <String>{
      for (final group in groups)
        formatTeamsAlertDescription(descriptionTemplate, group.summaryRow),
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
  */
  /*
  // Gene - Nov, 24, 2026: Append a "Copy message" Action.ShowCard button on failure cards so Teams users can select and copy the alert description for other groups/emails.
  final isFailure =
      event.kind == AlertKind.newFailure || event.kind == AlertKind.stillFailing;
  final copyMessages = <String>{
    if (isFailure && descriptionTemplate.trim().isNotEmpty && groups.isNotEmpty)
      for (final group in groups)
        formatTeamsAlertDescription(descriptionTemplate, group.summaryRow),
  }..removeWhere((m) => m.isEmpty);
  */
  /*
  // Gene - Nov, 30, 2026: Resolve Teams alert description per App's matching Rule (honoring per-rule on/off toggle and custom template with global fallback).
  final isFailure =
      event.kind == AlertKind.newFailure || event.kind == AlertKind.stillFailing;
  final copyMessages = <String>{};
  if (isFailure && groups.isNotEmpty) {
    for (final group in groups) {
      final effectiveRule = _ruleForApp(event, group.key);
      final effectiveTemplate = effectiveRule != null
          ? effectiveRule.resolveTeamsAlertDescription(descriptionTemplate)
          : descriptionTemplate.trim();
      if (effectiveTemplate.isEmpty) continue;
      final formatted = formatTeamsAlertDescription(
        effectiveTemplate,
        group.summaryRow,
      );
      if (formatted.isNotEmpty) {
        copyMessages.add(formatted);
      }
    }
  }
  */
  // Gene - Dec, 8, 2026: use extractTeamsAlertDescriptions so card text matches sent history
  final copyMessages = extractTeamsAlertDescriptions(
    event,
    descriptionTemplate: descriptionTemplate,
  );

  if (copyMessages.isNotEmpty) {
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

  final actions = <Map<String, Object?>>[
    {'type': 'Action.OpenUrl', 'title': 'Open monitor', 'url': monitorUrl},
    if (copyMessages.isNotEmpty)
      buildTeamsCopyMessageAction(copyMessages.join('\n')),
  ];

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
          'actions': actions,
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
