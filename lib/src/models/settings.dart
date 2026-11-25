import 'dart:convert';

import '../parser/broker_page_parser.dart';
import 'teams_webhook.dart';

/// User-editable configuration, persisted with shared_preferences.
/// What counts as a failure lives in the rule set, not here.
class Settings {
  // Gene - Nov, 13, 2026: Defined default and legacy broker monitor URLs for migration and reset-to-default UI.
  static const String defaultMonitorUrl = 'http://192.168.100.70:58801/';
  // Gene - Nov, 20, 2026: Added default secondary (VPN off) broker monitor URL for automatic failover.
  static const String defaultSecondaryMonitorUrl =
      'http://brokermonitor.myflo.com.au:58801/';
  static const String legacyMonitorUrl = 'http://brokermonitor.enets.local/';
  // Gene - Nov, 19, 2026: Default copy-pasteable Teams alert description template with {appname} placeholder.
  static const String defaultTeamsAlertDescription =
      'Can anyone check {appname} if down?';

  const Settings({
    /*
    this.monitorUrl = 'http://brokermonitor.enets.local/',
    */
    // Gene - Nov, 13, 2026: Updated default broker monitor URL to http://192.168.100.70:58801/.
    this.monitorUrl = defaultMonitorUrl,
    // Gene - Nov, 20, 2026: Added secondary (VPN off) broker monitor URL defaulting to http://brokermonitor.myflo.com.au:58801/.
    this.secondaryMonitorUrl = defaultSecondaryMonitorUrl,
    this.pollIntervalSeconds = 60,
    this.requestTimeoutSeconds = 90,
    this.tableTitleFilter = BrokerPageParser.defaultTableTitleFilter,
    this.tableIndexes = const <int>{},
    this.cooldownMinutes = 15,
    this.desktopNotifications = true,
    this.teamsEnabled = false,
    this.teamsWebhookUrl = '',
    this.teamsWebhooks = const <TeamsWebhook>[],
    // Gene - Nov, 19, 2026: Added modifiable Teams alert description template defaulting to "Can anyone check {appname} if down?".
    this.teamsAlertDescription = defaultTeamsAlertDescription,
    this.unreachableAfterFailures = 3,
    this.soundAlarm = true,
    this.alarmRepeat = true,
    this.alarmRepeatSeconds = 60,
    this.unreachableAlerts = true,
    this.themeMode = 'system',
    this.repeatOngoingAlerts = false,
    this.brokerCheckEnabled = true,
    this.scheduleEnabled = false,
    this.scheduleDays = const <int>{1, 2, 3, 4, 5},
    this.scheduleStartTime = '08:00',
    this.scheduleEndTime = '18:00',
  });

  final String monitorUrl;
  // Gene - Nov, 20, 2026: Secondary / VPN-off broker monitor URL checked automatically when primary is unavailable.
  final String secondaryMonitorUrl;
  final int pollIntervalSeconds;
  final int requestTimeoutSeconds;


  /// Comma-separated, case-insensitive heading substrings; a table is read
  /// when its heading contains any of them. Empty = all tables with elapse.
  final String tableTitleFilter;

  /// Zero-based indexes of tables to watch. Empty = all tables that match
  /// [tableTitleFilter] and have an elapse column.
  final Set<int> tableIndexes;

  /// Global re-alert interval; a rule can override it.
  final int cooldownMinutes;
  final bool desktopNotifications;
  final bool teamsEnabled;
  final String teamsWebhookUrl;
  final List<TeamsWebhook> teamsWebhooks;
  // Gene - Nov, 19, 2026: Stored template for the copy-pasteable Teams failure description.
  final String teamsAlertDescription;
  final int unreachableAfterFailures;

  /// Master switch for the audible alarm.
  final bool soundAlarm;

  /// Replay the alarm for critical rules until acknowledged.
  final bool alarmRepeat;
  final int alarmRepeatSeconds;

  /// Notify / post to Teams when the page cannot be fetched.
  final bool unreachableAlerts;

  /// 'system', 'light', or 'dark'.
  final String themeMode;

  /// Off (default): a failure alerts once. On: it alerts again after the
  /// cooldown for as long as it stays on the page.
  final bool repeatOngoingAlerts;

  /// On (default): broker tables are polled periodically. Off: broker checking
  /// is paused/disabled.
  final bool brokerCheckEnabled;

  /// When true, automated background polling only runs during the specified
  /// days and hours window.
  final bool scheduleEnabled;

  /// ISO day of week numbers (1 = Monday, 7 = Sunday) when monitoring runs.
  final Set<int> scheduleDays;

  /// Start time of day in 'HH:mm' 24-hour format (e.g. '08:00').
  final String scheduleStartTime;

  /// End time of day in 'HH:mm' 24-hour format (e.g. '18:00').
  final String scheduleEndTime;

