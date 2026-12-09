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
// Gene - Dec, 8, 2026: import update controller and gate for macOS release updates
import 'src/ui/update_gate.dart';
import 'src/update/update_controller.dart';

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
    /*
    onAlert: (failing, alarmActive) => tray.update(
      controller.settings.brokerCheckEnabled ? failing : const [],
      alarmActive: alarmActive,
      failingClients: controller.clientMonitor.failingResults
          .map((r) => r.subdomain)
          .toList(),
    ),
    */
    // Gene - Dec, 9, 2026: pass broker URL unreachable state into tray updates
    onAlert: (failing, alarmActive) => tray.update(
      controller.settings.brokerCheckEnabled ? failing : const [],
      alarmActive: alarmActive,
      failingClients: controller.clientMonitor.failingResults
          .map((r) => r.subdomain)
          .toList(),
      brokerUnreachable: controller.isBrokerUrlUnreachableAlertActive,
    ),
  );
  tray = TrayService(
    onPollNow: controller.refreshAll,
    onAcknowledge: controller.acknowledgeAlarm,
  );
  await tray.setup();

  final initFuture = controller.init();
  // Gene - Dec, 8, 2026: wire UpdateController into BrokerMonitorApp
  // runApp(BrokerMonitorApp(controller: controller, initFuture: initFuture));
  final updateController = UpdateController();
  runApp(
    BrokerMonitorApp(
      controller: controller,
      initFuture: initFuture,
      updateController: updateController,
    ),
  );
}

class BrokerMonitorApp extends StatefulWidget {
  // const BrokerMonitorApp({
  //   required this.controller,
  //   this.initFuture,
  //   this.showSplash = true,
  //   super.key,
  // });
  const BrokerMonitorApp({
    required this.controller,
    this.initFuture,
    this.showSplash = true,
    this.updateController,
    super.key,
  });

  final MonitorController controller;
  final Future<void>? initFuture;
  final bool showSplash;
  final UpdateController? updateController;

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
          // Gene - Dec, 8, 2026: wrap HomePage in UpdateGate when updater is active
          // child: _splashFinished
          //     ? HomePage(key: const ValueKey('home'), controller: widget.controller)
          //     : SplashScreen(...),
          child: _splashFinished
              ? _buildHome()
              : SplashScreen(
                  key: const ValueKey('splash'),
                  initializationFuture: widget.initFuture,
                  onInitialized: () => setState(() => _splashFinished = true),
                ),
        ),
      ),
    );
  }

  Widget _buildHome() {
    final updateController = widget.updateController;
    final home = HomePage(
      key: updateController == null ? const ValueKey('home') : null,
      controller: widget.controller,
      updateController: updateController,
    );
    if (updateController == null || updateController.updatesDisabled) {
      return KeyedSubtree(key: const ValueKey('home'), child: home);
    }
    return UpdateGate(
      key: const ValueKey('home'),
      controller: updateController,
      child: home,
    );
  }
}
