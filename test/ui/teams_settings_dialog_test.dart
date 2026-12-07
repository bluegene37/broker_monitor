// Gene - Nov, 19, 2026: Imported dart:convert, Settings, HomePage, and services for description editing, recovery card, and clipboard copy tests.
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
import 'package:broker_monitor/src/notify/teams_notifier.dart';
// Gene - Nov, 30, 2026: Imported Rule to test per-rule Teams alert descriptions in HomePage copy and MonitorController dispatch.
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/client_monitor_view.dart';
import 'package:broker_monitor/src/ui/home_page.dart';
import 'package:broker_monitor/src/ui/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RecordingTeamsNotifier extends TeamsNotifier {
  final List<(String, Map<String, Object?>)> sent = [];

  @override
  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {
    sent.add((webhookUrl, payload));
  }
}

class TestDesktopNotifier extends DesktopNotifier {
  @override
  Future<void> show(dynamic event) async {}
}

// Gene - Nov, 24, 2026: Fake InternetConnectivityChecker for ClientMonitorView clipboard copy widget test.
class _FakeConnectivity extends InternetConnectivityChecker {
  @override
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async =>
      true;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'broker_monitor.monitorUrl': 'https://broker.example.com/',
    });
  });

  testWidgets('SettingsDialog lists webhooks and toggles enable/disable per chat', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: RecordingTeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await controller.updateSettings(
      controller.settings.copyWith(
        teamsEnabled: true,
        teamsWebhooks: [
          const TeamsWebhook(
            id: 'hook-1',
            name: 'Dev Chat',
            url: 'https://dev.teams.local/webhook',
            isEnabled: true,
          ),
          const TeamsWebhook(
            id: 'hook-2',
            name: 'Ops Channel',
            url: 'https://ops.teams.local/webhook',
            isEnabled: false,
          ),
        ],
      ),
    );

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

    // Scroll down to make webhooks visible
    final opsText = find.text('Ops Channel');
    await tester.ensureVisible(opsText);
    await tester.pumpAndSettle();

    // Verify section header and count badge
    expect(find.text('Teams Webhooks & Chats'), findsOneWidget);
    expect(find.text('Dev Chat'), findsOneWidget);
    expect(opsText, findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('PAUSED'), findsOneWidget);

    // Toggle Dev Chat switch to OFF
    final devSwitch = find.byKey(const ValueKey('webhook_switch_hook-1'));
    expect(devSwitch, findsOneWidget);
    await tester.tap(devSwitch);
    await tester.pumpAndSettle();

    // Now toggle the switch next to Ops Channel to ON
    final opsSwitch = find.byKey(const ValueKey('webhook_switch_hook-2'));
    expect(opsSwitch, findsOneWidget);
    await tester.tap(opsSwitch);
    await tester.pumpAndSettle();

    // Both should reflect updated state: Dev Chat PAUSED, Ops Channel ACTIVE
    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('PAUSED'), findsOneWidget);

    // Tap Save
    final saveBtn = find.text('Save');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    // Verify settings updated in controller
    final updatedWebhooks = controller.settings.teamsWebhooks;
    expect(updatedWebhooks.length, 2);
    final devWebhook = updatedWebhooks.firstWhere((w) => w.id == 'hook-1');
    expect(devWebhook.isEnabled, isFalse);
    final opsWebhook = updatedWebhooks.firstWhere((w) => w.id == 'hook-2');
    expect(opsWebhook.isEnabled, isTrue);

    controller.dispose();
  });

  testWidgets('SettingsDialog can add a new webhook via Add Webhook dialog', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: RecordingTeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await controller.updateSettings(
      controller.settings.copyWith(
        teamsEnabled: true,
        teamsWebhooks: const [],
      ),
    );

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

    // Scroll to webhooks section
    final addBtn = find.text('Add Webhook');
    await tester.ensureVisible(addBtn);
    await tester.pumpAndSettle();

    expect(find.text('No Teams webhooks added yet.'), findsOneWidget);
    expect(addBtn, findsOneWidget);

    // Tap "Add Webhook" button
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    // Dialog should appear
    expect(find.text('Add Teams Webhook'), findsOneWidget);

    // Enter name and URL
    await tester.enterText(
      find.widgetWithText(TextField, 'Chat or Channel Name'),
      'Alerts Room',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Webhook URL'),
      'https://alerts.teams.microsoft.com/incoming/123',
    );
    await tester.pumpAndSettle();

    // Tap Add in Add Webhook dialog
    final addWebhookBtn = find.widgetWithText(FilledButton, 'Add');
    expect(addWebhookBtn, findsOneWidget);
    await tester.tap(addWebhookBtn);
    await tester.pumpAndSettle();

    // Newly added webhook should now be visible in list
    expect(find.text('Alerts Room'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);

    // Save Settings
    final saveBtn = find.text('Save');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(controller.settings.teamsWebhooks.length, 1);
    expect(controller.settings.teamsWebhooks.first.name, 'Alerts Room');
    expect(controller.settings.teamsWebhooks.first.url,
        'https://alerts.teams.microsoft.com/incoming/123');
    expect(controller.settings.teamsWebhooks.first.isEnabled, isTrue);

    controller.dispose();
  });

  test('MonitorController alerts only enabled Teams webhooks', () async {
    final recordingTeams = RecordingTeamsNotifier();
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: recordingTeams,
      fetcher: (_, _) async => '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB2</td><td>13:08:54</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''',
    );

    await controller.init();
    await controller.updateSettings(
      controller.settings.copyWith(
        teamsEnabled: true,
        teamsWebhooks: [
          const TeamsWebhook(
            id: 'h1',
            name: 'Active Chat',
            url: 'https://active.teams/hook',
            isEnabled: true,
          ),
          const TeamsWebhook(
            id: 'h2',
            name: 'Disabled Chat',
            url: 'https://disabled.teams/hook',
            isEnabled: false,
          ),
        ],
      ),
    );

    await controller.pollNow(manual: true);

    // Verify only the enabled webhook received the alert!
    expect(recordingTeams.sent.length, 1);
    expect(recordingTeams.sent.first.$1, 'https://active.teams/hook');

    controller.dispose();
  });

  testWidgets('SettingsDialog can delete a webhook', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: RecordingTeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await controller.updateSettings(
      controller.settings.copyWith(
        teamsEnabled: true,
        teamsWebhooks: [
          const TeamsWebhook(
            id: 'h-to-delete',
            name: 'Old Channel',
            url: 'https://old.teams.local/webhook',
            isEnabled: true,
          ),
        ],
      ),
    );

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

    // Verify webhook is in list
    expect(find.text('Old Channel'), findsOneWidget);

    // Tap delete button
    final deleteBtn = find.byTooltip('Delete webhook');
    await tester.ensureVisible(deleteBtn);
    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();

    // Verify webhook is gone and placeholder is shown
    expect(find.text('Old Channel'), findsNothing);
    expect(find.text('No Teams webhooks added yet.'), findsOneWidget);

    // Save
    final saveBtn = find.text('Save');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(controller.settings.teamsWebhooks, isEmpty);
    controller.dispose();
  });

  // Gene - Nov, 19, 2026: Widget & controller tests for modifiable Teams alert description, recovery title without "- restart needed", and row clipboard copy.
  testWidgets('SettingsDialog edits, previews, resets, and persists Teams alert description', (tester) async {
    final recordingTeams = RecordingTeamsNotifier();
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: recordingTeams,
      fetcher: (_, _) async => '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB2</td><td>13:08:54</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''',
    );
    addTearDown(controller.dispose);
    /*
    await controller.updateRules([defaultRule(1)]);
    */
    // Gene - Nov, 19, 2026: Use defaultRules() so single-program sample failure matches the Warning rule.
    controller.settings = const Settings(monitorUrl: 'https://broker.example.com/');
    await controller.updateRules(defaultRules());
    await controller.updateSettings(
      controller.settings.copyWith(
        teamsEnabled: true,
        teamsWebhooks: const [
          TeamsWebhook(
            id: 'h1',
            name: 'Ops',
            url: 'https://ops.teams/hook',
            isEnabled: true,
          ),
        ],
      ),
    );
    recordingTeams.sent.clear();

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

    final descField =
        find.byKey(const ValueKey('teams_alert_description_field'));
    await tester.ensureVisible(descField);
    await tester.pumpAndSettle();
    expect(descField, findsOneWidget);
    expect(
      tester.widget<TextField>(descField).controller?.text,
      Settings.defaultTeamsAlertDescription,
    );
    expect(
      find.text('Preview: Can anyone check AcmeApp if down?'),
      findsOneWidget,
    );

    await tester.enterText(descField, 'Team, please check {appname} on {server}');
    await tester.pumpAndSettle();
    expect(
      find.text('Preview: Team, please check AcmeApp on NODE-2'),
      findsOneWidget,
    );

    final resetBtn =
        find.byKey(const ValueKey('reset_teams_alert_description_button'));
    await tester.ensureVisible(resetBtn);
    await tester.tap(resetBtn);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(descField).controller?.text,
      Settings.defaultTeamsAlertDescription,
    );

    await tester.enterText(descField, 'Kindly check {appname} status');
    await tester.pumpAndSettle();

    final saveBtn = find.text('Save');
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(
      controller.settings.teamsAlertDescription,
      'Kindly check {appname} status',
    );

    await controller.pollNow(manual: true);
    expect(recordingTeams.sent.length, 1);
    final encodedCard = jsonEncode(recordingTeams.sent.single.$2);
    expect(encodedCard, contains('Kindly check AcmeApp status'));

    await controller.testTeams('https://ops.teams/hook');
    expect(
      jsonEncode(recordingTeams.sent.last.$2),
      contains('Kindly check TestApp status'),
    );
  });

  test('MonitorController.markRecovered sends "Recovered: Failed broker" without "- restart needed" or failure copy prompt', () async {
    final recordingTeams = RecordingTeamsNotifier();
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: recordingTeams,
      fetcher: (_, _) async => '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>AcmeApp</td><td>GetJobs</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''',
    );
    addTearDown(controller.dispose);

    await controller.init();
    await controller.updateSettings(
      controller.settings.copyWith(
        teamsEnabled: true,
        teamsWebhooks: const [
          TeamsWebhook(
            id: 'h1',
            name: 'Ops',
            url: 'https://ops.teams/hook',
            isEnabled: true,
          ),
        ],
      ),
    );
    await controller.pollNow(manual: true);
    recordingTeams.sent.clear();

    /*
    final row = controller.failingRows.single;
    */
    // Gene - Nov, 19, 2026: Pick first failing row from the 2-program Critical match for markRecovered card verification.
    final row = controller.failingRows.first;
    await controller.markRecovered(row);

    expect(recordingTeams.sent.length, 1);
    final payload = recordingTeams.sent.single.$2;
    final body = (((payload['attachments'] as List).single as Map)['content']
        as Map)['body'] as List;
    expect((body[0] as Map)['text'], 'Recovered: Failed broker');
    expect((body.last as Map)['text'], 'Marked as recovered');
    expect(jsonEncode(payload), isNot(contains('Can anyone check')));
  });

  testWidgets('HomePage failing row Copy button copies formatted alert message to clipboard', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: RecordingTeamsNotifier(),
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
    /*
    await controller.updateRules([defaultRule(1)]);
    */
    // Gene - Nov, 19, 2026: Use defaultRules() so single-program sample failure matches the Warning rule.
    controller.settings = const Settings(monitorUrl: 'https://broker.example.com/');
    await controller.updateRules(defaultRules());
    await controller.pollNow(manual: true);

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    final row = controller.failingRows.single;
    final copyBtn = find.byKey(ValueKey('copy_alert_message_${row.key}'));
    await tester.ensureVisible(copyBtn);
    await tester.tap(copyBtn);
    await tester.pumpAndSettle();

    expect(copiedText, 'Can anyone check AcmeApp if down?');
    expect(
      find.text('Copied: Can anyone check AcmeApp if down?'),
      findsOneWidget,
    );
  });

  // Gene - Nov, 24, 2026: Verify ClientMonitorView failing row and endpoint row Copy buttons copy formatted check-app alert message using saved Settings template.
  testWidgets('ClientMonitorView Copy buttons copy formatted alert message to clipboard', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final settingsStore = SettingsStore();
    await settingsStore.save(
      const Settings(teamsAlertDescription: 'Check {appname} ({url}) if down?'),
    );

    final mock = MockClient((_) async => http.Response('Bad Gateway', 502));
    final clientController = ClientMonitorController(
      store: ClientUrlStore(),
      checker: ClientUrlChecker(client: mock),
      settingsStore: settingsStore,
      desktop: TestDesktopNotifier(),
      teams: TeamsNotifier(client: mock),
      connectivityChecker: _FakeConnectivity(),
      retryDelay: Duration.zero,
    );
    addTearDown(clientController.dispose);

    await clientController.updateEndpoints([
      ClientEndpoint(url: 'https://exampleclient.example.com/'),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ClientMonitorView(
            controller: clientController,
            onOpenUrl: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final failingCopyBtn = find.byKey(const ValueKey('copy_client_alert_exampleclient'));
    expect(failingCopyBtn, findsOneWidget);
    await tester.ensureVisible(failingCopyBtn);
    await tester.tap(failingCopyBtn);
    await tester.pumpAndSettle();

    expect(copiedText, 'Check exampleclient (https://exampleclient.example.com/) if down?');
    expect(
      find.text('Copied: Check exampleclient (https://exampleclient.example.com/) if down?'),
      findsOneWidget,
    );

    // Also verify endpoint row copy-alert button works with default template when saved template is reset.
    await settingsStore.save(const Settings());
    copiedText = null;
    final endpointCopyBtn = find.byKey(const ValueKey('copy_endpoint_alert_exampleclient'));
    expect(endpointCopyBtn, findsOneWidget);
    await tester.ensureVisible(endpointCopyBtn);
    await tester.tap(endpointCopyBtn);
    await tester.pumpAndSettle();

    expect(copiedText, 'Can anyone check exampleclient if down?');
  });

  // Gene - Nov, 30, 2026: Verify HomePage Copy alert message uses the matching rule's custom teamsAlertDescription and MonitorController dispatches per-rule description and ON/OFF toggle.
  testWidgets('HomePage failing row Copy button uses matching rule custom description override', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: RecordingTeamsNotifier(),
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
    controller.settings = const Settings(monitorUrl: 'https://broker.example.com/');
    await controller.updateRules(const [
      Rule(
        id: 'custom-copy',
        name: 'Custom Rule',
        teamsAlertDescription: 'Escalate {appname} on {server} ({status})',
        conditions: [
          Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
          Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        ],
      ),
    ]);
    await controller.pollNow(manual: true);

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    final row = controller.failingRows.single;
    final copyBtn = find.byKey(ValueKey('copy_alert_message_${row.key}'));
    await tester.ensureVisible(copyBtn);
    await tester.tap(copyBtn);
    await tester.pumpAndSettle();

    expect(copiedText, 'Escalate AcmeApp on WEB3 (FAIL)');
    expect(
      find.text('Copied: Escalate AcmeApp on WEB3 (FAIL)'),
      findsOneWidget,
    );
  });

  test('MonitorController dispatches per-rule custom description and omits description when disabled on a rule', () async {
    Future<void> runScenario({
      required List<Rule> rules,
      required void Function(String encodedPayload) verify,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final recordingTeams = RecordingTeamsNotifier();
      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: TestDesktopNotifier(),
        teams: recordingTeams,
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
      try {
        await controller.updateSettings(
          controller.settings.copyWith(
            monitorUrl: 'https://broker.example.com/',
            teamsEnabled: true,
            teamsAlertDescription: 'Global {appname}',
            teamsWebhooks: const [
              TeamsWebhook(
                id: 'h1',
                name: 'Ops',
                url: 'https://ops.teams/hook',
                isEnabled: true,
              ),
            ],
          ),
        );
        await controller.updateRules(rules);
        await controller.pollNow(manual: true);

        expect(recordingTeams.sent.length, 1);
        verify(jsonEncode(recordingTeams.sent.single.$2));
      } finally {
        controller.dispose();
      }
    }

    // 1) Custom rule description overrides global Settings template.
    await runScenario(
      rules: const [
        Rule(
          id: 'r-custom',
          name: 'Custom Rule',
          teamsAlertDescriptionEnabled: true,
          teamsAlertDescription: 'Rule-specific check for {appname} on {server}',
          conditions: [
            Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
          ],
        ),
      ],
      verify: (customJson) {
        expect(customJson, contains('Rule-specific check for AcmeApp on WEB3'));
        expect(customJson, contains('Copy message'));
        expect(customJson, isNot(contains('Global AcmeApp')));
      },
    );

    // 2) Turning Teams alert description OFF on a rule omits description and Copy message button.
    await runScenario(
      rules: const [
        Rule(
          id: 'r-off',
          name: 'Muted Desc Rule',
          teamsAlertDescriptionEnabled: false,
          teamsAlertDescription: 'Should stay hidden for {appname}',
          conditions: [
            Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
          ],
        ),
      ],
      verify: (offJson) {
        expect(offJson, isNot(contains('Should stay hidden')));
        expect(offJson, isNot(contains('Global AcmeApp')));
        expect(offJson, isNot(contains('Copy message')));
      },
    );
  });
}

