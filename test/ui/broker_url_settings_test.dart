// Gene - Nov, 13, 2026: Added tests for editing, validating, resetting, and immediately polling a changed Broker URL in SettingsDialog and MonitorController.
// Gene - Nov, 20, 2026: Added imports for secondary VPN-off Broker URL failover, hedge timeout, and Teams card tests.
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

// Gene - Nov, 20, 2026: Captures sent Teams payloads to verify OpenUrl points to the active working broker URL.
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SettingsDialog edits, validates, resets, and saves Broker URL', (tester) async {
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
    expect(fetchedUris.last.toString(), 'http://192.168.100.70:58801/');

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
    /*
    expect(find.text('Broker URL'), findsOneWidget);
    */
    // Gene - Nov, 20, 2026: Updated label assertion to Broker URL (VPN On).
    expect(find.text('Broker URL (VPN On)'), findsOneWidget);
    expect(
      tester.widget<TextField>(urlField).controller?.text,
      'http://192.168.100.70:58801/',
    );

    // Invalid URL disables Save and shows inline error.
    await tester.enterText(urlField, 'not-a-valid-url');
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid http:// or https:// URL (e.g. ${Settings.defaultMonitorUrl})'),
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

    // Reopen Settings and use Reset to default button.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final resetBtn = find.byKey(const ValueKey('reset_broker_url_button'));
    expect(resetBtn, findsOneWidget);
    await tester.tap(resetBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(controller.settings.monitorUrl, 'http://192.168.100.70:58801/');
    expect(fetchedUris.last.toString(), 'http://192.168.100.70:58801/');
  });

  // Gene - Nov, 13, 2026: Added test verifying MonitorController fetches /api/values/BrokerRequests/ automatically for WebBrokerMonitorV2 HTML shells.
  test('MonitorController follows up WebBrokerMonitorV2 HTML shell with BrokerRequests API fetch', () async {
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
          return '{"inUse":[],"failed":[{"rqsSubmitted":"2026-11-13T10:01:02","rqsAppName":"ProPest","rqsProgName":"SaveJobPortal","rqsServer":"WEB2","rqsStatus":"FAILED","rqsElapsedTime":0}]}';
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
        Uri.parse('http://192.168.100.70:58801/'),
        Uri.parse('http://192.168.100.70:58801/api/values/BrokerRequests/'),
      ]),
    );
    expect(controller.allRows.length, 1);
    expect(controller.allRows.single.app, 'ProPest');
    expect(controller.failingRows.length, 1);
    expect(controller.warning, isNull);

    returnEmptyFailures = true;
    await controller.pollNow(manual: true);
    expect(controller.allRows, isEmpty);
    expect(controller.warning, isNull);
  });

  // Gene - Nov, 20, 2026: Added tests for secondary (VPN Off) Broker URL UI, sticky-first failover, staggered hedge timeout, Teams OpenUrl, and dual-failure error handling.
  testWidgets(
    'SettingsDialog edits, validates, clears, resets, and saves secondary Broker URL (VPN Off)',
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
      expect(find.text('Broker URL (VPN Off)'), findsOneWidget);
      expect(
        tester.widget<TextField>(secondaryField).controller?.text,
        Settings.defaultSecondaryMonitorUrl,
      );

      // Invalid secondary URL disables Save and shows inline error.
      await tester.enterText(secondaryField, 'bad-url');
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Enter a valid http:// or https:// URL (e.g. ${Settings.defaultSecondaryMonitorUrl})',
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
        'https://broker-alt.myflo.com.au:58801/',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(
        controller.settings.secondaryMonitorUrl,
        'https://broker-alt.myflo.com.au:58801/',
      );
      expect(
        (await SettingsStore().load()).secondaryMonitorUrl,
        'https://broker-alt.myflo.com.au:58801/',
      );

      // Reopen Settings and use Reset to default button for secondary URL.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final resetSecondaryBtn =
          find.byKey(const ValueKey('reset_secondary_broker_url_button'));
      expect(resetSecondaryBtn, findsOneWidget);
      await tester.ensureVisible(resetSecondaryBtn);
      await tester.pumpAndSettle();
      await tester.tap(resetSecondaryBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(
        controller.settings.secondaryMonitorUrl,
        Settings.defaultSecondaryMonitorUrl,
      );
    },
  );

  test(
    'MonitorController fails over to VPN-off secondary URL, uses sticky active URL, and switches back when VPN returns',
    () async {
      var vpnOn = false;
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
          final isPrimaryHost = uri.host == '192.168.100.70';
          final isSecondaryHost = uri.host == 'brokermonitor.myflo.com.au';

          if (isPrimaryHost && !vpnOn) {
            throw const SocketException('VPN off: unreachable');
          }
          if (isSecondaryHost && !secondaryAvailable) {
            throw const SocketException('Secondary unreachable');
          }
          if (uri.path == '/api/values/BrokerRequests/') {
            return '{"inUse":[],"failed":[{"rqsSubmitted":"2026-11-20T08:00:00","rqsAppName":"ProPest","rqsProgName":"SaveJobPortal","rqsServer":"WEB2","rqsStatus":"FAILED","rqsElapsedTime":0},{"rqsSubmitted":"2026-11-20T08:00:05","rqsAppName":"ProPest","rqsProgName":"GetJobs","rqsServer":"WEB2","rqsStatus":"FAILED","rqsElapsedTime":0}],"inProgress":[]}';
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

      // Initial init poll with VPN off fails over to secondary URL.
      expect(
        controller.activeMonitorUrl,
        Settings.defaultSecondaryMonitorUrl,
      );
      expect(controller.activeMonitorHost, 'brokermonitor.myflo.com.au:58801');
      expect(controller.allRows.length, 2);
      expect(controller.lastError, isNull);

      // Sticky active URL: next poll starts with secondary URL and does not touch primary.
      requested.clear();
      await controller.pollNow(manual: true);
      expect(
        requested,
        [
          Uri.parse('http://brokermonitor.myflo.com.au:58801/'),
          Uri.parse(
            'http://brokermonitor.myflo.com.au:58801/api/values/BrokerRequests/',
          ),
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
      expect(
        (actions.first as Map)['url'],
        Settings.defaultSecondaryMonitorUrl,
      );

      // When secondary stops working and VPN comes back on, controller switches back to primary.
      vpnOn = true;
      secondaryAvailable = false;
      requested.clear();
      await controller.pollNow(manual: true);
      expect(controller.activeMonitorUrl, Settings.defaultMonitorUrl);
      expect(controller.activeMonitorHost, '192.168.100.70:58801');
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
          if (uri.host == '192.168.100.70') {
            return primaryHang.future;
          }
          return Future.value('<html><body></body></html>');
        },
      );
      addTearDown(controller.dispose);

      await controller.pollNow(manual: true);

      expect(
        controller.activeMonitorUrl,
        Settings.defaultSecondaryMonitorUrl,
      );
      expect(controller.lastError, isNull);
      expect(
        requested.map((u) => u.host).toList(),
        ['192.168.100.70', 'brokermonitor.myflo.com.au'],
      );

      // Late TimeoutException from losing primary branch must not throw unhandled or clobber state.
      primaryHang.completeError(TimeoutException('late timeout'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        controller.activeMonitorUrl,
        Settings.defaultSecondaryMonitorUrl,
      );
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
          if (uri.host == '192.168.100.70') {
            throw const SocketException('Primary offline');
          }
          if (secondaryStatusError) {
            throw Exception('HTTP 503');
          }
          throw const SocketException('Secondary offline');
        },
      );
      addTearDown(controller.dispose);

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
        contains('192.168.100.70:58801'),
      );
      expect(
        controller.lastError,
        contains('brokermonitor.myflo.com.au:58801: HTTP 503'),
      );
    },
  );
}
