import 'dart:convert';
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

    // Gene - Nov, 12, 2026: Added tests for mid-check offline drop race, massFailure/socket-drop state preservation (zero false Down or Recovered Teams messages), and per-URL actions/history.
    test('aborts Teams notification and preserves failingUrls if internet drops during retry race', () async {
      final sentTeamsPayloads = <String>[];
      int checkCall = 0;
      late FakeConnectivityChecker fakeConnectivity;

      final mock = MockClient((request) async {
        if (request.url.toString().contains('webhook')) {
          sentTeamsPayloads.add(request.body);
          return http.Response('1', 200);
        }
        checkCall++;
        // Internet drops right as retry runs!
        if (checkCall >= 2) {
          fakeConnectivity.isAlive = false;
        }
        throw const SocketException('Wi-Fi dropped mid-poll');
      });

      fakeConnectivity = FakeConnectivityChecker(isAlive: true);
      final settingsStore = SettingsStore();
      await settingsStore.save(const Settings(
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(
            id: 'w1',
            name: 'Ops',
            url: 'https://teams.microsoft.com/webhook/ops',
            isEnabled: true,
          ),
        ],
      ));

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: settingsStore,
        desktop: FakeDesktopNotifier(),
        teams: TeamsNotifier(client: mock),
        connectivityChecker: fakeConnectivity,
        retryDelay: Duration.zero,
      );

      await controller.updateEndpoints([
        ClientEndpoint(url: 'https://allstate.myflo.com.au/'),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 25));

      expect(sentTeamsPayloads, isEmpty);
      expect(controller.failingUrls, isEmpty);
      expect(controller.internetConnected, isFalse);

      controller.dispose();
    });

    test('massFailure (>70% down) preserves failingUrls so recovery poll sends ZERO false Recovered Teams messages', () async {
      final sentTeamsPayloads = <String>[];
      bool outage = true;

      final mock = MockClient((request) async {
        if (request.url.toString().contains('webhook')) {
          sentTeamsPayloads.add(request.body);
          return http.Response('1', 200);
        }
        return outage ? http.Response('Gateway Timeout', 504) : http.Response('OK', 200);
      });

      final settingsStore = SettingsStore();
      await settingsStore.save(const Settings(
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(
            id: 'w1',
            name: 'Ops',
            url: 'https://teams.microsoft.com/webhook/ops',
            isEnabled: true,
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

      final endpoints = List.generate(
        6,
        (i) => ClientEndpoint(url: 'https://client$i.myflo.com.au/'),
      );
      await controller.updateEndpoints(endpoints);
      await Future<void>.delayed(const Duration(milliseconds: 25));

      // Mass failure suppressed DOWN notifications AND did not pollute failingUrls
      expect(sentTeamsPayloads, isEmpty);
      expect(controller.failingUrls, isEmpty);

      // Next poll: all 6 return 200 OK -> must NOT send 6 false "Recovered" Teams messages!
      outage = false;
      await controller.checkNow();
      await Future<void>.delayed(const Duration(milliseconds: 25));

      expect(sentTeamsPayloads, isEmpty);
      expect(controller.upCount, 6);

      controller.dispose();
    });

    test('supports per-URL checkSingleEndpoint, acknowledgeEndpoint, and rolling 10-check history + uptime%', () async {
      bool healthy = false;
      final mock = MockClient((_) async {
        return healthy ? http.Response('OK', 200) : http.Response('Error', 503);
      });

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: SettingsStore(),
        desktop: FakeDesktopNotifier(),
        teams: TeamsNotifier(client: mock),
        connectivityChecker: FakeConnectivityChecker(isAlive: true),
        retryDelay: Duration.zero,
      );

      final ep1 = ClientEndpoint(url: 'https://alpha.myflo.com.au/');
      final ep2 = ClientEndpoint(url: 'https://beta.myflo.com.au/');
      await controller.updateEndpoints([ep1, ep2]);

      expect(controller.failingUrls.length, 2);
      expect(controller.alarmActive, isTrue);

      // Mute only alpha -> alarm remains active for beta
      await controller.acknowledgeEndpoint(ep1.url);
      expect(controller.isEndpointAcknowledged(ep1.url), isTrue);
      expect(controller.alarmActive, isTrue);

      // Mute beta -> alarm is now silenced
      await controller.acknowledgeEndpoint(ep2.url);
      expect(controller.alarmActive, isFalse);

      // Single-endpoint retest when healthy transitions alpha to UP
      healthy = true;
      await controller.checkSingleEndpoint(ep1);
      expect(controller.failingUrls.contains(ep1.url), isFalse);
      expect(controller.historyFor(ep1.url).length, 2);
      expect(controller.uptimePercentFor(ep1.url), closeTo(50.0, 0.01));

      controller.dispose();
    });

    // Gene - Nov, 24, 2026: Verify ClientMonitorController dispatches Teams down cards with configured teamsAlertDescription and "Copy message" Action.ShowCard.
    test('dispatches configured teamsAlertDescription and Copy message action in Client URL down Teams cards', () async {
      final sentBodies = <Map<String, Object?>>[];
      final mock = MockClient((req) async {
        if (req.url.host.contains('teams.example')) {
          sentBodies.add((jsonDecode(req.body) as Map).cast<String, Object?>());
          return http.Response('1', 200);
        }
        return http.Response('Bad Gateway', 502);
      });

      final settingsStore = SettingsStore();
      await settingsStore.save(
        const Settings(
          teamsEnabled: true,
          teamsAlertDescription: 'Please check {appname} ({url})!',
          teamsWebhooks: [
            TeamsWebhook(
              id: 'ops',
              name: 'Ops',
              url: 'https://teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );

      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: settingsStore,
        desktop: FakeDesktopNotifier(),
        teams: TeamsNotifier(client: mock),
        connectivityChecker: FakeConnectivityChecker(isAlive: true),
        retryDelay: Duration.zero,
      );

      await controller.updateEndpoints([
        ClientEndpoint(url: 'https://exampleclient.example.com/'),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 25));

      expect(sentBodies.length, 1);
      final content =
          ((sentBodies.single['attachments'] as List).single as Map)['content'] as Map;
      final body = content['body'] as List;
      final actions = content['actions'] as List;
      expect(
        (body.last as Map)['text'],
        'Please check exampleclient (https://exampleclient.example.com/)!',
      );
      expect(actions.length, 2);
      expect((actions[1] as Map)['type'], 'Action.ShowCard');
      expect((actions[1] as Map)['title'], 'Copy message');
      final copyInput =
          (((actions[1] as Map)['card'] as Map)['body'] as List).single as Map;
      expect(
        copyInput['value'],
        'Please check exampleclient (https://exampleclient.example.com/)!',
      );

      controller.dispose();
    });
  });
}


