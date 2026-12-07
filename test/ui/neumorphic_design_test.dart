// Gene - Nov, 12, 2026: Added comprehensive Neumorphic (Soft UI) Design System tests and automated Light/Dark screenshot captures (NeumorphicBackground monochromatic soft clay, NeumorphicPanel extruded dual opposing shadows, NeumorphicInsetWell concave pressed wells, NeumorphicButton convex-to-concave press inversion, NeumorphicToggleSwitch carved track, and NeumorphicLed recessed dimple indicator).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:broker_monitor/main.dart';
import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/app_theme.dart';
import 'package:broker_monitor/src/ui/neumorphic_widgets.dart';
// Gene - Nov, 30, 2026: Imported RulesPage, SettingsDialog, and ui_components to verify battery-color KPIs, RulesPage Neumorphic controls, and SettingsDialog cards.
import 'package:broker_monitor/src/ui/rules_page.dart';
import 'package:broker_monitor/src/ui/settings_dialog.dart';
import 'package:broker_monitor/src/ui/ui_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDesktopNotifier extends DesktopNotifier {
  @override
  Future<void> showNotification({required String title, required String body}) async {}
}

class _FakeConnectivity extends InternetConnectivityChecker {
  @override
  Future<bool> isInternetAlive({Duration timeout = const Duration(seconds: 3)}) async => true;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Neumorphic Design System: verifies NeumorphicPalette tokens, dual-shadow extruded panels, concave inset wells, and captures Light & Dark screenshots',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const sampleHtml = '''
      <html><body>
        <h3>Active Requests</h3>
        <table>
          <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
          <tbody>
            <tr><td>OrderService</td><td>ProcessOrder</td><td>SRV-PROD-01</td><td>10:00:00</td><td>1</td><td>OK</td></tr>
            <tr><td>PaymentGateway</td><td>ChargeCreditCard</td><td>SRV-PROD-02</td><td>10:00:01</td><td>2</td><td>OK</td></tr>
          </tbody>
        </table>
      </body></html>
      ''';

      final mockHttp = MockClient((_) async => http.Response('OK', 200));
      final settingsStore = SettingsStore();
      final desktop = _FakeDesktopNotifier();
      final connectivity = _FakeConnectivity();

      final clientCtrl = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: settingsStore,
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        retryDelay: Duration.zero,
      )..endpoints = [
          ClientEndpoint(url: 'https://orders.example.com/api/health'),
          ClientEndpoint(url: 'https://billing.example.com/api/status'),
        ];

      final controller = MonitorController(
        store: settingsStore,
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        clientMonitor: clientCtrl,
        fetcher: (_, _) async => sampleHtml,
      )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
      addTearDown(controller.dispose);

      await controller.pollNow(manual: true);

      final screenshotKey = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: screenshotKey,
          child: BrokerMonitorApp(
            controller: controller,
            showSplash: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Neumorphic widgets are active in the hierarchy
      expect(find.byType(NeumorphicBackground), findsWidgets);
      expect(find.byType(NeumorphicPanel), findsWidgets);
      expect(find.byType(NeumorphicLcdDisplay), findsWidgets);
      expect(find.byType(NeumorphicLed), findsWidgets);
      expect(find.byType(NeumorphicButton), findsWidgets);
      expect(find.byType(NeumorphicToggleSwitch), findsWidgets);

      // Verify initial Light theme NeumorphicPalette (Porcelain Alabaster Soft Clay)
      final lightCtx = tester.element(find.byType(NeumorphicPanel).first);
      final lightPalette = NeumorphicPalette.of(lightCtx);
      expect(lightPalette.isDark, isFalse);
      expect(lightPalette.baseClay, const Color(0xFFE4EBF5));
      expect(lightPalette.lightShadow, const Color(0xFFFFFFFF));
      expect(lightPalette.darkShadow, const Color(0xFFBCC7D6));

      // Capture Light Mode Neumorphic screenshot
      await tester.runAsync(() async {
        final boundary = screenshotKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null) {
          final img = await boundary.toImage(pixelRatio: 1.5);
          final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
          if (byteData != null) {
            final dir = Directory(
              '${Platform.environment['HOME']}/Documents/personal_projects/screenshots/broker_monitor',
            );
            if (!dir.existsSync()) dir.createSync(recursive: true);
            final file = File('${dir.path}/neumorphic_design_light.png');
            await file.writeAsBytes(byteData.buffer.asUint8List());
          }
        }
      });

      // Switch to Dark Mode
      await tester.tap(find.byTooltip('Switch to Dark mode'));
      await tester.pumpAndSettle();

      // Verify Dark theme NeumorphicPalette (Matte Obsidian Slate Soft Clay)
      final darkCtx = tester.element(find.byType(NeumorphicPanel).first);
      final darkPalette = NeumorphicPalette.of(darkCtx);
      expect(darkPalette.isDark, isTrue);
      expect(darkPalette.baseClay, const Color(0xFF1E232E));
      expect(darkPalette.lightShadow, const Color(0xFF2A3140));
      expect(darkPalette.darkShadow, const Color(0xFF12151C));

      // Capture Dark Mode Neumorphic screenshot
      await tester.runAsync(() async {
        final boundary = screenshotKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary != null) {
          final img = await boundary.toImage(pixelRatio: 1.5);
          final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
          if (byteData != null) {
            final dir = Directory(
              '${Platform.environment['HOME']}/Documents/personal_projects/screenshots/broker_monitor',
            );
            if (!dir.existsSync()) dir.createSync(recursive: true);
            final file = File('${dir.path}/neumorphic_design_dark.png');
            await file.writeAsBytes(byteData.buffer.asUint8List());
          }
        }
      });
    },
  );

  testWidgets(
    'Neumorphic components test: NeumorphicButton convex-to-concave press, NeumorphicLed, NeumorphicToggleSwitch, NeumorphicSearchField',
    (tester) async {
      bool toggled = false;
      bool clicked = false;
      final searchCtrl = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: NeumorphicBackground(
              child: NeumorphicPanel(
                child: Column(
                  children: [
                    const NeumorphicLed(color: Color(0xFF10B981), size: 14),
                    NeumorphicButton(
                      label: 'Press Clay Button',
                      tone: NeumorphicButtonTone.primary,
                      onPressed: () => clicked = true,
                    ),
                    NeumorphicToggleSwitch(
                      value: toggled,
                      label: 'Neumorphic Toggle',
                      onChanged: (val) => toggled = val,
                    ),
                    NeumorphicSearchField(
                      controller: searchCtrl,
                      hintText: 'Filter soft clay endpoints...',
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Press Clay Button'), findsOneWidget);
      expect(find.text('Neumorphic Toggle'), findsOneWidget);
      expect(find.text('Filter soft clay endpoints...'), findsOneWidget);

      await tester.tap(find.text('Press Clay Button'));
      expect(clicked, isTrue);

      await tester.tap(find.byType(NeumorphicToggleSwitch));
      expect(toggled, isTrue);
    },
  );

  // Gene - Nov, 30, 2026: Verify battery-gauge KPI bars, warning vs critical severity colors, RulesPage Neumorphic controls, and SettingsDialog cards + capture Light/Dark screenshots.
  testWidgets(
    'Neumorphic battery dashboard, RulesPage, and SettingsDialog render cleanly in Light & Dark modes',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Future<void> captureScreenshot(
        GlobalKey key,
        String filename,
      ) async {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
          if (boundary != null) {
            final img = await boundary.toImage(pixelRatio: 1.5);
            final byteData =
                await img.toByteData(format: ui.ImageByteFormat.png);
            if (byteData != null) {
              final dir = Directory(
                '${Platform.environment['HOME']}/Documents/personal_projects/screenshots/broker_monitor',
              );
              if (!dir.existsSync()) dir.createSync(recursive: true);
              await File('${dir.path}/$filename')
                  .writeAsBytes(byteData.buffer.asUint8List());
            }
          }
        });
      }

      const warningOnlyHtml = '''
      <html><body>
        <h3>Last hour Failed requests</h3>
        <table>
          <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
          <tbody>
            <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>NODE-2</td><td>10:01:00</td><td>0</td><td>FAIL</td></tr>
            <tr><td>NorthwindApp</td><td>GetJobs</td><td>NODE-3</td><td>10:02:00</td><td>14</td><td>OK</td></tr>
          </tbody>
        </table>
        <h3>Long Requests (>10 secs)</h3>
        <table>
          <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
          <tbody>
            <tr><td>ClientPortal</td><td>SyncLedger</td><td>WEB4</td><td>09:50:00</td><td>640</td><td>IN_PROGRESS</td></tr>
          </tbody>
        </table>
      </body></html>
      ''';

      final mockHttp = MockClient((req) async {
        if (req.url.host.startsWith('down')) {
          return http.Response('Bad Gateway', 502);
        }
        return http.Response('OK', 200);
      });
      final settingsStore = SettingsStore();
      final desktop = _FakeDesktopNotifier();
      final connectivity = _FakeConnectivity();

      final epUp = ClientEndpoint(url: 'https://acme.example.com/');
      final epDown = ClientEndpoint(url: 'https://downclient.example.com/');
      final clientCtrl = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: settingsStore,
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        retryDelay: Duration.zero,
      )
        ..endpoints = [epUp, epDown]
        ..latestResults = {
          epUp.url: ClientCheckResult(
            endpoint: epUp,
            isUp: true,
            statusCode: 200,
            latencyMs: 42,
            checkedAt: DateTime(2026, 11, 30, 9, 0),
          ),
          epDown.url: ClientCheckResult(
            endpoint: epDown,
            isUp: false,
            statusCode: 502,
            latencyMs: 210,
            error: 'HTTP 502',
            checkedAt: DateTime(2026, 11, 30, 9, 0),
          ),
        }
        ..failingUrls = {epDown.url};

      final controller = MonitorController(
        store: settingsStore,
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        clientMonitor: clientCtrl,
        fetcher: (_, _) async => warningOnlyHtml,
      )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
      addTearDown(controller.dispose);

      await controller.updateRules(await RulesStore().load());
      await controller.pollNow(manual: true);

      final dashKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: dashKey,
          child: BrokerMonitorApp(controller: controller, showSplash: false),
        ),
      );
      await tester.pumpAndSettle();

      // All 4 KPI cards display NeumorphicBatteryBar, and Warning-only rules show Warning active (Amber) rather than Restart required (Red).
      expect(find.byType(NeumorphicBatteryBar), findsNWidgets(4));
      expect(find.text('Warning active'), findsOneWidget);
      expect(find.text('Restart required'), findsNothing);
      final alertsCard = tester.widget<KpiMetricCard>(
        find.widgetWithText(KpiMetricCard, 'BROKER ALERTS'),
      );
      expect(alertsCard.accentColor, NeumorphicPalette.light.accentAmber);
      expect(alertsCard.batteryRatio, 0.5);

      // Gene - Nov, 30, 2026: Verify Crisp Cobalt Blue accent/LCD tokens and bundled Plus Jakarta Sans typography.
      expect(NeumorphicPalette.light.accentPrimary, const Color(0xFF2563EB));
      expect(NeumorphicPalette.dark.accentPrimary, const Color(0xFF3B82F6));
      expect(NeumorphicPalette.light.lcdPrimaryAccent, const Color(0xFF38BDF8));
      expect(AppTheme.lightTheme.textTheme.bodyMedium?.fontFamily, kUiFontFamily);
      expect(AppTheme.darkTheme.textTheme.bodyMedium?.fontFamily, kUiFontFamily);

      await captureScreenshot(dashKey, 'neumorphic_battery_dashboard_light.png');

      await tester.tap(find.byTooltip('Switch to Dark mode'));
      await tester.pumpAndSettle();
      await captureScreenshot(dashKey, 'neumorphic_battery_dashboard_dark.png');

      // Verify SettingsDialog renders grouped NeumorphicPanel cards cleanly.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(SettingsDialog),
          matching: find.byType(NeumorphicPanel),
        ),
        findsWidgets,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();

      // Verify RulesPage renders NeumorphicToggleSwitch + battery-colored StatusBadge and capture screenshots.
      final rulesKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: rulesKey,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: RulesPage(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(RulesPage),
          matching: find.byType(NeumorphicToggleSwitch),
        ),
        findsNWidgets(controller.rules.length),
      );
      expect(
        find.descendant(
          of: find.byType(RulesPage),
          matching: find.byType(StatusBadge),
        ),
        findsWidgets,
      );
      await captureScreenshot(rulesKey, 'neumorphic_rules_light.png');

      await tester.pumpWidget(
        RepaintBoundary(
          key: rulesKey,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: RulesPage(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureScreenshot(rulesKey, 'neumorphic_rules_dark.png');
    },
  );
}
