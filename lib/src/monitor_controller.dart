import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'alarm/alarm_scheduler.dart';
import 'alarm/alarm_service.dart';
import 'alerts/alert_engine.dart';
import 'alerts/alert_state_store.dart';
import 'client_monitor/client_monitor_controller.dart';
import 'client_monitor/client_url_checker.dart';
import 'client_monitor/client_url_store.dart';
// Gene - Nov, 12, 2026: Imported InternetConnectivityChecker to suppress false broker unreachable/reachable Teams alerts when local internet is down.
import 'client_monitor/internet_connectivity_checker.dart';
import 'models/broker_row.dart';
// Gene - Nov, 24, 2026: Imported ClientEndpoint for per-rule base URL verification against configured Client URLs.
import 'models/client_endpoint.dart';
import 'models/settings.dart';
// Gene - Dec, 9, 2026: import TeamsWebhook and AppConfigBackup for all-in-one config export/import
import 'models/teams_webhook.dart';
import 'notify/desktop_notifier.dart';
// Gene - Dec, 8, 2026: import SentTeamsAlertHistory for shared sent Teams description log
import 'notify/sent_teams_alert.dart';
import 'notify/teams_notifier.dart';
import 'parser/broker_page_parser.dart';
import 'rules/rule.dart';
import 'rules/rule_evaluator.dart';
import 'rules/rules_store.dart';
import 'settings/app_config_backup.dart';
import 'settings/settings_store.dart';

typedef PageFetcher = Future<String> Function(Uri url, Duration timeout);

Future<String> httpFetcher(Uri url, Duration timeout) async {
  final response = await http.get(url).timeout(timeout);
  if (response.statusCode != 200) {
    throw Exception('HTTP ${response.statusCode}');
  }
  return response.body;
}

/// Owns the poll loop, the rule set, and everything the UI displays.
class MonitorController extends ChangeNotifier {
  /*
  MonitorController({
    required this.store,
    required this.rulesStore,
    required this.desktop,
    required this.teams,
    this.alarm,
    AlertStateStore? alertStateStore,
    PageFetcher? fetcher,
    this.onAlert,
    ClientMonitorController? clientMonitor,
  })  : alertStateStore = alertStateStore ?? AlertStateStore(),
        _fetch = fetcher ?? httpFetcher {
    this.clientMonitor = clientMonitor ??
        ClientMonitorController(
          store: ClientUrlStore(),
          checker: ClientUrlChecker(),
          settingsStore: store,
          desktop: desktop,
          teams: teams,
          alarm: alarm,
          onAlertStateChanged: () {
            onAlert?.call(failingRows, alarmActive);
            notifyListeners();
          },
        );
  }
  */
  /*
  // Gene - Nov, 12, 2026: Added shared InternetConnectivityChecker and persistent http.Client management across MonitorController and ClientMonitorController.
  MonitorController({
    required this.store,
    required this.rulesStore,
    required this.desktop,
    required this.teams,
    this.alarm,
    AlertStateStore? alertStateStore,
    PageFetcher? fetcher,
    this.onAlert,
    ClientMonitorController? clientMonitor,
    InternetConnectivityChecker? connectivityChecker,
  })  : alertStateStore = alertStateStore ?? AlertStateStore(),
        connectivityChecker = connectivityChecker ?? InternetConnectivityChecker(),
        _ownedHttpClient = fetcher == null ? http.Client() : null {
    _fetch = fetcher ?? _clientFetcher;
    this.clientMonitor = clientMonitor ??
        ClientMonitorController(
          store: ClientUrlStore(),
          checker: ClientUrlChecker(),
          settingsStore: store,
          desktop: desktop,
          teams: teams,
          alarm: alarm,
          connectivityChecker: this.connectivityChecker,
          onAlertStateChanged: () {
            onAlert?.call(failingRows, alarmActive);
            notifyListeners();
          },
        );
  }
  */
  /*
  // Gene - Nov, 20, 2026: Added optional fallbackHedgeDelay for staggered dual-URL (VPN on / VPN off) broker failover.
  MonitorController({
    required this.store,
    required this.rulesStore,
    required this.desktop,
    required this.teams,
    this.alarm,
    AlertStateStore? alertStateStore,
    PageFetcher? fetcher,
    this.onAlert,
    ClientMonitorController? clientMonitor,
    InternetConnectivityChecker? connectivityChecker,
    this.fallbackHedgeDelay = const Duration(seconds: 3),
  })  : alertStateStore = alertStateStore ?? AlertStateStore(),
        connectivityChecker = connectivityChecker ?? InternetConnectivityChecker(),
        _ownedHttpClient = fetcher == null ? http.Client() : null {
  */
  /*
  // Gene - Nov, 24, 2026: Added optional clientUrlWatchIntervalOverride for fast deterministic multi-check base URL watch tests.
  MonitorController({
    required this.store,
    required this.rulesStore,
    required this.desktop,
    required this.teams,
    this.alarm,
    AlertStateStore? alertStateStore,
    PageFetcher? fetcher,
    this.onAlert,
    ClientMonitorController? clientMonitor,
    InternetConnectivityChecker? connectivityChecker,
    this.fallbackHedgeDelay = const Duration(seconds: 3),
    this.clientUrlWatchIntervalOverride,
  })  : alertStateStore = alertStateStore ?? AlertStateStore(),
        connectivityChecker = connectivityChecker ?? InternetConnectivityChecker(),
        _ownedHttpClient = fetcher == null ? http.Client() : null {
    _fetch = fetcher ?? _clientFetcher;
    this.clientMonitor = clientMonitor ??
        ClientMonitorController(
          store: ClientUrlStore(),
          checker: ClientUrlChecker(),
          settingsStore: store,
          desktop: desktop,
          teams: teams,
          alarm: alarm,
          connectivityChecker: this.connectivityChecker,
          onAlertStateChanged: () {
            onAlert?.call(failingRows, alarmActive);
            notifyListeners();
          },
        );
  }
  */
  // Gene - Dec, 8, 2026: share a single SentTeamsAlertHistory across Broker and Client URL controllers
  MonitorController({
    required this.store,
    required this.rulesStore,
    required this.desktop,
    required this.teams,
    this.alarm,
    AlertStateStore? alertStateStore,
    PageFetcher? fetcher,
    this.onAlert,
    ClientMonitorController? clientMonitor,
    InternetConnectivityChecker? connectivityChecker,
    this.fallbackHedgeDelay = const Duration(seconds: 3),
    this.clientUrlWatchIntervalOverride,
    SentTeamsAlertHistory? sentTeamsHistory,
  })  : alertStateStore = alertStateStore ?? AlertStateStore(),
        connectivityChecker = connectivityChecker ?? InternetConnectivityChecker(),
        _ownedHttpClient = fetcher == null ? http.Client() : null,
        sentTeamsHistory = sentTeamsHistory ??
            clientMonitor?.sentTeamsHistory ??
            SentTeamsAlertHistory(),
        _ownsSentTeamsHistory =
            sentTeamsHistory == null && clientMonitor == null {
    _fetch = fetcher ?? _clientFetcher;
    this.clientMonitor = clientMonitor ??
        ClientMonitorController(
          store: ClientUrlStore(),
          checker: ClientUrlChecker(),
          settingsStore: store,
          desktop: desktop,
          teams: teams,
          alarm: alarm,
          connectivityChecker: this.connectivityChecker,
          sentTeamsHistory: this.sentTeamsHistory,
          onAlertStateChanged: () {
            onAlert?.call(failingRows, alarmActive);
            notifyListeners();
          },
        );
  }

  final SettingsStore store;
  final RulesStore rulesStore;
  final AlertStateStore alertStateStore;
  final DesktopNotifier desktop;
  final TeamsNotifier teams;
  final SentTeamsAlertHistory sentTeamsHistory;
  final bool _ownsSentTeamsHistory;
  int _sentAlertSeq = 0;

  /// Null in tests; the app passes a real player.
  final AlarmService? alarm;
  // Gene - Nov, 12, 2026: Added connectivityChecker and persistent _ownedHttpClient fields.
  final InternetConnectivityChecker connectivityChecker;
  final http.Client? _ownedHttpClient;
  late final PageFetcher _fetch;
  // Gene - Nov, 20, 2026: Delay before hedging a slow/hanging primary broker URL with the secondary URL, plus active-URL tracking.
  final Duration fallbackHedgeDelay;
  // Gene - Nov, 24, 2026: Optional override for follow-up Base URL watch interval (used in tests) and active watch state.
  final Duration? clientUrlWatchIntervalOverride;
  final Map<String, _BaseUrlWatch> _activeUrlWatches = {};
  final Map<String, String> _clearedWatchSignatures = {};
  final Map<String, _BaseUrlVerification> _confirmedDownFromWatch = {};
  int get pendingBaseUrlWatchCount => _activeUrlWatches.length;
  String? activeMonitorUrl;
  Timer? _activeHedgeTimer;
  bool _disposed = false;

  /// Currently working broker URL, falling back to the primary or secondary configured URL.
  // Gene - Dec, 8, 2026: fall back to secondaryMonitorUrl if primary is blank
  // String get effectiveMonitorUrl => activeMonitorUrl ?? settings.monitorUrl;
  String get effectiveMonitorUrl {
    if (activeMonitorUrl != null && activeMonitorUrl!.isNotEmpty) {
      return activeMonitorUrl!;
    }
    final primary = settings.monitorUrl.trim();
    if (primary.isNotEmpty) return primary;
    return settings.secondaryMonitorUrl.trim();
  }

  /// Compact host:port label for [activeMonitorUrl], or null before first success.
  String? get activeMonitorHost =>
      activeMonitorUrl == null ? null : _shortUrlLabel(activeMonitorUrl!);

  static String _shortUrlLabel(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return url;
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }

  Future<String> _clientFetcher(Uri url, Duration timeout) async {
    final response = await _ownedHttpClient!.get(url).timeout(timeout);
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    return response.body;
  }

  /// Called after each poll; the tray uses it to change colour.
  final void Function(List<BrokerRow> failing, bool alarmActive)? onAlert;

  late final ClientMonitorController clientMonitor;

  Settings settings = const Settings();
  List<Rule> rules = const [];
  RuleEvaluator _evaluator = RuleEvaluator(const []);
  AlertState _state = const AlertState();
  Timer? _timer;
  bool _pollInFlight = false;
  final AlarmScheduler _alarm = AlarmScheduler(
    repeatEvery: const Duration(seconds: 60),
    repeatEnabled: true,
  );
  Timer? _alarmTimer;

