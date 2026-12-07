// Gene - Nov, 12, 2026: Added comprehensive feature & UI tests for disabling Broker Tables, MonitorController offline Teams suppression, Client URLs search/filter/sort, Broker Watched Rows search, TrayService combined tooltips, and Light/Dark Skeuomorphic console themes.
import 'dart:io';

import 'package:broker_monitor/main.dart';
import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/broker_row.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/tray_service.dart';
import 'package:broker_monitor/src/ui/client_monitor_view.dart';
// Gene - Dec, 2, 2026: Imported EditUrlsDialog for widget tests covering inline and single-endpoint broker App aliases.
import 'package:broker_monitor/src/ui/edit_urls_dialog.dart';
import 'package:broker_monitor/src/ui/skeuomorphic_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestDesktopNotifier extends DesktopNotifier {
  final List<String> alerts = [];

  @override
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    alerts.add('$title: $body');
  }
}

class _MutableConnectivity extends InternetConnectivityChecker {
  _MutableConnectivity({this.alive = true});
  bool alive;

  @override
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async => alive;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Toggling Broker Tables switch hides Broker tab/buttons, shows standalone ClientMonitorView, and clears broker alarms',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      /*
      const failingBrokerHtml = '''
      <html><body>
        <h3>Last hour Failed requests</h3>
        <table>
          <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
          <tbody>
            <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
          </tbody>
        </table>
      </body></html>
      ''';
      */
      // Gene - Nov, 19, 2026: Include 2 distinct failing programs under AcmeApp so Critical broker alarm activates under defaultRules().
      const failingBrokerHtml = '''
      <html><body>
        <h3>Last hour Failed requests</h3>
        <table>
          <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
          <tbody>
            <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
            <tr><td>AcmeApp</td><td>GetJobs</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
          </tbody>
        </table>
      </body></html>
      ''';

      final mockHttp = MockClient((_) async => http.Response('OK', 200));
      final settingsStore = SettingsStore();
      final desktop = _TestDesktopNotifier();
      final connectivity = _MutableConnectivity(alive: true);

