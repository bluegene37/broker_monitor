import '../models/client_endpoint.dart';
// Gene - Nov, 24, 2026: Imported Settings and Teams copy-action helper for customizable Client URL alert descriptions and Teams "Copy message" button.
import '../models/settings.dart';
import '../notify/teams_notifier.dart';

// Gene - Nov, 24, 2026: Expand copy-paste description placeholders ({appname}, {app}, {client}, {url}, {status}, {server}) for a client URL check result.
String formatClientTeamsAlertDescription(
  String template,
  ClientCheckResult result,
) {
  final trimmed = template.trim();
  if (trimmed.isEmpty) return '';
  final clientName = result.subdomain.trim().isNotEmpty
      ? result.subdomain.trim()
      : result.url.trim();
  final statusText = result.isUp
      ? 'Online (HTTP ${result.statusCode ?? 200})'
      : (result.error ??
          (result.statusCode != null ? 'HTTP ${result.statusCode}' : 'Unreachable'));
  final host = Uri.tryParse(result.url)?.host ?? '';
  return trimmed
      .replaceAll(
        RegExp(r'\{appname\}|\{app\}|\{client\}', caseSensitive: false),
        clientName,
      )
      .replaceAll(RegExp(r'\{url\}', caseSensitive: false), result.url.trim())
      .replaceAll(RegExp(r'\{status\}', caseSensitive: false), statusText)
      .replaceAll(RegExp(r'\{server\}', caseSensitive: false), host)
      .replaceAll(RegExp(r'\{program\}', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s{2,}'), ' ')
      .trim();
}

/*
/// Builds Microsoft Teams Adaptive Cards for client endpoint down and recovery events.
Map<String, Object?> buildClientTeamsCard({
  required ClientCheckResult result,
  required bool isRecovery,
  required DateTime timestamp,
}) {
  final title = isRecovery
      ? 'Client Recovered: ${result.subdomain}'
      : 'Client Down: ${result.subdomain}';
  final colour = isRecovery ? 'Good' : 'Attention';

  String two(int n) => n.toString().padLeft(2, '0');
  final timeStr =
      '${timestamp.year}-${two(timestamp.month)}-${two(timestamp.day)} '
      '${two(timestamp.hour)}:${two(timestamp.minute)}:${two(timestamp.second)}';

  final facts = <Map<String, String>>[
    {'title': 'Client', 'value': result.subdomain},
    {'title': 'URL', 'value': result.url},
    {
      'title': 'Status',
      'value': isRecovery
          ? 'Online (HTTP ${result.statusCode ?? 200})'
          : (result.error ?? 'Unreachable'),
    },
    {'title': 'Response Time', 'value': '${result.latencyMs} ms'},
  ];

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
      'text': timeStr,
      'isSubtle': true,
      'spacing': 'None',
    },
    {
      'type': 'FactSet',
      'separator': true,
      'facts': facts,
    },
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
          'actions': [
            {
              'type': 'Action.OpenUrl',
              'title': 'Open ${result.subdomain}',
              'url': result.url,
            },
          ],
        },
      },
    ],
  };
}
*/
// Gene - Nov, 24, 2026: Added customizable check-app description and "Copy message" Action.ShowCard to URL Monitor Teams down cards.
Map<String, Object?> buildClientTeamsCard({
  required ClientCheckResult result,
  required bool isRecovery,
  required DateTime timestamp,
  String descriptionTemplate = Settings.defaultTeamsAlertDescription,
}) {
  final title = isRecovery
      ? 'Client Recovered: ${result.subdomain}'
      : 'Client Down: ${result.subdomain}';
  final colour = isRecovery ? 'Good' : 'Attention';

  String two(int n) => n.toString().padLeft(2, '0');
  final timeStr =
      '${timestamp.year}-${two(timestamp.month)}-${two(timestamp.day)} '
      '${two(timestamp.hour)}:${two(timestamp.minute)}:${two(timestamp.second)}';

  final facts = <Map<String, String>>[
    {'title': 'Client', 'value': result.subdomain},
    {'title': 'URL', 'value': result.url},
    {
      'title': 'Status',
      'value': isRecovery
          ? 'Online (HTTP ${result.statusCode ?? 200})'
          : (result.error ?? 'Unreachable'),
    },
    {'title': 'Response Time', 'value': '${result.latencyMs} ms'},
  ];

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
      'text': timeStr,
      'isSubtle': true,
      'spacing': 'None',
    },
    {
      'type': 'FactSet',
      'separator': true,
      'facts': facts,
    },
  ];

  final copyMessage = (!isRecovery && descriptionTemplate.trim().isNotEmpty)
      ? formatClientTeamsAlertDescription(descriptionTemplate, result)
      : '';
  if (copyMessage.isNotEmpty) {
    body.add({
      'type': 'TextBlock',
      'text': copyMessage,
      'wrap': true,
      'separator': true,
    });
  }

  final actions = <Map<String, Object?>>[
    {
      'type': 'Action.OpenUrl',
      'title': 'Open ${result.subdomain}',
      'url': result.url,
    },
    if (copyMessage.isNotEmpty) buildTeamsCopyMessageAction(copyMessage),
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
