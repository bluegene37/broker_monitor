import '../models/client_endpoint.dart';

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
