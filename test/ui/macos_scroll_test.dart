import 'package:broker_monitor/main.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:flutter/foundation.dart';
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

  testWidgets('BrokerMonitorApp expanding TerminalLogCard on macOS does not trigger Scrollbar assertion error', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: TestDesktopNotifier(),
      teams: TeamsNotifier(),
      fetcher: (_, _) async => '<html><body></body></html>',
    );

    try {
      final initFuture = controller.init();

      await tester.pumpWidget(
        BrokerMonitorApp(
          controller: controller,
          initFuture: initFuture,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Add a log line so displayLines is not empty in broker activity log
      controller.log.add('Test broker activity log line');
      controller.notifyListeners();
      await tester.pumpAndSettle();

      // Tap on Broker Activity Log to expand it
      final logCardFinder = find.text('Broker Activity Log');
      expect(logCardFinder, findsOneWidget);
      await tester.tap(logCardFinder);
      await tester.pumpAndSettle();

      // Switch to Client URLs tab
      await tester.tap(find.widgetWithText(Tab, 'Client URLs'));
      await tester.pumpAndSettle();

      // Add a client log line and expand Client Check Activity Log
      controller.clientMonitor.log.add('Test client log line');
      controller.clientMonitor.notifyListeners();
      await tester.pumpAndSettle();

      final clientLogCardFinder = find.text('Client Check Activity Log');
      await tester.scrollUntilVisible(
        clientLogCardFinder,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();

      expect(clientLogCardFinder, findsOneWidget);
      await tester.tap(clientLogCardFinder);
      await tester.pumpAndSettle();
    } finally {
      controller.dispose();
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
