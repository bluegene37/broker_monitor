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
import 'models/broker_row.dart';
import 'models/settings.dart';
import 'notify/desktop_notifier.dart';
import 'notify/teams_notifier.dart';
import 'parser/broker_page_parser.dart';
import 'rules/rule.dart';
import 'rules/rule_evaluator.dart';
import 'rules/rules_store.dart';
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

  final SettingsStore store;
  final RulesStore rulesStore;
  final AlertStateStore alertStateStore;
  final DesktopNotifier desktop;
  final TeamsNotifier teams;

  /// Null in tests; the app passes a real player.
  final AlarmService? alarm;
  final PageFetcher _fetch;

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

  /// True while a critical rule is matching and nobody has acknowledged,
  /// or when a monitored client URL is down and unacknowledged.
  bool get alarmActive => _alarm.isActive || clientMonitor.alarmActive;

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
  Map<String, String> get invalidRules => _evaluator.invalid;

  Future<void> init() async {
    settings = await store.load();
    _applyAlarmSettings();
    rules = await rulesStore.load();
    final note = rulesStore.lastLoadNote;
    if (note != null) _log(note);
    _evaluator = RuleEvaluator(rules);
    await _restoreAlertState();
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

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  bool _wasOutsideSchedule = false;

  /// True when schedule mode is enabled and current time is outside the scheduled window.
  bool get isOutsideSchedule =>
      settings.scheduleEnabled && !settings.isWithinSchedule(DateTime.now());

  Future<void> setBrokerCheckEnabled(bool enabled) async {
    if (settings.brokerCheckEnabled == enabled) return;
    await updateSettings(settings.copyWith(brokerCheckEnabled: enabled));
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
    final scheduleChanged = next.scheduleEnabled != settings.scheduleEnabled ||
        next.scheduleDays != settings.scheduleDays ||
        next.scheduleStartTime != settings.scheduleStartTime ||
        next.scheduleEndTime != settings.scheduleEndTime;
    settings = next;
    _applyAlarmSettings();
    await store.save(next);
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
  }

  /// Saves the rule set and re-evaluates the rows already on screen so a
  /// new rule takes effect without waiting for the next poll.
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
    _alarm.update({
      for (final m in _state.active.values)
        if (m.rule.severity == Severity.critical && m.rule.sound) m.key,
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

    try {
      final html = await _fetch(Uri.parse(settings.monitorUrl), settings.requestTimeout);
      final rows = _parser.parse(html);
      final now = DateTime.now();
      allRows = rows;
      lastSuccess = now;
      lastError = null;
      await _process(rows, now);
    } catch (e) {
      final now = DateTime.now();
      final message = e.toString().replaceFirst('Exception: ', '');
      final result = _engine.onFetchFailure(_state, now, message);
      _state = result.state;
      await alertStateStore.save(_state);
      lastError = message;
      _log('Fetch failed (${_state.consecutiveFetchFailures}x): $message');
      await _dispatch(result.events, now);
    } finally {
      polling = false;
      _pollInFlight = false;
      onAlert?.call(failingRows, alarmActive);
      notifyListeners();
    }
  }

  /// Evaluates rules against [rows], runs the alert engine, dispatches.
  Future<void> _process(List<BrokerRow> rows, DateTime now) async {
    matches = _evaluator.evaluate(rows);
    final seen = <String>{};
    failingRows = [for (final m in matches) if (seen.add(m.row.key)) m.row];
    warning = rows.isEmpty
        ? 'No matching tables found on the page'
        : !_evaluator.hasAlertRules
            ? 'No alert rules are enabled'
            : null;
    final result = _engine.onPoll(_state, matches, now);
    _state = result.state;
    await alertStateStore.save(_state);
    final criticalKeys = {
      for (final m in matches)
        if (m.rule.severity == Severity.critical && m.rule.sound) m.key,
    };
    if (_alarm.update(criticalKeys, now)) await _playAlarm();
    _log('Polled: ${rows.length} rows, ${matches.length} matches, '
        '${failingRows.length} failing');
    for (final e in _evaluator.invalid.entries) {
      _log('Rule skipped (${e.key}): ${e.value}');
    }
    await _dispatch(result.events, now);
  }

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
      if (settings.teamsEnabled && wantTeams && settings.teamsWebhookUrl.isNotEmpty) {
        try {
          await teams.send(
            settings.teamsWebhookUrl,
            buildTeamsCard(event, monitorUrl: settings.monitorUrl, now: now),
          );
        } catch (e) {
          _log('Teams post failed: $e');
        }
      }
    }
  }

  /// Sends a sample card so the webhook can be verified from Settings.
  Future<String> testTeams(String webhookUrl) async {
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
      await teams.send(
        webhookUrl,
        buildTeamsCard(sample, monitorUrl: settings.monitorUrl, now: DateTime.now()),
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

  @override
  void dispose() {
    _alarmTimer?.cancel();
    stop();
    clientMonitor.dispose();
    super.dispose();
  }
}
