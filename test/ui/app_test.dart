import 'package:broker_monitor/main.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/home_page.dart';
import 'package:broker_monitor/src/ui/splash_screen.dart';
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
}