  Duration get pollInterval => Duration(seconds: pollIntervalSeconds);
  Duration get requestTimeout => Duration(seconds: requestTimeoutSeconds);
  Duration get cooldown => Duration(minutes: cooldownMinutes);
  Duration get alarmRepeatEvery => Duration(seconds: alarmRepeatSeconds);

  // Gene - Nov, 20, 2026: Returns deduplicated non-empty broker URLs in priority order (VPN on primary, VPN off secondary).
  List<String> get configuredMonitorUrls {
    final primary = monitorUrl.trim();
    final secondary = secondaryMonitorUrl.trim();
    final urls = <String>[];
    if (primary.isNotEmpty) {
      urls.add(primary);
    }
    if (secondary.isNotEmpty &&
        !urls.any((u) => _normalizeUrl(u) == _normalizeUrl(secondary))) {
      urls.add(secondary);
    }
    if (urls.isEmpty) {
      urls.add(defaultMonitorUrl);
    }
    return List.unmodifiable(urls);
  }

  static String _normalizeUrl(String url) =>
      url.trim().toLowerCase().replaceAll(RegExp(r'/+$'), '');

  /// Returns all configured Teams webhooks. If [teamsWebhooks] is empty but
  /// legacy [teamsWebhookUrl] is set, synthesizes a single webhook from it.
  List<TeamsWebhook> get effectiveWebhooks {
    if (teamsWebhooks.isNotEmpty) return teamsWebhooks;
    if (teamsWebhookUrl.trim().isNotEmpty) {
      return [
        TeamsWebhook(
          id: 'default',
          name: 'Default Chat',
          url: teamsWebhookUrl.trim(),
          isEnabled: true,
        ),
      ];
    }
    return const [];
  }

  /// Returns true if automated monitoring is allowed to run at [now].
  /// If [scheduleEnabled] is false, this always returns true.
  bool isWithinSchedule(DateTime now) {
    if (!scheduleEnabled) return true;
    if (!scheduleDays.contains(now.weekday)) return false;

    final startMinutes = _parseMinutes(scheduleStartTime);
    final endMinutes = _parseMinutes(scheduleEndTime);
    if (startMinutes == null || endMinutes == null) return true;

    final currentMinutes = now.hour * 60 + now.minute;
    if (startMinutes <= endMinutes) {
      return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
    } else {
      // Overnight window e.g. 22:00 to 06:00
      return currentMinutes >= startMinutes || currentMinutes <= endMinutes;
    }
  }

  static int? _parseMinutes(String timeStr) {
    final parts = timeStr.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }

  Settings copyWith({
    String? monitorUrl,
    // Gene - Nov, 20, 2026: Allow updating secondaryMonitorUrl via copyWith.
    String? secondaryMonitorUrl,
    int? pollIntervalSeconds,
    int? requestTimeoutSeconds,
    String? tableTitleFilter,
    Set<int>? tableIndexes,
    int? cooldownMinutes,
    bool? desktopNotifications,
    bool? teamsEnabled,
    String? teamsWebhookUrl,
    List<TeamsWebhook>? teamsWebhooks,
    // Gene - Nov, 19, 2026: Allow updating teamsAlertDescription via copyWith.
    String? teamsAlertDescription,
    int? unreachableAfterFailures,
    bool? soundAlarm,
    bool? alarmRepeat,
    int? alarmRepeatSeconds,
    bool? unreachableAlerts,
    String? themeMode,
    bool? repeatOngoingAlerts,
    bool? brokerCheckEnabled,
    bool? scheduleEnabled,
    Set<int>? scheduleDays,
    String? scheduleStartTime,
    String? scheduleEndTime,
  }) {
    final resolvedWebhooks = teamsWebhooks ??
        (teamsWebhookUrl != null && this.teamsWebhooks.isEmpty
            ? [
                TeamsWebhook(
                  id: 'default',
                  name: 'Default Chat',
                  url: teamsWebhookUrl,
                  isEnabled: true,
                )
              ]
            : this.teamsWebhooks);
    final resolvedUrl = teamsWebhookUrl ??
        (teamsWebhooks != null && teamsWebhooks.isNotEmpty
            ? teamsWebhooks.first.url
            : this.teamsWebhookUrl);

    return Settings(
      monitorUrl: monitorUrl ?? this.monitorUrl,
      // Gene - Nov, 20, 2026: Preserve or replace secondaryMonitorUrl in copyWith.
      secondaryMonitorUrl: secondaryMonitorUrl ?? this.secondaryMonitorUrl,
      pollIntervalSeconds: pollIntervalSeconds ?? this.pollIntervalSeconds,
      requestTimeoutSeconds:
          requestTimeoutSeconds ?? this.requestTimeoutSeconds,
      tableTitleFilter: tableTitleFilter ?? this.tableTitleFilter,
      tableIndexes: tableIndexes ?? this.tableIndexes,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
      desktopNotifications: desktopNotifications ?? this.desktopNotifications,
      teamsEnabled: teamsEnabled ?? this.teamsEnabled,
      teamsWebhookUrl: resolvedUrl,
      teamsWebhooks: resolvedWebhooks,
      // Gene - Nov, 19, 2026: Preserve or replace teamsAlertDescription in copyWith.
      teamsAlertDescription:
          teamsAlertDescription ?? this.teamsAlertDescription,
      unreachableAfterFailures:
          unreachableAfterFailures ?? this.unreachableAfterFailures,
      soundAlarm: soundAlarm ?? this.soundAlarm,
      alarmRepeat: alarmRepeat ?? this.alarmRepeat,
      alarmRepeatSeconds: alarmRepeatSeconds ?? this.alarmRepeatSeconds,
      unreachableAlerts: unreachableAlerts ?? this.unreachableAlerts,
      themeMode: themeMode ?? this.themeMode,
      repeatOngoingAlerts: repeatOngoingAlerts ?? this.repeatOngoingAlerts,
      brokerCheckEnabled: brokerCheckEnabled ?? this.brokerCheckEnabled,
      scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
      scheduleDays: scheduleDays ?? this.scheduleDays,
      scheduleStartTime: scheduleStartTime ?? this.scheduleStartTime,
      scheduleEndTime: scheduleEndTime ?? this.scheduleEndTime,
    );
  }

