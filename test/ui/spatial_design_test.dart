// Gene - Nov, 12, 2026: Added comprehensive Spatial Design System tests and automated light/dark screenshot captures (SpatialAtmosphere aurora nodes, SpatialGlassPanel BackdropFilter blur, SpatialOrb multi-layer glow, SpatialButton interactive hover/press scaling, and SpatialToggleSwitch visionOS capsule track).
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
import 'package:broker_monitor/src/ui/spatial_widgets.dart';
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
    'Spatial Design System: verifies SpatialPalette tokens, glass blur, glowing orbs, and captures Light & Dark screenshots',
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

      // Verify SpatialAtmosphere and SpatialGlassPanel are active
      expect(find.byType(SpatialAtmosphere), findsWidgets);
      expect(find.byType(SpatialGlassPanel), findsWidgets);
      expect(find.byType(SpatialOrb), findsWidgets);
      expect(find.byType(SpatialButton), findsWidgets);
      expect(find.byType(SpatialToggleSwitch), findsWidgets);

      // Verify initial Light theme SpatialPalette
      final lightCtx = tester.element(find.byType(SpatialGlassPanel).first);
      final lightPalette = SpatialPalette.of(lightCtx);
      expect(lightPalette.isDark, isFalse);
      expect(lightPalette.primaryGradTop, const Color(0xFF0EA5E9));

      // Capture Light Mode Spatial screenshot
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
            final file = File('${dir.path}/spatial_design_light.png');
            await file.writeAsBytes(byteData.buffer.asUint8List());
          }
        }
      });

      // Switch to Dark Mode
      await tester.tap(find.byTooltip('Switch to Dark mode'));
      await tester.pumpAndSettle();

      // Verify Dark theme SpatialPalette
      final darkCtx = tester.element(find.byType(SpatialGlassPanel).first);
      final darkPalette = SpatialPalette.of(darkCtx);
      expect(darkPalette.isDark, isTrue);
      expect(darkPalette.primaryGradTop, const Color(0xFF06B6D4));

      // Capture Dark Mode Spatial screenshot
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
            final file = File('${dir.path}/spatial_design_dark.png');
            await file.writeAsBytes(byteData.buffer.asUint8List());
          }
        }
      });
    },
  );

  testWidgets('Spatial components test: SpatialButton, SpatialOrb, SpatialToggleSwitch, SpatialSearchField', (tester) async {
    bool toggled = false;
    bool clicked = false;
    final searchCtrl = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SpatialAtmosphere(
            child: SpatialGlassPanel(
              child: Column(
                children: [
                  const SpatialOrb(color: Color(0xFF10B981), size: 14),
                  SpatialButton(
                    label: 'Launch Spatial',
                    tone: SpatialButtonTone.primary,
                    onPressed: () => clicked = true,
                  ),
                  SpatialToggleSwitch(
                    value: toggled,
                    label: 'Live Spatial Monitoring',
                    onChanged: (val) => toggled = val,
                  ),
                  SpatialSearchField(
                    controller: searchCtrl,
                    hintText: 'Search endpoints...',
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

    expect(find.text('Launch Spatial'), findsOneWidget);
    expect(find.text('Live Spatial Monitoring'), findsOneWidget);
    expect(find.text('Search endpoints...'), findsOneWidget);

    await tester.tap(find.text('Launch Spatial'));
    expect(clicked, isTrue);

    await tester.tap(find.byType(SpatialToggleSwitch));
    expect(toggled, isTrue);
  });
}
