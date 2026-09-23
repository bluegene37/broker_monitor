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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>13:08:54</td><td>0</td><td>FAIL</td></tr>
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
}