  Map<String, Object> toMap() => {
        'monitorUrl': monitorUrl,
        // Gene - Nov, 20, 2026: Persist secondaryMonitorUrl in Settings map.
        'secondaryMonitorUrl': secondaryMonitorUrl,
        'pollIntervalSeconds': pollIntervalSeconds,
        'requestTimeoutSeconds': requestTimeoutSeconds,
        'tableTitleFilter': tableTitleFilter,
        'tableIndexes': tableIndexes.join(','),
        'cooldownMinutes': cooldownMinutes,
        'desktopNotifications': desktopNotifications,
        'teamsEnabled': teamsEnabled,
        'teamsWebhookUrl': teamsWebhookUrl.isNotEmpty
            ? teamsWebhookUrl
            : (teamsWebhooks.isNotEmpty ? teamsWebhooks.first.url : ''),
        'teamsWebhooks': jsonEncode(
          (teamsWebhooks.isNotEmpty ? teamsWebhooks : effectiveWebhooks)
              .map((w) => w.toJson())
              .toList(),
        ),
        // Gene - Nov, 19, 2026: Persist teamsAlertDescription in Settings map.
        'teamsAlertDescription': teamsAlertDescription,
        'unreachableAfterFailures': unreachableAfterFailures,
        'soundAlarm': soundAlarm,
        'alarmRepeat': alarmRepeat,
        'alarmRepeatSeconds': alarmRepeatSeconds,
        'unreachableAlerts': unreachableAlerts,
        'themeMode': themeMode,
        'repeatOngoingAlerts': repeatOngoingAlerts,
        'brokerCheckEnabled': brokerCheckEnabled,
        'scheduleEnabled': scheduleEnabled,
        'scheduleDays': scheduleDays.join(','),
        'scheduleStartTime': scheduleStartTime,
        'scheduleEndTime': scheduleEndTime,
      };

