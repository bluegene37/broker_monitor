import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'src/alarm/alarm_service.dart';
import 'src/monitor_controller.dart';
import 'src/notify/desktop_notifier.dart';
import 'src/notify/teams_notifier.dart';
import 'src/rules/rules_store.dart';
import 'src/settings/settings_store.dart';
import 'src/tray_service.dart';
import 'src/ui/app_theme.dart';
import 'src/ui/home_page.dart';
import 'src/ui/splash_screen.dart';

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
  /*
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
  */
  // Gene - Nov, 12, 2026: Connected TrayService to both Broker Table and Client URL failure states, and wired tray 'Poll now' to refreshAll().
  late final MonitorController controller;
  controller = MonitorController(
    store: SettingsStore(),
    rulesStore: RulesStore(),
    desktop: desktop,
    teams: TeamsNotifier(),
    alarm: AlarmService(),
    onAlert: (failing, alarmActive) => tray.update(
      controller.settings.brokerCheckEnabled ? failing : const [],
      alarmActive: alarmActive,
      failingClients: controller.clientMonitor.failingResults
          .map((r) => r.subdomain)
          .toList(),
    ),
  );
  tray = TrayService(
    onPollNow: controller.refreshAll,
    onAcknowledge: controller.acknowledgeAlarm,
  );
  await tray.setup();

  final initFuture = controller.init();
  runApp(BrokerMonitorApp(controller: controller, initFuture: initFuture));
}

class BrokerMonitorApp extends StatefulWidget {
  const BrokerMonitorApp({
    required this.controller,
    this.initFuture,
    this.showSplash = true,
    super.key,
  });

  final MonitorController controller;
  final Future<void>? initFuture;
  final bool showSplash;

  @override
  State<BrokerMonitorApp> createState() => _BrokerMonitorAppState();
}

class _BrokerMonitorAppState extends State<BrokerMonitorApp> {
  late bool _splashFinished;

  @override
  void initState() {
    super.initState();
    _splashFinished = !widget.showSplash;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => MaterialApp(
        title: 'Broker Monitor',
        debugShowCheckedModeBanner: false,
        themeMode: switch (widget.controller.settings.themeMode) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _splashFinished
              ? HomePage(key: const ValueKey('home'), controller: widget.controller)
              : SplashScreen(
                  key: const ValueKey('splash'),
                  initializationFuture: widget.initFuture,
                  onInitialized: () => setState(() => _splashFinished = true),
                ),
        ),
      ),
    );
  }
}
