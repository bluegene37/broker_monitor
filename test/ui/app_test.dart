import 'package:broker_monitor/main.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/home_page.dart';
import 'package:broker_monitor/src/ui/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestDesktopNotifier extends DesktopNotifier {
  @override
  Future<void> showNotification({required String title, required String body}) async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('BrokerMonitorApp renders HomePage directly when showSplash is false', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: TeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await tester.pumpWidget(
      BrokerMonitorApp(
        controller: controller,
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Broker Monitor'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('BrokerMonitorApp shows SplashScreen initially and transitions to HomePage', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: TeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await tester.pumpWidget(
      BrokerMonitorApp(
        controller: controller,
        showSplash: true,
      ),
    );

    // Should show splash screen initially
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Continuous broker & client endpoint health'), findsOneWidget);

    // Advance past splash duration
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();

    // Now HomePage should be active
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('HomePage AppBar includes app icon and About dialog button', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: TeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await tester.pumpWidget(
      BrokerMonitorApp(
        controller: controller,
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    // Verify About button exists
    final aboutBtn = find.byTooltip('About Broker Monitor');
    expect(aboutBtn, findsOneWidget);

    // Tap About button
    await tester.tap(aboutBtn);
    await tester.pumpAndSettle();

    // Verify About dialog contents
    expect(find.text('1.0.0+1'), findsOneWidget);
    expect(find.text('© 2026 local.enets'), findsOneWidget);
  });

  testWidgets('Top bar includes light/dark toggle and toggles theme', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: TeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await tester.pumpWidget(
      BrokerMonitorApp(
        controller: controller,
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    // Initial theme should be system
    expect(controller.settings.themeMode, 'system');

    // Find theme toggle button by tooltip
    final toggleBtn = find.byTooltip('Switch to Dark mode');
    expect(toggleBtn, findsOneWidget);

    // Tap theme toggle
    await tester.tap(toggleBtn);
    await tester.pumpAndSettle();

    // Theme should now be dark
    expect(controller.settings.themeMode, 'dark');
    expect(find.byTooltip('Switch to Light mode'), findsOneWidget);

    // Tap again to switch to light
    await tester.tap(find.byTooltip('Switch to Light mode'));
    await tester.pumpAndSettle();

    expect(controller.settings.themeMode, 'light');
    expect(find.byTooltip('Switch to Dark mode'), findsOneWidget);
  });

  testWidgets('Settings dialog displays Run Schedule controls and updates settings', (tester) async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: TeamsNotifier(),
      fetcher: (_, _) async => '',
    );

    await tester.pumpWidget(
      BrokerMonitorApp(
        controller: controller,
        showSplash: false,
      ),
    );
    await tester.pumpAndSettle();

    // Open Settings dialog
    final settingsBtn = find.byTooltip('Settings');
    expect(settingsBtn, findsOneWidget);
    await tester.tap(settingsBtn);
    await tester.pumpAndSettle();

    // Verify Run Schedule heading and switch
    expect(find.text('Run Schedule'), findsOneWidget);
    expect(find.text('Run on schedule only'), findsOneWidget);

    // Toggle Run on schedule only to ON
    final scheduleSwitch = find.widgetWithText(SwitchListTile, 'Run on schedule only');
    expect(scheduleSwitch, findsOneWidget);
    await tester.ensureVisible(scheduleSwitch);
    await tester.pumpAndSettle();
    await tester.tap(scheduleSwitch);
    await tester.pumpAndSettle();

    // Verify day selection chips and time input fields appear
    final weekdaysBtn = find.text('Weekdays');
    await tester.ensureVisible(weekdaysBtn);
    await tester.pumpAndSettle();
    expect(weekdaysBtn, findsOneWidget);
    expect(find.text('All days'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Fri'), findsOneWidget);
    expect(find.text('Start time (24h)'), findsOneWidget);
    expect(find.text('End time (24h)'), findsOneWidget);

    // Tap Save button
    final saveBtn = find.text('Save');
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    // Settings should be updated
    expect(controller.settings.scheduleEnabled, isTrue);
  });
}

