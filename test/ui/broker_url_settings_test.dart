// Gene - Dec, 8, 2026: Updated Broker URL settings and failover tests to use synthetic example URLs and verify blank-by-default setup.
import 'dart:async';
import 'dart:io';

import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopTeamsNotifier extends TeamsNotifier {
  @override
  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {}
}

class _RecordingTeamsNotifier extends TeamsNotifier {
  final List<({String webhookUrl, Map<String, Object?> payload})> sent = [];

  @override
  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {
    sent.add((webhookUrl: webhookUrl, payload: payload));
  }
}

class _StubConnectivityChecker extends InternetConnectivityChecker {
  _StubConnectivityChecker({this.alive = true});
  bool alive;

  @override
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async => alive;
}

class _NoopDesktopNotifier extends DesktopNotifier {
  @override
  Future<void> show(dynamic event) async {}
}

const _primaryUrl = 'http://broker-primary.example.com:58801/';
const _secondaryUrl = 'http://broker-backup.example.com:58801/';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('MonitorController skips polling cleanly when no broker URL is configured', () async {
    var fetchCalls = 0;
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _NoopDesktopNotifier(),
      teams: _NoopTeamsNotifier(),
      fetcher: (_, _) async {
        fetchCalls++;
        return '<html><body></body></html>';
      },
    );
    addTearDown(controller.dispose);

    await controller.pollNow(manual: true);

    expect(fetchCalls, 0);
    expect(controller.activeMonitorUrl, isNull);
    expect(controller.lastError, isNull);
    expect(controller.consecutiveFailures, 0);
    expect(
      controller.warning,
      'No broker monitor URL configured. Open Settings to add one.',
    );
  });

  testWidgets('SettingsDialog edits, validates, clears, and saves Primary Broker URL', (tester) async {
    final fetchedUris = <Uri>[];
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _NoopDesktopNotifier(),
      teams: _NoopTeamsNotifier(),
      fetcher: (uri, _) async {
        fetchedUris.add(uri);
        return '<html><body></body></html>';
      },
    );
    addTearDown(controller.dispose);

    controller.start();
    await tester.pump();
    expect(fetchedUris, isEmpty);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => SettingsDialog(controller: controller),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final urlField = find.byKey(const ValueKey('broker_url_field'));
    expect(urlField, findsOneWidget);
    expect(find.text('Primary Broker URL'), findsOneWidget);
    expect(tester.widget<TextField>(urlField).controller?.text, '');

    // Invalid URL disables Save and shows inline error.
    await tester.enterText(urlField, 'not-a-valid-url');
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid http:// or https:// URL (e.g. https://broker-monitor.example.com/)'),
      findsOneWidget,
    );
    final saveButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save'),
    );
    expect(saveButton.onPressed, isNull);

    // Valid custom URL enables Save and triggers immediate re-poll on save.
    await tester.enterText(urlField, 'http://10.20.30.40:58802/');
    await tester.pumpAndSettle();
    final enabledSaveButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Save'),
    );
    expect(enabledSaveButton.onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(controller.settings.monitorUrl, 'http://10.20.30.40:58802/');
    expect(fetchedUris.last.toString(), 'http://10.20.30.40:58802/');

    final reloaded = await SettingsStore().load();
    expect(reloaded.monitorUrl, 'http://10.20.30.40:58802/');

    // Reopen Settings and use Clear URL button.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final clearBtn = find.byKey(const ValueKey('reset_broker_url_button'));
    expect(clearBtn, findsOneWidget);
    await tester.tap(clearBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(controller.settings.monitorUrl, '');
  });

  test('MonitorController follows up WebBrokerMonitorV2 HTML shell with BrokerRequests API fetch', () async {
    SharedPreferences.setMockInitialValues({
      'broker_monitor.monitorUrl': _primaryUrl,
    });
    final requested = <Uri>[];
    var returnEmptyFailures = false;
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _NoopDesktopNotifier(),
      teams: _NoopTeamsNotifier(),
      fetcher: (uri, _) async {
        requested.add(uri);
        if (uri.path == '/api/values/BrokerRequests/') {
          if (returnEmptyFailures) {
            return '{"inUse":[],"failed":[],"inProgress":[]}';
          }
          return '{"inUse":[],"failed":[{"rqsSubmitted":"2026-11-13T10:01:02","rqsAppName":"AcmeApp","rqsProgName":"SaveJobPortal","rqsServer":"NODE-2","rqsStatus":"FAILED","rqsElapsedTime":0}]}';
        }
        return '<html><head><title>Home Page - WebBrokerMonitorV2</title></head><body><table id="MainTableAppInUse"><tbody></tbody></table><table id="MainTableFailed"><tbody></tbody></table></body></html>';
      },
    );
    addTearDown(controller.dispose);
    await controller.init();
    controller.stop();
    while (controller.polling) {
      await Future<void>.delayed(Duration.zero);
    }
    requested.clear();

    await controller.pollNow(manual: true);
    expect(
      requested,
      containsAllInOrder([
        Uri.parse(_primaryUrl),
        Uri.parse('${_primaryUrl}api/values/BrokerRequests/'),
      ]),
    );
    expect(controller.allRows.length, 1);
    expect(controller.allRows.single.app, 'AcmeApp');
    expect(controller.failingRows.length, 1);
    expect(controller.warning, isNull);

    returnEmptyFailures = true;
    await controller.pollNow(manual: true);
    expect(controller.allRows, isEmpty);
    expect(controller.warning, isNull);
  });

  testWidgets(
    'SettingsDialog edits, validates, clears, and saves Secondary Broker URL',
    (tester) async {
      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _NoopDesktopNotifier(),
        teams: _NoopTeamsNotifier(),
        fetcher: (_, _) async => '<html><body></body></html>',
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => SettingsDialog(controller: controller),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final secondaryField =
          find.byKey(const ValueKey('secondary_broker_url_field'));
      expect(secondaryField, findsOneWidget);
      expect(find.text('Secondary Broker URL (Fallback)'), findsOneWidget);
      expect(tester.widget<TextField>(secondaryField).controller?.text, '');

      // Invalid secondary URL disables Save and shows inline error.
      await tester.enterText(secondaryField, 'bad-url');
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Enter a valid http:// or https:// URL (e.g. https://broker-backup.example.com/)',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNull,
      );

      // Blank secondary URL is valid (disables fallback) and persists as ''.
      await tester.enterText(secondaryField, '');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(controller.settings.secondaryMonitorUrl, '');
      expect((await SettingsStore().load()).secondaryMonitorUrl, '');

      // Reopen Settings, enter custom secondary URL, and save.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.enterText(
        secondaryField,
        'https://broker-alt.example.com:58801/',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(
        controller.settings.secondaryMonitorUrl,
        'https://broker-alt.example.com:58801/',
      );
      expect(
        (await SettingsStore().load()).secondaryMonitorUrl,
        'https://broker-alt.example.com:58801/',
      );

      // Reopen Settings and use Clear URL button for secondary URL.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final clearSecondaryBtn =
          find.byKey(const ValueKey('reset_secondary_broker_url_button'));
      expect(clearSecondaryBtn, findsOneWidget);
      await tester.ensureVisible(clearSecondaryBtn);
      await tester.pumpAndSettle();
      await tester.tap(clearSecondaryBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(controller.settings.secondaryMonitorUrl, '');
    },
  );

  test(
    'MonitorController fails over to secondary URL, uses sticky active URL, and switches back when primary returns',
    () async {
      SharedPreferences.setMockInitialValues({
        'broker_monitor.monitorUrl': _primaryUrl,
        'broker_monitor.secondaryMonitorUrl': _secondaryUrl,
      });
      var primaryAvailable = false;
      var secondaryAvailable = true;
      final requested = <Uri>[];
      final teams = _RecordingTeamsNotifier();

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _NoopDesktopNotifier(),
        teams: teams,
        fetcher: (uri, _) async {
          requested.add(uri);
          final isPrimaryHost = uri.host == 'broker-primary.example.com';
          final isSecondaryHost = uri.host == 'broker-backup.example.com';

          if (isPrimaryHost && !primaryAvailable) {
            throw const SocketException('Primary unreachable');
          }
          if (isSecondaryHost && !secondaryAvailable) {
            throw const SocketException('Secondary unreachable');
          }
          if (uri.path == '/api/values/BrokerRequests/') {
            return '{"inUse":[],"failed":[{"rqsSubmitted":"2026-11-20T08:00:00","rqsAppName":"AcmeApp","rqsProgName":"SaveJobPortal","rqsServer":"NODE-2","rqsStatus":"FAILED","rqsElapsedTime":0},{"rqsSubmitted":"2026-11-20T08:00:05","rqsAppName":"AcmeApp","rqsProgName":"GetJobs","rqsServer":"NODE-2","rqsStatus":"FAILED","rqsElapsedTime":0}],"inProgress":[]}';
          }
          return '<html><head><title>Home Page - WebBrokerMonitorV2</title></head><body><table id="MainTableAppInUse"><tbody></tbody></table><table id="MainTableFailed"><tbody></tbody></table></body></html>';
        },
      );
      addTearDown(controller.dispose);

      await controller.init();
      controller.stop();
      while (controller.polling) {
        await Future<void>.delayed(Duration.zero);
      }

      // Initial init poll fails over to secondary URL.
      expect(controller.activeMonitorUrl, _secondaryUrl);
      expect(controller.activeMonitorHost, 'broker-backup.example.com:58801');
      expect(controller.allRows.length, 2);
      expect(controller.lastError, isNull);

      // Sticky active URL: next poll starts with secondary URL and does not touch primary.
      requested.clear();
      await controller.pollNow(manual: true);
      expect(
        requested,
        [
          Uri.parse(_secondaryUrl),
          Uri.parse('${_secondaryUrl}api/values/BrokerRequests/'),
        ],
      );

      // Teams card OpenUrl points to the currently active working URL.
      await controller.updateSettings(
        controller.settings.copyWith(
          teamsEnabled: true,
          teamsWebhooks: const [
            TeamsWebhook(
              id: 'w1',
              name: 'Ops',
              url: 'https://teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );
      await controller.testTeams('https://teams.example/hook');
      final attachment = (teams.sent.last.payload['attachments'] as List).first as Map;
      final content = attachment['content'] as Map;
      final actions = content['actions'] as List;
      expect((actions.first as Map)['url'], _secondaryUrl);

      // When secondary stops working and primary comes back, controller switches back to primary.
      primaryAvailable = true;
      secondaryAvailable = false;
      requested.clear();
      await controller.pollNow(manual: true);
      expect(controller.activeMonitorUrl, _primaryUrl);
      expect(controller.activeMonitorHost, 'broker-primary.example.com:58801');
      expect(controller.lastError, isNull);
    },
  );

  test(
    'MonitorController hedges to secondary URL when primary hangs without waiting for full requestTimeout',
    () async {
      final primaryHang = Completer<String>();
      final requested = <Uri>[];

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _NoopDesktopNotifier(),
        teams: _NoopTeamsNotifier(),
        fallbackHedgeDelay: const Duration(milliseconds: 30),
        fetcher: (uri, _) {
          requested.add(uri);
          if (uri.host == 'broker-primary.example.com') {
            return primaryHang.future;
          }
          return Future.value('<html><body></body></html>');
        },
      );
      addTearDown(controller.dispose);
      controller.settings = const Settings(
        monitorUrl: _primaryUrl,
        secondaryMonitorUrl: _secondaryUrl,
      );

      await controller.pollNow(manual: true);

      expect(controller.activeMonitorUrl, _secondaryUrl);
      expect(controller.lastError, isNull);
      expect(
        requested.map((u) => u.host).toList(),
        ['broker-primary.example.com', 'broker-backup.example.com'],
      );

      // Late TimeoutException from losing primary branch must not throw unhandled or clobber state.
      primaryHang.completeError(TimeoutException('late timeout'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.activeMonitorUrl, _secondaryUrl);
      expect(controller.lastError, isNull);
    },
  );

  test(
    'MonitorController aggregates both URL errors when both fail and respects HTTP status error vs offline check',
    () async {
      final connectivity = _StubConnectivityChecker(alive: false);
      var secondaryStatusError = false;

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _NoopDesktopNotifier(),
        teams: _NoopTeamsNotifier(),
        connectivityChecker: connectivity,
        fallbackHedgeDelay: const Duration(milliseconds: 10),
        fetcher: (uri, _) async {
          if (uri.host == 'broker-primary.example.com') {
            throw const SocketException('Primary offline');
          }
          if (secondaryStatusError) {
            throw Exception('HTTP 503');
          }
          throw const SocketException('Secondary offline');
        },
      );
      addTearDown(controller.dispose);
      controller.settings = const Settings(
        monitorUrl: _primaryUrl,
        secondaryMonitorUrl: _secondaryUrl,
      );

      // Both throw SocketException while local internet is down -> suppressed as offline.
      await controller.pollNow(manual: true);
      expect(controller.internetConnected, isFalse);
      expect(controller.consecutiveFailures, 0);

      // If secondary returns HTTP 503 even when connectivity stub says offline, it is treated as an HTTP error.
      secondaryStatusError = true;
      await controller.pollNow(manual: true);
      expect(controller.internetConnected, isTrue);
      expect(controller.consecutiveFailures, 1);
      expect(
        controller.lastError,
        contains('broker-primary.example.com:58801'),
      );
      expect(
        controller.lastError,
        contains('broker-backup.example.com:58801: HTTP 503'),
      );
    },
  );
}
