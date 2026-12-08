import 'dart:async';

import 'package:flutter/foundation.dart';

import '../alarm/alarm_service.dart';
import '../models/client_endpoint.dart';
import '../models/settings.dart';
import '../notify/desktop_notifier.dart';
// Gene - Dec, 8, 2026: import SentTeamsAlertHistory to keep sent Teams descriptions copyable
import '../notify/sent_teams_alert.dart';
import '../notify/teams_notifier.dart';
import '../settings/settings_store.dart';
import 'client_teams_card.dart';
import 'client_url_checker.dart';
import 'client_url_store.dart';
import 'internet_connectivity_checker.dart';

/// Controller managing the client URL synthetic monitoring loop,
/// health results, and alerts.
class ClientMonitorController extends ChangeNotifier {
  /*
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
  */
  // Gene - Dec, 8, 2026: accept shared SentTeamsAlertHistory to track sent client alert descriptions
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
    SentTeamsAlertHistory? sentTeamsHistory,
  })  : connectivityChecker = connectivityChecker ?? InternetConnectivityChecker(),
        sentTeamsHistory = sentTeamsHistory ?? SentTeamsAlertHistory(),
        _ownsSentTeamsHistory = sentTeamsHistory == null;

  final ClientUrlStore store;
  final ClientUrlChecker checker;
  final SettingsStore settingsStore;
  final DesktopNotifier desktop;
  final TeamsNotifier teams;
  final AlarmService? alarm;
  final VoidCallback? onAlertStateChanged;
  final InternetConnectivityChecker connectivityChecker;
  final Duration retryDelay;
  final SentTeamsAlertHistory sentTeamsHistory;
  final bool _ownsSentTeamsHistory;
  int _sentAlertSeq = 0;

  List<ClientEndpoint> endpoints = const [];
  Map<String, ClientCheckResult> latestResults = {};
  Set<String> failingUrls = {};
  Set<String> acknowledgedUrls = {};
  bool checking = false;
  DateTime? lastChecked;
  bool internetConnected = true;
  final List<String> log = [];

  // Gene - Nov, 12, 2026: Added rolling 10-check history buffer per URL and per-endpoint active check tracking for telemetry LEDs, uptime %, and single-URL retest buttons.
  static const int maxHistoryPerEndpoint = 10;
  final Map<String, List<ClientCheckResult>> checkHistory = {};
  final Set<String> checkingUrls = {};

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

  /*
  int get upCount => latestResults.values.where((r) => r.isUp).length;
  int get downCount => failingUrls.length;
  */
  // Gene - Nov, 12, 2026: Count only currently enabled endpoints in upCount/downCount so paused or removed URLs never skew live summary badges.
  int get upCount {
    final enabledUrls = {
      for (final e in endpoints)
        if (e.isEnabled) e.url,
    };
    return latestResults.entries
        .where((entry) => enabledUrls.contains(entry.key) && entry.value.isUp)
        .length;
  }

  int get downCount => failingUrls.length;
  int get pausedCount => endpoints.where((e) => !e.isEnabled).length;

  // Gene - Nov, 12, 2026: Expose rolling check history and uptime percentage per endpoint URL.
  List<ClientCheckResult> historyFor(String url) =>
      List.unmodifiable(checkHistory[url] ?? const []);

  double? uptimePercentFor(String url) {
    final hist = checkHistory[url];
    if (hist == null || hist.isEmpty) return null;
    final up = hist.where((r) => r.isUp).length;
    return (up / hist.length) * 100.0;
  }

  void _recordHistory(ClientCheckResult result) {
    final list = checkHistory.putIfAbsent(result.url, () => <ClientCheckResult>[]);
    list.add(result);
    while (list.length > maxHistoryPerEndpoint) {
      list.removeAt(0);
    }
  }

  Future<void> init() async {
    // Gene - Dec, 8, 2026: load saved endpoints without seeding hardcoded internal client URLs
    endpoints = await store.load();
    // Gene - Dec, 8, 2026: load persisted sent Teams alert descriptions on startup
    await sentTeamsHistory.load();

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

  /*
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
  */
  // Gene - Nov, 12, 2026: Track active poll interval and running state so MonitorController.updateSettings only reschedules an already-running ClientMonitorController.
  Duration? _activePollInterval;
  bool get isRunning => _pollTimer != null;
  Duration? get activePollInterval => _activePollInterval;

  void start(Duration interval) {
    _pollTimer?.cancel();
    _activePollInterval = interval;
    _pollTimer = Timer.periodic(interval, (_) => checkNow());
  }

  void stop() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _activePollInterval = null;
    _alarmTimer?.cancel();
    _alarmTimer = null;
  }

  /*
  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
  */
  // Gene - Dec, 8, 2026: dispose owned SentTeamsAlertHistory on controller teardown
  @override
  void dispose() {
    _disposed = true;
    stop();
    if (_ownsSentTeamsHistory) {
      sentTeamsHistory.dispose();
    }
    super.dispose();
  }

  Future<void> acknowledgeAlarm() async {
    acknowledgedUrls.addAll(failingUrls);
    notifyListeners();
    onAlertStateChanged?.call();
  }

  // Gene - Nov, 12, 2026: Added single-endpoint alarm acknowledgement, bulk enable/pause, and single-URL immediate health check.
  Future<void> acknowledgeEndpoint(String url) async {
    if (failingUrls.contains(url)) {
      acknowledgedUrls.add(url);
      _log('Muted active alarm for ${ClientEndpoint.extractSubdomain(url)}');
      notifyListeners();
      onAlertStateChanged?.call();
    }
  }

  bool isEndpointAcknowledged(String url) => acknowledgedUrls.contains(url);

  Future<void> updateEndpoints(List<ClientEndpoint> next) async {
    endpoints = List.unmodifiable(next);
    final activeUrls = {
      for (final e in endpoints)
        if (e.isEnabled) e.url,
    };
    failingUrls.removeWhere((url) => !activeUrls.contains(url));
    acknowledgedUrls.removeWhere((url) => !failingUrls.contains(url));
    await store.save(endpoints);
    _log('Updated monitored endpoints: ${endpoints.length} configured');
    notifyListeners();
    onAlertStateChanged?.call();
    await checkNow();
  }

  Future<void> setAllEndpointsEnabled(bool enabled) async {
    final updated = [
      for (final e in endpoints) e.copyWith(isEnabled: enabled),
    ];
    await updateEndpoints(updated);
  }

  Future<void> toggleEndpoint(ClientEndpoint endpoint, bool enabled) async {
    final updated = [
      for (final e in endpoints)
        if (e.url == endpoint.url) e.copyWith(isEnabled: enabled) else e,
    ];
    await updateEndpoints(updated);
  }

  // Gene - Dec, 2, 2026: Save broker App aliases for an endpoint without running checkNow().
  Future<void> updateEndpointAliases(
    ClientEndpoint endpoint,
    List<String> aliases,
  ) async {
    final normalized = ClientEndpoint.normalizeAliases(aliases);
    var found = false;
    final next = <ClientEndpoint>[];
    for (final e in endpoints) {
      if (e.url == endpoint.url) {
        found = true;
        next.add(e.copyWith(brokerAppAliases: normalized));
      } else {
        next.add(e);
      }
    }
    if (!found) return;
    endpoints = List.unmodifiable(next);
    await store.save(endpoints);
    final summary = normalized.isEmpty ? 'none' : normalized.join(', ');
    _log('Updated broker App aliases for ${endpoint.subdomain}: $summary');
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<ClientCheckResult?> checkSingleEndpoint(ClientEndpoint endpoint) async {
    if (checkingUrls.contains(endpoint.url)) return latestResults[endpoint.url];
    checkingUrls.add(endpoint.url);
    notifyListeners();

    Settings settings = const Settings();
    try {
      settings = await settingsStore.load();
    } catch (_) {}

    try {
      final timeout = Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 30));
      var result = await checker.check(endpoint, timeout: timeout);

      if (!result.isUp) {
        final isOnline = await connectivityChecker.isInternetAlive();
        if (!isOnline) {
          internetConnected = false;
          _log('⚠️ Local internet disconnected while checking ${endpoint.subdomain}. Suppressing alert.');
          return null;
        }
        if (retryDelay > Duration.zero) {
          await Future<void>.delayed(retryDelay);
        }
        result = await checker.check(
          endpoint,
          timeout: Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 10)),
        );
        final stillOnline = await connectivityChecker.isInternetAlive();
        if (!stillOnline) {
          internetConnected = false;
          _log('⚠️ Local internet disconnected during retry for ${endpoint.subdomain}. Suppressing alert.');
          return null;
        }
      }

      internetConnected = true;
      latestResults = {...latestResults, endpoint.url: result};
      _recordHistory(result);
      final wasFailing = failingUrls.contains(endpoint.url);
      final now = DateTime.now();

      if (!result.isUp && !wasFailing) {
        failingUrls = {...failingUrls, endpoint.url};
        _log('🔴 Client DOWN: ${result.subdomain} - ${result.error ?? 'Unreachable'} (${result.url})');
        await _dispatchClientNotifications(
          settings: settings,
          result: result,
          isRecovery: false,
          timestamp: now,
        );
      } else if (result.isUp && wasFailing) {
        final nextFailing = Set<String>.from(failingUrls)..remove(endpoint.url);
        failingUrls = nextFailing;
        acknowledgedUrls.remove(endpoint.url);
        _log('🟢 Client RECOVERED: ${result.subdomain} is back online');
        await _dispatchClientNotifications(
          settings: settings,
          result: result,
          isRecovery: true,
          timestamp: now,
        );
      }
      lastChecked = now;
      return result;
    } finally {
      checkingUrls.remove(endpoint.url);
      if (!_disposed) {
        notifyListeners();
        onAlertStateChanged?.call();
      }
    }
  }

  // Gene - Nov, 12, 2026: Centralized Teams/desktop/alarm dispatch with Checkpoint 3 pre-send internet canary verification so offline/flapping transitions never leak false Teams messages.
  Future<void> _dispatchClientNotifications({
    required Settings settings,
    required ClientCheckResult result,
    required bool isRecovery,
    required DateTime timestamp,
  }) async {
    final onlineBeforeSend = await connectivityChecker.isInternetAlive();
    if (!onlineBeforeSend) {
      internetConnected = false;
      _log('⚠️ Internet dropped right before sending alert for ${result.subdomain}; Teams message suppressed.');
      return;
    }

    if (settings.desktopNotifications) {
      unawaited(desktop.showNotification(
        title: isRecovery
            ? 'Client Recovered: ${result.subdomain}'
            : 'Client Down: ${result.subdomain}',
        body: isRecovery
            ? '${result.url} is responding normally.'
            : '${result.error ?? 'Unreachable'}\n${result.url}',
      ));
    }

    if (settings.teamsEnabled) {
      final activeWebhooks = settings.effectiveWebhooks
          .where((w) => w.isEnabled && w.url.trim().isNotEmpty)
          .toList();
      if (activeWebhooks.isNotEmpty) {
        /*
        final card = buildClientTeamsCard(
          result: result,
          isRecovery: isRecovery,
          timestamp: timestamp,
        );
        */
        /*
        // Gene - Nov, 24, 2026: Pass configured Teams alert description template when building URL Monitor Teams cards.
        final card = buildClientTeamsCard(
          result: result,
          isRecovery: isRecovery,
          timestamp: timestamp,
          descriptionTemplate: settings.teamsAlertDescription,
        );
        for (final webhook in activeWebhooks) {
          unawaited(
            teams.send(webhook.url.trim(), card).catchError((Object e) {
              _log('Teams post failed (${webhook.displayName}): $e');
            }),
          );
        }
        */
        // Gene - Dec, 8, 2026: record sent Client URL alert descriptions when Teams delivery succeeds
        final copyMessage =
            (!isRecovery && settings.teamsAlertDescription.trim().isNotEmpty)
                ? formatClientTeamsAlertDescription(
                    settings.teamsAlertDescription,
                    result,
                  )
                : '';
        final card = buildClientTeamsCard(
          result: result,
          isRecovery: isRecovery,
          timestamp: timestamp,
          descriptionTemplate: settings.teamsAlertDescription,
        );
        SentTeamsAlert? recordedAlert;
        for (final webhook in activeWebhooks) {
          unawaited(
            teams.send(webhook.url.trim(), card).then((_) {
              if (_disposed ||
                  sentTeamsHistory.isDisposed ||
                  copyMessage.isEmpty) {
                return;
              }
              if (recordedAlert == null) {
                recordedAlert = SentTeamsAlert(
                  id: '${timestamp.microsecondsSinceEpoch}_client_${_sentAlertSeq++}',
                  source: SentTeamsSource.clientUrl,
                  title: 'Client Down: ${result.subdomain}',
                  message: copyMessage,
                  sentAt: timestamp,
                  targets: [webhook.displayName],
                );
                sentTeamsHistory.record(recordedAlert!);
              } else {
                sentTeamsHistory.appendTarget(
                  recordedAlert!.id,
                  webhook.displayName,
                );
              }
            }).catchError((Object e) {
              _log('Teams post failed (${webhook.displayName}): $e');
            }),
          );
        }
      }
    }

    if (!isRecovery && settings.soundAlarm) {
      unawaited(_playAlarmSound());
    }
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
      /*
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
      */
      // Gene - Nov, 12, 2026: Multi-checkpoint HTTPS + DNS connectivity protection:
      // 1) Pre-check canary when recovering from offline so we never run checks without WAN access.
      if (!internetConnected) {
        final backOnline = await connectivityChecker.isInternetAlive();
        if (!backOnline) {
          lastChecked = now;
          return;
        }
        _log('🟢 Internet connectivity restored.');
        internetConnected = true;
      }

      final results = await checker.checkAll(
        endpoints,
        timeout: Duration(seconds: settings.requestTimeoutSeconds.clamp(3, 30)),
      );
      if (results.isEmpty) {
        lastChecked = now;
        return;
      }

      final currentFailing =
          results.where((r) => !r.isUp).map((r) => r.url).toSet();

      // Checkpoint 1: Verify internet is alive immediately if any endpoint failed.
      if (currentFailing.isNotEmpty) {
        final isOnline = await connectivityChecker.isInternetAlive();
        if (!isOnline) {
          if (internetConnected) {
            _log(
              '⚠️ Local internet disconnected (HTTPS/DNS canary unreachable). Suppressing client down alerts.',
            );
          }
          internetConnected = false;
          lastChecked = now;
          // Preserve pre-offline latestResults & failingUrls so reconnect never fires false Recovery cards!
          return;
        }
      }

      // Mass Failure & All-Socket-Drop Guard: avoid alert floods AND preserve prior failingUrls
      // so mass routing drops never trigger 30+ false "Client Recovered" messages on the next poll.
      final allTransportDrops = results.length >= 2 &&
          results.every((r) => !r.isUp && r.isNetworkError);
      final massFailure = allTransportDrops ||
          (results.length >= 5 && (currentFailing.length / results.length) > 0.7);
      if (massFailure && currentFailing.isNotEmpty) {
        _log(
          '⚠️ Mass failure detected (${currentFailing.length}/${results.length} endpoints failed). Probable ISP or gateway routing disruption. Suppressing individual alerts.',
        );
        lastChecked = now;
        return;
      }

      final nextMap = <String, ClientCheckResult>{
        ...latestResults,
        for (final r in results) r.url: r,
      };

      final newFailures = currentFailing.difference(failingUrls);
      final recoveries = failingUrls.difference(currentFailing);

      // Checkpoint 2: Second-Opinion Retry + Post-Retry Internet Canary Verification
      for (final url in newFailures) {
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
          _log(
            'ℹ️ Transient issue resolved on retry for ${retryResult.subdomain} (false alarm avoided)',
          );
          continue;
        }

        // Verify internet did not drop during the check/retry window before marking down or alerting Teams.
        final onlineAfterRetry = await connectivityChecker.isInternetAlive();
        if (!onlineAfterRetry) {
          internetConnected = false;
          _log(
            '⚠️ Local internet disconnected during retry verification. Suppressing client down alerts.',
          );
          lastChecked = now;
          return;
        }

        final result = retryResult;
        _log(
          '🔴 Client DOWN: ${result.subdomain} - ${result.error ?? 'Unreachable'} (${result.url})',
        );

        await _dispatchClientNotifications(
          settings: settings,
          result: result,
          isRecovery: false,
          timestamp: now,
        );
      }

      // Record verified online results & rolling check history
      latestResults = nextMap;
      for (final r in results) {
        final finalRes = nextMap[r.url] ?? r;
        _recordHistory(finalRes);
      }

      // Handle genuine recoveries (Checkpoint 3 verified inside _dispatchClientNotifications)
      for (final url in recoveries) {
        final result = nextMap[url];
        final subdomain =
            result?.subdomain ?? ClientEndpoint.extractSubdomain(url);
        _log('🟢 Client RECOVERED: $subdomain is back online');

        if (result != null) {
          await _dispatchClientNotifications(
            settings: settings,
            result: result,
            isRecovery: true,
            timestamp: now,
          );
        }
      }

      failingUrls = currentFailing;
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
