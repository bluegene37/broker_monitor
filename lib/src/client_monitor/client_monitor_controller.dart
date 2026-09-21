import 'dart:async';

import 'package:flutter/foundation.dart';

import '../alarm/alarm_service.dart';
import '../models/client_endpoint.dart';
import '../models/settings.dart';
import '../notify/desktop_notifier.dart';
import '../notify/teams_notifier.dart';
import '../settings/settings_store.dart';
import 'client_teams_card.dart';
import 'client_url_checker.dart';
import 'client_url_store.dart';

/// Controller managing the client URL synthetic monitoring loop,
/// health results, and alerts.
class ClientMonitorController extends ChangeNotifier {
  ClientMonitorController({
    required this.store,
    required this.checker,
    required this.settingsStore,
    required this.desktop,
    required this.teams,
    this.alarm,
    this.onAlertStateChanged,
  });

  final ClientUrlStore store;
  final ClientUrlChecker checker;
  final SettingsStore settingsStore;
  final DesktopNotifier desktop;
  final TeamsNotifier teams;
  final AlarmService? alarm;
  final VoidCallback? onAlertStateChanged;

  List<ClientEndpoint> endpoints = const [];
  Map<String, ClientCheckResult> latestResults = {};
  Set<String> failingUrls = {};
  Set<String> acknowledgedUrls = {};
  bool checking = false;
  DateTime? lastChecked;
  final List<String> log = [];

  Timer? _pollTimer;
  Timer? _alarmTimer;

  bool _disposed = false;

  /// True when at least one client endpoint is down and unacknowledged.
  bool get alarmActive => failingUrls.difference(acknowledgedUrls).isNotEmpty;

  List<ClientCheckResult> get failingResults =>
      failingUrls.map((url) => latestResults[url]).whereType<ClientCheckResult>().toList();

  int get upCount => latestResults.values.where((r) => r.isUp).length;
  int get downCount => failingUrls.length;

  Future<void> init() async {
    endpoints = await store.load();
    if (endpoints.isEmpty ||
        (endpoints.length == 3 &&
            endpoints.every((e) =>
                e.url.contains('allstate') ||
                e.url.contains('allaspects') ||
                e.url.contains('austfumi')))) {
      // Seed with verified working client application endpoints
      endpoints = [
        for (final u in ClientUrlStore.defaultUrls) ClientEndpoint(url: u),
      ];
      await store.save(endpoints);
    }

    final settings = await settingsStore.load();
    start(settings.pollInterval);

    // Alarm repeat ticker: plays tone if unacknowledged down endpoints exist
    _alarmTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (alarmActive) {
        unawaited(_playAlarmSound());
      }
    });

    notifyListeners();
    unawaited(checkNow());
  }

  void start(Duration interval) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(interval, (_) => checkNow());
  }

  void stop() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _alarmTimer?.cancel();
    _alarmTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }

  Future<void> acknowledgeAlarm() async {
    acknowledgedUrls.addAll(failingUrls);
    notifyListeners();
    onAlertStateChanged?.call();
  }

  Future<void> updateEndpoints(List<ClientEndpoint> next) async {
    endpoints = List.unmodifiable(next);
    await store.save(endpoints);
    _log('Updated monitored endpoints: ${endpoints.length} configured');
    notifyListeners();
    await checkNow();
  }

  Future<void> toggleEndpoint(ClientEndpoint endpoint, bool enabled) async {
    final updated = [
      for (final e in endpoints)
        if (e.url == endpoint.url) e.copyWith(isEnabled: enabled) else e,
    ];
    await updateEndpoints(updated);
  }

  Future<void> checkNow() async {
    if (checking || endpoints.isEmpty) return;
    checking = true;
    notifyListeners();

    Settings settings = const Settings();
    try {
      settings = await settingsStore.load();
    } catch (_) {}

    final now = DateTime.now();
    try {
      final results = await checker.checkAll(
        endpoints,
        timeout: Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 30)),
      );

      final nextMap = <String, ClientCheckResult>{};
      for (final r in results) {
        nextMap[r.url] = r;
      }
      latestResults = nextMap;

      final currentFailing = results.where((r) => !r.isUp).map((r) => r.url).toSet();
      final newFailures = currentFailing.difference(failingUrls);
      final recoveries = failingUrls.difference(currentFailing);

      // Handle new down clients
      for (final url in newFailures) {
        final result = nextMap[url];
        if (result == null) continue;
        _log('🔴 Client DOWN: ${result.subdomain} - ${result.error ?? 'Unreachable'} (${result.url})');

        if (settings.desktopNotifications) {
          unawaited(desktop.showNotification(
            title: 'Client Down: ${result.subdomain}',
            body: '${result.error ?? 'Unreachable'}\n${result.url}',
          ));
        }

        if (settings.teamsEnabled && settings.teamsWebhookUrl.isNotEmpty) {
          final card = buildClientTeamsCard(
            result: result,
            isRecovery: false,
            timestamp: now,
          );
          unawaited(teams.send(settings.teamsWebhookUrl, card));
        }

        if (settings.soundAlarm) {
          unawaited(_playAlarmSound());
        }
      }

      // Handle recoveries
      for (final url in recoveries) {
        final result = nextMap[url];
        final subdomain = result?.subdomain ?? ClientEndpoint.extractSubdomain(url);
        _log('🟢 Client RECOVERED: $subdomain is back online');

        if (settings.desktopNotifications) {
          unawaited(desktop.showNotification(
            title: 'Client Recovered: $subdomain',
            body: '$url is responding normally.',
          ));
        }

        if (settings.teamsEnabled && settings.teamsWebhookUrl.isNotEmpty && result != null) {
          final card = buildClientTeamsCard(
            result: result,
            isRecovery: true,
            timestamp: now,
          );
          unawaited(teams.send(settings.teamsWebhookUrl, card));
        }
      }

      failingUrls = currentFailing;
      // Remove recovered URLs from acknowledged set
      acknowledgedUrls.removeWhere((url) => !failingUrls.contains(url));
      lastChecked = now;
    } catch (e) {
      _log('Check error: $e');
    } finally {
      checking = false;
      if (!_disposed) {
        notifyListeners();
        onAlertStateChanged?.call();
      }
    }
  }

  Future<void> _playAlarmSound() async {
    try {
      await alarm?.play();
    } catch (_) {}
  }

  void _log(String message) {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final timeStr = '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
    log.insert(0, '[$timeStr] $message');
    if (log.length > 200) log.removeLast();
  }
}
