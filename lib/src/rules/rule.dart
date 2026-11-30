import 'dart:math';

enum RuleKind { alert, ignore }

enum Severity { critical, warning, info }

enum RuleField {
  table('Table'),
  app('App'),
  program('Program'),
  server('Server'),
  time('Time'),
  status('Status'),
  elapse('Elapse'),
  // Gene - Nov, 19, 2026: Added distinctPrograms per-App aggregate field so rules can distinguish repeated single-program failures from multi-program broker failures.
  distinctPrograms('Distinct programs (App)'),
  // Gene - Nov, 19, 2026: Added distinctApps aggregate field so rules can detect multiple distinct Apps failing concurrently (even when elapse != 0).
  distinctApps('Distinct apps'),
  // Gene - Nov, 19, 2026: Added appCount aggregate field so rules can match when a repeated App name exceeds a threshold count.
  appCount('App count (repeated)');

  const RuleField(this.label);

  final String label;

  /*
  bool get isNumeric => this == RuleField.elapse;
  */
  /*
  // Gene - Nov, 19, 2026: Treat distinctPrograms as a numeric field so numeric comparison operators apply.
  bool get isNumeric =>
      this == RuleField.elapse || this == RuleField.distinctPrograms;
  */
  /*
  // Gene - Nov, 19, 2026: Treat distinctPrograms and distinctApps as numeric fields so numeric comparison operators apply.
  bool get isNumeric =>
      this == RuleField.elapse ||
      this == RuleField.distinctPrograms ||
      this == RuleField.distinctApps;

  // Gene - Nov, 19, 2026: True for rule fields evaluated across Phase-1-matching rows rather than a single row in isolation.
  bool get isAggregate =>
      this == RuleField.distinctPrograms || this == RuleField.distinctApps;
  */
  // Gene - Nov, 19, 2026: Include appCount in numeric and aggregate rule field classifications.
  bool get isNumeric =>
      this == RuleField.elapse ||
      this == RuleField.distinctPrograms ||
      this == RuleField.distinctApps ||
      this == RuleField.appCount;

  // Gene - Nov, 19, 2026: True for rule fields evaluated across Phase-1-matching rows rather than a single row in isolation.
  bool get isAggregate =>
      this == RuleField.distinctPrograms ||
      this == RuleField.distinctApps ||
      this == RuleField.appCount;
}

enum ConditionOp {
  contains('contains', false),
  notContains('does not contain', false),
  equals('equals', false),
  notEquals('does not equal', false),
  startsWith('starts with', false),
  regex('matches regex', false),
  lessOrEqual('is at or below', true),
  less('is below', true),
  equalTo('is exactly', true),
  greaterOrEqual('is at or above', true),
  greater('is above', true),
  isEmpty('is empty / not a number', true);

  const ConditionOp(this.label, this.numeric);

  final String label;
  final bool numeric;

  /// Operators that make sense for [field].
  static List<ConditionOp> forField(RuleField field) =>
      values.where((o) => o.numeric == field.isNumeric).toList();
}

/// One field/operator/value test. All conditions of a rule must match.
class Condition {
  const Condition({required this.field, required this.op, this.value = ''});

  final RuleField field;
  final ConditionOp op;
  final String value;

  Condition copyWith({RuleField? field, ConditionOp? op, String? value}) =>
      Condition(field: field ?? this.field, op: op ?? this.op, value: value ?? this.value);

  String describe() {
    if (op == ConditionOp.isEmpty) return '${field.label} ${op.label}';
    final shown = field.isNumeric ? value.trim() : "'$value'";
    return '${field.label} ${op.label} $shown';
  }

  /// Null when the condition can be evaluated, else a short reason.
  String? get validationError {
    if (op.numeric != field.isNumeric) return 'operator does not fit field';
    if (op == ConditionOp.isEmpty) return null;
    if (field.isNumeric) {
      return int.tryParse(value.trim()) == null ? 'needs a number' : null;
    }
    if (op == ConditionOp.regex) {
      try {
        RegExp(value);
      } on FormatException catch (e) {
        return 'bad regex: ${e.message}';
      }
    }
    return null;
  }

