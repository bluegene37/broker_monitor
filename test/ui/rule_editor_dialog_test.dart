// Gene - Nov, 24, 2026: Widget tests for RuleEditorDialog hints, non-blocking warnings, quick-fix, live observed statuses, and RulesPage warnings.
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
    <tr><td>WaterBrothers</td><td>GetFormSummary</td><td>myfloweb19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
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
    );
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
    );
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
    );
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
}
