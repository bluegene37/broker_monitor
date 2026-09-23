import 'dart:io';

import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeDesktopNotifier extends DesktopNotifier {
  final List<String> notifications = [];

  @override
  Future<void> showNotification({required String title, required String body}) async {
    notifications.add('$title: $body');
  }
}

class FakeConnectivityChecker extends InternetConnectivityChecker {
  FakeConnectivityChecker({this.isAlive = true});

  bool isAlive;

  @override
  Future<bool> isInternetAlive({Duration timeout = const Duration(seconds: 2)}) async {
    return isAlive;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ClientMonitorController', () {
    test('detects failures and recoveries correctly with internet alive', () async {
      var isHealthy = false;
      final mock = MockClient((request) async {
        if (isHealthy) {
          return http.Response('OK', 200);
        } else {
          return http.Response('Bad Gateway', 502);
        }
      });

      final fakeDesktop = FakeDesktopNotifier();
      final fakeConnectivity = FakeConnectivityChecker(isAlive: true);

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: SettingsStore(),
        desktop: fakeDesktop,
        teams: TeamsNotifier(client: mock),
        connectivityChecker: fakeConnectivity,
        retryDelay: Duration.zero,
      );

      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      await controller.updateEndpoints([endpoint]);

      // Initially failing (502 confirmed on retry)
      expect(controller.downCount, 1);
      expect(controller.upCount, 0);
      expect(controller.alarmActive, isTrue);
      expect(controller.internetConnected, isTrue);
      expect(controller.failingResults.first.subdomain, 'allstate');
      expect(fakeDesktop.notifications, isNotEmpty);

      // Acknowledge alarm
      await controller.acknowledgeAlarm();
      expect(controller.alarmActive, isFalse);

      // Transition to healthy (200)
      isHealthy = true;
      await controller.checkNow();

      expect(controller.downCount, 0);
      expect(controller.upCount, 1);
      expect(controller.alarmActive, isFalse);
      expect(controller.failingResults, isEmpty);

      controller.dispose();
    });

    test('suppresses client down alerts when internet is offline', () async {
      final mock = MockClient((request) async {
        // SocketException simulating endpoint failure
        throw const SocketException('No route to host');
      });

      final fakeDesktop = FakeDesktopNotifier();
      final fakeConnectivity = FakeConnectivityChecker(isAlive: false);

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: SettingsStore(),
        desktop: fakeDesktop,
        teams: TeamsNotifier(client: mock),
        connectivityChecker: fakeConnectivity,
        retryDelay: Duration.zero,
      );

      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      await controller.updateEndpoints([endpoint]);

      // When internet is offline, alerts should be suppressed!
      expect(controller.internetConnected, isFalse);
      expect(controller.alarmActive, isFalse);
      expect(fakeDesktop.notifications, isEmpty);
      expect(controller.log.any((l) => l.contains('Local internet disconnected')), isTrue);

      controller.dispose();
    });

    test('avoids false alarm when retry succeeds (second opinion)', () async {
      var callCount = 0;
      final mock = MockClient((request) async {
        callCount++;
        if (callCount == 1) {
          // First check fails
          return http.Response('Temporary Gateway Error', 504);
        } else {
          // Retry succeeds
          return http.Response('OK', 200);
        }
      });

      final fakeDesktop = FakeDesktopNotifier();
      final fakeConnectivity = FakeConnectivityChecker(isAlive: true);

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: SettingsStore(),
        desktop: fakeDesktop,
        teams: TeamsNotifier(client: mock),
        connectivityChecker: fakeConnectivity,
        retryDelay: Duration.zero,
      );

      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      await controller.updateEndpoints([endpoint]);

      // The transient error was recovered on retry, so no down alarm!
      expect(controller.downCount, 0);
      expect(controller.upCount, 1);
      expect(controller.alarmActive, isFalse);
      expect(fakeDesktop.notifications, isEmpty);
      expect(controller.log.any((l) => l.contains('Transient issue resolved on retry')), isTrue);

      controller.dispose();
    });

    test('respects schedule: pauses automatic checks when outside schedule, allows manual check', () async {
      var callCount = 0;
      final mock = MockClient((request) async {
        callCount++;
        return http.Response('OK', 200);
      });

      final settingsStore = SettingsStore();
      // Save schedule configuration that excludes today/now:
      // Empty days set or impossible hours
      await settingsStore.save(const Settings(
        scheduleEnabled: true,
        scheduleDays: {}, // No days active
      ));

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: settingsStore,
        desktop: FakeDesktopNotifier(),
        teams: TeamsNotifier(client: mock),
        connectivityChecker: FakeConnectivityChecker(isAlive: true),
      );

      final endpoint = ClientEndpoint(url: 'https://test.example.com');
      // Set endpoints without calling checkNow yet
      controller.endpoints = [endpoint];

      // Automatic check (manual = false)
      await controller.checkNow(manual: false);
      expect(controller.isOutsideSchedule, isTrue);
      expect(callCount, 0); // Network check was skipped

      // Manual check (manual = true)
      await controller.checkNow(manual: true);
      expect(callCount, 1); // Manual check ran despite schedule

      controller.dispose();
    });

    test('sends Teams alerts only to enabled webhooks', () async {
      final sentUrls = <String>[];
      final mock = MockClient((request) async {
        if (request.url.toString().contains('webhook')) {
          sentUrls.add(request.url.toString());
          return http.Response('1', 200);
        }
        return http.Response('Bad Gateway', 502);
      });

      final settingsStore = SettingsStore();
      await settingsStore.save(const Settings(
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(
            id: 'w1',
            name: 'Channel A',
            url: 'https://teams.microsoft.com/webhook/channel-a',
            isEnabled: true,
          ),
          TeamsWebhook(
            id: 'w2',
            name: 'Channel B',
            url: 'https://teams.microsoft.com/webhook/channel-b',
            isEnabled: false,
          ),
        ],
      ));

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: settingsStore,
        desktop: FakeDesktopNotifier(),
        teams: TeamsNotifier(client: mock),
        connectivityChecker: FakeConnectivityChecker(isAlive: true),
        retryDelay: Duration.zero,
      );

      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      await controller.updateEndpoints([endpoint]);
      // Allow unawaited async teams.send task to complete
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Confirm Teams alert was sent only to Channel A (enabled), not Channel B (disabled)
      expect(sentUrls, contains('https://teams.microsoft.com/webhook/channel-a'));
      expect(sentUrls, isNot(contains('https://teams.microsoft.com/webhook/channel-b')));

      controller.dispose();
    });
  });
}