  // Gene - Nov, 24, 2026: Non-blocking validation warning and suggested fix for common silent rule-matching typos (e.g. "fails" vs "fail").
  /// Non-blocking hint when a valid condition is likely to miss broker rows.
  String? get validationWarning {
    if (validationError != null || op == ConditionOp.isEmpty || field.isNumeric) {
      return null;
    }
    final trimmed = value.trim();
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty &&
        (op == ConditionOp.contains || op == ConditionOp.startsWith)) {
      return 'Empty value matches every row.';
    }
    if (field == RuleField.status && op != ConditionOp.regex && lower.isNotEmpty) {
      if (lower.startsWith('fail') && lower != 'fail' && lower != 'failed') {
        return 'Broker status is usually "FAIL" or "FAILED" — "$trimmed" will not match. Use "fail".';
      }
      if (op == ConditionOp.equals && lower == 'fail') {
        return 'WebBrokerMonitorV2 uses "FAILED", not "FAIL". Use "contains fail" to match both.';
      }
      if (op == ConditionOp.equals && lower == 'failed') {
        return 'Older broker pages use "FAIL", not "FAILED". Use "contains fail" to match both.';
      }
      // Gene - Nov, 25, 2026: Warn when status uses space-separated "in progress" instead of WebBrokerMonitorV2 "IN_PROGRESS".
      if (lower == 'in progress') {
        return 'WebBrokerMonitorV2 uses "IN_PROGRESS" (with underscore), not "$trimmed".';
      }
    }
    if (field == RuleField.table && op != ConditionOp.regex && lower == 'fails') {
      return 'Table titles contain "failed" (e.g. "Last hour Failed requests"), not "fails".';
    }
    return null;
  }

  /// Suggested replacement when [validationWarning] has an obvious fix.
  Condition? get suggestedFix {
    if (validationWarning == null) return null;
    final lower = value.trim().toLowerCase();
    if (field == RuleField.status && op != ConditionOp.regex) {
      if (lower.startsWith('fail') && lower != 'fail' && lower != 'failed') {
        final nextOp = (op == ConditionOp.notContains || op == ConditionOp.notEquals)
            ? ConditionOp.notContains
            : ConditionOp.contains;
        return Condition(field: RuleField.status, op: nextOp, value: 'fail');
      }
      if (op == ConditionOp.equals && (lower == 'fail' || lower == 'failed')) {
        return const Condition(
          field: RuleField.status,
          op: ConditionOp.contains,
          value: 'fail',
        );
      }
      // Gene - Nov, 25, 2026: Suggest "IN_PROGRESS" when user types space-separated "in progress".
      if (lower == 'in progress') {
        return copyWith(value: 'IN_PROGRESS');
      }
    }
    if (field == RuleField.table && op != ConditionOp.regex && lower == 'fails') {
      return copyWith(value: 'failed');
    }
    return null;
  }

  Map<String, Object?> toJson() => {'field': field.name, 'op': op.name, 'value': value};

  static Condition fromJson(Map<String, Object?> json) => Condition(
        field: _enumByName(RuleField.values, json['field'], 'field'),
        op: _enumByName(ConditionOp.values, json['op'], 'op'),
        value: json['value'] as String? ?? '',
      );
}

