// Gene - Dec, 9, 2026: tests for broker URL unreachable alerting, alarm/tray behavior, and on/off flag
import 'dart:io';

import 'package:broker_monitor/src/alarm/alarm_service.dart';
import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/tray_service.dart';
import 'package:broker_monitor/src/ui/home_page.dart';
import 'package:broker_monitor/src/ui/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingDesktopNotifier extends DesktopNotifier {
  final List<({AlertEvent event, String title, String body})> shown = [];

  @override
  Future<void> show(AlertEvent event) async {
    final (title, body) = DesktopNotifier.describe(event);
    shown.add((event: event, title: title, body: body));
  }

  @override
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {}
}

class _RecordingTeamsNotifier extends TeamsNotifier {
  final List<({String webhookUrl, Map<String, Object?> payload})> sent = [];

  @override
  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {
    sent.add((webhookUrl: webhookUrl, payload: payload));
  }
}

class _RecordingAlarmService implements AlarmService {
  int playCount = 0;

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> dispose() async {}
}

class _StubConnectivityChecker extends InternetConnectivityChecker {
  _StubConnectivityChecker({this.alive = true});

  bool alive;

  @override
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async =>
      alive;
}

const _brokerUrl = 'https://broker.example.com/';

const _healthyHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody></tbody>
</table>
</body></html>
''';

Settings _baseSettings({
  bool unreachableAlerts = true,
  int unreachableAfterFailures = 2,
}) =>
    Settings(
      monitorUrl: _brokerUrl,
      teamsEnabled: true,
      teamsWebhooks: const [
        TeamsWebhook(
          id: 'ops',
          name: 'Ops',
          url: 'https://teams.example/hook',
          isEnabled: true,
        ),
      ],
      unreachableAlerts: unreachableAlerts,
      unreachableAfterFailures: unreachableAfterFailures,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'MonitorController raises alarm, Desktop, and Teams alerts when Broker URL is unreachable and clears on recovery',
    () async {
      var failWithHttp503 = true;
      final desktop = _RecordingDesktopNotifier();
      final teams = _RecordingTeamsNotifier();
      final alarm = _RecordingAlarmService();
      final onAlertCalls = <bool>[];

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: teams,
        alarm: alarm,
        connectivityChecker: _StubConnectivityChecker(alive: true),
        onAlert: (_, alarmActive) => onAlertCalls.add(alarmActive),
        fetcher: (_, _) async {
          if (failWithHttp503) {
            throw Exception('HTTP 503');
          }
          return _healthyHtml;
        },
      );
      addTearDown(controller.dispose);
      controller.settings = _baseSettings(unreachableAfterFailures: 2);

      // 1st failure: below threshold -> no notification or alarm yet.
      await controller.pollNow(manual: true);
      expect(controller.isBrokerUrlDown, isTrue);
      expect(controller.isBrokerUrlUnreachableAlertActive, isFalse);
      expect(controller.alarmActive, isFalse);
      expect(controller.consecutiveFailures, 1);
      expect(desktop.shown, isEmpty);
      expect(teams.sent, isEmpty);
      expect(alarm.playCount, 0);

      // 2nd failure: hits threshold -> alarm, Desktop, and Teams alert fire.
      await controller.pollNow(manual: true);
      expect(controller.isBrokerUrlDown, isTrue);
      expect(controller.isBrokerUrlUnreachableAlertActive, isTrue);
      expect(controller.alarmActive, isTrue);
      expect(controller.consecutiveFailures, 2);
      expect(alarm.playCount, 1);
      expect(onAlertCalls.last, isTrue);

      expect(desktop.shown.length, 1);
      expect(desktop.shown.single.event.kind, AlertKind.unreachable);
      expect(desktop.shown.single.title, 'Broker monitor unreachable');
      expect(desktop.shown.single.body, contains(_brokerUrl));
      expect(desktop.shown.single.body, contains('HTTP 503'));

      expect(teams.sent.length, 1);
      final cardContent =
          ((teams.sent.single.payload['attachments'] as List).single as Map)['content']
              as Map;
      final body = (cardContent['body'] as List).cast<Map>();
      expect(body[0]['text'], 'Broker monitor unreachable');
      expect(body[0]['color'], 'Attention');
      final factSet = body.firstWhere((item) => item['type'] == 'FactSet');
      final facts = (factSet['facts'] as List).cast<Map>();
      expect(
        facts,
        containsAll([
          {'title': 'Broker URL', 'value': _brokerUrl},
          {'title': 'Status', 'value': 'Unreachable / Down'},
        ]),
      );
      expect(body.last['type'], 'TextBlock');
      expect(body.last['text'], '$_brokerUrl: HTTP 503');
      expect((cardContent['actions'] as List).length, 1);

      // Acknowledge silences alarm, and another failed poll keeps it quiet.
      controller.acknowledgeAlarm();
      expect(controller.alarmActive, isFalse);
      await controller.pollNow(manual: true);
      expect(alarm.playCount, 1);
      expect(controller.alarmActive, isFalse);

      // Recovery poll clears down state, alarm, and sends reachable notice.
      failWithHttp503 = false;
      await controller.pollNow(manual: true);
      expect(controller.isBrokerUrlDown, isFalse);
      expect(controller.isBrokerUrlUnreachableAlertActive, isFalse);
      expect(controller.alarmActive, isFalse);
      expect(controller.consecutiveFailures, 0);

      expect(desktop.shown.last.event.kind, AlertKind.reachable);
      expect(desktop.shown.last.title, 'Broker monitor reachable again');
      expect(desktop.shown.last.body, contains(_brokerUrl));
      expect(teams.sent.length, 2);
      final recContent =
          ((teams.sent.last.payload['attachments'] as List).single as Map)['content']
              as Map;
      final recBody = (recContent['body'] as List).cast<Map>();
      expect(recBody[0]['color'], 'Good');
      final recFactSet = recBody.firstWhere((item) => item['type'] == 'FactSet');
      expect(
        recFactSet['facts'],
        contains(equals({'title': 'Status', 'value': 'Reachable'})),
      );

      // Subsequent outage triggers a fresh alarm again.
      failWithHttp503 = true;
      await controller.pollNow(manual: true);
      expect(alarm.playCount, 1);
      await controller.pollNow(manual: true);
      expect(controller.alarmActive, isTrue);
      expect(alarm.playCount, 2);
    },
  );

  test(
    'MonitorController suppresses unreachable/reachable alerts and alarm when unreachableAlerts is false',
    () async {
      var failMode = 'socket';
      final desktop = _RecordingDesktopNotifier();
      final teams = _RecordingTeamsNotifier();
      final alarm = _RecordingAlarmService();

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: teams,
        alarm: alarm,
        connectivityChecker: _StubConnectivityChecker(alive: true),
        fetcher: (_, _) async {
          if (failMode == 'socket') {
            throw const SocketException('Connection refused');
          }
          if (failMode == 'http') {
            throw Exception('HTTP 503');
          }
          return '<html><body></body></html>';
        },
      );
      addTearDown(controller.dispose);
      controller.settings = _baseSettings(
        unreachableAlerts: false,
        unreachableAfterFailures: 2,
      );

      for (var i = 0; i < 2; i++) {
        await controller.pollNow(manual: true);
      }
      failMode = 'http';
      for (var i = 0; i < 2; i++) {
        await controller.pollNow(manual: true);
      }

      expect(controller.consecutiveFailures, 4);
      expect(controller.lastError, 'HTTP 503');
      expect(controller.isBrokerUrlDown, isTrue);
      expect(controller.isBrokerUrlUnreachableAlertActive, isFalse);
      expect(controller.alarmActive, isFalse);
      expect(desktop.shown, isEmpty);
      expect(teams.sent, isEmpty);
      expect(alarm.playCount, 0);

      // Recovery must not emit a stale reachable notification.
      failMode = 'ok';
      await controller.pollNow(manual: true);
      expect(controller.isBrokerUrlDown, isFalse);
      expect(controller.consecutiveFailures, 0);
      expect(desktop.shown, isEmpty);
      expect(teams.sent, isEmpty);
    },
  );

  test(
    'Turning unreachableAlerts off mid-outage clears active alarm and avoids stale reachable alert on recovery',
    () async {
      var fail = true;
      final desktop = _RecordingDesktopNotifier();
      final teams = _RecordingTeamsNotifier();
      final alarm = _RecordingAlarmService();
      final onAlertCalls = <bool>[];

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: teams,
        alarm: alarm,
        connectivityChecker: _StubConnectivityChecker(alive: true),
        onAlert: (_, alarmActive) => onAlertCalls.add(alarmActive),
        fetcher: (_, _) async {
          if (fail) throw Exception('HTTP 502');
          return '<html><body></body></html>';
        },
      );
      addTearDown(controller.dispose);
      controller.settings = _baseSettings(unreachableAfterFailures: 1);

      await controller.pollNow(manual: true);
      expect(controller.isBrokerUrlUnreachableAlertActive, isTrue);
      expect(controller.alarmActive, isTrue);
      expect(desktop.shown.length, 1);
      expect(teams.sent.length, 1);

      onAlertCalls.clear();
      await controller.setUnreachableAlertsEnabled(false);
      expect(controller.settings.unreachableAlerts, isFalse);
      expect(controller.isBrokerUrlUnreachableAlertActive, isFalse);
      expect(controller.alarmActive, isFalse);
      expect(onAlertCalls, [false]);

      // Recovery after disabling alerts must not send a reachable alert.
      fail = false;
      await controller.pollNow(manual: true);
      expect(desktop.shown.length, 1);
      expect(teams.sent.length, 1);
    },
  );

  test('Updating Broker URL resets consecutiveFailures and clears active unreachable alarm', () async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _RecordingDesktopNotifier(),
      teams: _RecordingTeamsNotifier(),
      alarm: _RecordingAlarmService(),
      connectivityChecker: _StubConnectivityChecker(alive: true),
      fetcher: (_, _) async => throw Exception('HTTP 500'),
    );
    addTearDown(controller.dispose);
    controller.settings = _baseSettings(unreachableAfterFailures: 1);

    await controller.pollNow(manual: true);
    expect(controller.consecutiveFailures, 1);
    expect(controller.isBrokerUrlUnreachableAlertActive, isTrue);
    expect(controller.alarmActive, isTrue);

    await controller.updateSettings(
      controller.settings.copyWith(monitorUrl: 'https://broker-new.example.com/'),
    );
    expect(controller.consecutiveFailures, 0);
    expect(controller.isBrokerUrlUnreachableAlertActive, isFalse);
    expect(controller.alarmActive, isFalse);
    expect(controller.lastError, isNull);
  });

  test('TrayService.formatTooltip reflects brokerUnreachable standalone and combined', () {
    expect(
      TrayService.formatTooltip(
        const [],
        alarmActive: true,
        brokerUnreachable: true,
      ),
      'Broker Monitor [ALARM]: Broker URL unreachable',
    );
    expect(
      TrayService.formatTooltip(
        const [],
        alarmActive: true,
        failingClients: const ['acme'],
        brokerUnreachable: true,
      ),
      'Broker Monitor [ALARM]: Broker URL unreachable • 1 client URL(s) (acme)',
    );
  });

  testWidgets('SettingsDialog edits and persists unreachable alert toggle and threshold', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _RecordingDesktopNotifier(),
      teams: _RecordingTeamsNotifier(),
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

    final toggle =
        find.byKey(const ValueKey('broker_unreachable_alerts_switch'));
    final thresholdField =
        find.byKey(const ValueKey('broker_unreachable_after_field'));

    await tester.ensureVisible(thresholdField);
    await tester.pumpAndSettle();
    expect(toggle, findsOneWidget);
    expect(thresholdField, findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(tester.widget<TextField>(thresholdField).controller?.text, '3');

    // Entering 0 clamps to minimum 1 on save.
    await tester.enterText(thresholdField, '0');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(controller.settings.unreachableAfterFailures, 1);
    expect((await SettingsStore().load()).unreachableAfterFailures, 1);

    // Reopen, set threshold to 5, verify hiding when toggled off, then save off.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(thresholdField);
    await tester.pumpAndSettle();
    await tester.enterText(thresholdField, '5');
    await tester.pumpAndSettle();

    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(thresholdField, findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(controller.settings.unreachableAlerts, isFalse);
    expect(controller.settings.unreachableAfterFailures, 5);
    final reloaded = await SettingsStore().load();
    expect(reloaded.unreachableAlerts, isFalse);
    expect(reloaded.unreachableAfterFailures, 5);
  });

  testWidgets('HomePage shows Broker URL down banner, KPI, and quick URL Alerts toggle', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var fail = true;
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _RecordingDesktopNotifier(),
      teams: _RecordingTeamsNotifier(),
      alarm: _RecordingAlarmService(),
      connectivityChecker: _StubConnectivityChecker(alive: true),
      fetcher: (_, _) async {
        if (fail) throw Exception('HTTP 503');
        return _healthyHtml;
      },
    );
    addTearDown(controller.dispose);
    controller.settings = _baseSettings(unreachableAfterFailures: 2);
    await controller.updateRules(defaultRules());

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    // 1st failure: retrying banner, not healthy banner.
    await controller.pollNow(manual: true);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('broker_url_down_banner')), findsOneWidget);
    expect(find.text('All Watched Brokers Operational'), findsNothing);
    expect(find.text('Broker URL Unreachable (1/2 before alert)'), findsOneWidget);
    expect(find.text('RETRYING'), findsOneWidget);
    expect(find.text('UNREACHABLE'), findsOneWidget);
    expect(find.text('ERR'), findsOneWidget);

    // 2nd failure: URL DOWN banner + DOWN KPI + Acknowledge alarm button.
    await controller.pollNow(manual: true);
    await tester.pumpAndSettle();
    expect(find.text('Broker URL Unreachable / Down'), findsOneWidget);
    expect(find.text('URL DOWN'), findsNWidgets(2));
    expect(find.text('DOWN'), findsOneWidget);
    expect(find.text('Broker URL unreachable'), findsOneWidget);
    expect(find.text('Acknowledge alarm'), findsOneWidget);

    // Quick toggle on dashboard turns URL alerts off immediately.
    final quickToggle =
        find.byKey(const ValueKey('broker_unreachable_alerts_toggle'));
    expect(quickToggle, findsOneWidget);
    await tester.tap(quickToggle);
    await tester.pumpAndSettle();

    expect(controller.settings.unreachableAlerts, isFalse);
    expect(controller.alarmActive, isFalse);
    expect(find.text('Broker URL Unreachable (Alerts Off)'), findsOneWidget);
    expect(find.text('ALERTS OFF'), findsOneWidget);
    expect(find.text('ERR'), findsOneWidget);
    expect(find.text('URL down (alerts off)'), findsOneWidget);
    expect(find.text('Acknowledge alarm'), findsNothing);

    // Recovery restores healthy banner and operational badge.
    fail = false;
    await controller.pollNow(manual: true);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('broker_url_down_banner')), findsNothing);
    expect(find.text('All Watched Brokers Operational'), findsOneWidget);
    expect(find.text('OPERATIONAL'), findsOneWidget);
  });
}
