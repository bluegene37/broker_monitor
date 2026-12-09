// Gene - Dec, 9, 2026: all-in-one config export and import helpers omitting secret webhook URLs
import 'dart:convert';

import '../models/client_endpoint.dart';
import '../models/settings.dart';
import '../models/teams_webhook.dart';
import '../rules/rule.dart';

const int appConfigBackupVersion = 1;
const String appConfigBackupKind = 'broker_monitor_config';

/// Snapshot of Settings, Rules, and Client URLs exported to or loaded from JSON.
class AppConfigBackup {
  const AppConfigBackup({
    required this.settings,
    required this.rules,
    required this.clientUrls,
    this.exportedAt,
  });

  final Settings settings;
  final List<Rule> rules;
  final List<ClientEndpoint> clientUrls;
  final DateTime? exportedAt;
}

String _stripUrlUserInfo(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri != null && uri.userInfo.isNotEmpty) {
    return uri.replace(userInfo: '').toString();
  }
  return trimmed;
}

/// Encodes Settings, Rules, and Client URLs into a single JSON backup without secrets.
String encodeAppConfigBackup({
  required Settings settings,
  required List<Rule> rules,
  required List<ClientEndpoint> clientUrls,
  DateTime? exportedAt,
}) {
  final settingsMap = Map<String, Object?>.of(settings.toMap());
  settingsMap.remove('teamsWebhookUrl');
  settingsMap['monitorUrl'] = _stripUrlUserInfo(settings.monitorUrl);
  settingsMap['secondaryMonitorUrl'] =
      _stripUrlUserInfo(settings.secondaryMonitorUrl);
  settingsMap['teamsWebhooks'] = [
    for (final w in settings.effectiveWebhooks)
      {
        'id': w.id,
        'name': w.name,
        'isEnabled': w.isEnabled,
      },
  ];

  final sanitizedClientUrls = [
    for (final endpoint in clientUrls)
      endpoint.copyWith(url: _stripUrlUserInfo(endpoint.url)).toJson(),
  ];

  return const JsonEncoder.withIndent('  ').convert({
    'kind': appConfigBackupKind,
    'version': appConfigBackupVersion,
    'exportedAt':
        (exportedAt ?? DateTime.now().toUtc()).toUtc().toIso8601String(),
    'secretsOmitted': const ['teamsWebhookUrl', 'teamsWebhooks[].url'],
    'settings': settingsMap,
    'rules': [for (final r in rules) r.toJson()],
    'clientUrls': sanitizedClientUrls,
  });
}

/// Decodes and validates an all-in-one config backup JSON string.
AppConfigBackup decodeAppConfigBackup(String text) {
  final Object? decoded = jsonDecode(text);
  if (decoded is! Map) {
    throw const FormatException('top level is not an object');
  }

  final kind = decoded['kind'];
  if (kind != null && kind != appConfigBackupKind) {
    throw const FormatException('not a Broker Monitor config backup');
  }
  if (kind == null && !decoded.containsKey('settings')) {
    throw const FormatException('not a Broker Monitor config backup');
  }

  final version = decoded['version'];
  if (version is! int || version < 1 || version > appConfigBackupVersion) {
    throw FormatException('unsupported config version $version');
  }

  final rawSettings = decoded['settings'];
  if (rawSettings is! Map) {
    throw const FormatException('"settings" object is missing');
  }
  final settings = Settings.fromMap(rawSettings.cast<String, Object?>());

  final rawRules = decoded['rules'];
  if (rawRules is! List) {
    throw const FormatException('"rules" list is missing');
  }
  final rules = <Rule>[
    for (final item in rawRules)
      if (item is Map)
        Rule.fromJson(item.cast<String, Object?>())
      else
        throw const FormatException('rule is not an object'),
  ];

  final rawClientUrls = decoded['clientUrls'];
  if (rawClientUrls is! List) {
    throw const FormatException('"clientUrls" list is missing');
  }
  final seenUrls = <String>{};
  final clientUrls = <ClientEndpoint>[];
  for (final item in rawClientUrls) {
    if (item is! Map) {
      throw const FormatException('client URL entry is not an object');
    }
    final endpoint = ClientEndpoint.fromJson(item.cast<String, Object?>());
    final trimmedUrl = endpoint.url.trim();
    if (trimmedUrl.isEmpty) continue;
    if (seenUrls.add(trimmedUrl.toLowerCase())) {
      clientUrls.add(endpoint.copyWith(url: trimmedUrl));
    }
  }

  final rawExportedAt = decoded['exportedAt'];
  final exportedAt = rawExportedAt is String
      ? DateTime.tryParse(rawExportedAt.trim())
      : null;

  return AppConfigBackup(
    settings: settings,
    rules: List.unmodifiable(rules),
    clientUrls: List.unmodifiable(clientUrls),
    exportedAt: exportedAt,
  );
}

/// Restores matching local Teams webhook URLs when an imported backup omits secrets.
({Settings settings, List<TeamsWebhook> missingUrlWebhooks})
    mergeImportedSettingsWithLocalWebhooks({
  required Settings imported,
  required Settings current,
}) {
  final localById = <String, TeamsWebhook>{};
  final localByLowerName = <String, TeamsWebhook>{};
  for (final w in current.effectiveWebhooks) {
    if (w.url.trim().isEmpty) continue;
    localById[w.id] = w;
    final lowerName = w.name.trim().toLowerCase();
    if (lowerName.isNotEmpty) {
      localByLowerName.putIfAbsent(lowerName, () => w);
    }
  }

  final merged = <TeamsWebhook>[];
  final missingUrlWebhooks = <TeamsWebhook>[];
  for (final w in imported.effectiveWebhooks) {
    if (w.url.trim().isNotEmpty) {
      merged.add(w);
      continue;
    }
    final lowerName = w.name.trim().toLowerCase();
    final matched = localById[w.id] ??
        (lowerName.isNotEmpty ? localByLowerName[lowerName] : null);
    if (matched != null) {
      merged.add(w.copyWith(url: matched.url));
    } else {
      merged.add(w);
      missingUrlWebhooks.add(w);
    }
  }

  final legacyUrl = merged
      .firstWhere(
        (w) => w.url.trim().isNotEmpty,
        orElse: () => const TeamsWebhook(id: '', url: ''),
      )
      .url;

  return (
    settings: imported.copyWith(
      teamsWebhooks: List.unmodifiable(merged),
      teamsWebhookUrl: legacyUrl,
    ),
    missingUrlWebhooks: List.unmodifiable(missingUrlWebhooks),
  );
}
