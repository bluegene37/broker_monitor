// Gene - Nov, 24, 2026: Widget tests for RuleEditorDialog hints, non-blocking warnings, quick-fix, live observed statuses, and RulesPage warnings.
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/rule_editor_dialog.dart';
import 'package:broker_monitor/src/ui/rules_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestDesktopNotifier extends DesktopNotifier {
  @override
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {}
}

class _TestTeamsNotifier extends TeamsNotifier {}

const _sampleHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>NorthwindApp</td><td>GetFormSummary</td><td>node19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
  </tbody>
</table>
</body></html>
''';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('RuleEditorDialog shows warning and quick-fix for Status contains fails without disabling Save', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);
    await controller.pollNow(manual: true);

    const rule = Rule(
      id: 'r1',
      name: 'Critical burst',
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fails'),
      ],
    );

    Rule? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await showDialog<Rule>(
                  context: context,
                  builder: (_) => RuleEditorDialog(rule: rule, controller: controller),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Broker status is usually "FAIL" or "FAILED"'), findsOneWidget);
    expect(find.text('Matches 0 of 2 rows.'), findsOneWidget);

    final saveBtn = find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(saveBtn).onPressed, isNotNull);

    final quickFix = find.widgetWithText(TextButton, 'Use "fail"');
    expect(quickFix, findsOneWidget);
    await tester.ensureVisible(quickFix);
    await tester.tap(quickFix);
    await tester.pumpAndSettle();

    expect(find.textContaining('Broker status is usually "FAIL" or "FAILED"'), findsNothing);
    expect(find.text('Matches 2 of 2 rows.'), findsOneWidget);

    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.conditions[1].op, ConditionOp.contains);
    expect(saved!.conditions[1].value, 'fail');
  });

  testWidgets('RuleEditorDialog shows observed live statuses when Status condition matches 0 rows', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);
    await controller.pollNow(manual: true);

    const rule = Rule(
      id: 'r2',
      name: 'Missing status check',
      conditions: [
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'custom_missing'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RuleEditorDialog(rule: rule, controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Matches 0 rows in the last poll. Observed statuses: FAILED'),
      findsOneWidget,
    );
  });

  testWidgets('RulesPage displays non-blocking warning text on rule card with Status contains fails', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    await controller.updateRules(const [
      Rule(
        id: 'r-warn',
        name: 'Check team',
        conditions: [
          Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fails'),
        ],
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: RulesPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Warning: condition 1:'), findsOneWidget);
    expect(find.textContaining('Broker status is usually "FAIL" or "FAILED"'), findsOneWidget);
  });

  // Gene - Nov, 24, 2026: Verify RuleEditorDialog toggle, Client URL preview, Ignore kind reset, and RulesPage indicator for checkClientUrlDown.
  testWidgets('RuleEditorDialog toggles checkClientUrlDown, previews matched Client URL, and saves', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);
    controller.clientMonitor.endpoints = [
      ClientEndpoint(url: 'https://northwindapp.example.com/'),
    ];
    await controller.pollNow(manual: true);

    const rule = Rule(
      id: 'r-url',
      name: 'Critical burst',
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      ],
    );

    Rule? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await showDialog<Rule>(
                  context: context,
                  builder: (_) => RuleEditorDialog(rule: rule, controller: controller),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final toggleFinder = find.byKey(const ValueKey('rule_check_client_url_toggle'));
    expect(toggleFinder, findsOneWidget);
    await tester.ensureVisible(toggleFinder);
    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    // Gene - Nov, 24, 2026: Verify check count (default 5) and interval (default 60) fields appear and save edited values.
    final countFinder = find.byKey(const ValueKey('rule_client_url_check_count'));
    final intervalFinder = find.byKey(const ValueKey('rule_client_url_check_interval'));
    expect(countFinder, findsOneWidget);
    expect(intervalFinder, findsOneWidget);
    expect(tester.widget<TextField>(countFinder).controller?.text, '5');
    expect(tester.widget<TextField>(intervalFinder).controller?.text, '60');

    await tester.ensureVisible(countFinder);
    await tester.enterText(countFinder, '4');
    await tester.enterText(intervalFinder, '45');
    await tester.pumpAndSettle();

    expect(
      find.textContaining('NorthwindApp -> https://northwindapp.example.com/'),
      findsOneWidget,
    );

    final saveBtn = find.widgetWithText(FilledButton, 'Save');
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.checkClientUrlDown, isTrue);
    expect(saved!.clientUrlCheckCount, 4);
    expect(saved!.clientUrlCheckIntervalSeconds, 45);
  });

  // Gene - Nov, 24, 2026: Verify invalid Client URL check count disables Save in RuleEditorDialog.
  testWidgets('RuleEditorDialog disables Save when Client URL check count is invalid', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    const rule = Rule(
      id: 'r-invalid-count',
      name: 'Invalid check count',
      checkClientUrlDown: true,
      conditions: [
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RuleEditorDialog(rule: rule, controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    final countFinder = find.byKey(const ValueKey('rule_client_url_check_count'));
    await tester.ensureVisible(countFinder);
    await tester.enterText(countFinder, '0');
    await tester.pumpAndSettle();

    expect(find.text('Client URL check count must be at least 1'), findsOneWidget);
    final saveBtn = find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(saveBtn).onPressed, isNull);
  });

  testWidgets('RuleEditorDialog hides checkClientUrlDown for Ignore rules and saves false', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    const rule = Rule(
      id: 'r-ignore-url',
      name: 'Switch to ignore',
      checkClientUrlDown: true,
      conditions: [
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      ],
    );

    Rule? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await showDialog<Rule>(
                  context: context,
                  builder: (_) => RuleEditorDialog(rule: rule, controller: controller),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('rule_check_client_url_toggle')), findsOneWidget);

    await tester.tap(find.text('Alert when matched'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ignore matched rows').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('rule_check_client_url_toggle')), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.kind, RuleKind.ignore);
    expect(saved!.checkClientUrlDown, isFalse);
  });

  testWidgets('RulesPage shows Client URL summary and globe icon when checkClientUrlDown is true', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    await controller.updateRules(const [
      Rule(
        id: 'r-gated',
        name: 'Gated rule',
        checkClientUrlDown: true,
        conditions: [
          Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        ],
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: RulesPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('AND Client URL is down (5x every 1m)'), findsOneWidget);
    expect(find.byIcon(Icons.language_outlined), findsOneWidget);
  });

  // Gene - Nov, 30, 2026: Verify RuleEditorDialog per-rule Teams alert description editing, preview, global fallback/reset, ON/OFF toggle, and RulesPage icons.
  testWidgets('RuleEditorDialog edits, previews, resets, and toggles Teams alert description per rule', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);
    await controller.pollNow(manual: true);

    const rule = Rule(
      id: 'r-teams-desc',
      name: 'Failed broker',
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      ],
    );

    Rule? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await showDialog<Rule>(
                  context: context,
                  builder: (_) => RuleEditorDialog(rule: rule, controller: controller),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final toggleFinder =
        find.byKey(const ValueKey('rule_teams_alert_description_toggle'));
    final fieldFinder =
        find.byKey(const ValueKey('rule_teams_alert_description_field'));
    final previewFinder =
        find.byKey(const ValueKey('rule_teams_alert_description_preview'));

    await tester.ensureVisible(toggleFinder);
    expect(toggleFinder, findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggleFinder).value, isTrue);
    expect(fieldFinder, findsOneWidget);
    expect(
      tester.widget<Text>(previewFinder).data,
      'Preview (global default): Can anyone check NorthwindApp if down?',
    );

    // Load global default into field to customize, verify live preview, then reset back to global default.
    final loadDefaultBtn = find.byKey(
      const ValueKey('rule_copy_default_teams_alert_description_button'),
    );
    await tester.ensureVisible(loadDefaultBtn);
    await tester.tap(loadDefaultBtn);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(fieldFinder).controller?.text,
      'Can anyone check {appname} if down?',
    );

    await tester.ensureVisible(fieldFinder);
    await tester.enterText(
      fieldFinder,
      'Stuck on {appname} ({server}, {elapse}s)',
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(previewFinder).data,
      'Preview: Stuck on NorthwindApp (node19, 10s)',
    );

    final resetBtn = find.byKey(
      const ValueKey('rule_reset_teams_alert_description_button'),
    );
    await tester.ensureVisible(resetBtn);
    await tester.tap(resetBtn);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fieldFinder).controller?.text, isEmpty);
    expect(
      tester.widget<Text>(previewFinder).data,
      'Preview (global default): Can anyone check NorthwindApp if down?',
    );

    // Set a custom template, toggle OFF (hiding field), toggle ON (preserving custom text), then toggle OFF and Save.
    await tester.ensureVisible(fieldFinder);
    await tester.enterText(fieldFinder, 'Please inspect {appname}');
    await tester.pumpAndSettle();

    await tester.ensureVisible(toggleFinder);
    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(fieldFinder, findsNothing);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();
    expect(fieldFinder, findsOneWidget);
    expect(
      tester.widget<TextField>(fieldFinder).controller?.text,
      'Please inspect {appname}',
    );

    await tester.ensureVisible(toggleFinder);
    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.teamsAlertDescriptionEnabled, isFalse);
    expect(saved!.teamsAlertDescription, 'Please inspect {appname}');
  });

  testWidgets('RulesPage displays custom description and description-off icons only when configured', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => _sampleHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    await controller.updateRules(const [
      Rule(
        id: 'r-default',
        name: 'Default desc',
        conditions: [
          Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        ],
      ),
      Rule(
        id: 'r-custom',
        name: 'Custom desc',
        teamsAlertDescription: 'Check {appname} now',
        conditions: [
          Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        ],
      ),
      Rule(
        id: 'r-off',
        name: 'Desc off',
        teamsAlertDescriptionEnabled: false,
        conditions: [
          Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        ],
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: RulesPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chat_outlined), findsOneWidget);
    expect(find.byIcon(Icons.speaker_notes_off_outlined), findsOneWidget);
  });

  // Gene - Dec, 2, 2026: Verify RuleEditorDialog previews broker App names mapped via ClientEndpoint.brokerAppAliases.
  testWidgets('RuleEditorDialog previews matched Client URL via brokerAppAliases', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const aliasHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmePortal</td><td>GetFormSummary</td><td>WEB1</td><td>13:48:35</td><td>0</td><td>FAILED</td></tr>
  </tbody>
</table>
</body></html>
''';

    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: _TestDesktopNotifier(),
      teams: _TestTeamsNotifier(),
      fetcher: (_, _) async => aliasHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);
    controller.clientMonitor.endpoints = [
      ClientEndpoint(
        url: 'https://myacme.example.com/',
        brokerAppAliases: const ['AcmePortal'],
      ),
    ];
    await controller.pollNow(manual: true);

    const rule = Rule(
      id: 'r-alias-preview',
      name: 'Alias preview',
      checkClientUrlDown: true,
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RuleEditorDialog(rule: rule, controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('AcmePortal -> https://myacme.example.com/'),
      findsOneWidget,
    );
  });
}
