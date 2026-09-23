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
import 'internet_connectivity_checker.dart';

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
    InternetConnectivityChecker? connectivityChecker,
    this.retryDelay = const Duration(seconds: 2),
  }) : connectivityChecker = connectivityChecker ?? InternetConnectivityChecker();

  final ClientUrlStore store;
  final ClientUrlChecker checker;
  final SettingsStore settingsStore;
  final DesktopNotifier desktop;
  final TeamsNotifier teams;
  final AlarmService? alarm;
  final VoidCallback? onAlertStateChanged;
  final InternetConnectivityChecker connectivityChecker;
  final Duration retryDelay;

  List<ClientEndpoint> endpoints = const [];
  Map<String, ClientCheckResult> latestResults = {};
  Set<String> failingUrls = {};
  Set<String> acknowledgedUrls = {};
  bool checking = false;
  DateTime? lastChecked;
  bool internetConnected = true;
  final List<String> log = [];

  Timer? _pollTimer;
  Timer? _alarmTimer;

  bool _disposed = false;
  bool _wasOutsideSchedule = false;

  /// True when the schedule is active and the current time is outside allowed hours.
  bool isOutsideSchedule = false;

  /// True when at least one client endpoint is down, unacknowledged, and internet is online.
  bool get alarmActive =>
      internetConnected && failingUrls.difference(acknowledgedUrls).isNotEmpty;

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

  Future<void> checkNow({bool manual = false}) async {
    if (checking || endpoints.isEmpty) return;

    Settings settings = const Settings();
    try {
      settings = await settingsStore.load();
    } catch (_) {}

    final now = DateTime.now();
    isOutsideSchedule = settings.scheduleEnabled && !settings.isWithinSchedule(now);
    if (!manual && isOutsideSchedule) {
      if (!_wasOutsideSchedule) {
        _log('Outside active schedule window (${settings.scheduleStartTime} - ${settings.scheduleEndTime}); client check paused');
        _wasOutsideSchedule = true;
        notifyListeners();
      }
      return;
    }
    _wasOutsideSchedule = false;

    checking = true;
    notifyListeners();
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

      // 1. Internet Canary Check: Verify internet is alive before flagging failures
      if (currentFailing.isNotEmpty) {
        final isOnline = await connectivityChecker.isInternetAlive();
        if (!isOnline) {
          if (internetConnected) {
            _log('⚠️ Local internet disconnected (1.1.1.1 / 8.8.8.8 unreachable). Suppressing client down alerts.');
          }
          internetConnected = false;
          lastChecked = now;
          return;
        }
      }

      if (!internetConnected) {
        _log('🟢 Internet connectivity restored.');
        internetConnected = true;
      }

      // 2. Mass Failure Heuristic: Avoid alert floods during upstream ISP routing drops
      final massFailure = results.length >= 5 && (currentFailing.length / results.length) > 0.7;
      if (massFailure && currentFailing.isNotEmpty) {
        _log('⚠️ Mass failure detected (${currentFailing.length}/${results.length} endpoints failed). Probable ISP or gateway routing disruption. Suppressing individual alerts.');
      }

      final newFailures = currentFailing.difference(failingUrls);
      final recoveries = failingUrls.difference(currentFailing);

      // 3. Second-Opinion Retry & Alerting
      for (final url in newFailures) {
        if (massFailure) continue;

        // Fast retry to confirm failure before firing alarms
        final endpoint = endpoints.firstWhere(
          (e) => e.url == url,
          orElse: () => ClientEndpoint(url: url),
        );
        if (retryDelay > Duration.zero) {
          await Future<void>.delayed(retryDelay);
        }
        final retryResult = await checker.check(
          endpoint,
          timeout: Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 10)),
        );
        nextMap[url] = retryResult;

        if (retryResult.isUp) {
          currentFailing.remove(url);
          _log('ℹ️ Transient issue resolved on retry for ${retryResult.subdomain} (false alarm avoided)');
          continue;
        }

        final result = retryResult;
        _log('🔴 Client DOWN: ${result.subdomain} - ${result.error ?? 'Unreachable'} (${result.url})');

        if (settings.desktopNotifications) {
          unawaited(desktop.showNotification(
            title: 'Client Down: ${result.subdomain}',
            body: '${result.error ?? 'Unreachable'}\n${result.url}',
          ));
        }

        if (settings.teamsEnabled) {
          final activeWebhooks = settings.effectiveWebhooks
              .where((w) => w.isEnabled && w.url.trim().isNotEmpty);
          if (activeWebhooks.isNotEmpty) {
            final card = buildClientTeamsCard(
              result: result,
              isRecovery: false,
              timestamp: now,
            );
            for (final webhook in activeWebhooks) {
              unawaited(teams.send(webhook.url.trim(), card));
            }
          }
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

        if (settings.teamsEnabled && result != null) {
          final activeWebhooks = settings.effectiveWebhooks
              .where((w) => w.isEnabled && w.url.trim().isNotEmpty);
          if (activeWebhooks.isNotEmpty) {
            final card = buildClientTeamsCard(
              result: result,
              isRecovery: true,
              timestamp: now,
            );
            for (final webhook in activeWebhooks) {
              unawaited(teams.send(webhook.url.trim(), card));
            }
          }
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