  /*
  /// True while a critical rule is matching and nobody has acknowledged,
  /// or when a monitored client URL is down and unacknowledged.
  bool get alarmActive => _alarm.isActive || clientMonitor.alarmActive;
  */
  // Gene - Nov, 12, 2026: Only include broker _alarm when brokerCheckEnabled is active, and expose internetConnected + isRefreshing state.
  bool internetConnected = true;

  bool get alarmActive =>
      (settings.brokerCheckEnabled && _alarm.isActive) || clientMonitor.alarmActive;

  bool get isRefreshing => polling || clientMonitor.checking;

  List<BrokerRow> allRows = const [];
  List<RuleMatch> matches = const [];
  List<BrokerRow> failingRows = const [];
  List<BrokerRow>? previewRows;
  String? previewName;
  DateTime? lastSuccess;
  DateTime? lastAttempt;

  /// Fetch problem from the last attempt; null when the page was read.
  String? lastError;

  /// Non-fatal note about the last successful poll (no tables, no rules).
  String? warning;
  bool polling = false;
  final List<String> log = [];

  int get consecutiveFailures => _state.consecutiveFetchFailures;
  // Gene - Dec, 9, 2026: expose broker URL down and unreachable alert state and keep alarm keys synced
  static const String _unreachableAlarmKey = '__broker_url_unreachable__';

  bool get isBrokerUrlDown =>
      settings.brokerCheckEnabled && lastError != null && internetConnected;

  bool get isBrokerUrlUnreachableAlertActive =>
      settings.brokerCheckEnabled &&
      settings.unreachableAlerts &&
      _state.unreachableAlertedAt != null;

