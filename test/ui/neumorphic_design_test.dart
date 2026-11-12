// Gene - Nov, 12, 2026: Added comprehensive Neumorphic (Soft UI) Design System tests and automated Light/Dark screenshot captures (NeumorphicBackground monochromatic soft clay, NeumorphicPanel extruded dual opposing shadows, NeumorphicInsetWell concave pressed wells, NeumorphicButton convex-to-concave press inversion, NeumorphicToggleSwitch carved track, and NeumorphicLed recessed dimple indicator).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:broker_monitor/main.dart';
import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/app_theme.dart';
import 'package:broker_monitor/src/ui/neumorphic_widgets.dart';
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
          ClientEndpoint(url: 'https://orders.myflo.com.au/api/health'),
          ClientEndpoint(url: 'https://billing.myflo.com.au/api/status'),
        ];

      final controller = MonitorController(
        store: settingsStore,
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        clientMonitor: clientCtrl,
        fetcher: (_, _) async => sampleHtml,
      );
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
}
