import 'dart:math';

/// Represents a Microsoft Teams incoming webhook endpoint with an enable/disable toggle.
class TeamsWebhook {
  const TeamsWebhook({
    required this.id,
    this.name = '',
    required this.url,
    this.isEnabled = true,
  });

  /// Unique identifier for this webhook entry.
  final String id;

  /// Optional display name or chat title (e.g. "Operations", "Dev Alerts").
  final String name;

  /// The webhook URL provided by Microsoft Teams Workflows or Incoming Webhooks.
  final String url;

  /// Whether alerts should be delivered to this webhook.
  final bool isEnabled;

  /// Display title for UI and logs: returns [name] if non-empty, otherwise
  /// a cleaned host/URL representation, or "Unnamed Chat".
  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    if (url.trim().isNotEmpty) {
      final uri = Uri.tryParse(url.trim());
      if (uri != null && uri.host.isNotEmpty) {
        return uri.host;
      }
      return url.length > 30 ? '${url.substring(0, 30)}...' : url;
    }
    return 'Unnamed Chat';
  }

  TeamsWebhook copyWith({
    String? id,
    String? name,
    String? url,
    bool? isEnabled,
  }) {
    return TeamsWebhook(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'url': url,
        'isEnabled': isEnabled,
      };

  factory TeamsWebhook.fromJson(Map<String, Object?> json) => TeamsWebhook(
        id: json['id'] as String? ?? newId(),
        name: json['name'] as String? ?? '',
        url: json['url'] as String? ?? '',
        isEnabled: json['isEnabled'] as bool? ?? true,
      );

  static final _random = Random();

  /// Generates a random unique ID.
  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(1 << 30).toRadixString(36)}';
}
