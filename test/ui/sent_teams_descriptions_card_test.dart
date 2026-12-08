// Gene - Dec, 8, 2026: unit and widget tests for SentTeamsAlertHistory and SentTeamsDescriptionsCard
import 'dart:convert';

import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/sent_teams_alert.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/client_monitor_view.dart';
import 'package:broker_monitor/src/ui/home_page.dart';
import 'package:broker_monitor/src/ui/sent_teams_descriptions_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDesktopNotifier extends DesktopNotifier {
  @override
  Future<void> show(dynamic event) async {}

  @override
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {}
}

class _FakeConnectivity extends InternetConnectivityChecker {
  @override
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async =>
      true;
}

class _ConfigurableTeamsNotifier extends TeamsNotifier {
  _ConfigurableTeamsNotifier({Set<String>? failingUrls})
      : failingUrls = failingUrls ?? {};

  final Set<String> failingUrls;
  final List<(String, Map<String, Object?>)> sent = [];

  @override
  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {
    if (failingUrls.contains(webhookUrl)) {
      throw Exception('Simulated webhook failure');
    }
    sent.add((webhookUrl, payload));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SentTeamsAlertHistory', () {
    test('orders newest first, caps at maxEntries, ignores blanks, deduplicates targets', () async {
      final history = SentTeamsAlertHistory();
      addTearDown(history.dispose);

      // Ignores blank messages.
      history.record(
        SentTeamsAlert(
          id: 'blank',
          source: SentTeamsSource.broker,
          title: 'Blank',
          message: '   ',
          sentAt: DateTime(2026, 12, 8, 9, 0),
        ),
      );
      expect(history.items, isEmpty);

      for (var i = 1; i <= SentTeamsAlertHistory.maxEntries + 5; i++) {
        history.record(
          SentTeamsAlert(
            id: 'id_$i',
            source: SentTeamsSource.broker,
            title: 'Alert $i',
            message: 'Can anyone check App$i if down?',
            sentAt: DateTime(2026, 12, 8, 9, i % 60),
            targets: const ['Ops'],
          ),
        );
      }

      expect(history.items.length, SentTeamsAlertHistory.maxEntries);
      expect(history.items.first.id, 'id_${SentTeamsAlertHistory.maxEntries + 5}');
      expect(history.items.last.id, 'id_6');

      history.appendTarget(history.items.first.id, 'Ops');
      history.appendTarget(history.items.first.id, '  Escalations  ');
      history.appendTarget(history.items.first.id, ' ');
      expect(history.items.first.targets, const ['Ops', 'Escalations']);

      // Wait for async save to finish before loading in a new instance.
      await Future<void>.delayed(Duration.zero);

      final reloaded = SentTeamsAlertHistory();
      addTearDown(reloaded.dispose);
      await reloaded.load();
      expect(reloaded.items.length, SentTeamsAlertHistory.maxEntries);
      expect(reloaded.items.first.message, 'Can anyone check App35 if down?');
      expect(reloaded.items.first.targets, const ['Ops', 'Escalations']);

      await reloaded.clear();
      expect(reloaded.items, isEmpty);

      final afterClear = SentTeamsAlertHistory();
      addTearDown(afterClear.dispose);
      await afterClear.load();
      expect(afterClear.items, isEmpty);
    });

    test('handles corrupt JSON and malformed entries gracefully', () async {
      SharedPreferences.setMockInitialValues({
        SentTeamsAlertHistory.storageKey: '{not valid json',
      });
      final badJsonHistory = SentTeamsAlertHistory();
      addTearDown(badJsonHistory.dispose);
      await badJsonHistory.load();
      expect(badJsonHistory.items, isEmpty);

      SharedPreferences.setMockInitialValues({
        SentTeamsAlertHistory.storageKey: jsonEncode([
          'not-a-map',
          {'id': 123, 'source': 'broker', 'message': 'x', 'sentAt': '2026-12-08T10:00:00'},
          {'id': 'bad-date', 'source': 'broker', 'message': 'x', 'sentAt': 'nope'},
          {'id': 'bad-src', 'source': 'email', 'message': 'x', 'sentAt': '2026-12-08T10:00:00'},
          {'id': 'blank-msg', 'source': 'broker', 'message': '  ', 'sentAt': '2026-12-08T10:00:00'},
          {
            'id': 'valid-1',
            'source': 'clientUrl',
            'title': 'Client Down: acme',
            'message': 'Check acme if down?',
            'sentAt': '2026-12-08T10:00:00.000',
            'targets': ['Ops', 42, '  '],
          },
        ]),
      });
      final mixedHistory = SentTeamsAlertHistory();
      addTearDown(mixedHistory.dispose);
      await mixedHistory.load();
      expect(mixedHistory.items.length, 1);
      expect(mixedHistory.items.single.id, 'valid-1');
      expect(mixedHistory.items.single.source, SentTeamsSource.clientUrl);
      expect(mixedHistory.items.single.targets, const ['Ops']);
    });
  });

  group('Controllers record sent Teams descriptions', () {
    const failingHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';

    test('MonitorController records 1 entry across multiple successful webhooks and skips failed/disabled/test sends', () async {
      final teams = _ConfigurableTeamsNotifier(
        failingUrls: {'https://broken.teams.example/hook'},
      );
      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _FakeDesktopNotifier(),
        teams: teams,
        connectivityChecker: _FakeConnectivity(),
        fetcher: (_, _) async => failingHtml,
      );
      addTearDown(controller.dispose);

      await controller.updateSettings(
        controller.settings.copyWith(
          monitorUrl: 'https://broker.example.com/',
          teamsEnabled: true,
          teamsAlertDescription: 'Global check {appname}',
          teamsWebhooks: const [
            TeamsWebhook(
              id: 'w1',
              name: 'Ops',
              url: 'https://ops.teams.example/hook',
              isEnabled: true,
            ),
            TeamsWebhook(
              id: 'w2',
              name: 'Escalations',
              url: 'https://esc.teams.example/hook',
              isEnabled: true,
            ),
            TeamsWebhook(
              id: 'w3',
              name: 'Broken',
              url: 'https://broken.teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );

      // 1) testTeams should NOT add entries to sentTeamsHistory.
      await controller.testTeams('https://ops.teams.example/hook');
      expect(controller.sentTeamsHistory.items, isEmpty);

      // 2) Custom rule description records once with both successful webhook targets.
      await controller.updateRules(const [
        Rule(
          id: 'r-custom',
          name: 'Custom Fail',
          teamsAlertDescriptionEnabled: true,
          teamsAlertDescription: 'Please check {appname} on {server}',
          conditions: [
            Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
          ],
        ),
      ]);
      await controller.pollNow(manual: true);

      expect(controller.sentTeamsHistory.items.length, 1);
      final recorded = controller.sentTeamsHistory.items.single;
      expect(recorded.source, SentTeamsSource.broker);
      expect(recorded.message, 'Please check AcmeApp on WEB3');
      expect(recorded.targets, const ['Ops', 'Escalations']);

      // 3) Disabled per-rule description sends card without description and records nothing.
      await controller.updateRules(const [
        Rule(
          id: 'r-off',
          name: 'No Desc Fail',
          teamsAlertDescriptionEnabled: false,
          teamsAlertDescription: 'Should not appear',
          conditions: [
            Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
          ],
        ),
      ]);
      // Reset alert state via healthy poll then fail again on r-off.
      final healthyController = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _FakeDesktopNotifier(),
        teams: _ConfigurableTeamsNotifier(),
        connectivityChecker: _FakeConnectivity(),
        fetcher: (_, _) async => failingHtml,
      );
      addTearDown(healthyController.dispose);
      await healthyController.updateSettings(
        healthyController.settings.copyWith(
          monitorUrl: 'https://broker.example.com/',
          teamsEnabled: true,
          teamsWebhooks: const [
            TeamsWebhook(
              id: 'w1',
              name: 'Ops',
              url: 'https://ops.teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );
      await healthyController.updateRules(const [
        Rule(
          id: 'r-off',
          name: 'No Desc Fail',
          teamsAlertDescriptionEnabled: false,
          teamsAlertDescription: 'Should not appear',
          conditions: [
            Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
          ],
        ),
      ]);
      await healthyController.pollNow(manual: true);
      expect(healthyController.sentTeamsHistory.items, isEmpty);

      // 4) All webhooks failing records nothing.
      final allFailController = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _FakeDesktopNotifier(),
        teams: _ConfigurableTeamsNotifier(
          failingUrls: {'https://broken.teams.example/hook'},
        ),
        connectivityChecker: _FakeConnectivity(),
        fetcher: (_, _) async => failingHtml,
      );
      addTearDown(allFailController.dispose);
      await allFailController.updateSettings(
        allFailController.settings.copyWith(
          monitorUrl: 'https://broker.example.com/',
          teamsEnabled: true,
          teamsWebhooks: const [
            TeamsWebhook(
              id: 'w3',
              name: 'Broken',
              url: 'https://broken.teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );
      await allFailController.updateRules(defaultRules());
      await allFailController.pollNow(manual: true);
      expect(allFailController.sentTeamsHistory.items, isEmpty);
    });

    test('ClientMonitorController records Client Down descriptions on shared history and ignores recovery', () async {
      var respondUp = false;
      final mockHttp = MockClient((_) async {
        return respondUp
            ? http.Response('OK', 200)
            : http.Response('Bad Gateway', 502);
      });
      final settingsStore = SettingsStore();
      await settingsStore.save(
        const Settings(
          monitorUrl: 'https://broker.example.com/',
          teamsEnabled: true,
          teamsAlertDescription: 'Check {appname} ({url}) now',
          teamsWebhooks: [
            TeamsWebhook(
              id: 'w1',
              name: 'Ops',
              url: 'https://ops.teams.example/hook',
              isEnabled: true,
            ),
            TeamsWebhook(
              id: 'w2',
              name: 'Dev',
              url: 'https://dev.teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );

      final teams = _ConfigurableTeamsNotifier();
      final clientCtrl = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: settingsStore,
        desktop: _FakeDesktopNotifier(),
        teams: teams,
        connectivityChecker: _FakeConnectivity(),
        retryDelay: Duration.zero,
      );
      final monitorCtrl = MonitorController(
        store: settingsStore,
        rulesStore: RulesStore(),
        desktop: _FakeDesktopNotifier(),
        teams: teams,
        connectivityChecker: _FakeConnectivity(),
        clientMonitor: clientCtrl,
        fetcher: (_, _) async => '<html><body></body></html>',
      );
      addTearDown(monitorCtrl.dispose);

      expect(identical(monitorCtrl.sentTeamsHistory, clientCtrl.sentTeamsHistory), isTrue);

      await clientCtrl.updateEndpoints([
        ClientEndpoint(url: 'https://acme.example.com/'),
      ]);
      // Allow unawaited Teams futures to settle.
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(monitorCtrl.sentTeamsHistory.items.length, 1);
      final downEntry = monitorCtrl.sentTeamsHistory.items.single;
      expect(downEntry.source, SentTeamsSource.clientUrl);
      expect(downEntry.title, 'Client Down: acme');
      expect(downEntry.message, 'Check acme (https://acme.example.com/) now');
      expect(downEntry.targets, const ['Ops', 'Dev']);

      // Recovery sends a Teams card, but must NOT add another copy-description entry.
      respondUp = true;
      await clientCtrl.checkNow(manual: true);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(teams.sent.length, 4);
      expect(monitorCtrl.sentTeamsHistory.items.length, 1);
    });
  });

  group('SentTeamsDescriptionsCard UI', () {
    Future<List<String>> captureClipboard(WidgetTester tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final text = (call.arguments as Map)['text'] as String?;
            if (text != null) copied.add(text);
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });
      return copied;
    }

    testWidgets('HomePage shows compact empty area, auto-expands when sent, copies on tap, Copy latest, and Clear', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final copied = await captureClipboard(tester);
      final teams = _ConfigurableTeamsNotifier();
      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _FakeDesktopNotifier(),
        teams: teams,
        connectivityChecker: _FakeConnectivity(),
        fetcher: (_, _) async => '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''',
      );
      addTearDown(controller.dispose);

      await controller.updateSettings(
        controller.settings.copyWith(
          monitorUrl: 'https://broker.example.com/',
          teamsEnabled: true,
          teamsAlertDescription: 'Can anyone check {appname} if down?',
          teamsWebhooks: const [
            TeamsWebhook(
              id: 'w1',
              name: 'Ops',
              url: 'https://ops.teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );
      await controller.updateRules(defaultRules());

      await tester.pumpWidget(
        MaterialApp(home: HomePage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Compact empty state keeps Broker Activity Log visible on 1200x800.
      expect(find.byType(SentTeamsDescriptionsCard), findsOneWidget);
      expect(find.text('Sent Teams Descriptions'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SentTeamsDescriptionsCard),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
      expect(find.text('Broker Activity Log'), findsOneWidget);
      expect(
        find.textContaining('No alert descriptions sent to Teams yet'),
        findsNothing,
      );

      // Dispatch a real failing poll and confirm auto-expand + click-to-copy.
      await controller.pollNow(manual: true);
      await tester.pumpAndSettle();

      expect(controller.sentTeamsHistory.items.length, 1);
      final item = controller.sentTeamsHistory.items.single;
      expect(find.text('Can anyone check AcmeApp if down?'), findsOneWidget);
      expect(find.text('Broker'), findsOneWidget);
      expect(find.text('to Ops'), findsOneWidget);

      final itemTile = find.byKey(ValueKey('sent_teams_item_${item.id}'));
      await tester.ensureVisible(itemTile);
      await tester.tap(itemTile);
      await tester.pumpAndSettle();

      expect(copied.last, 'Can anyone check AcmeApp if down?');
      expect(find.text('Copied'), findsOneWidget);
      expect(
        find.text('Copied: Can anyone check AcmeApp if down?'),
        findsOneWidget,
      );

      // Record a second newer item and verify "Copy latest" and "Clear".
      controller.sentTeamsHistory.record(
        SentTeamsAlert(
          id: 'newer-alert',
          source: SentTeamsSource.clientUrl,
          title: 'Client Down: beta',
          message: 'Can anyone check beta if down?',
          sentAt: DateTime(2026, 12, 8, 14, 55),
          targets: const ['Escalations'],
        ),
      );
      await tester.pumpAndSettle();

      final copyLatestBtn = find.byKey(const ValueKey('copy_latest_teams_description'));
      await tester.ensureVisible(copyLatestBtn);
      await tester.tap(copyLatestBtn);
      await tester.pumpAndSettle();
      expect(copied.last, 'Can anyone check beta if down?');

      final clearBtn = find.byKey(const ValueKey('clear_sent_teams_descriptions'));
      await tester.ensureVisible(clearBtn);
      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      expect(controller.sentTeamsHistory.items, isEmpty);
      expect(
        find.descendant(
          of: find.byType(SentTeamsDescriptionsCard),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('ClientMonitorView renders scrollable history cleanly on macOS with >3 items and copies on click', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });

      final copied = await captureClipboard(tester);
      final history = SentTeamsAlertHistory();
      addTearDown(history.dispose);
      for (var i = 1; i <= 5; i++) {
        history.record(
          SentTeamsAlert(
            id: 'item_$i',
            source: SentTeamsSource.clientUrl,
            title: 'Client Down: app$i',
            message: 'Can anyone check app$i if down?',
            sentAt: DateTime(2026, 12, 8, 14, i),
            targets: const ['Ops'],
          ),
        );
      }

      final mockHttp = MockClient((_) async => http.Response('OK', 200));
      final clientCtrl = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: SettingsStore(),
        desktop: _FakeDesktopNotifier(),
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: _FakeConnectivity(),
        sentTeamsHistory: history,
      );
      addTearDown(clientCtrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClientMonitorView(
              controller: clientCtrl,
              onOpenUrl: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SentTeamsDescriptionsCard), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SentTeamsDescriptionsCard),
          matching: find.text('5'),
        ),
        findsOneWidget,
      );

      final latestTile = find.byKey(const ValueKey('sent_teams_item_item_5'));
      await tester.ensureVisible(latestTile);
      await tester.tap(latestTile);
      await tester.pumpAndSettle();

      expect(copied.last, 'Can anyone check app5 if down?');
      expect(find.text('Copied'), findsOneWidget);
    });
  });
}
