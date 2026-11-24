/// Represents a client web application endpoint to be monitored.
class ClientEndpoint {
  ClientEndpoint({
    required this.url,
    String? subdomain,
    this.isEnabled = true,
  }) : subdomain = (subdomain != null && subdomain.trim().isNotEmpty)
            ? subdomain.trim()
            : extractSubdomain(url);

  final String url;
  final String subdomain;
  final bool isEnabled;

  /// Extracts the subdomain or primary client name from a URL.
  ///
  /// Examples:
  /// - `https://allstate.myflo.com.au/` -> `allstate`
  /// - `https://allaspects.myflo.com.au/` -> `allaspects`
  /// - `https://austfumi.myflo.com.au/` -> `austfumi`
  /// - `https://www.example.com` -> `example`
  static String extractSubdomain(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';

    var parsed = Uri.tryParse(trimmed);
    if (parsed == null || !parsed.hasScheme) {
      parsed = Uri.tryParse('https://$trimmed');
    }

    final host = parsed?.host.toLowerCase() ?? '';
    if (host.isEmpty) return trimmed;

    final parts = host.split('.');
    if (parts.length >= 3) {
      if (parts.first == 'www' && parts.length > 3) {
        return parts[1];
      }
      return parts.first;
    } else if (parts.length == 2) {
      return parts.first;
    }
    return host;
  }

  // Gene - Nov, 24, 2026: Added helpers and matchForApp to resolve a broker App name to its configured ClientEndpoint without false substring collisions.
  static String _normalizeAppToken(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static String _hostOf(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    var parsed = Uri.tryParse(trimmed);
    if (parsed == null || !parsed.hasScheme) {
      parsed = Uri.tryParse('https://$trimmed');
    }
    return parsed?.host.toLowerCase() ?? '';
  }

  static ClientEndpoint? matchForApp(
    String appName,
    Iterable<ClientEndpoint> endpoints,
  ) {
    final trimmed = appName.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    final compact = _normalizeAppToken(trimmed);
    final ordered = [
      ...endpoints.where((e) => e.isEnabled),
      ...endpoints.where((e) => !e.isEnabled),
    ];

    for (final endpoint in ordered) {
      final sub = endpoint.subdomain.trim().toLowerCase();
      final extracted = extractSubdomain(endpoint.url).toLowerCase();
      if (lower == sub ||
          lower == extracted ||
          (lower.contains('.') &&
              (lower == _hostOf(endpoint.url) ||
                  extractSubdomain(trimmed).toLowerCase() == sub))) {
        return endpoint;
      }
    }

    if (compact.isNotEmpty) {
      for (final endpoint in ordered) {
        final subCompact = _normalizeAppToken(endpoint.subdomain);
        final extractedCompact = _normalizeAppToken(extractSubdomain(endpoint.url));
        if (compact == subCompact || compact == extractedCompact) {
          return endpoint;
        }
      }
    }
    return null;
  }

  ClientEndpoint copyWith({
    String? url,
    String? subdomain,
    bool? isEnabled,
  }) {
    return ClientEndpoint(
      url: url ?? this.url,
      subdomain: subdomain ?? this.subdomain,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, Object?> toJson() => {
        'url': url,
        'subdomain': subdomain,
        'isEnabled': isEnabled,
      };

  factory ClientEndpoint.fromJson(Map<String, Object?> json) {
    final url = json['url'] as String? ?? '';
    final subdomain = json['subdomain'] as String?;
    final isEnabled = json['isEnabled'] as bool? ?? true;
    return ClientEndpoint(
      url: url,
      subdomain: subdomain,
      isEnabled: isEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClientEndpoint &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          subdomain == other.subdomain &&
          isEnabled == other.isEnabled;

  @override
  int get hashCode => Object.hash(url, subdomain, isEnabled);

  @override
  String toString() => 'ClientEndpoint($subdomain: $url, enabled: $isEnabled)';
}

/// The result of an HTTP health check on a [ClientEndpoint].
class ClientCheckResult {
  /*
  const ClientCheckResult({
    required this.endpoint,
    required this.isUp,
    required this.latencyMs,
    required this.checkedAt,
    this.statusCode,
    this.error,
  });
  */
  // Gene - Nov, 12, 2026: Added isNetworkError flag to distinguish local socket/DNS/timeout drops from genuine remote HTTP 4xx/5xx server errors.
  const ClientCheckResult({
    required this.endpoint,
    required this.isUp,
    required this.latencyMs,
    required this.checkedAt,
    this.statusCode,
    this.error,
    this.isNetworkError = false,
  });

  final ClientEndpoint endpoint;
  final bool isUp;
  final int? statusCode;
  final int latencyMs;
  final String? error;
  final DateTime checkedAt;

  /// True when the check failed at the transport/DNS/socket layer without receiving an HTTP response.
  final bool isNetworkError;

  String get subdomain => endpoint.subdomain;
  String get url => endpoint.url;

  @override
  String toString() =>
      'ClientCheckResult($subdomain: ${isUp ? "UP" : "DOWN"}, status: $statusCode, ${latencyMs}ms, networkErr: $isNetworkError, error: $error)';
}
