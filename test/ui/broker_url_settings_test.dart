// Gene - Nov, 13, 2026: Added tests for editing, validating, resetting, and immediately polling a changed Broker URL in SettingsDialog and MonitorController.
import 'package:broker_monitor/src/models/settings.dart';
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
    expect(find.text('Broker URL'), findsOneWidget);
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
}