class Rule {
  /*
  const Rule({
    required this.id,
    required this.name,
    this.enabled = true,
    this.kind = RuleKind.alert,
    this.conditions = const [],
    this.severity = Severity.critical,
    this.desktop = true,
    this.sound = true,
    this.teams = true,
    this.cooldownMinutes,
  });

  final String id;
  final String name;
  final bool enabled;
  final RuleKind kind;
  final List<Condition> conditions;
  final Severity severity;
  final bool desktop;
  final bool sound;
  final bool teams;

  /// Null means "use the global cooldown".
  final int? cooldownMinutes;

  Duration? get cooldown =>
      cooldownMinutes == null ? null : Duration(minutes: cooldownMinutes!);

  String get summary =>
      conditions.isEmpty ? 'every row' : conditions.map((c) => c.describe()).join(' AND ');
  */
  /*
  // Gene - Nov, 24, 2026: Added optional checkClientUrlDown toggle so rules can require the matching App's Client URL to be down before alerting.
  const Rule({
    required this.id,
    required this.name,
    this.enabled = true,
    this.kind = RuleKind.alert,
    this.conditions = const [],
    this.severity = Severity.critical,
    this.desktop = true,
    this.sound = true,
    this.teams = true,
    this.cooldownMinutes,
    this.checkClientUrlDown = false,
  });

  final String id;
  final String name;
  final bool enabled;
  final RuleKind kind;
  final List<Condition> conditions;
  final Severity severity;
  final bool desktop;
  final bool sound;
  final bool teams;

  /// Null means "use the global cooldown".
  final int? cooldownMinutes;

  /// When true on an alert rule, verifies the matched App's Client URL is down
  /// before alerting (suppresses alert if the base URL responds OK).
  final bool checkClientUrlDown;

  Duration? get cooldown =>
      cooldownMinutes == null ? null : Duration(minutes: cooldownMinutes!);

  String get summary {
    final base =
        conditions.isEmpty ? 'every row' : conditions.map((c) => c.describe()).join(' AND ');
    return (kind == RuleKind.alert && checkClientUrlDown)
        ? '$base AND Client URL is down'
        : base;
  }

  String? get validationError {
    if (name.trim().isEmpty) return 'name is empty';
    for (var i = 0; i < conditions.length; i++) {
      final e = conditions[i].validationError;
      if (e != null) return 'condition ${i + 1}: $e';
    }
    return null;
  }
  */
  // Gene - Nov, 24, 2026: Added configurable clientUrlCheckCount (default 5) and clientUrlCheckIntervalSeconds (default 60) for follow-up Client Base URL verification checks.
  static const int defaultClientUrlCheckCount = 5;
  static const int defaultClientUrlCheckIntervalSeconds = 60;

  /*
  const Rule({
    required this.id,
    required this.name,
    this.enabled = true,
    this.kind = RuleKind.alert,
    this.conditions = const [],
    this.severity = Severity.critical,
    this.desktop = true,
    this.sound = true,
    this.teams = true,
    this.cooldownMinutes,
    this.checkClientUrlDown = false,
    this.clientUrlCheckCount = defaultClientUrlCheckCount,
    this.clientUrlCheckIntervalSeconds = defaultClientUrlCheckIntervalSeconds,
  });

  final String id;
  final String name;
  final bool enabled;
  final RuleKind kind;
  final List<Condition> conditions;
  final Severity severity;
  final bool desktop;
  final bool sound;
  final bool teams;

  /// Null means "use the global cooldown".
  final int? cooldownMinutes;

  /// When true on an alert rule, verifies the matched App's Client URL is down
  /// before alerting (suppresses alert if the base URL responds OK).
  final bool checkClientUrlDown;

  /// Number of Client URL checks to perform (1 immediate + follow-ups) when
  /// [checkClientUrlDown] is enabled (default 5).
  final int clientUrlCheckCount;

  /// Seconds between follow-up Client URL checks (default 60).
  final int clientUrlCheckIntervalSeconds;
  */
  // Gene - Nov, 30, 2026: Added per-rule teamsAlertDescriptionEnabled toggle and optional teamsAlertDescription template override.
  const Rule({
    required this.id,
    required this.name,
    this.enabled = true,
    this.kind = RuleKind.alert,
    this.conditions = const [],
    this.severity = Severity.critical,
    this.desktop = true,
    this.sound = true,
    this.teams = true,
    this.cooldownMinutes,
    this.checkClientUrlDown = false,
    this.clientUrlCheckCount = defaultClientUrlCheckCount,
    this.clientUrlCheckIntervalSeconds = defaultClientUrlCheckIntervalSeconds,
    this.teamsAlertDescriptionEnabled = true,
    this.teamsAlertDescription,
  });

