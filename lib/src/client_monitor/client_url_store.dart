import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/client_endpoint.dart';

/// Persists the list of configured [ClientEndpoint]s to SharedPreferences.
class ClientUrlStore {
  static const key = 'client_monitor.urls';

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
