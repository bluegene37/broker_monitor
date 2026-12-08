// Gene - Dec, 8, 2026: track alert descriptions sent to Teams so users can copy them from the dashboard
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SentTeamsSource { broker, clientUrl }

/// A Teams alert description that was actually delivered to one or more chats.
class SentTeamsAlert {
  const SentTeamsAlert({
    required this.id,
    required this.source,
    required this.title,
    required this.message,
    required this.sentAt,
    this.targets = const [],
  });

  final String id;
  final SentTeamsSource source;
  final String title;
  final String message;
  final DateTime sentAt;
  final List<String> targets;

  SentTeamsAlert copyWith({List<String>? targets}) => SentTeamsAlert(
        id: id,
        source: source,
        title: title,
        message: message,
        sentAt: sentAt,
        targets: targets ?? this.targets,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'source': source.name,
        'title': title,
        'message': message,
        'sentAt': sentAt.toIso8601String(),
        'targets': targets,
      };

  static SentTeamsAlert? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final rawId = raw['id'];
    final rawSource = raw['source'];
    final rawTitle = raw['title'];
    final rawMessage = raw['message'];
    final rawSentAt = raw['sentAt'];
    if (rawId is! String ||
        rawSource is! String ||
        rawMessage is! String ||
        rawSentAt is! String) {
      return null;
    }
    final id = rawId.trim();
    final sourceName = rawSource.trim();
    final title = rawTitle is String ? rawTitle.trim() : '';
    final message = rawMessage.trim();
    final sentAt = DateTime.tryParse(rawSentAt.trim());
    if (id.isEmpty || message.isEmpty || sentAt == null) return null;

    SentTeamsSource? source;
    for (final value in SentTeamsSource.values) {
      if (value.name == sourceName) {
        source = value;
        break;
      }
    }
    if (source == null) return null;

    final rawTargets = raw['targets'];
    final targets = <String>[];
    if (rawTargets is List) {
      for (final entry in rawTargets) {
        if (entry is String && entry.trim().isNotEmpty) {
          targets.add(entry.trim());
        }
      }
    }

    return SentTeamsAlert(
      id: id,
      source: source,
      title: title,
      message: message,
      sentAt: sentAt,
      targets: List.unmodifiable(targets),
    );
  }
}

/// Shared rolling history of alert descriptions delivered to Microsoft Teams.
class SentTeamsAlertHistory extends ChangeNotifier {
  static const String storageKey = 'broker_monitor.sentTeamsAlerts';
  static const int maxEntries = 30;

  List<SentTeamsAlert> _items = const [];
  bool _loaded = false;
  bool _disposed = false;

  List<SentTeamsAlert> get items => _items;
  bool get isDisposed => _disposed;

  Future<void> load() async {
    if (_loaded || _disposed) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.trim().isEmpty || _disposed) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;

      final loaded = <SentTeamsAlert>[];
      for (final entry in decoded) {
        final parsed = SentTeamsAlert.fromJson(entry);
        if (parsed != null) {
          loaded.add(parsed);
        }
      }
      if (loaded.isEmpty || _disposed) return;

      // Keep newer in-memory entries first if any arrived while loading.
      final seenIds = {for (final item in _items) item.id};
      final merged = <SentTeamsAlert>[
        ..._items,
        for (final item in loaded)
          if (seenIds.add(item.id)) item,
      ];
      _items = List.unmodifiable(merged.take(maxEntries).toList());
      if (!_disposed) {
        notifyListeners();
      }
    } catch (_) {
      // Ignore corrupt or unavailable local storage.
    }
  }

  void record(SentTeamsAlert alert) {
    if (_disposed || alert.message.trim().isEmpty) return;
    final next = <SentTeamsAlert>[
      alert,
      for (final existing in _items)
        if (existing.id != alert.id) existing,
    ];
    _items = List.unmodifiable(next.take(maxEntries).toList());
    notifyListeners();
    unawaited(_save());
  }

  void appendTarget(String id, String target) {
    final trimmed = target.trim();
    if (_disposed || trimmed.isEmpty) return;
    final idx = _items.indexWhere((item) => item.id == id);
    if (idx < 0) return;
    final current = _items[idx];
    if (current.targets.contains(trimmed)) return;

    final updated = current.copyWith(
      targets: List.unmodifiable([...current.targets, trimmed]),
    );
    final next = List<SentTeamsAlert>.of(_items);
    next[idx] = updated;
    _items = List.unmodifiable(next);
    notifyListeners();
    unawaited(_save());
  }

  Future<void> clear() async {
    if (_disposed) return;
    _items = const [];
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(storageKey);
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode([for (final item in _items) item.toJson()]);
      await prefs.setString(storageKey, encoded);
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