  final String id;
  final String name;
  final bool enabled;
  final RuleKind kind;
  final List<Condition> conditions;
  final Severity severity;
  final bool desktop;
  final bool sound;
  final bool teams;

  /// Null means "use the global cooldown".
  final int? cooldownMinutes;

  /// When true on an alert rule, verifies the matched App's Client URL is down
  /// before alerting (suppresses alert if the base URL responds OK).
  final bool checkClientUrlDown;

  /// Number of Client URL checks to perform (1 immediate + follow-ups) when
  /// [checkClientUrlDown] is enabled (default 5).
  final int clientUrlCheckCount;

  /// Seconds between follow-up Client URL checks (default 60).
  final int clientUrlCheckIntervalSeconds;

  /// Whether Teams alert descriptions (and the "Copy message" button) are
  /// included when this rule fires to Teams.
  final bool teamsAlertDescriptionEnabled;

  /// Optional per-rule Teams alert description template; null/blank falls back
  /// to the global template from Settings.
  final String? teamsAlertDescription;

  /// Resolves the effective Teams alert description template for this rule
  /// given the global fallback template from Settings.
  /// Returns empty string when [teamsAlertDescriptionEnabled] is false or both
  /// the rule template and [globalFallback] are blank.
  String resolveTeamsAlertDescription(String globalFallback) {
    if (!teamsAlertDescriptionEnabled) return '';
    final custom = teamsAlertDescription?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    return globalFallback.trim();
  }

  Duration? get cooldown =>
      cooldownMinutes == null ? null : Duration(minutes: cooldownMinutes!);

  Duration get clientUrlCheckInterval =>
      Duration(seconds: clientUrlCheckIntervalSeconds);

  static String _formatInterval(int seconds) {
    if (seconds >= 60 && seconds % 60 == 0) {
      return '${seconds ~/ 60}m';
    }
    return '${seconds}s';
  }

  String get summary {
    final base =
        conditions.isEmpty ? 'every row' : conditions.map((c) => c.describe()).join(' AND ');
    if (kind == RuleKind.alert && checkClientUrlDown) {
      if (clientUrlCheckCount <= 1) {
        return '$base AND Client URL is down';
      }
      return '$base AND Client URL is down (${clientUrlCheckCount}x every ${_formatInterval(clientUrlCheckIntervalSeconds)})';
    }
    return base;
  }

  String? get validationError {
    if (name.trim().isEmpty) return 'name is empty';
    for (var i = 0; i < conditions.length; i++) {
      final e = conditions[i].validationError;
      if (e != null) return 'condition ${i + 1}: $e';
    }
    if (kind == RuleKind.alert && checkClientUrlDown) {
      if (clientUrlCheckCount < 1) {
        return 'Client URL check count must be at least 1';
      }
      if (clientUrlCheckCount > 20) {
        return 'Client URL check count must be 20 or less';
      }
      if (clientUrlCheckCount > 1 && clientUrlCheckIntervalSeconds < 1) {
        return 'Client URL check interval must be at least 1 second';
      }
    }
    return null;
  }

  // Gene - Nov, 24, 2026: Non-blocking rule-level warning surfacing the first condition warning without invalidating the rule.
  String? get validationWarning {
    for (var i = 0; i < conditions.length; i++) {
      final w = conditions[i].validationWarning;
      if (w != null) return 'condition ${i + 1}: $w';
    }
    return null;
  }

  bool get isValid => validationError == null;

