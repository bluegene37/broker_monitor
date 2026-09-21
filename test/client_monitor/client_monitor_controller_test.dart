import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ClientMonitorController', () {
    test('detects failures and recoveries correctly', () async {
      var isHealthy = false;
      final mock = MockClient((request) async {
        if (isHealthy) {
          return http.Response('OK', 200);
        } else {
          return http.Response('Bad Gateway', 502);
        }
      });

      final fakeDesktop = FakeDesktopNotifier();
      final controller = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mock),
        settingsStore: SettingsStore(),
        desktop: fakeDesktop,
        teams: TeamsNotifier(client: mock),
      );

      final endpoint = ClientEndpoint(url: 'https://allstate.myflo.com.au/');
      await controller.updateEndpoints([endpoint]);

      // Initially failing (502)
      expect(controller.downCount, 1);
      expect(controller.upCount, 0);
      expect(controller.alarmActive, isTrue);
      expect(controller.failingResults.first.subdomain, 'allstate');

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
  });
}