  Set<String> _currentCriticalAlarmKeys([List<RuleMatch>? sourceMatches]) {
    final keys = <String>{
      for (final m in (sourceMatches ?? matches))
        if (!isIncidentDismissed(m.row) &&
            m.rule.severity == Severity.critical &&
            m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    };
    if (isBrokerUrlUnreachableAlertActive) {
      keys.add(_unreachableAlarmKey);
    }
    return keys;
  }

  Map<String, String> get invalidRules => _evaluator.invalid;

  Future<void> init() async {
    settings = await store.load();
    _applyAlarmSettings();
    rules = await rulesStore.load();
    final note = rulesStore.lastLoadNote;
    if (note != null) _log(note);
    _evaluator = RuleEvaluator(rules);
    await _restoreAlertState();
    // Gene - Dec, 8, 2026: load persisted sent Teams alert descriptions on startup
    await sentTeamsHistory.load();
    await clientMonitor.init();
    notifyListeners();
    if (settings.brokerCheckEnabled) {
      start();
    } else {
      _log('Broker checking is turned off');
    }
    _alarmTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_alarm.due(DateTime.now())) unawaited(_playAlarm());
    });
  }

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(settings.pollInterval, (_) => pollNow());
    unawaited(pollNow());
  }

  /*
  void stop() {
    _timer?.cancel();
    _timer = null;
  }
  */
  // Gene - Nov, 24, 2026: Also cancel active follow-up Base URL watches when polling stops.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _cancelAllUrlWatches();
  }

  bool _wasOutsideSchedule = false;

  /// True when schedule mode is enabled and current time is outside the scheduled window.
  bool get isOutsideSchedule =>
      settings.scheduleEnabled && !settings.isWithinSchedule(DateTime.now());

  Future<void> setBrokerCheckEnabled(bool enabled) async {
    if (settings.brokerCheckEnabled == enabled) return;
    await updateSettings(settings.copyWith(brokerCheckEnabled: enabled));
  }

  // Gene - Dec, 9, 2026: toggle broker URL unreachable alerts on or off
  Future<void> setUnreachableAlertsEnabled(bool enabled) async {
    if (settings.unreachableAlerts == enabled) return;
    await updateSettings(settings.copyWith(unreachableAlerts: enabled));
  }

  Future<void> toggleTheme(Brightness currentBrightness) async {
    final isDark = settings.themeMode == 'dark' ||
        (settings.themeMode == 'system' && currentBrightness == Brightness.dark);
    final nextMode = isDark ? 'light' : 'dark';
    await updateSettings(settings.copyWith(themeMode: nextMode));
  }

  Future<void> updateSettings(Settings next) async {
    final intervalChanged = next.pollIntervalSeconds != settings.pollIntervalSeconds;
    final enabledChanged = next.brokerCheckEnabled != settings.brokerCheckEnabled;
    /*
    // Gene - Nov, 13, 2026: Track monitorUrl changes so saving a new Broker URL immediately clears stale errors and re-polls.
    final urlChanged = next.monitorUrl != settings.monitorUrl;
    */
    // Gene - Nov, 20, 2026: Track changes to either primary or secondary Broker URL so saving resets active URL and re-polls immediately.
    final urlChanged = next.monitorUrl != settings.monitorUrl ||
        next.secondaryMonitorUrl != settings.secondaryMonitorUrl;
    final scheduleChanged = next.scheduleEnabled != settings.scheduleEnabled ||
        next.scheduleDays != settings.scheduleDays ||
        next.scheduleStartTime != settings.scheduleStartTime ||
        next.scheduleEndTime != settings.scheduleEndTime;
    // Gene - Dec, 9, 2026: track unreachableAlerts flag changes
    final unreachableAlertsChanged =
        next.unreachableAlerts != settings.unreachableAlerts;
    settings = next;
    _applyAlarmSettings();
    await store.save(next);
    /*
    if (urlChanged) {
      lastError = null;
      _log('Broker URL updated to ${settings.monitorUrl}');
    }
    */
    // Gene - Nov, 20, 2026: Clear activeMonitorUrl and log configured Broker URL(s) when either URL changes.
    if (urlChanged) {
      activeMonitorUrl = null;
      lastError = null;
      // Gene - Dec, 9, 2026: reset fetch failure counters and unreachable alarm when broker URL changes
      _state = AlertState(
        active: _state.active,
        lastAlertedAt: _state.lastAlertedAt,
      );
      _alarm.update(_currentCriticalAlarmKeys(), DateTime.now());
      // Gene - Dec, 8, 2026: handle cleared broker URLs in status log
      // _log('Broker URL(s) updated: ${settings.configuredMonitorUrls.join(' | ')}');
      final configured = settings.configuredMonitorUrls;
      _log(
        configured.isEmpty
            ? 'Broker URL(s) cleared'
            : 'Broker URL(s) updated: ${configured.join(' | ')}',
      );
    }
    /*
    notifyListeners();
    if (enabledChanged) {
      if (settings.brokerCheckEnabled) {
        _log('Broker checking turned on');
        start();
      } else {
        _log('Broker checking turned off');
        stop();
        lastError = null;
        polling = false;
        _pollInFlight = false;
      }
    } else if ((intervalChanged || scheduleChanged) && _timer != null) {
      _wasOutsideSchedule = false;
      if (settings.brokerCheckEnabled) {
        start();
      }
    }
    */
    // Gene - Nov, 12, 2026: Clear stale broker alerts/alarms when Broker Tables is disabled, and sync ClientMonitorController poll timer whenever pollIntervalSeconds or schedule changes while running.
    if ((intervalChanged || scheduleChanged) && clientMonitor.isRunning) {
      clientMonitor.start(next.pollInterval);
      if (scheduleChanged) {
        unawaited(clientMonitor.checkNow());
      }
    }
    if (enabledChanged) {
      if (settings.brokerCheckEnabled) {
        _log('Broker checking turned on');
        start();
      } else {
        _log('Broker checking turned off');
        stop();
        // Gene - Nov, 24, 2026: Clear cached Base URL watch signatures when broker checking is turned off.
        _cancelAllUrlWatches(clearSignatures: true);
        failingRows = const [];
        matches = const [];
        lastError = null;
        warning = null;
        polling = false;
        _pollInFlight = false;
        // Gene - Dec, 9, 2026: clear fetch failure counters when broker checking is turned off
        _state = AlertState(
          active: _state.active,
          lastAlertedAt: _state.lastAlertedAt,
        );
        _alarm.update(const {}, DateTime.now());
      }
    /*
    } else if ((intervalChanged || scheduleChanged) && _timer != null) {
      _wasOutsideSchedule = false;
      if (settings.brokerCheckEnabled) {
        start();
      }
    }
    */
    // Gene - Nov, 13, 2026: Also restart polling immediately when the Broker URL changes while polling is active.
    } else if ((intervalChanged || scheduleChanged || urlChanged) && _timer != null) {
      _wasOutsideSchedule = false;
      if (settings.brokerCheckEnabled) {
        start();
      }
    }
    // Gene - Dec, 9, 2026: clear active unreachable alert and alarm right away when turned off
    if (unreachableAlertsChanged) {
      _log(
        'Broker URL unreachable alerts turned ${settings.unreachableAlerts ? 'on' : 'off'}',
      );
      if (!settings.unreachableAlerts) {
        _state = AlertState(
          active: _state.active,
          lastAlertedAt: _state.lastAlertedAt,
          consecutiveFetchFailures: _state.consecutiveFetchFailures,
        );
        _alarm.update(_currentCriticalAlarmKeys(), DateTime.now());
      }
    }
    onAlert?.call(failingRows, alarmActive);
    notifyListeners();
  }

  // Gene - Dec, 9, 2026: export and import full app config across settings, rules, and client URLs
  String exportAllConfigJson({Settings? settingsOverride, DateTime? now}) =>
      encodeAppConfigBackup(
        settings: settingsOverride ?? settings,
        rules: rules,
        clientUrls: clientMonitor.endpoints,
        exportedAt: now,
      );

  Future<
      ({
        int rulesCount,
        int clientUrlsCount,
        List<TeamsWebhook> missingUrlWebhooks,
      })> importAllConfig(AppConfigBackup backup) async {
    final merged = mergeImportedSettingsWithLocalWebhooks(
      imported: backup.settings,
      current: settings,
    );

    rules = List.unmodifiable(backup.rules);
    _evaluator = RuleEvaluator(rules);
    _cancelAllUrlWatches(clearSignatures: true);
    await rulesStore.save(rules);

    await updateSettings(merged.settings);
    await clientMonitor.updateEndpoints(backup.clientUrls);

    _log(
      'Imported full config: ${backup.rules.length} rule(s), '
      '${backup.clientUrls.length} client URL(s)',
    );
    if (!_disposed) {
      onAlert?.call(failingRows, alarmActive);
      notifyListeners();
    }
    return (
      rulesCount: backup.rules.length,
      clientUrlsCount: backup.clientUrls.length,
      missingUrlWebhooks: merged.missingUrlWebhooks,
    );
  }

  // Gene - Nov, 12, 2026: Added unified refreshAll() so the top console Refresh action updates both active Broker Tables and Client URLs.
  Future<void> refreshAll() async {
    await Future.wait([
      if (settings.brokerCheckEnabled) pollNow(manual: true),
      clientMonitor.checkNow(manual: true),
    ]);
  }

  /// Saves the rule set and re-evaluates the rows already on screen so a
  /// new rule takes effect without waiting for the next poll.
  /*
  Future<void> updateRules(List<Rule> next) async {
    rules = List.unmodifiable(next);
    _evaluator = RuleEvaluator(rules);
    await rulesStore.save(rules);
    _log('Rules saved: ${rules.length} (${rules.where((r) => r.enabled).length} enabled)');
    if (allRows.isNotEmpty) {
      await _process(allRows, DateTime.now());
    }
    onAlert?.call(failingRows, alarmActive);
    notifyListeners();
  }
  */
  // Gene - Nov, 24, 2026: Reset follow-up Base URL watches and signatures when rules are updated so changed check counts/toggles apply immediately.
  Future<void> updateRules(List<Rule> next) async {
    rules = List.unmodifiable(next);
    _evaluator = RuleEvaluator(rules);
    _cancelAllUrlWatches(clearSignatures: true);
    await rulesStore.save(rules);
    _log('Rules saved: ${rules.length} (${rules.where((r) => r.enabled).length} enabled)');
    if (allRows.isNotEmpty) {
      await _process(allRows, DateTime.now());
    }
    onAlert?.call(failingRows, alarmActive);
    notifyListeners();
  }

  /// Rows one rule would match, against the preview file if one is open,
  /// else the last poll. Used by the rule editor's test panel.
  List<BrokerRow> rowsMatching(Rule rule) =>
      RuleEvaluator.rowsMatching(rule, previewRows ?? allRows);

  BrokerPageParser get _parser => BrokerPageParser(
        tableTitleFilter: settings.tableTitleFilter,
        tableIndexes: settings.tableIndexes,
      );

  AlertEngine get _engine => AlertEngine(
        cooldown: settings.cooldown,
        unreachableAfter: settings.unreachableAfterFailures,
        repeatOngoing: settings.repeatOngoingAlerts,
      );

  /// Failures alerted before the last shutdown stay silent: they are fed
  /// back into the engine as already active and into the alarm as
  /// acknowledged.
  Future<void> _restoreAlertState() async {
    final now = DateTime.now();
    _state = await alertStateStore.load(rules, now);
    if (_state.active.isEmpty) return;
    _log('Restored ${_state.active.length} already-alerted failure(s); '
        'they will not alert again');
    /*
    _alarm.update({
      for (final m in _state.active.values)
        if (m.rule.severity == Severity.critical && m.rule.sound) m.key,
    }, now);
    */
    // Gene - Nov, 24, 2026: Key critical alarm tracking per App so new programs for an already-acknowledged App do not re-trigger the alarm.
    _alarm.update({
      for (final m in _state.active.values)
        if (m.rule.severity == Severity.critical && m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    }, now);
    _alarm.acknowledge();
  }

  void loadPreview(String name, String html) {
    previewRows = _parser.parse(html);
    previewName = name;
    notifyListeners();
  }

  void closePreview() {
    previewRows = null;
    previewName = null;
    notifyListeners();
  }

  // Gene - Nov, 20, 2026: Sticky-first + staggered hedge failover across primary (VPN on) and secondary (VPN off) broker URLs.
  List<String> _orderedMonitorUrls() {
    final configured = settings.configuredMonitorUrls;
    final active = activeMonitorUrl;
    if (active != null &&
        configured.contains(active) &&
        configured.first != active) {
      return [active, ...configured.where((u) => u != active)];
    }
    return configured;
  }

  Future<({String url, ({List<BrokerRow> rows, bool hasMatchingTables}) parsed})>
      _fetchSingleUrl(String url, Duration timeout) async {
    final baseUri = Uri.parse(url);
    final rawBody = await _fetch(baseUri, timeout);
    var parsed = _parser.parseDetailed(rawBody);
    if (parsed.rows.isEmpty &&
        BrokerPageParser.looksLikeWebBrokerMonitorV2Shell(rawBody)) {
      final apiUri = baseUri.resolve('/api/values/BrokerRequests/');
      final jsonBody = await _fetch(apiUri, timeout);
      parsed = _parser.parseDetailed(jsonBody);
    }
    return (url: url, parsed: parsed);
  }

  Future<({String url, ({List<BrokerRow> rows, bool hasMatchingTables}) parsed})>
      _fetchFirstWorkingUrl(List<String> urls, Duration timeout) async {
    if (urls.length == 1) {
      return _fetchSingleUrl(urls.first, timeout);
    }

    final primary = urls[0];
    final secondary = urls[1];
    final completer = Completer<
        ({
          String url,
          ({List<BrokerRow> rows, bool hasMatchingTables}) parsed,
        })>();
    final errors = <String, String>{};
    var hasHttpStatusError = false;
    var secondStarted = false;
    var completedCount = 0;
    Timer? hedgeTimer;

    void cancelHedgeTimer() {
      hedgeTimer?.cancel();
      if (identical(_activeHedgeTimer, hedgeTimer)) {
        _activeHedgeTimer = null;
      }
      hedgeTimer = null;
    }

    void recordFailure(String url, Object error) {
      final msg = error.toString().replaceFirst('Exception: ', '');
      errors[url] = msg;
      if (msg.startsWith('HTTP ')) {
        hasHttpStatusError = true;
      }
      completedCount++;
    }

    void completeIfAllFailed() {
      if (!completer.isCompleted && completedCount >= 2) {
        final orderedErrors = <String, String>{
          for (final u in urls.take(2))
            if (errors.containsKey(u)) u: errors[u]!,
        };
        completer.completeError(
          _AllBrokerUrlsFailedException(
            errors: orderedErrors,
            hasHttpStatusError: hasHttpStatusError,
          ),
        );
      }
    }

    void startSecond() {
      if (secondStarted || completer.isCompleted || _disposed) return;
      secondStarted = true;
      cancelHedgeTimer();
      _fetchSingleUrl(secondary, timeout).then((result) {
        if (!completer.isCompleted) {
          completer.complete(result);
        }
      }).catchError((Object e) {
        recordFailure(secondary, e);
        completeIfAllFailed();
      });
    }

    final effectiveHedgeDelay =
        fallbackHedgeDelay < timeout ? fallbackHedgeDelay : timeout;
    if (effectiveHedgeDelay > Duration.zero) {
      hedgeTimer = Timer(effectiveHedgeDelay, startSecond);
      _activeHedgeTimer = hedgeTimer;
    }

    _fetchSingleUrl(primary, timeout).then((result) {
      cancelHedgeTimer();
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }).catchError((Object e) {
      cancelHedgeTimer();
      recordFailure(primary, e);
      if (!completer.isCompleted) {
        if (!secondStarted) {
          startSecond();
        } else {
          completeIfAllFailed();
        }
      }
    });

    if (effectiveHedgeDelay <= Duration.zero) {
      startSecond();
    }

    try {
      return await completer.future;
    } finally {
      cancelHedgeTimer();
    }
  }

  Future<void> pollNow({bool manual = false}) async {
    if (_pollInFlight) return;
    final now = DateTime.now();
    if (!manual && !settings.isWithinSchedule(now)) {
      if (!_wasOutsideSchedule) {
        _log('Outside active schedule window (${settings.scheduleStartTime} - ${settings.scheduleEndTime}); background checks paused');
        _wasOutsideSchedule = true;
        notifyListeners();
      }
      return;
    }
    _wasOutsideSchedule = false;

    _pollInFlight = true;
    polling = true;
    lastAttempt = now;
    notifyListeners();

    // Gene - Dec, 9, 2026: keep ordered URLs visible in catch for single-URL unreachable details
    var candidates = const <String>[];
    try {
      /*
      final html = await _fetch(Uri.parse(settings.monitorUrl), settings.requestTimeout);
      final rows = _parser.parse(html);
      final now = DateTime.now();
      // Gene - Nov, 12, 2026: Mark internetConnected true upon successful live fetch.
      internetConnected = true;
      allRows = rows;
      lastSuccess = now;
      lastError = null;
      await _process(rows, now);
      */
      /*
      // Gene - Nov, 13, 2026: Automatically follow up WebBrokerMonitorV2 HTML shells with /api/values/BrokerRequests/ JSON fetch while preserving compatibility with server-rendered HTML and direct JSON URLs.
      final baseUri = Uri.parse(settings.monitorUrl);
      final rawBody = await _fetch(baseUri, settings.requestTimeout);
      var parsed = _parser.parseDetailed(rawBody);
      if (parsed.rows.isEmpty &&
          BrokerPageParser.looksLikeWebBrokerMonitorV2Shell(rawBody)) {
        final apiUri = baseUri.resolve('/api/values/BrokerRequests/');
        final jsonBody = await _fetch(apiUri, settings.requestTimeout);
        parsed = _parser.parseDetailed(jsonBody);
      }
      final rows = parsed.rows;
      final now = DateTime.now();
      internetConnected = true;
      allRows = rows;
      lastSuccess = now;
      lastError = null;
      /*
      await _process(rows, now, hasMatchingTables: parsed.hasMatchingTables);
      */
      // Gene - Nov, 24, 2026: Forward manual flag so explicit Refresh runs a fresh Check 1 even for previously cleared Base URL watch signatures.
      await _process(
        rows,
        now,
        hasMatchingTables: parsed.hasMatchingTables,
        manual: manual,
      );
      */
      // Gene - Nov, 20, 2026: Poll configured broker URLs with sticky-first + staggered hedge failover and track the working URL.
      // final candidates = _orderedMonitorUrls();
      candidates = _orderedMonitorUrls();
      // Gene - Dec, 8, 2026: skip polling cleanly when no broker monitor URL is configured yet
      if (candidates.isEmpty) {
        activeMonitorUrl = null;
        allRows = const [];
        failingRows = const [];
        lastError = null;
        warning = 'No broker monitor URL configured. Open Settings to add one.';
        return;
      }
      final fetched =
          await _fetchFirstWorkingUrl(candidates, settings.requestTimeout);
      if (_disposed) return;

      final previousActive = activeMonitorUrl;
      activeMonitorUrl = fetched.url;
      if (previousActive != null && previousActive != fetched.url) {
        _log('Switched active Broker URL to ${fetched.url}');
      } else if (previousActive == null &&
          candidates.length > 1 &&
          fetched.url != candidates.first) {
        _log('Primary Broker URL unavailable; using ${fetched.url}');
      }

      final parsed = fetched.parsed;
      final rows = parsed.rows;
      final now = DateTime.now();
      internetConnected = true;
      allRows = rows;
      lastSuccess = now;
      lastError = null;
      /*
      await _process(rows, now, hasMatchingTables: parsed.hasMatchingTables);
      */
      // Gene - Nov, 24, 2026: Forward manual flag so explicit Refresh runs a fresh Check 1 even for previously cleared Base URL watch signatures.
      await _process(
        rows,
        now,
        hasMatchingTables: parsed.hasMatchingTables,
        manual: manual,
      );
    } catch (e) {
      /*
      final now = DateTime.now();
      final message = e.toString().replaceFirst('Exception: ', '');
      final result = _engine.onFetchFailure(_state, now, message);
      _state = result.state;
      await alertStateStore.save(_state);
      lastError = message;
      _log('Fetch failed (${_state.consecutiveFetchFailures}x): $message');
      await _dispatch(result.events, now);
      */
      /*
      // Gene - Nov, 12, 2026: Verify internet connectivity on transport fetch errors so local offline drops never mutate AlertState or send false unreachable/reachable Teams cards.
      final now = DateTime.now();
      final message = e.toString().replaceFirst('Exception: ', '');
      final isHttpStatusError = message.startsWith('HTTP ');
      if (!isHttpStatusError) {
        final isOnline = await connectivityChecker.isInternetAlive();
        if (!isOnline) {
          if (internetConnected) {
            _log('⚠️ Local internet disconnected; suppressing broker unreachable alert.');
          }
          internetConnected = false;
          return;
        }
      }
      internetConnected = true;
      final result = _engine.onFetchFailure(_state, now, message);
      _state = result.state;
      await alertStateStore.save(_state);
      lastError = message;
      _log('Fetch failed (${_state.consecutiveFetchFailures}x): $message');
      await _dispatch(result.events, now);
      */
      // Gene - Nov, 20, 2026: Handle single or aggregated multi-URL fetch failures while preserving HTTP status error vs offline checks.
      if (_disposed) return;
      final now = DateTime.now();
      final isAllFailed = e is _AllBrokerUrlsFailedException;
      final message = e.toString().replaceFirst('Exception: ', '');
      final isHttpStatusError =
          isAllFailed ? e.hasHttpStatusError : message.startsWith('HTTP ');
      if (!isHttpStatusError) {
        final isOnline = await connectivityChecker.isInternetAlive();
        if (_disposed) return;
        if (!isOnline) {
          if (internetConnected) {
            _log('⚠️ Local internet disconnected; suppressing broker unreachable alert.');
          }
          internetConnected = false;
          return;
        }
      }
      internetConnected = true;
      /*
      final result = _engine.onFetchFailure(_state, now, message);
      _state = result.state;
      await alertStateStore.save(_state);
      lastError = message;
      _log('Fetch failed (${_state.consecutiveFetchFailures}x): $message');
      await _dispatch(result.events, now);
      */
      // Gene - Dec, 9, 2026: gate unreachable alert state, alarm, and notifications on unreachableAlerts
      final unreachableDetail = isAllFailed || candidates.isEmpty
          ? message
          : '${candidates.first}: $message';
      if (settings.unreachableAlerts) {
        final result = _engine.onFetchFailure(_state, now, unreachableDetail);
        _state = result.state;
        await alertStateStore.save(_state);
        lastError = message;
        _log('Fetch failed (${_state.consecutiveFetchFailures}x): $message');
        if (isBrokerUrlUnreachableAlertActive) {
          if (_alarm.update(_currentCriticalAlarmKeys(), now)) {
            await _playAlarm();
          }
        }
        await _dispatch(result.events, now);
      } else {
        _state = AlertState(
          active: _state.active,
          lastAlertedAt: _state.lastAlertedAt,
          consecutiveFetchFailures: _state.consecutiveFetchFailures + 1,
        );
        lastError = message;
        _log(
          'Fetch failed (${_state.consecutiveFetchFailures}x, unreachable alerts off): $message',
        );
      }
    } finally {
      polling = false;
      _pollInFlight = false;
      /*
      onAlert?.call(failingRows, alarmActive);
      notifyListeners();
      */
      // Gene - Nov, 20, 2026: Guard post-poll notifications against controller disposal during async fetches.
      if (!_disposed) {
        onAlert?.call(failingRows, alarmActive);
        notifyListeners();
      }
    }
  }

  final Set<String> _dismissedIncidents = {};

  /// True if this row incident has been dismissed or marked recovered by an operator.
  bool isIncidentDismissed(BrokerRow row) =>
      _dismissedIncidents.contains('${row.key}|${row.time}');

  /// Evaluates rules against [rows], runs the alert engine, dispatches.
  /*
  Future<void> _process(List<BrokerRow> rows, DateTime now) async {
    matches = _evaluator.evaluate(rows);
    // Prune dismissed keys that are no longer present on the page
    _dismissedIncidents.retainAll({for (final r in rows) '${r.key}|${r.time}'});

    final seen = <String>{};
    failingRows = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row) && seen.add(m.row.key)) m.row
    ];
    warning = rows.isEmpty
        ? 'No matching tables found on the page'
        : !_evaluator.hasAlertRules
            ? 'No alert rules are enabled'
            : null;
  */
  // Gene - Nov, 13, 2026: Accept optional hasMatchingTables so empty WebBrokerMonitorV2 failed tables do not raise a false "No matching tables found" warning.
  /*
  Future<void> _process(
    List<BrokerRow> rows,
    DateTime now, {
    bool? hasMatchingTables,
  }) async {
    matches = _evaluator.evaluate(rows);
    // Prune dismissed keys that are no longer present on the page
    _dismissedIncidents.retainAll({for (final r in rows) '${r.key}|${r.time}'});

    final seen = <String>{};
    failingRows = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row) && seen.add(m.row.key)) m.row
    ];
    final tablesMatched = hasMatchingTables ?? rows.isNotEmpty;
    warning = (rows.isEmpty && !tablesMatched)
        ? 'No matching tables found on the page'
        : !_evaluator.hasAlertRules
            ? 'No alert rules are enabled'
            : null;
    final activeMatches = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row)) m
    ];
    final result = _engine.onPoll(_state, activeMatches, now);
    _state = result.state;
    await alertStateStore.save(_state);
    /*
    final criticalKeys = {
      for (final m in activeMatches)
        if (m.rule.severity == Severity.critical && m.rule.sound) m.key,
    };
    */
    // Gene - Nov, 24, 2026: Track critical alarm keys per App across polls.
    final criticalKeys = {
      for (final m in activeMatches)
        if (m.rule.severity == Severity.critical && m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    };
    if (_alarm.update(criticalKeys, now)) await _playAlarm();
    _log('Polled: ${rows.length} rows, ${matches.length} matches, '
        '${failingRows.length} failing');
    for (final e in _evaluator.invalid.entries) {
      _log('Rule skipped (${e.key}): ${e.value}');
    }
    await _dispatch(result.events, now);
  }
  */
  /*
  // Gene - Nov, 24, 2026: Added per-rule live Client Base URL verification gate after broker conditions match: suppress when URL responds OK (busy), alert when URL is down.
  Future<_BaseUrlVerification> _verifyClientUrlForApp(
    String appKey,
    String appName,
  ) async {
    final endpoint = ClientEndpoint.matchForApp(appName, clientMonitor.endpoints);
    if (endpoint == null) {
      _log(
        'Base URL check skipped for ${appName.isEmpty ? appKey : appName}: '
        'no matching URL in Client URLs — proceeding with broker alert',
      );
      return const _BaseUrlVerification(
        decision: _UrlGateDecision.allow,
        statusLabel: 'Not configured in Client URLs',
      );
    }

    final timeout = Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 15));
    var result = await clientMonitor.checker.check(endpoint, timeout: timeout);
    if (_disposed) {
      return const _BaseUrlVerification(
        decision: _UrlGateDecision.offlineIndeterminate,
      );
    }

    if (result.isUp) {
      _log(
        'Base URL check OK for ${endpoint.subdomain} (${endpoint.url}, '
        'HTTP ${result.statusCode ?? 200}, ${result.latencyMs}ms) '
        '— suppressing alert (busy, not down)',
      );
      return _BaseUrlVerification(
        decision: _UrlGateDecision.suppress,
        statusLabel: 'OK — HTTP ${result.statusCode ?? 200} (${endpoint.url})',
      );
    }

    if (result.isNetworkError) {
      final isOnline = await connectivityChecker.isInternetAlive();
      if (_disposed) {
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
      if (!isOnline) {
        internetConnected = false;
        _log(
          '⚠️ Local internet disconnected during base URL check for '
          '${endpoint.subdomain}; suppressing alert.',
        );
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
    }

    if (clientMonitor.retryDelay > Duration.zero) {
      await Future<void>.delayed(clientMonitor.retryDelay);
      if (_disposed) {
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
    }

    result = await clientMonitor.checker.check(
      endpoint,
      timeout: Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 10)),
    );
    if (_disposed) {
      return const _BaseUrlVerification(
        decision: _UrlGateDecision.offlineIndeterminate,
      );
    }

    if (result.isUp) {
      _log(
        'Base URL check OK on retry for ${endpoint.subdomain} (${endpoint.url}, '
        'HTTP ${result.statusCode ?? 200}, ${result.latencyMs}ms) '
        '— suppressing alert (busy, not down)',
      );
      return _BaseUrlVerification(
        decision: _UrlGateDecision.suppress,
        statusLabel: 'OK — HTTP ${result.statusCode ?? 200} (${endpoint.url})',
      );
    }

    if (result.isNetworkError) {
      final stillOnline = await connectivityChecker.isInternetAlive();
      if (_disposed) {
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
      if (!stillOnline) {
        internetConnected = false;
        _log(
          '⚠️ Local internet disconnected during base URL retry for '
          '${endpoint.subdomain}; suppressing alert.',
        );
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
    }

    final reason = result.error ??
        (result.statusCode != null ? 'HTTP ${result.statusCode}' : 'Unreachable');
    _log(
      'Base URL check DOWN for ${endpoint.subdomain} (${endpoint.url} — $reason) '
      '— confirmed down, alerting',
    );
    return _BaseUrlVerification(
      decision: _UrlGateDecision.allow,
      statusLabel: 'DOWN — $reason (${endpoint.url})',
    );
  }

  List<AlertEvent> _attachClientUrlStatus(
    List<AlertEvent> events,
    Map<String, _BaseUrlVerification> verifications,
  ) {
    if (verifications.isEmpty) return events;
    return [
      for (final event in events)
        if (event.rule?.checkClientUrlDown != true || event.rows.isEmpty)
          event
        else
          () {
            final statusByApp = <String, String>{};
            for (final row in event.rows) {
              final appKey = AlertEngine.appKeyFor(row);
              final status = verifications[appKey]?.statusLabel;
              if (status != null && status.isNotEmpty) {
                statusByApp[appKey] = status;
              }
            }
            return statusByApp.isEmpty
                ? event
                : event.copyWith(
                    clientUrlStatusByAppKey: Map.unmodifiable(statusByApp),
                  );
          }(),
    ];
  }

  Future<void> _process(
    List<BrokerRow> rows,
    DateTime now, {
    bool? hasMatchingTables,
  }) async {
    final rawMatches = _evaluator.evaluate(rows);
    // Prune dismissed keys that are no longer present on the page
    _dismissedIncidents.retainAll({for (final r in rows) '${r.key}|${r.time}'});

    final appsToCheck = <String, String>{};
    for (final m in rawMatches) {
      if (m.rule.kind == RuleKind.alert &&
          m.rule.checkClientUrlDown &&
          !isIncidentDismissed(m.row)) {
        final appKey = AlertEngine.appKeyFor(m.row);
        appsToCheck.putIfAbsent(appKey, () => m.row.app.trim());
      }
    }

    final verifications = <String, _BaseUrlVerification>{};
    if (appsToCheck.isNotEmpty) {
      await Future.wait([
        for (final entry in appsToCheck.entries)
          _verifyClientUrlForApp(entry.key, entry.value).then((v) {
            verifications[entry.key] = v;
          }),
      ]);
      if (_disposed) return;
    }

    var suppressedCount = 0;
    final filteredMatches = <RuleMatch>[];
    for (final m in rawMatches) {
      if (m.rule.kind == RuleKind.alert &&
          m.rule.checkClientUrlDown &&
          !isIncidentDismissed(m.row)) {
        final appKey = AlertEngine.appKeyFor(m.row);
        final decision = verifications[appKey]?.decision;
        if (decision == _UrlGateDecision.suppress) {
          suppressedCount++;
          continue;
        }
        if (decision == _UrlGateDecision.offlineIndeterminate &&
            !_state.active.containsKey(appKey)) {
          suppressedCount++;
          continue;
        }
      }
      filteredMatches.add(m);
    }

    matches = filteredMatches;
    final seen = <String>{};
    failingRows = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row) && seen.add(m.row.key)) m.row
    ];
    final tablesMatched = hasMatchingTables ?? rows.isNotEmpty;
    warning = (rows.isEmpty && !tablesMatched)
        ? 'No matching tables found on the page'
        : !_evaluator.hasAlertRules
            ? 'No alert rules are enabled'
            : null;
    final activeMatches = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row)) m
    ];
    final result = _engine.onPoll(_state, activeMatches, now);
    _state = result.state;
    await alertStateStore.save(_state);

    // Gene - Nov, 24, 2026: Track critical alarm keys per App across polls.
    final criticalKeys = {
      for (final m in activeMatches)
        if (m.rule.severity == Severity.critical && m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    };
    if (_alarm.update(criticalKeys, now)) await _playAlarm();
    final suppressedNote = suppressedCount > 0
        ? ' ($suppressedCount suppressed by base URL check)'
        : '';
    _log('Polled: ${rows.length} rows, ${matches.length} matches, '
        '${failingRows.length} failing$suppressedNote');
    for (final e in _evaluator.invalid.entries) {
      _log('Rule skipped (${e.key}): ${e.value}');
    }
    final enrichedEvents = _attachClientUrlStatus(result.events, verifications);
    await _dispatch(enrichedEvents, now);
  }
  */
  // Gene - Nov, 24, 2026: Upgraded Client Base URL verification gate with non-blocking multi-check follow-up watches (default 5x every 60s) so gradual failures alert as soon as the URL goes down.
  static String _watchKey(String ruleId, String appKey) => '$ruleId|$appKey';

  static String _failureSignature(List<BrokerRow> rows) {
    final parts = [
      for (final r in rows) '${r.key}|${r.time}|${r.occurrences}',
    ]..sort();
    return parts.join(';');
  }

  static String _formatWatchInterval(Duration interval) {
    if (interval.inSeconds >= 60 && interval.inSeconds % 60 == 0) {
      return '${interval.inMinutes}m';
    }
    if (interval.inMilliseconds < 1000) {
      return '${interval.inMilliseconds}ms';
    }
    return '${interval.inSeconds}s';
  }

  void _cancelAllUrlWatches({bool clearSignatures = false}) {
    for (final watch in _activeUrlWatches.values) {
      watch.timer?.cancel();
      watch.timer = null;
    }
    _activeUrlWatches.clear();
    _confirmedDownFromWatch.clear();
    if (clearSignatures) {
      _clearedWatchSignatures.clear();
    }
  }

  void _cancelWatchesForDismissedApp(String appKey) {
    final toRemove = <String>[];
    for (final entry in _activeUrlWatches.entries) {
      if (entry.value.appKey != appKey) continue;
      final hasRemaining = entry.value.matches.any(
        (m) => !isIncidentDismissed(m.row),
      );
      if (!hasRemaining) {
        entry.value.timer?.cancel();
        entry.value.timer = null;
        toRemove.add(entry.key);
      }
    }
    for (final key in toRemove) {
      _activeUrlWatches.remove(key);
    }
  }

  Future<_BaseUrlVerification> _verifyClientUrlForApp(
    String appKey,
    String appName, {
    int attempt = 1,
    int maxAttempts = 1,
  }) async {
    final checkTag = maxAttempts > 1 ? ' $attempt/$maxAttempts' : '';
    final endpoint = ClientEndpoint.matchForApp(appName, clientMonitor.endpoints);
    if (endpoint == null) {
      _log(
        'Base URL check$checkTag skipped for ${appName.isEmpty ? appKey : appName}: '
        'no matching URL in Client URLs — proceeding with broker alert',
      );
      return const _BaseUrlVerification(
        decision: _UrlGateDecision.allow,
        statusLabel: 'Not configured in Client URLs',
      );
    }

    final timeout = Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 15));
    var result = await clientMonitor.checker.check(endpoint, timeout: timeout);
    if (_disposed) {
      return const _BaseUrlVerification(
        decision: _UrlGateDecision.offlineIndeterminate,
      );
    }

    if (result.isUp) {
      _log(
        'Base URL check$checkTag OK for ${endpoint.subdomain} (${endpoint.url}, '
        'HTTP ${result.statusCode ?? 200}, ${result.latencyMs}ms) '
        '— suppressing alert (busy, not down)',
      );
      return _BaseUrlVerification(
        decision: _UrlGateDecision.suppress,
        statusLabel: 'OK — HTTP ${result.statusCode ?? 200} (${endpoint.url})',
      );
    }

    if (result.isNetworkError) {
      final isOnline = await connectivityChecker.isInternetAlive();
      if (_disposed) {
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
      if (!isOnline) {
        internetConnected = false;
        _log(
          '⚠️ Local internet disconnected during base URL check$checkTag for '
          '${endpoint.subdomain}; suppressing alert.',
        );
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
    }

    if (clientMonitor.retryDelay > Duration.zero) {
      await Future<void>.delayed(clientMonitor.retryDelay);
      if (_disposed) {
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
    }

    result = await clientMonitor.checker.check(
      endpoint,
      timeout: Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 10)),
    );
    if (_disposed) {
      return const _BaseUrlVerification(
        decision: _UrlGateDecision.offlineIndeterminate,
      );
    }

    if (result.isUp) {
      _log(
        'Base URL check$checkTag OK on retry for ${endpoint.subdomain} (${endpoint.url}, '
        'HTTP ${result.statusCode ?? 200}, ${result.latencyMs}ms) '
        '— suppressing alert (busy, not down)',
      );
      return _BaseUrlVerification(
        decision: _UrlGateDecision.suppress,
        statusLabel: 'OK — HTTP ${result.statusCode ?? 200} (${endpoint.url})',
      );
    }

    if (result.isNetworkError) {
      final stillOnline = await connectivityChecker.isInternetAlive();
      if (_disposed) {
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
      if (!stillOnline) {
        internetConnected = false;
        _log(
          '⚠️ Local internet disconnected during base URL retry$checkTag for '
          '${endpoint.subdomain}; suppressing alert.',
        );
        return const _BaseUrlVerification(
          decision: _UrlGateDecision.offlineIndeterminate,
        );
      }
    }

    final reason = result.error ??
        (result.statusCode != null ? 'HTTP ${result.statusCode}' : 'Unreachable');
    final attemptSuffix = maxAttempts > 1 ? ' (check $attempt/$maxAttempts)' : '';
    _log(
      'Base URL check$checkTag DOWN for ${endpoint.subdomain} (${endpoint.url} — $reason) '
      '— confirmed down, alerting',
    );
    return _BaseUrlVerification(
      decision: _UrlGateDecision.allow,
      statusLabel: 'DOWN$attemptSuffix — $reason (${endpoint.url})',
    );
  }

  void _startBaseUrlWatch(
    String watchKey,
    _GatedGroup group, {
    int attemptsDone = 1,
  }) {
    final existing = _activeUrlWatches.remove(watchKey);
    existing?.timer?.cancel();
    final interval = clientUrlWatchIntervalOverride ?? group.rule.clientUrlCheckInterval;
    final watch = _BaseUrlWatch(
      watchKey: watchKey,
      rule: group.rule,
      appKey: group.appKey,
      appName: group.appName,
      matches: group.matches,
      signature: group.signature,
      attemptsDone: attemptsDone,
      maxAttempts: group.rule.clientUrlCheckCount,
      interval: interval,
    );
    _activeUrlWatches[watchKey] = watch;
    _scheduleNextWatchTick(watch);
  }

  void _scheduleNextWatchTick(_BaseUrlWatch watch) {
    if (_disposed) return;
    watch.timer?.cancel();
    watch.timer = Timer(watch.interval, () => unawaited(_runWatchTick(watch)));
  }

  Future<void> _runWatchTick(_BaseUrlWatch watch) async {
    if (_disposed || _activeUrlWatches[watch.watchKey] != watch || watch.inFlight) {
      return;
    }
    watch.inFlight = true;
    watch.attemptsDone++;
    final attempt = watch.attemptsDone;
    try {
      final verification = await _verifyClientUrlForApp(
        watch.appKey,
        watch.appName,
        attempt: attempt,
        maxAttempts: watch.maxAttempts,
      );
      if (_disposed || _activeUrlWatches[watch.watchKey] != watch) return;

      if (verification.decision == _UrlGateDecision.allow) {
        _activeUrlWatches.remove(watch.watchKey);
        watch.timer?.cancel();
        watch.timer = null;
        if (_pollInFlight) {
          _confirmedDownFromWatch[watch.watchKey] = verification;
        } else {
          await _applyConfirmedWatchDown(watch, verification);
        }
        return;
      }

      final displayApp = watch.appName.isEmpty ? watch.appKey : watch.appName;
      if (attempt >= watch.maxAttempts) {
        _activeUrlWatches.remove(watch.watchKey);
        watch.timer?.cancel();
        watch.timer = null;
        if (verification.decision == _UrlGateDecision.suppress) {
          _clearedWatchSignatures[watch.watchKey] = watch.signature;
          _log(
            'Base URL check $attempt/${watch.maxAttempts} OK for $displayApp '
            '— all ${watch.maxAttempts} checks passed; alert suppressed',
          );
        } else {
          _log(
            'Base URL check $attempt/${watch.maxAttempts} inconclusive for '
            '$displayApp — watch finished without alerting',
          );
        }
        if (!_disposed) notifyListeners();
      } else {
        final stateText =
            verification.decision == _UrlGateDecision.suppress ? 'OK' : 'inconclusive';
        _log(
          'Base URL check $attempt/${watch.maxAttempts} $stateText for $displayApp '
          '— ${watch.maxAttempts - attempt} check(s) remaining',
        );
        _scheduleNextWatchTick(watch);
      }
    } finally {
      watch.inFlight = false;
    }
  }

  Future<void> _applyConfirmedWatchDown(
    _BaseUrlWatch watch,
    _BaseUrlVerification verification,
  ) async {
    if (_disposed) return;
    final validWatchMatches = [
      for (final m in watch.matches)
        if (!isIncidentDismissed(m.row)) m,
    ];
    if (validWatchMatches.isEmpty) return;

    final mergedByKey = <String, RuleMatch>{
      for (final m in matches) m.key: m,
      for (final m in validWatchMatches) m.key: m,
    };
    matches = mergedByKey.values.toList();
    final seen = <String>{};
    failingRows = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row) && seen.add(m.row.key)) m.row,
    ];
    final activeMatches = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row)) m,
    ];
    final now = DateTime.now();
    final result = _engine.onPoll(_state, activeMatches, now);
    _state = result.state;
    await alertStateStore.save(_state);
    if (_disposed) return;

    /*
    final criticalKeys = {
      for (final m in activeMatches)
        if (m.rule.severity == Severity.critical && m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    };
    */
    // Gene - Dec, 9, 2026: preserve unreachable alarm key alongside active rule alarm keys
    final criticalKeys = _currentCriticalAlarmKeys(activeMatches);
    if (_alarm.update(criticalKeys, now)) await _playAlarm();

    final displayApp = watch.appName.isEmpty ? watch.appKey : watch.appName;
    _log(
      'Base URL watch confirmed DOWN (${watch.attemptsDone}/${watch.maxAttempts}) '
      'for $displayApp — triggering alert',
    );
    final enrichedEvents = _attachClientUrlStatus(
      result.events,
      {watch.watchKey: verification},
      byAppFallback: {watch.appKey: verification},
    );
    await _dispatch(enrichedEvents, now);
    if (!_disposed) {
      onAlert?.call(failingRows, alarmActive);
      notifyListeners();
    }
  }

  List<AlertEvent> _attachClientUrlStatus(
    List<AlertEvent> events,
    Map<String, _BaseUrlVerification> byWatchKey, {
    Map<String, _BaseUrlVerification> byAppFallback = const {},
  }) {
    if (byWatchKey.isEmpty && byAppFallback.isEmpty) return events;
    return [
      for (final event in events)
        if (event.rule?.checkClientUrlDown != true || event.rows.isEmpty)
          event
        else
          () {
            final statusByApp = <String, String>{};
            final ruleId = event.rule!.id;
            for (final row in event.rows) {
              final appKey = AlertEngine.appKeyFor(row);
              final status =
                  (byWatchKey[_watchKey(ruleId, appKey)] ?? byAppFallback[appKey])
                      ?.statusLabel;
              if (status != null && status.isNotEmpty) {
                statusByApp[appKey] = status;
              }
            }
            return statusByApp.isEmpty
                ? event
                : event.copyWith(
                    clientUrlStatusByAppKey: Map.unmodifiable(statusByApp),
                  );
          }(),
    ];
  }

  Future<void> _process(
    List<BrokerRow> rows,
    DateTime now, {
    bool? hasMatchingTables,
    bool manual = false,
  }) async {
    final rawMatches = _evaluator.evaluate(rows);
    // Prune dismissed keys that are no longer present on the page
    _dismissedIncidents.retainAll({for (final r in rows) '${r.key}|${r.time}'});

    if (manual) {
      _clearedWatchSignatures.clear();
      _cancelAllUrlWatches();
    }

    final groupedBuckets = <String, List<RuleMatch>>{};
    for (final m in rawMatches) {
      if (m.rule.kind == RuleKind.alert &&
          m.rule.checkClientUrlDown &&
          !isIncidentDismissed(m.row)) {
        final appKey = AlertEngine.appKeyFor(m.row);
        final wk = _watchKey(m.rule.id, appKey);
        groupedBuckets.putIfAbsent(wk, () => []).add(m);
      }
    }

    final gatedGroups = <String, _GatedGroup>{};
    for (final entry in groupedBuckets.entries) {
      final list = entry.value;
      final rule = list.first.rule;
      final appKey = AlertEngine.appKeyFor(list.first.row);
      var appName = '';
      for (final m in list) {
        final trimmed = m.row.app.trim();
        if (trimmed.isNotEmpty) {
          appName = trimmed;
          break;
        }
      }
      gatedGroups[entry.key] = _GatedGroup(
        rule: rule,
        appKey: appKey,
        appName: appName,
        matches: List.unmodifiable(list),
        signature: _failureSignature([for (final m in list) m.row]),
      );
    }

    // Prune watches and cleared signatures whose matches disappeared from the poll.
    final staleWatchKeys = [
      for (final key in _activeUrlWatches.keys)
        if (!gatedGroups.containsKey(key)) key,
    ];
    for (final key in staleWatchKeys) {
      final removed = _activeUrlWatches.remove(key);
      removed?.timer?.cancel();
      removed?.timer = null;
    }
    _clearedWatchSignatures.removeWhere((key, _) => !gatedGroups.containsKey(key));
    _confirmedDownFromWatch.removeWhere((key, _) => !gatedGroups.containsKey(key));

    // Decide which apps need a live Check 1 right now.
    final appsToCheck = <String, ({String appName, int maxAttempts})>{};
    for (final entry in gatedGroups.entries) {
      final wk = entry.key;
      final group = entry.value;
      if (_confirmedDownFromWatch.containsKey(wk)) continue;
      if (_activeUrlWatches.containsKey(wk)) {
        final watch = _activeUrlWatches[wk]!;
        watch.matches = group.matches;
        watch.signature = group.signature;
        continue;
      }
      final isActiveApp = _state.active.containsKey(group.appKey);
      if (!isActiveApp && _clearedWatchSignatures[wk] == group.signature) {
        continue;
      }
      _clearedWatchSignatures.remove(wk);
      final targetAttempts = isActiveApp ? 1 : group.rule.clientUrlCheckCount;
      final prev = appsToCheck[group.appKey];
      if (prev == null) {
        appsToCheck[group.appKey] = (
          appName: group.appName,
          maxAttempts: targetAttempts,
        );
      } else {
        appsToCheck[group.appKey] = (
          appName: prev.appName.isNotEmpty ? prev.appName : group.appName,
          maxAttempts:
              prev.maxAttempts > targetAttempts ? prev.maxAttempts : targetAttempts,
        );
      }
    }

    final check1Verifications = <String, _BaseUrlVerification>{};
    if (appsToCheck.isNotEmpty) {
      await Future.wait([
        for (final entry in appsToCheck.entries)
          _verifyClientUrlForApp(
            entry.key,
            entry.value.appName,
            attempt: 1,
            maxAttempts: entry.value.maxAttempts,
          ).then((v) {
            check1Verifications[entry.key] = v;
          }),
      ]);
      if (_disposed) return;
    }

    final verificationsByWatchKey = <String, _BaseUrlVerification>{};
    final allowedWatchKeys = <String>{};
    for (final entry in gatedGroups.entries) {
      final wk = entry.key;
      final group = entry.value;

      final watchConfirmed = _confirmedDownFromWatch.remove(wk);
      if (watchConfirmed != null) {
        verificationsByWatchKey[wk] = watchConfirmed;
        allowedWatchKeys.add(wk);
        continue;
      }
      if (_activeUrlWatches.containsKey(wk)) {
        continue;
      }
      final isActiveApp = _state.active.containsKey(group.appKey);
      if (!isActiveApp && _clearedWatchSignatures[wk] == group.signature) {
        continue;
      }

      final verification = check1Verifications[group.appKey];
      if (verification == null) continue;
      verificationsByWatchKey[wk] = verification;

      if (verification.decision == _UrlGateDecision.allow) {
        allowedWatchKeys.add(wk);
      } else if (verification.decision == _UrlGateDecision.suppress) {
        if (isActiveApp) {
          _clearedWatchSignatures[wk] = group.signature;
        } else if (group.rule.clientUrlCheckCount > 1) {
          _startBaseUrlWatch(wk, group, attemptsDone: 1);
          final intervalLabel = _formatWatchInterval(
            clientUrlWatchIntervalOverride ?? group.rule.clientUrlCheckInterval,
          );
          final displayApp = group.appName.isEmpty ? group.appKey : group.appName;
          _log(
            'Base URL check 1/${group.rule.clientUrlCheckCount} OK for $displayApp '
            '— scheduling ${group.rule.clientUrlCheckCount - 1} follow-up '
            'check(s) every $intervalLabel',
          );
        }
      } else {
        // offlineIndeterminate
        if (isActiveApp) {
          allowedWatchKeys.add(wk);
        } else if (group.rule.clientUrlCheckCount > 1) {
          _startBaseUrlWatch(wk, group, attemptsDone: 1);
        }
      }
    }

    var suppressedCount = 0;
    final filteredMatches = <RuleMatch>[];
    for (final m in rawMatches) {
      if (m.rule.kind == RuleKind.alert &&
          m.rule.checkClientUrlDown &&
          !isIncidentDismissed(m.row)) {
        final wk = _watchKey(m.rule.id, AlertEngine.appKeyFor(m.row));
        if (!allowedWatchKeys.contains(wk)) {
          suppressedCount++;
          continue;
        }
      }
      filteredMatches.add(m);
    }

    matches = filteredMatches;
    final seen = <String>{};
    failingRows = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row) && seen.add(m.row.key)) m.row
    ];
    final tablesMatched = hasMatchingTables ?? rows.isNotEmpty;
    warning = (rows.isEmpty && !tablesMatched)
        ? 'No matching tables found on the page'
        : !_evaluator.hasAlertRules
            ? 'No alert rules are enabled'
            : null;
    final activeMatches = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row)) m
    ];
    final result = _engine.onPoll(_state, activeMatches, now);
    _state = result.state;
    await alertStateStore.save(_state);

    /*
    // Gene - Nov, 24, 2026: Track critical alarm keys per App across polls.
    final criticalKeys = {
      for (final m in activeMatches)
        if (m.rule.severity == Severity.critical && m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    };
    */
    // Gene - Dec, 9, 2026: include or clear unreachable alarm key across polls
    final criticalKeys = _currentCriticalAlarmKeys(activeMatches);
    if (_alarm.update(criticalKeys, now)) await _playAlarm();
    final suppressedNote = suppressedCount > 0
        ? ' ($suppressedCount suppressed by base URL check)'
        : '';
    _log('Polled: ${rows.length} rows, ${matches.length} matches, '
        '${failingRows.length} failing$suppressedNote');
    for (final e in _evaluator.invalid.entries) {
      _log('Rule skipped (${e.key}): ${e.value}');
    }
    /*
    final enrichedEvents = _attachClientUrlStatus(
      result.events,
      verificationsByWatchKey,
      byAppFallback: check1Verifications,
    );
    */
    // Gene - Dec, 9, 2026: attach active broker URL detail to reachable recovery events
    final enrichedEvents = [
      for (final event in _attachClientUrlStatus(
        result.events,
        verificationsByWatchKey,
        byAppFallback: check1Verifications,
      ))
        if (event.kind == AlertKind.reachable &&
            event.detail.isEmpty &&
            activeMonitorUrl != null &&
            activeMonitorUrl!.isNotEmpty)
          AlertEvent(
            AlertKind.reachable,
            const [],
            detail: '${activeMonitorUrl!} is responding again.',
          )
        else
          event,
    ];
    await _dispatch(enrichedEvents, now);
  }

  /*
  Future<void> _dispatch(List<AlertEvent> events, DateTime now) async {
    for (final event in events) {
      _log('Alert: $event');
      final rule = event.rule;
      if (rule != null &&
          rule.sound &&
          rule.severity != Severity.critical &&
          (event.kind == AlertKind.newFailure || event.kind == AlertKind.stillFailing)) {
        await _playAlarm();
      }
      final wantDesktop = rule?.desktop ?? settings.unreachableAlerts;
      final wantTeams = rule?.teams ?? settings.unreachableAlerts;
      if (settings.desktopNotifications && wantDesktop) {
        try {
          await desktop.show(event);
        } catch (e) {
          _log('Desktop notification failed: $e');
        }
      }
      if (settings.teamsEnabled && wantTeams) {
        // Gene - Nov, 12, 2026: Pre-send internet canary gate for unreachable alerts so transient reconnect races never post false unreachable cards to Teams.
        if (event.kind == AlertKind.unreachable) {
          final onlineBeforeTeams = await connectivityChecker.isInternetAlive();
          if (!onlineBeforeTeams) {
            internetConnected = false;
            _log('⚠️ Internet offline right before Teams unreachable alert; suppressed.');
            continue;
          }
        }
        final activeWebhooks = settings.effectiveWebhooks
            .where((w) => w.isEnabled && w.url.trim().isNotEmpty);
        for (final webhook in activeWebhooks) {
          try {
            /*
            await teams.send(
              webhook.url.trim(),
              buildTeamsCard(event, monitorUrl: settings.monitorUrl, now: now),
            );
            */
            /*
            // Gene - Nov, 19, 2026: Pass configured Teams alert description template when dispatching alerts.
            await teams.send(
              webhook.url.trim(),
              buildTeamsCard(
                event,
                monitorUrl: settings.monitorUrl,
                now: now,
                descriptionTemplate: settings.teamsAlertDescription,
              ),
            );
            */
            // Gene - Nov, 20, 2026: Link Teams alert Open monitor action to the active working broker URL.
            await teams.send(
              webhook.url.trim(),
              buildTeamsCard(
                event,
                monitorUrl: effectiveMonitorUrl,
                now: now,
                descriptionTemplate: settings.teamsAlertDescription,
              ),
            );
          } catch (e) {
            final target = webhook.name.isNotEmpty ? webhook.name : webhook.url;
            _log('Teams post failed ($target): $e');
          }
        }
      }
    }
  }
  */
  // Gene - Nov, 24, 2026: Group same-kind events across rules/Apps per channel (Desktop & Teams) so multi-App failures send 1 combined message and non-critical chimes play at most once per poll.
  Future<void> _dispatch(List<AlertEvent> events, DateTime now) async {
    var playNonCriticalSound = false;
    for (final event in events) {
      _log('Alert: $event');
      final rule = event.rule;
      if (rule != null &&
          rule.sound &&
          rule.severity != Severity.critical &&
          (event.kind == AlertKind.newFailure ||
              event.kind == AlertKind.stillFailing)) {
        playNonCriticalSound = true;
      }
    }
    if (playNonCriticalSound) {
      await _playAlarm();
    }

    final desktopEvents = [
      for (final event in events)
        if (event.rule?.desktop ?? settings.unreachableAlerts) event,
    ];
    if (settings.desktopNotifications && desktopEvents.isNotEmpty) {
      for (final grouped in AlertEvent.groupByKind(desktopEvents)) {
        try {
          await desktop.show(grouped);
        } catch (e) {
          _log('Desktop notification failed: $e');
        }
      }
    }

    final teamsEvents = [
      for (final event in events)
        if (event.rule?.teams ?? settings.unreachableAlerts) event,
    ];
    if (settings.teamsEnabled && teamsEvents.isNotEmpty) {
      final activeWebhooks = settings.effectiveWebhooks
          .where((w) => w.isEnabled && w.url.trim().isNotEmpty)
          .toList();
      for (final grouped in AlertEvent.groupByKind(teamsEvents)) {
        // Gene - Nov, 12, 2026: Pre-send internet canary gate for unreachable alerts so transient reconnect races never post false unreachable cards to Teams.
        if (grouped.kind == AlertKind.unreachable) {
          final onlineBeforeTeams = await connectivityChecker.isInternetAlive();
          if (!onlineBeforeTeams) {
            internetConnected = false;
            _log('⚠️ Internet offline right before Teams unreachable alert; suppressed.');
            continue;
          }
        }
        /*
        for (final webhook in activeWebhooks) {
          try {
            await teams.send(
              webhook.url.trim(),
              buildTeamsCard(
                grouped,
                monitorUrl: effectiveMonitorUrl,
                now: now,
                descriptionTemplate: settings.teamsAlertDescription,
              ),
            );
          } catch (e) {
            final target = webhook.name.isNotEmpty ? webhook.name : webhook.url;
            _log('Teams post failed ($target): $e');
          }
        }
        */
        // Gene - Dec, 8, 2026: record broker alert descriptions sent to Teams for easy copy-paste
        final descriptions = extractTeamsAlertDescriptions(
          grouped,
          descriptionTemplate: settings.teamsAlertDescription,
        );
        final card = activeWebhooks.isEmpty
            ? null
            : buildTeamsCard(
                grouped,
                monitorUrl: effectiveMonitorUrl,
                now: now,
                descriptionTemplate: settings.teamsAlertDescription,
              );
        final deliveredTargets = <String>[];
        for (final webhook in activeWebhooks) {
          try {
            await teams.send(webhook.url.trim(), card!);
            deliveredTargets.add(webhook.displayName);
          } catch (e) {
            final target = webhook.name.isNotEmpty ? webhook.name : webhook.url;
            _log('Teams post failed ($target): $e');
          }
        }
        if (!_disposed &&
            !sentTeamsHistory.isDisposed &&
            deliveredTargets.isNotEmpty &&
            descriptions.isNotEmpty) {
          sentTeamsHistory.record(
            SentTeamsAlert(
              id: '${now.microsecondsSinceEpoch}_broker_${_sentAlertSeq++}',
              source: SentTeamsSource.broker,
              title: DesktopNotifier.titleFor(grouped),
              message: descriptions.join('\n'),
              sentAt: now,
              targets: List.unmodifiable(deliveredTargets),
            ),
          );
        }
      }
    }
  }

  /// Sends a sample card so the webhook can be verified from Settings.
  /*
  Future<String> testTeams(String webhookUrl) async {
  */
  // Gene - Nov, 19, 2026: Allow testTeams to preview an unsaved description template from Settings.
  Future<String> testTeams(
    String webhookUrl, {
    String? descriptionTemplate,
  }) async {
    final sample = AlertEvent(
      AlertKind.newFailure,
      [
        const BrokerRow(
          tableIndex: 0,
          tableTitle: 'Test message',
          app: 'TestApp',
          program: 'TestProgram',
          server: 'WEB0',
          time: '00:00:00',
          elapse: 0,
          status: 'FAIL',
        ),
      ],
      rule: defaultRule(1),
    );
    try {
      /*
      await teams.send(
        webhookUrl,
        buildTeamsCard(sample, monitorUrl: settings.monitorUrl, now: DateTime.now()),
      );
      */
      /*
      // Gene - Nov, 19, 2026: Pass descriptionTemplate or saved setting into sample Teams test card.
      await teams.send(
        webhookUrl,
        buildTeamsCard(
          sample,
          monitorUrl: settings.monitorUrl,
          now: DateTime.now(),
          descriptionTemplate:
              descriptionTemplate ?? settings.teamsAlertDescription,
        ),
      );
      */
      // Gene - Nov, 20, 2026: Link Teams sample test card Open monitor action to the active working broker URL.
      await teams.send(
        webhookUrl,
        buildTeamsCard(
          sample,
          monitorUrl: effectiveMonitorUrl,
          now: DateTime.now(),
          descriptionTemplate:
              descriptionTemplate ?? settings.teamsAlertDescription,
        ),
      );
      return 'Sent. Check the Teams channel.';
    } catch (e) {
      return 'Failed: $e';
    }
  }

  void _applyAlarmSettings() {
    _alarm.repeatEvery = settings.alarmRepeatEvery;
    _alarm.repeatEnabled = settings.alarmRepeat;
  }

  void acknowledgeAlarm() {
    _alarm.acknowledge();
    clientMonitor.acknowledgeAlarm();
    _log('Alarm acknowledged');
    onAlert?.call(failingRows, alarmActive);
    notifyListeners();
  }

  /// Dismisses an active alert for a specific failure incident.
  void dismissAlert(BrokerRow row) {
    _dismissedIncidents.add('${row.key}|${row.time}');
    // Gene - Nov, 24, 2026: Cancel pending follow-up Base URL watches if all matching rows for this App were dismissed.
    _cancelWatchesForDismissedApp(AlertEngine.appKeyFor(row));
    final seen = <String>{};
    failingRows = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row) && seen.add(m.row.key)) m.row
    ];
    /*
    final criticalKeys = {
      for (final m in matches)
        if (!isIncidentDismissed(m.row) &&
            m.rule.severity == Severity.critical &&
            m.rule.sound)
          m.key,
    };
    */
    /*
    // Gene - Nov, 24, 2026: Track critical alarm keys per App when dismissing an incident.
    final criticalKeys = {
      for (final m in matches)
        if (!isIncidentDismissed(m.row) &&
            m.rule.severity == Severity.critical &&
            m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    };
    */
    // Gene - Dec, 9, 2026: preserve unreachable alarm key when dismissing a broker row
    final criticalKeys = _currentCriticalAlarmKeys();
    _alarm.update(criticalKeys, DateTime.now());
    _log('Alert disabled for ${row.app} (${row.program} on ${row.server})');
    onAlert?.call(failingRows, alarmActive);
    notifyListeners();
  }

  /// Quickly creates an Ignore rule for [server] to silence alerts during maintenance.
  Future<void> muteServer(String server) async {
    final clean = server.trim();
    if (clean.isEmpty) return;
    final rule = Rule(
      id: Rule.newId(),
      name: 'Mute server $clean (Maintenance)',
      kind: RuleKind.ignore,
      conditions: [
        Condition(field: RuleField.server, op: ConditionOp.equals, value: clean),
      ],
    );
    final next = [...rules, rule];
    await updateRules(next);
    _log('Muted all alerts for server $clean via maintenance ignore rule');
  }

  /// Quickly creates an Ignore rule for [app] to silence alerts during maintenance.
  Future<void> muteApp(String app) async {
    final clean = app.trim();
    if (clean.isEmpty) return;
    final rule = Rule(
      id: Rule.newId(),
      name: 'Mute app $clean (Maintenance)',
      kind: RuleKind.ignore,
      conditions: [
        Condition(field: RuleField.app, op: ConditionOp.equals, value: clean),
      ],
    );
    final next = [...rules, rule];
    await updateRules(next);
    _log('Muted all alerts for app $clean via maintenance ignore rule');
  }

  /// Re-polls the page. Returns true if the specific failure row is no longer
  /// listed on the live monitor page.
  Future<bool> checkRecovery(BrokerRow row) async {
    await pollNow(manual: true);
    final stillPresent = allRows.any((r) =>
        r.key == row.key && r.time == row.time && r.status == row.status);
    return !stillPresent;
  }

  /// Re-polls the page and returns whether any failing brokers recovered.
  Future<int> checkAllRecovered() async {
    final prevCount = failingRows.length;
    await pollNow(manual: true);
    final newCount = failingRows.length;
    return prevCount > newCount ? prevCount - newCount : 0;
  }

  /// Marks a failing broker incident as recovered and resolved, dismissing
  /// the alert and dispatching a recovery event.
  Future<void> markRecovered(BrokerRow row) async {
    _dismissedIncidents.add('${row.key}|${row.time}');
    // Gene - Nov, 24, 2026: Cancel pending follow-up Base URL watches if all matching rows for this App were marked recovered.
    _cancelWatchesForDismissedApp(AlertEngine.appKeyFor(row));
    final seen = <String>{};
    failingRows = [
      for (final m in matches)
        if (!isIncidentDismissed(m.row) && seen.add(m.row.key)) m.row
    ];
    /*
    final criticalKeys = {
      for (final m in matches)
        if (!isIncidentDismissed(m.row) &&
            m.rule.severity == Severity.critical &&
            m.rule.sound)
          m.key,
    };
    */
    /*
    // Gene - Nov, 24, 2026: Track critical alarm keys per App when marking an incident recovered.
    final criticalKeys = {
      for (final m in matches)
        if (!isIncidentDismissed(m.row) &&
            m.rule.severity == Severity.critical &&
            m.rule.sound)
          AlertEngine.appKeyFor(m.row),
    };
    */
    // Gene - Dec, 9, 2026: preserve unreachable alarm key when marking a broker row recovered
    final criticalKeys = _currentCriticalAlarmKeys();
    _alarm.update(criticalKeys, DateTime.now());
    _log('Broker marked as recovered: ${row.app} (${row.program} on ${row.server})');

    final matchedRules =
        matches.where((m) => m.row.key == row.key).map((m) => m.rule).toList();
    if (matchedRules.isNotEmpty) {
      await _dispatch([
        AlertEvent(AlertKind.recovered, [row],
            rule: matchedRules.first, detail: 'Marked as recovered'),
      ], DateTime.now());
    }

    onAlert?.call(failingRows, alarmActive);
    notifyListeners();
  }

  Future<void> _playAlarm() async {
    if (!settings.soundAlarm) return;
    try {
      await alarm?.play();
    } catch (e) {
      _log('Alarm sound failed: $e');
    }
  }

  void _log(String line) {
    final t = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    log.insert(0, '${two(t.hour)}:${two(t.minute)}:${two(t.second)}  $line');
    if (log.length > 200) log.removeLast();
  }

  /*
  @override
  void dispose() {
    _alarmTimer?.cancel();
    stop();
    // Gene - Nov, 12, 2026: Dispose persistent HTTP client and connectivity checker cleanly.
    _ownedHttpClient?.close();
    connectivityChecker.dispose();
    clientMonitor.dispose();
    super.dispose();
  }
  */
  /*
  // Gene - Nov, 20, 2026: Mark controller disposed and cancel any pending broker URL hedge timer on teardown.
  @override
  void dispose() {
    _disposed = true;
    // Gene - Nov, 24, 2026: Cancel active follow-up Base URL watch timers on dispose.
    _cancelAllUrlWatches(clearSignatures: true);
    _activeHedgeTimer?.cancel();
    _activeHedgeTimer = null;
    _alarmTimer?.cancel();
    stop();
    _ownedHttpClient?.close();
    connectivityChecker.dispose();
    clientMonitor.dispose();
    super.dispose();
  }
  */
  // Gene - Dec, 8, 2026: dispose owned SentTeamsAlertHistory after child controllers
  @override
  void dispose() {
    _disposed = true;
    _cancelAllUrlWatches(clearSignatures: true);
    _activeHedgeTimer?.cancel();
    _activeHedgeTimer = null;
    _alarmTimer?.cancel();
    stop();
    _ownedHttpClient?.close();
    connectivityChecker.dispose();
    clientMonitor.dispose();
    if (_ownsSentTeamsHistory) {
      sentTeamsHistory.dispose();
    }
    super.dispose();
  }
}