  static final _random = Random();

  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(1 << 30).toRadixString(36)}';

  /// [cooldownMinutes] is a function so the value can be cleared:
  /// `() => 5` sets it, `() => null` clears it, omit to keep.
  /*
  Rule copyWith({
    String? id,
    String? name,
    bool? enabled,
    RuleKind? kind,
    List<Condition>? conditions,
    Severity? severity,
    bool? desktop,
    bool? sound,
    bool? teams,
    int? Function()? cooldownMinutes,
  }) {
    return Rule(
      id: id ?? this.id,
      name: name ?? this.name,
      enabled: enabled ?? this.enabled,
      kind: kind ?? this.kind,
      conditions: conditions ?? this.conditions,
      severity: severity ?? this.severity,
      desktop: desktop ?? this.desktop,
      sound: sound ?? this.sound,
      teams: teams ?? this.teams,
      cooldownMinutes: cooldownMinutes == null ? this.cooldownMinutes : cooldownMinutes(),
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'kind': kind.name,
        'conditions': [for (final c in conditions) c.toJson()],
        'severity': severity.name,
        'desktop': desktop,
        'sound': sound,
        'teams': teams,
        'cooldownMinutes': cooldownMinutes,
      };

  /// Throws [FormatException] on missing id or unknown enum names.
  static Rule fromJson(Map<String, Object?> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) throw const FormatException('rule has no id');
    final rawConditions = json['conditions'];
    final conditions = <Condition>[];
    if (rawConditions is List) {
      for (final c in rawConditions) {
        if (c is! Map) throw const FormatException('condition is not an object');
        conditions.add(Condition.fromJson(c.cast<String, Object?>()));
      }
    }
    return Rule(
      id: id,
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      kind: _enumByName(RuleKind.values, json['kind'] ?? 'alert', 'kind'),
      conditions: conditions,
      severity: _enumByName(Severity.values, json['severity'] ?? 'critical', 'severity'),
      desktop: json['desktop'] as bool? ?? true,
      sound: json['sound'] as bool? ?? true,
      teams: json['teams'] as bool? ?? true,
      cooldownMinutes: json['cooldownMinutes'] as int?,
    );
  }
  */
  /*
  // Gene - Nov, 24, 2026: Added checkClientUrlDown support to copyWith, toJson, and fromJson.
  Rule copyWith({
    String? id,
    String? name,
    bool? enabled,
    RuleKind? kind,
    List<Condition>? conditions,
    Severity? severity,
    bool? desktop,
    bool? sound,
    bool? teams,
    int? Function()? cooldownMinutes,
    bool? checkClientUrlDown,
  }) {
    return Rule(
      id: id ?? this.id,
      name: name ?? this.name,
      enabled: enabled ?? this.enabled,
      kind: kind ?? this.kind,
      conditions: conditions ?? this.conditions,
      severity: severity ?? this.severity,
      desktop: desktop ?? this.desktop,
      sound: sound ?? this.sound,
      teams: teams ?? this.teams,
      cooldownMinutes: cooldownMinutes == null ? this.cooldownMinutes : cooldownMinutes(),
      checkClientUrlDown: checkClientUrlDown ?? this.checkClientUrlDown,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'kind': kind.name,
        'conditions': [for (final c in conditions) c.toJson()],
        'severity': severity.name,
        'desktop': desktop,
        'sound': sound,
        'teams': teams,
        'cooldownMinutes': cooldownMinutes,
        'checkClientUrlDown': checkClientUrlDown,
      };

  /// Throws [FormatException] on missing id or unknown enum names.
  static Rule fromJson(Map<String, Object?> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) throw const FormatException('rule has no id');
    final rawConditions = json['conditions'];
    final conditions = <Condition>[];
    if (rawConditions is List) {
      for (final c in rawConditions) {
        if (c is! Map) throw const FormatException('condition is not an object');
        conditions.add(Condition.fromJson(c.cast<String, Object?>()));
      }
    }
    return Rule(
      id: id,
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      kind: _enumByName(RuleKind.values, json['kind'] ?? 'alert', 'kind'),
      conditions: conditions,
      severity: _enumByName(Severity.values, json['severity'] ?? 'critical', 'severity'),
      desktop: json['desktop'] as bool? ?? true,
      sound: json['sound'] as bool? ?? true,
      teams: json['teams'] as bool? ?? true,
      cooldownMinutes: json['cooldownMinutes'] as int?,
      checkClientUrlDown: json['checkClientUrlDown'] as bool? ?? false,
    );
  }
  */
  /*
  // Gene - Nov, 24, 2026: Added clientUrlCheckCount and clientUrlCheckIntervalSeconds to copyWith, toJson, and fromJson.
  Rule copyWith({
    String? id,
    String? name,
    bool? enabled,
    RuleKind? kind,
    List<Condition>? conditions,
    Severity? severity,
    bool? desktop,
    bool? sound,
    bool? teams,
    int? Function()? cooldownMinutes,
    bool? checkClientUrlDown,
    int? clientUrlCheckCount,
    int? clientUrlCheckIntervalSeconds,
  }) {
    return Rule(
      id: id ?? this.id,
      name: name ?? this.name,
      enabled: enabled ?? this.enabled,
      kind: kind ?? this.kind,
      conditions: conditions ?? this.conditions,
      severity: severity ?? this.severity,
      desktop: desktop ?? this.desktop,
      sound: sound ?? this.sound,
      teams: teams ?? this.teams,
      cooldownMinutes: cooldownMinutes == null ? this.cooldownMinutes : cooldownMinutes(),
      checkClientUrlDown: checkClientUrlDown ?? this.checkClientUrlDown,
      clientUrlCheckCount: clientUrlCheckCount ?? this.clientUrlCheckCount,
      clientUrlCheckIntervalSeconds:
          clientUrlCheckIntervalSeconds ?? this.clientUrlCheckIntervalSeconds,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'kind': kind.name,
        'conditions': [for (final c in conditions) c.toJson()],
        'severity': severity.name,
        'desktop': desktop,
        'sound': sound,
        'teams': teams,
        'cooldownMinutes': cooldownMinutes,
        'checkClientUrlDown': checkClientUrlDown,
        'clientUrlCheckCount': clientUrlCheckCount,
        'clientUrlCheckIntervalSeconds': clientUrlCheckIntervalSeconds,
      };

  /// Throws [FormatException] on missing id or unknown enum names.
  static Rule fromJson(Map<String, Object?> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) throw const FormatException('rule has no id');
    final rawConditions = json['conditions'];
    final conditions = <Condition>[];
    if (rawConditions is List) {
      for (final c in rawConditions) {
        if (c is! Map) throw const FormatException('condition is not an object');
        conditions.add(Condition.fromJson(c.cast<String, Object?>()));
      }
    }
    return Rule(
      id: id,
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      kind: _enumByName(RuleKind.values, json['kind'] ?? 'alert', 'kind'),
      conditions: conditions,
      severity: _enumByName(Severity.values, json['severity'] ?? 'critical', 'severity'),
      desktop: json['desktop'] as bool? ?? true,
      sound: json['sound'] as bool? ?? true,
      teams: json['teams'] as bool? ?? true,
      cooldownMinutes: json['cooldownMinutes'] as int?,
      checkClientUrlDown: json['checkClientUrlDown'] as bool? ?? false,
      clientUrlCheckCount:
          json['clientUrlCheckCount'] as int? ?? defaultClientUrlCheckCount,
      clientUrlCheckIntervalSeconds:
          json['clientUrlCheckIntervalSeconds'] as int? ??
              defaultClientUrlCheckIntervalSeconds,
    );
  }
  */
  // Gene - Nov, 30, 2026: Persist and copy per-rule teamsAlertDescriptionEnabled and teamsAlertDescription (normalizing blank strings to null).
  Rule copyWith({
    String? id,
    String? name,
    bool? enabled,
    RuleKind? kind,
    List<Condition>? conditions,
    Severity? severity,
    bool? desktop,
    bool? sound,
    bool? teams,
    int? Function()? cooldownMinutes,
    bool? checkClientUrlDown,
    int? clientUrlCheckCount,
    int? clientUrlCheckIntervalSeconds,
    bool? teamsAlertDescriptionEnabled,
    String? Function()? teamsAlertDescription,
  }) {
    return Rule(
      id: id ?? this.id,
      name: name ?? this.name,
      enabled: enabled ?? this.enabled,
      kind: kind ?? this.kind,
      conditions: conditions ?? this.conditions,
      severity: severity ?? this.severity,
      desktop: desktop ?? this.desktop,
      sound: sound ?? this.sound,
      teams: teams ?? this.teams,
      cooldownMinutes: cooldownMinutes == null ? this.cooldownMinutes : cooldownMinutes(),
      checkClientUrlDown: checkClientUrlDown ?? this.checkClientUrlDown,
      clientUrlCheckCount: clientUrlCheckCount ?? this.clientUrlCheckCount,
      clientUrlCheckIntervalSeconds:
          clientUrlCheckIntervalSeconds ?? this.clientUrlCheckIntervalSeconds,
      teamsAlertDescriptionEnabled:
          teamsAlertDescriptionEnabled ?? this.teamsAlertDescriptionEnabled,
      teamsAlertDescription: teamsAlertDescription == null
          ? this.teamsAlertDescription
          : teamsAlertDescription(),
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'kind': kind.name,
        'conditions': [for (final c in conditions) c.toJson()],
        'severity': severity.name,
        'desktop': desktop,
        'sound': sound,
        'teams': teams,
        'cooldownMinutes': cooldownMinutes,
        'checkClientUrlDown': checkClientUrlDown,
        'clientUrlCheckCount': clientUrlCheckCount,
        'clientUrlCheckIntervalSeconds': clientUrlCheckIntervalSeconds,
        'teamsAlertDescriptionEnabled': teamsAlertDescriptionEnabled,
        'teamsAlertDescription': teamsAlertDescription,
      };

  /// Throws [FormatException] on missing id or unknown enum names.
  static Rule fromJson(Map<String, Object?> json) {
    final id = json['id'];
    if (id is! String || id.isEmpty) throw const FormatException('rule has no id');
    final rawConditions = json['conditions'];
    final conditions = <Condition>[];
    if (rawConditions is List) {
      for (final c in rawConditions) {
        if (c is! Map) throw const FormatException('condition is not an object');
        conditions.add(Condition.fromJson(c.cast<String, Object?>()));
      }
    }
    final rawDesc = (json['teamsAlertDescription'] as String?)?.trim();
    return Rule(
      id: id,
      name: json['name'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
      kind: _enumByName(RuleKind.values, json['kind'] ?? 'alert', 'kind'),
      conditions: conditions,
      severity: _enumByName(Severity.values, json['severity'] ?? 'critical', 'severity'),
      desktop: json['desktop'] as bool? ?? true,
      sound: json['sound'] as bool? ?? true,
      teams: json['teams'] as bool? ?? true,
      cooldownMinutes: json['cooldownMinutes'] as int?,
      checkClientUrlDown: json['checkClientUrlDown'] as bool? ?? false,
      clientUrlCheckCount:
          json['clientUrlCheckCount'] as int? ?? defaultClientUrlCheckCount,
      clientUrlCheckIntervalSeconds:
          json['clientUrlCheckIntervalSeconds'] as int? ??
              defaultClientUrlCheckIntervalSeconds,
      teamsAlertDescriptionEnabled:
          json['teamsAlertDescriptionEnabled'] as bool? ?? true,
      teamsAlertDescription:
          (rawDesc == null || rawDesc.isEmpty) ? null : rawDesc,
    );
  }
}

T _enumByName<T extends Enum>(List<T> values, Object? name, String what) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw FormatException('unknown $what "$name"');
}