  static Settings fromMap(Map<String, Object?> map) {
    const d = Settings();
    final legacyUrl = map['teamsWebhookUrl'] as String? ?? d.teamsWebhookUrl;
    List<TeamsWebhook> webhooks = const [];
    final rawWebhooks = map['teamsWebhooks'];
    if (rawWebhooks is String && rawWebhooks.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawWebhooks);
        if (decoded is List) {
          webhooks = decoded
              .whereType<Map>()
              .map((m) => TeamsWebhook.fromJson(m.cast<String, Object?>()))
              .toList();
        }
      } catch (_) {}
    } else if (rawWebhooks is List) {
      webhooks = rawWebhooks
          .whereType<Map>()
          .map((m) => TeamsWebhook.fromJson(m.cast<String, Object?>()))
          .toList();
    }
    if (webhooks.isEmpty && legacyUrl.trim().isNotEmpty) {
      webhooks = [
        TeamsWebhook(
          id: 'default',
          name: 'Default Chat',
          url: legacyUrl.trim(),
          isEnabled: map['teamsEnabled'] as bool? ?? d.teamsEnabled,
        ),
      ];
    }

    return Settings(
      /*
      monitorUrl: map['monitorUrl'] as String? ?? d.monitorUrl,
      */
      // Gene - Nov, 13, 2026: Upgrade empty or legacy default broker URL to the new default while preserving custom URLs.
      monitorUrl: _upgradeMonitorUrl(map['monitorUrl'] as String?),
      // Gene - Nov, 20, 2026: Load secondaryMonitorUrl, defaulting to VPN-off URL on upgrade while preserving an explicit empty string.
      secondaryMonitorUrl:
          (map['secondaryMonitorUrl'] as String?)?.trim() ??
              d.secondaryMonitorUrl,
      pollIntervalSeconds:
          map['pollIntervalSeconds'] as int? ?? d.pollIntervalSeconds,
      requestTimeoutSeconds:
          map['requestTimeoutSeconds'] as int? ?? d.requestTimeoutSeconds,
      tableTitleFilter: _upgradeFilter(map['tableTitleFilter'] as String?),
      tableIndexes: parseIndexes(map['tableIndexes'] as String? ?? ''),
      cooldownMinutes: map['cooldownMinutes'] as int? ?? d.cooldownMinutes,
      desktopNotifications:
          map['desktopNotifications'] as bool? ?? d.desktopNotifications,
      teamsEnabled: map['teamsEnabled'] as bool? ?? d.teamsEnabled,
      teamsWebhookUrl: legacyUrl,
      teamsWebhooks: webhooks,
      // Gene - Nov, 19, 2026: Load teamsAlertDescription from Settings map, keeping default for older upgrades.
      teamsAlertDescription:
          map['teamsAlertDescription'] as String? ?? d.teamsAlertDescription,
      unreachableAfterFailures: map['unreachableAfterFailures'] as int? ??
          d.unreachableAfterFailures,
      soundAlarm: map['soundAlarm'] as bool? ?? d.soundAlarm,
      alarmRepeat: map['alarmRepeat'] as bool? ?? d.alarmRepeat,
      alarmRepeatSeconds:
          map['alarmRepeatSeconds'] as int? ?? d.alarmRepeatSeconds,
      unreachableAlerts:
          map['unreachableAlerts'] as bool? ?? d.unreachableAlerts,
      themeMode: switch (map['themeMode']) {
        'light' => 'light',
        'dark' => 'dark',
        _ => 'system',
      },
      repeatOngoingAlerts:
          map['repeatOngoingAlerts'] as bool? ?? d.repeatOngoingAlerts,
      brokerCheckEnabled:
          map['brokerCheckEnabled'] as bool? ?? d.brokerCheckEnabled,
      scheduleEnabled:
          map['scheduleEnabled'] as bool? ?? d.scheduleEnabled,
      scheduleDays: map.containsKey('scheduleDays') && map['scheduleDays'] != null
          ? parseIndexes(map['scheduleDays'] as String? ?? '')
          : d.scheduleDays,
      scheduleStartTime:
          map['scheduleStartTime'] as String? ?? d.scheduleStartTime,
      scheduleEndTime:
          map['scheduleEndTime'] as String? ?? d.scheduleEndTime,
    );
  }

  // Gene - Nov, 13, 2026: Migrates blank or legacy brokermonitor.enets.local URLs to defaultMonitorUrl.
  static String _upgradeMonitorUrl(String? stored) {
    final trimmed = stored?.trim() ?? '';
    if (trimmed.isEmpty) return defaultMonitorUrl;
    final normalized = trimmed.toLowerCase().replaceAll(RegExp(r'/+$'), '');
    final legacyNormalized =
        legacyMonitorUrl.toLowerCase().replaceAll(RegExp(r'/+$'), '');
    if (normalized == legacyNormalized) return defaultMonitorUrl;
    return trimmed;
  }

  /*
  /// Versions before the rules update stored the single word "failed";
  /// upgrade it to the explicit two-table default.
  static String _upgradeFilter(String? stored) =>
      stored == null || stored.trim().toLowerCase() == 'failed'
          ? BrokerPageParser.defaultTableTitleFilter
          : stored;
  */
  // Gene - Nov, 25, 2026: Upgrade legacy 'failed' and two-table default filters to include Long Requests while preserving custom and blank filters.
  static String _upgradeFilter(String? stored) {
    if (stored == null || stored.trim().toLowerCase() == 'failed') {
      return BrokerPageParser.defaultTableTitleFilter;
    }
    final storedFilters = BrokerPageParser.splitFilters(stored);
    final legacyFilters = BrokerPageParser.splitFilters(
      BrokerPageParser.legacyTwoTableTitleFilter,
    );
    if (storedFilters.length == legacyFilters.length &&
        storedFilters[0] == legacyFilters[0] &&
        storedFilters[1] == legacyFilters[1]) {
      return BrokerPageParser.defaultTableTitleFilter;
    }
    return stored;
  }

  /// Parses "0, 1,3" into {0, 1, 3}. Ignores anything that is not a number.
  static Set<int> parseIndexes(String text) => text
      .split(RegExp(r'[,\s]+'))
      .map((s) => int.tryParse(s.trim()))
      .whereType<int>()
      .toSet();
}

