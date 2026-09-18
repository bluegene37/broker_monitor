import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'src/alarm/alarm_service.dart';
import 'src/monitor_controller.dart';
import 'src/notify/desktop_notifier.dart';
import 'src/notify/teams_notifier.dart';
import 'src/rules/rules_store.dart';
import 'src/settings/settings_store.dart';
import 'src/tray_service.dart';
import 'src/ui/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  await windowManager.waitUntilReadyToShow(
    const WindowOptions(
      title: 'Broker Monitor',
      size: Size(1000, 700),
      minimumSize: Size(640, 400),
      center: true,
    ),
    () async {
      await windowManager.show();
      await windowManager.focus();
    },
  );

  final desktop = DesktopNotifier();
  await desktop.setup();

  late final TrayService tray;
  final controller = MonitorController(
    store: SettingsStore(),
    rulesStore: RulesStore(),
    desktop: desktop,
    teams: TeamsNotifier(),
    alarm: AlarmService(),
    onAlert: (failing, alarmActive) => tray.update(failing, alarmActive: alarmActive),
  );
  tray = TrayService(
    onPollNow: controller.pollNow,
    onAcknowledge: controller.acknowledgeAlarm,
  );
  await tray.setup();

  runApp(BrokerMonitorApp(controller: controller));
  await controller.init();
}

class BrokerMonitorApp extends StatelessWidget {
  const BrokerMonitorApp({required this.controller, super.key});

  final MonitorController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => MaterialApp(
        title: 'Broker Monitor',
        debugShowCheckedModeBanner: false,
        themeMode: switch (controller.settings.themeMode) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.teal,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        home: HomePage(controller: controller),
      ),
    );
  }
}