      final clientCtrl = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: settingsStore,
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        retryDelay: Duration.zero,
      )..endpoints = [ClientEndpoint(url: 'https://alpha.example.com/')];

      final controller = MonitorController(
        store: settingsStore,
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        clientMonitor: clientCtrl,
        fetcher: (_, _) async => failingBrokerHtml,
      )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
      addTearDown(controller.dispose);

      await controller.updateRules(await RulesStore().load());
      await controller.pollNow(manual: true);

      expect(controller.failingRows, isNotEmpty);
      expect(controller.alarmActive, isTrue);

      await tester.pumpWidget(
        BrokerMonitorApp(controller: controller, showSplash: false),
      );
      await tester.pumpAndSettle();

      // Initially Broker Tables tab and Rules/Preview toolbar buttons are present
      expect(find.widgetWithText(Tab, 'Broker Tables'), findsOneWidget);
      expect(find.byTooltip('Rules'), findsOneWidget);
      expect(find.byTooltip('Preview a saved HTML file'), findsOneWidget);

      // Toggle Broker Tables OFF via top console switch
      final topToggle = find.byKey(const ValueKey('top_broker_tables_toggle'));
      expect(topToggle, findsOneWidget);
      await tester.tap(topToggle);
      await tester.pumpAndSettle();

      expect(controller.settings.brokerCheckEnabled, isFalse);
      expect(controller.failingRows, isEmpty);
      expect(controller.alarmActive, isFalse);

      // Broker Tables tab & broker-only buttons are completely hidden
      expect(find.widgetWithText(Tab, 'Broker Tables'), findsNothing);
      expect(find.byTooltip('Rules'), findsNothing);
      expect(find.byTooltip('Preview a saved HTML file'), findsNothing);

      // ClientMonitorView is rendered directly as standalone view
      expect(find.byType(ClientMonitorView), findsOneWidget);
      expect(find.text('Monitored Client Endpoints'), findsOneWidget);

      // Toggle Broker Tables back ON
      await tester.tap(topToggle);
      await tester.pumpAndSettle();
      expect(controller.settings.brokerCheckEnabled, isTrue);
      expect(find.widgetWithText(Tab, 'Broker Tables'), findsOneWidget);
      controller.stop();
    },
  );

  testWidgets(
    'ClientMonitorView supports live search, Up/Down/Paused status pills, and Latency / Name sorting',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockHttp = MockClient((req) async {
        if (req.url.host.startsWith('zeta')) {
          return http.Response('Gateway Error', 502);
        }
        return http.Response('OK', 200);
      });

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _TestDesktopNotifier(),
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: _MutableConnectivity(alive: true),
        fetcher: (_, _) async => '<html></html>',
      );
      addTearDown(controller.dispose);

      // Configure 3 client endpoints: 1 UP, 1 DOWN (502), 1 PAUSED
      final epAlpha = ClientEndpoint(url: 'https://alpha.example.com/', isEnabled: true);
      final epZeta = ClientEndpoint(url: 'https://zeta.example.com/', isEnabled: true);
      final epOmega = ClientEndpoint(url: 'https://omega.example.com/', isEnabled: false);

      controller.clientMonitor.endpoints = [epAlpha, epZeta, epOmega];
      controller.clientMonitor.latestResults = {
        epAlpha.url: ClientCheckResult(
          endpoint: epAlpha,
          isUp: true,
          statusCode: 200,
          latencyMs: 42,
          checkedAt: DateTime(2026, 11, 12),
        ),
        epZeta.url: ClientCheckResult(
          endpoint: epZeta,
          isUp: false,
          statusCode: 502,
          latencyMs: 310,
          error: 'HTTP 502',
          checkedAt: DateTime(2026, 11, 12),
        ),
      };
      controller.clientMonitor.failingUrls = {epZeta.url};
      await controller.setBrokerCheckEnabled(false);

      await tester.pumpWidget(
        BrokerMonitorApp(controller: controller, showSplash: false),
      );
      await tester.pumpAndSettle();

      // Search by subdomain prefix 'alph'
      final searchBox = find.descendant(
        of: find.byKey(const ValueKey('client_url_search_field')),
        matching: find.byType(TextField),
      );
      await tester.enterText(searchBox, 'alph');
      await tester.pumpAndSettle();

      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('alpha'), findsOneWidget);
      expect(find.text('omega'), findsNothing);

      // Clear search and filter by Paused pill
      await tester.enterText(searchBox, '');
      await tester.pumpAndSettle();
      expect(find.text('3/3'), findsOneWidget);

      await tester.tap(find.text('Paused'));
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('omega'), findsOneWidget);

      // Filter by Up pill
      await tester.tap(find.text('Up'));
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsOneWidget);
      expect(find.text('alpha'), findsOneWidget);

      // Switch back to All and test Name A-Z sort
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name A-Z'));
      await tester.pumpAndSettle();
      expect(find.text('3/3'), findsOneWidget);
    },
  );

  testWidgets(
    'Broker Tables All Watched Rows supports live search filtering and Dark/Light SkeuoPalette',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const brokerHtml = '''
      <html><body>
        <h3>Last hour Failed requests</h3>
        <table>
          <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
          <tbody>
            <tr><td>BillingApp</td><td>InvoiceSync</td><td>SRV-SYDNEY</td><td>09:00:01</td><td>1</td><td>OK</td></tr>
            <tr><td>ClaimsPortal</td><td>ClaimCheck</td><td>SRV-MELBOURNE</td><td>09:00:02</td><td>2</td><td>OK</td></tr>
          </tbody>
        </table>
      </body></html>
      ''';

      final controller = MonitorController(
        store: SettingsStore(),
        rulesStore: RulesStore(),
        desktop: _TestDesktopNotifier(),
        teams: TeamsNotifier(),
        connectivityChecker: _MutableConnectivity(alive: true),
        fetcher: (_, _) async => brokerHtml,
      )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
      addTearDown(controller.dispose);

      await controller.pollNow(manual: true);
      expect(controller.allRows.length, 2);

      await tester.pumpWidget(
        BrokerMonitorApp(controller: controller, showSplash: false),
      );
      await tester.pumpAndSettle();

      // Verify Light SkeuoPalette is active initially
      final lightCtx = tester.element(find.byType(SkeuoPanel).first);
      expect(SkeuoPalette.of(lightCtx).isDark, isFalse);

      // Filter All Watched Rows by 'MELB'
      final brokerSearch = find.descendant(
        of: find.byKey(const ValueKey('broker_rows_search_field')),
        matching: find.byType(TextField),
      );
      await tester.enterText(brokerSearch, 'MELB');
      await tester.pumpAndSettle();

      expect(find.text('SRV-MELBOURNE'), findsOneWidget);
      expect(find.text('SRV-SYDNEY'), findsNothing);

      // Switch to Dark Anodized Gunmetal theme
      await tester.tap(find.byTooltip('Switch to Dark mode'));
      await tester.pumpAndSettle();
      final darkCtx = tester.element(find.byType(SkeuoPanel).first);
      expect(SkeuoPalette.of(darkCtx).isDark, isTrue);
    },
  );

  test(
    'MonitorController suppresses unreachable Teams alerts when internet is offline and syncs pollInterval to running ClientMonitorController',
    () async {
      final sentTeamsUrls = <String>[];
      final mockHttp = MockClient((req) async {
        if (req.url.toString().contains('webhook')) {
          sentTeamsUrls.add(req.url.toString());
          return http.Response('1', 200);
        }
        return http.Response('OK', 200);
      });

      final connectivity = _MutableConnectivity(alive: false);
      final desktop = _TestDesktopNotifier();
      final settingsStore = SettingsStore();
      const initialSettings = Settings(
        monitorUrl: 'https://broker.example.com/',
        pollIntervalSeconds: 60,
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(
            id: 'w1',
            name: 'Ops',
            url: 'https://teams.microsoft.com/webhook/ops',
            isEnabled: true,
          ),
        ],
      );
      await settingsStore.save(initialSettings);

      final clientController = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: settingsStore,
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
      );

      bool failFetch = true;
      final controller = MonitorController(
        store: settingsStore,
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: connectivity,
        clientMonitor: clientController,
        fetcher: (_, _) async {
          if (failFetch) {
            throw const SocketException('No internet route');
          }
          return '<html><body></body></html>';
        },
      );
      controller.settings = initialSettings;

      // Offline poll failure -> 4 consecutive polls while offline must send ZERO Teams alerts
      for (int i = 0; i < 4; i++) {
        await controller.pollNow(manual: true);
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.internetConnected, isFalse);
      expect(sentTeamsUrls, isEmpty);
      expect(desktop.alerts, isEmpty);

      // Internet reconnects -> must NOT send false "Monitor reachable again" recovery message
      connectivity.alive = true;
      failFetch = false;
      await controller.pollNow(manual: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.internetConnected, isTrue);
      expect(sentTeamsUrls, isEmpty);

      // Start clientMonitor and verify updateSettings syncs pollIntervalSeconds
      controller.clientMonitor.start(const Duration(seconds: 60));
      expect(
        controller.clientMonitor.activePollInterval,
        const Duration(seconds: 60),
      );

      await controller.updateSettings(
        initialSettings.copyWith(pollIntervalSeconds: 180),
      );
      expect(
        controller.clientMonitor.activePollInterval,
        const Duration(seconds: 180),
      );

      controller.dispose();
    },
  );

  test('TrayService.formatTooltip reports both Broker and Client outages cleanly', () {
    expect(
      TrayService.formatTooltip(const [], alarmActive: false),
      'Broker Monitor: no failures',
    );

    expect(
      TrayService.formatTooltip(
        const [],
        alarmActive: true,
        failingClients: const ['alpha'],
      ),
      'Broker Monitor [ALARM]: 1 client URL(s) (alpha)',
    );

    const brokerDown = [
      BrokerRow(
        tableIndex: 0,
        tableTitle: 'Failed requests',
        app: 'Core',
        program: 'MainProg',
        server: 'SRV-1',
        time: '09:00:00',
        elapse: 3,
        status: 'FAIL',
      ),
    ];
    expect(
      TrayService.formatTooltip(
        brokerDown,
        alarmActive: false,
        failingClients: const ['alpha'],
      ),
      'Broker Monitor: 1 broker(s) (MainProg@SRV-1) • 1 client URL(s) (alpha)',
    );
  });

  // Gene - Dec, 2, 2026: Verify ClientMonitorView alias dialog edits, persists without HTTP polling, displays aliases, and filters search.
  testWidgets(
    'ClientMonitorView edits and persists broker App aliases without HTTP polling and filters by alias',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var httpCallCount = 0;
      final mockHttp = MockClient((_) async {
        httpCallCount++;
        return http.Response('OK', 200);
      });

      final clientCtrl = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: SettingsStore(),
        desktop: _TestDesktopNotifier(),
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: _MutableConnectivity(alive: true),
        retryDelay: Duration.zero,
      );
      addTearDown(clientCtrl.dispose);

      final epMyAcme = ClientEndpoint(url: 'https://myacme.example.com/');
      final epOther = ClientEndpoint(url: 'https://other.example.com/');
      clientCtrl.endpoints = [epMyAcme, epOther];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClientMonitorView(
              controller: clientCtrl,
              onOpenUrl: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final aliasBtn = find.byKey(const ValueKey('edit_aliases_myacme'));
      expect(aliasBtn, findsOneWidget);
      await tester.tap(aliasBtn);
      await tester.pumpAndSettle();

      final aliasInput = find.byKey(const ValueKey('broker_aliases_input'));
      expect(aliasInput, findsOneWidget);
      await tester.enterText(aliasInput, 'AcmePortal, Acme_Prod');
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(httpCallCount, 0);
      expect(clientCtrl.endpoints.first.brokerAppAliases, ['AcmePortal', 'Acme_Prod']);
      expect(find.text('Broker apps: AcmePortal, Acme_Prod'), findsOneWidget);

      final loaded = await ClientUrlStore().load();
      expect(loaded.first.brokerAppAliases, ['AcmePortal', 'Acme_Prod']);

      // Searching by alias filters down to the matching endpoint.
      final searchBox = find.descendant(
        of: find.byKey(const ValueKey('client_url_search_field')),
        matching: find.byType(TextField),
      );
      await tester.enterText(searchBox, 'AcmePortal');
      await tester.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('myacme'), findsOneWidget);
      expect(find.text('other'), findsNothing);

      // Clear search and test duplicate-alias warning + Clear button on the other endpoint.
      await tester.enterText(searchBox, '');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('edit_aliases_other')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('broker_aliases_input')),
        'acme_portal',
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Already mapped elsewhere: acme_portal (already on myacme)'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Clear'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(clientCtrl.endpoints[1].brokerAppAliases, isEmpty);
    },
  );

  // Gene - Dec, 2, 2026: Verify EditUrlsDialog parses inline "| Alias" entries, renders alias chips, and clears omitted aliases.
  testWidgets(
    'EditUrlsDialog parses inline broker App aliases, updates chips live, and clears when removed',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockHttp = MockClient((_) async => http.Response('OK', 200));
      final clientCtrl = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockHttp),
        settingsStore: SettingsStore(),
        desktop: _TestDesktopNotifier(),
        teams: TeamsNotifier(client: mockHttp),
        connectivityChecker: _MutableConnectivity(alive: true),
        retryDelay: Duration.zero,
      );
      addTearDown(clientCtrl.dispose);
      clientCtrl.endpoints = [
        ClientEndpoint(url: 'https://myacme.example.com/'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EditUrlsDialog(controller: clientCtrl),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final multilineField = find.byType(TextField).first;
      await tester.enterText(
        multilineField,
        'https://myacme.example.com/ | AcmePortal, Acme_Prod',
      );
      await tester.pumpAndSettle();

      expect(find.text('myacme (AcmePortal +1)'), findsOneWidget);

      // Removing the "| ..." suffix clears the alias live while editing.
      await tester.enterText(multilineField, 'https://myacme.example.com/');
      await tester.pumpAndSettle();

      expect(find.text('myacme (AcmePortal +1)'), findsNothing);
      expect(find.text('myacme'), findsOneWidget);
    },
  );
}