// Gene - Nov, 20, 2026: Aggregates failures when all configured broker URLs fail in a poll cycle.
class _AllBrokerUrlsFailedException implements Exception {
  const _AllBrokerUrlsFailedException({
    required this.errors,
    required this.hasHttpStatusError,
  });

  final Map<String, String> errors;
  final bool hasHttpStatusError;

  @override
  String toString() {
    final summary = errors.entries
        .map((e) => '${MonitorController._shortUrlLabel(e.key)}: ${e.value}')
        .join(' | ');
    return 'All broker URLs failed ($summary)';
  }
}

// Gene - Nov, 24, 2026: Internal decision and status payload for per-rule Client Base URL verification.
enum _UrlGateDecision { allow, suppress, offlineIndeterminate }

class _BaseUrlVerification {
  const _BaseUrlVerification({
    required this.decision,
    this.statusLabel = '',
  });

  final _UrlGateDecision decision;
  final String statusLabel;
}

// Gene - Nov, 24, 2026: Internal tracking structures for per-rule multi-check Client Base URL watches.
class _GatedGroup {
  const _GatedGroup({
    required this.rule,
    required this.appKey,
    required this.appName,
    required this.matches,
    required this.signature,
  });

  final Rule rule;
  final String appKey;
  final String appName;
  final List<RuleMatch> matches;
  final String signature;
}

class _BaseUrlWatch {
  _BaseUrlWatch({
    required this.watchKey,
    required this.rule,
    required this.appKey,
    required this.appName,
    required this.matches,
    required this.signature,
    required this.attemptsDone,
    required this.maxAttempts,
    required this.interval,
  });

  final String watchKey;
  final Rule rule;
  final String appKey;
  final String appName;
  List<RuleMatch> matches;
  String signature;
  int attemptsDone;
  final int maxAttempts;
  final Duration interval;
  Timer? timer;
  bool inFlight = false;
}
