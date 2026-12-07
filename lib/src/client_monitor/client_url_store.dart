import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/client_endpoint.dart';

/// Persists the list of configured [ClientEndpoint]s to SharedPreferences.
class ClientUrlStore {
  static const key = 'client_monitor.urls';

  // Gene - Dec, 8, 2026: keep default client URL list empty for public distribution
  static const defaultUrls = <String>[];

/*
  /// Parses multiline text where each line contains a URL.
  ///
  /// Lines starting with `#` or `//` and blank lines are ignored.
  /// Missing schemes automatically default to `https://`.
  static List<ClientEndpoint> parseMultiline(String text) {
    final lines = text.split('\n');
    final endpoints = <ClientEndpoint>[];
    final seenUrls = <String>{};

    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) {
        continue;
      }

      String url = line;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'https://$url';
      }

      if (seenUrls.add(url.toLowerCase())) {
        endpoints.add(ClientEndpoint(url: url));
      }
    }
    return endpoints;
  }

  /// Converts a list of endpoints back to a multiline string for editing.
  static String toMultiline(List<ClientEndpoint> endpoints) =>
      endpoints.map((e) => e.url).join('\n');

  // Gene - Nov, 12, 2026: Added mergeMultiline so editing URLs in multiline view preserves existing isEnabled states and custom subdomains instead of resetting paused endpoints to enabled.
  static List<ClientEndpoint> mergeMultiline(
    String text,
    List<ClientEndpoint> existing,
  ) {
    final byLowerUrl = <String, ClientEndpoint>{
      for (final e in existing) e.url.trim().toLowerCase(): e,
    };
    final parsed = parseMultiline(text);
    return [
      for (final p in parsed)
        if (byLowerUrl[p.url.trim().toLowerCase()] case final prev?)
          prev.copyWith(url: p.url)
        else
          p,
    ];
  }
*/
  // Gene - Dec, 2, 2026: Support optional "url | Alias1, Alias2" lines in multiline parse, format, and merge helpers.
  static List<({ClientEndpoint endpoint, bool hasExplicitAliases})>
      _parseMultilineDetailed(String text) {
    final lines = text.split('\n');
    final parsed = <({ClientEndpoint endpoint, bool hasExplicitAliases})>[];
    final seenUrls = <String>{};

    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) {
        continue;
      }

      final pipeIndex = line.indexOf('|');
      final bool hasExplicitAliases;
      String urlPart;
      final List<String> aliases;
      if (pipeIndex >= 0) {
        urlPart = line.substring(0, pipeIndex).trim();
        aliases = ClientEndpoint.parseAliasText(line.substring(pipeIndex + 1));
        hasExplicitAliases = true;
      } else {
        urlPart = line;
        aliases = const <String>[];
        hasExplicitAliases = false;
      }

      if (urlPart.isEmpty) continue;
      if (!urlPart.startsWith('http://') && !urlPart.startsWith('https://')) {
        urlPart = 'https://$urlPart';
      }

      if (seenUrls.add(urlPart.toLowerCase())) {
        parsed.add((
          endpoint: ClientEndpoint(url: urlPart, brokerAppAliases: aliases),
          hasExplicitAliases: hasExplicitAliases,
        ));
      }
    }
    return parsed;
  }

  /// Parses multiline text where each line contains a URL and optional
  /// `| Alias1, Alias2` broker App names.
  static List<ClientEndpoint> parseMultiline(String text) => [
        for (final p in _parseMultilineDetailed(text)) p.endpoint,
      ];

  /// Converts endpoints to multiline text, appending `| Alias1, Alias2` when aliases exist.
  static String toMultiline(List<ClientEndpoint> endpoints) => endpoints
      .map(
        (e) => e.brokerAppAliases.isEmpty
            ? e.url
            : '${e.url} | ${e.brokerAppAliases.join(', ')}',
      )
      .join('\n');

  static List<ClientEndpoint> mergeMultiline(
    String text,
    List<ClientEndpoint> existing, {
    bool preserveAliasesWhenOmitted = true,
  }) {
    final byLowerUrl = <String, ClientEndpoint>{
      for (final e in existing) e.url.trim().toLowerCase(): e,
    };
    final parsed = _parseMultilineDetailed(text);
    return [
      for (final p in parsed)
        if (byLowerUrl[p.endpoint.url.trim().toLowerCase()] case final prev?)
          prev.copyWith(
            url: p.endpoint.url,
            brokerAppAliases:
                (p.hasExplicitAliases || !preserveAliasesWhenOmitted)
                    ? p.endpoint.brokerAppAliases
                    : prev.brokerAppAliases,
          )
        else
          p.endpoint,
    ];
  }

  // Gene - Nov, 12, 2026: Added JSON export/import serialization helpers for full-fidelity URL list backup (preserving enabled/paused state).
  static String encodeEndpointsJson(List<ClientEndpoint> endpoints) =>
      const JsonEncoder.withIndent('  ')
          .convert([for (final e in endpoints) e.toJson()]);

  static List<ClientEndpoint> decodeImportContent(
    String content, {
    List<ClientEndpoint> existing = const [],
  }) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        final seen = <String>{};
        final list = <ClientEndpoint>[];
        for (final item in decoded) {
          if (item is Map) {
            final ep = ClientEndpoint.fromJson(item.cast<String, Object?>());
            if (ep.url.trim().isNotEmpty && seen.add(ep.url.toLowerCase())) {
              list.add(ep);
            }
          } else if (item is String && item.trim().isNotEmpty) {
            for (final ep in mergeMultiline(item, existing)) {
              if (seen.add(ep.url.toLowerCase())) list.add(ep);
            }
          }
        }
        return list;
      }
      throw const FormatException('Expected a JSON array of client endpoints.');
    }
    return mergeMultiline(trimmed, existing);
  }

  /// Loads endpoints from storage.
  Future<List<ClientEndpoint>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(key);
    if (text == null || text.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(text);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) ClientEndpoint.fromJson(item.cast<String, Object?>()),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Saves endpoints to storage.
  Future<void> save(List<ClientEndpoint> endpoints) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode([for (final e in endpoints) e.toJson()]);
    await prefs.setString(key, data);
  }
}
