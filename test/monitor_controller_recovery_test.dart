// Gene - Nov, 24, 2026: Imported AlertEvent and TeamsWebhook to verify per-App and multi-App grouped notifications end to end.
import 'dart:io';

import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/*
const failedPageHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>ContosoApp</td><td>master</td><td></td><td>09:05:46</td><td>11</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
*/
// Gene - Nov, 19, 2026: Updated failedPageHtml with 2 distinct failing programs under AcmeApp so Critical multi-program failure & alarm tests exercise the upgraded default rule.
const failedPageHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>AcmeApp</td><td>GetJobs</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
    <tr><td>ContosoApp</td><td>master</td><td></td><td>09:05:46</td><td>11</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';

const recoveredPageHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>ContosoApp</td><td>master</td><td></td><td>09:05:46</td><td>11</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';

class MockDesktopNotifier extends DesktopNotifier {}

class MockTeamsNotifier extends TeamsNotifier {}

// Gene - Nov, 24, 2026: Recording notifiers for end-to-end per-App and grouped multi-App dispatch tests.
class _RecordingDesktopNotifier extends DesktopNotifier {
  final List<AlertEvent> events = [];

  @override
  Future<void> show(AlertEvent event) async {
    events.add(event);
  }
}

class _RecordingTeamsNotifier extends TeamsNotifier {
  final List<(String, Map<String, Object?>)> sent = [];

  @override
  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {
    sent.add((webhookUrl, payload));
  }
}

// Gene - Nov, 24, 2026: Fake InternetConnectivityChecker for deterministic Client Base URL verification tests.
class _FakeConnectivityChecker extends InternetConnectivityChecker {
  _FakeConnectivityChecker({this.isAlive = true});

  bool isAlive;

  @override
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async =>
      isAlive;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'broker_monitor.monitorUrl': 'https://broker.example.com/',
    });
  });

  test('dismissAlert removes row from failingRows and silences alarm', () async {
    String currentHtml = failedPageHtml;
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: MockDesktopNotifier(),
      teams: MockTeamsNotifier(),
      fetcher: (_, _) async => currentHtml,
    );

    await controller.init();
    await Future.delayed(const Duration(milliseconds: 50));
    await controller.pollNow(manual: true);
    /*
    expect(controller.failingRows.length, 1);
    expect(controller.failingRows.first.app, 'AcmeApp');
    expect(controller.alarmActive, isTrue);

    final failedRow = controller.failingRows.first;
    controller.dismissAlert(failedRow);
    */
    // Gene - Nov, 19, 2026: Dismiss both distinct failing rows for AcmeApp and verify alarm silences once all critical rows are dismissed.
    expect(controller.failingRows.length, 2);
    expect(controller.failingRows.first.app, 'AcmeApp');
    expect(controller.alarmActive, isTrue);

    for (final failedRow in List.of(controller.failingRows)) {
      controller.dismissAlert(failedRow);
      expect(controller.isIncidentDismissed(failedRow), isTrue);
    }

    expect(controller.failingRows, isEmpty);
    expect(controller.alarmActive, isFalse);
  });

  test('muteServer creates an Ignore rule and clears the failing row', () async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: MockDesktopNotifier(),
      teams: MockTeamsNotifier(),
      fetcher: (_, _) async => failedPageHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    /*
    await controller.init();
    */
    // Gene - Nov, 19, 2026: Load default rules directly without controller.init() background timers/network client checks.
    await controller.updateRules(await RulesStore().load());
    await controller.pollNow(manual: true);
    /*
    expect(controller.failingRows.length, 1);
    */
    // Gene - Nov, 19, 2026: Expect both distinct-program WEB3 rows initially before muting WEB3.
    expect(controller.failingRows.length, 2);

    await controller.muteServer('WEB3');

    expect(controller.failingRows, isEmpty);
    expect(controller.rules.any((r) => r.kind == RuleKind.ignore && r.name.contains('WEB3')), isTrue);
  });

  test('muteApp creates an Ignore rule and clears the failing row', () async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: MockDesktopNotifier(),
      teams: MockTeamsNotifier(),
      fetcher: (_, _) async => failedPageHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    /*
    await controller.init();
    */
    // Gene - Nov, 19, 2026: Load default rules directly without controller.init() background timers/network client checks.
    await controller.updateRules(await RulesStore().load());
    await controller.pollNow(manual: true);
    /*
    expect(controller.failingRows.length, 1);
    */
    // Gene - Nov, 19, 2026: Expect both distinct-program AcmeApp rows initially before muting AcmeApp.
    expect(controller.failingRows.length, 2);

    await controller.muteApp('AcmeApp');

    expect(controller.failingRows, isEmpty);
    expect(controller.rules.any((r) => r.kind == RuleKind.ignore && r.name.contains('AcmeApp')), isTrue);
  });

  test('checkRecovery detects when row has disappeared from monitor page', () async {
    String currentHtml = failedPageHtml;
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: MockDesktopNotifier(),
      teams: MockTeamsNotifier(),
      fetcher: (_, _) async => currentHtml,
    );

    await controller.init();
    await Future.delayed(const Duration(milliseconds: 50));
    await controller.pollNow(manual: true);
    final row = controller.failingRows.first;

    // First check: still failing
    final recovered1 = await controller.checkRecovery(row);
    expect(recovered1, isFalse);

    // Page updates and row disappears
    currentHtml = recoveredPageHtml;
    final recovered2 = await controller.checkRecovery(row);
    expect(recovered2, isTrue);
    expect(controller.failingRows, isEmpty);
  });

  test('markRecovered dismisses incident and clears failing status', () async {
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: MockDesktopNotifier(),
      teams: MockTeamsNotifier(),
      fetcher: (_, _) async => failedPageHtml,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    /*
    await controller.init();
    */
    // Gene - Nov, 19, 2026: Load default rules directly without controller.init() background timers/network client checks.
    await controller.updateRules(await RulesStore().load());
    await controller.pollNow(manual: true);
    /*
    final row = controller.failingRows.first;

    await controller.markRecovered(row);

    expect(controller.failingRows, isEmpty);
    expect(controller.isIncidentDismissed(row), isTrue);
    expect(controller.alarmActive, isFalse);
    */
    // Gene - Nov, 19, 2026: Mark all failing AcmeApp rows recovered and verify alarm clears.
    final rows = List.of(controller.failingRows);
    for (final row in rows) {
      await controller.markRecovered(row);
      expect(controller.isIncidentDismissed(row), isTrue);
    }

    expect(controller.failingRows, isEmpty);
    expect(controller.alarmActive, isFalse);
  });

  // Gene - Nov, 19, 2026: Verify same-program 0-elapse failures are non-critical Warning (no repeating critical alarm) while different-program failures trigger Critical alarm.
  test('same-program 0-elapse FAIL stays Warning (no critical alarm) while different programs trigger Critical alarm', () async {
    const sameProgramHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB2</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
    var html = sameProgramHtml;
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: MockDesktopNotifier(),
      teams: MockTeamsNotifier(),
      fetcher: (_, _) async => html,
    )..settings = const Settings(monitorUrl: 'https://broker.example.com/');
    addTearDown(controller.dispose);

    /*
    await controller.init();
    controller.stop();
    */
    // Gene - Nov, 19, 2026: Load default rules directly to avoid init() background poll/network race.
    await controller.updateRules(await RulesStore().load());
    await controller.pollNow(manual: true);

    expect(controller.failingRows.length, 2);
    expect(
      controller.matches.every((m) => m.rule.severity == Severity.warning),
      isTrue,
    );
    expect(controller.alarmActive, isFalse);

    html = failedPageHtml;
    await controller.pollNow(manual: true);

    expect(controller.failingRows.length, 2);
    expect(
      controller.matches.every((m) => m.rule.severity == Severity.critical),
      isTrue,
    );
    expect(controller.alarmActive, isTrue);
  });

  // Gene - Nov, 24, 2026: Verify single App with many programs alerts once (1 Teams card, 1 Desktop) and new programs on next poll do not re-alert or re-trigger an acknowledged alarm.
  test('single App with many failing programs alerts once and ignores additional programs on subsequent polls', () async {
    var html = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>NorthwindApp</td><td>GetFormSummary</td><td>node19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:20</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:19</td><td>11</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>SYSListJobReportImages</td><td>node19</td><td>13:48:20</td><td>11</td><td>FAILED</td></tr>
  </tbody>
</table>
</body></html>
''';

    final desktop = _RecordingDesktopNotifier();
    final teams = _RecordingTeamsNotifier();
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: desktop,
      teams: teams,
      fetcher: (_, _) async => html,
    );
    addTearDown(controller.dispose);

    await controller.updateRules(await RulesStore().load());
    await controller.updateSettings(
      controller.settings.copyWith(
        monitorUrl: 'https://broker.example.com/',
        teamsEnabled: true,
        teamsWebhooks: const [
          TeamsWebhook(
            id: 'ops',
            name: 'Ops',
            url: 'https://ops.teams/hook',
            isEnabled: true,
          ),
        ],
      ),
    );

    await controller.pollNow(manual: true);

    expect(desktop.events.length, 1);
    expect(teams.sent.length, 1);
    final cardBody =
        (((teams.sent.single.$2['attachments'] as List).single as Map)['content']
            as Map)['body'] as List;
    final factSets = cardBody.where((b) => (b as Map)['type'] == 'FactSet').toList();
    expect(factSets.length, 1);
    expect(controller.alarmActive, isTrue);

    controller.acknowledgeAlarm();
    expect(controller.alarmActive, isFalse);

    // Poll 2 adds more failing programs for NorthwindApp.
    html = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>NorthwindApp</td><td>GetFormSummary</td><td>node19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:20</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:19</td><td>11</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>SYSListJobReportImages</td><td>node19</td><td>13:48:20</td><td>11</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>GetNotes</td><td>node19</td><td>13:48:40</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>WebTimeOnSite</td><td>node19</td><td>13:48:41</td><td>10</td><td>FAILED</td></tr>
  </tbody>
</table>
</body></html>
''';
    await controller.pollNow(manual: true);

    expect(desktop.events.length, 1);
    expect(teams.sent.length, 1);
    expect(controller.alarmActive, isFalse);
  });

  // Gene - Nov, 24, 2026: Verify multiple Apps matching different rules send 1 grouped Teams card and 1 grouped Desktop alert while honoring per-rule channel flags.
  test('multiple Apps across different rules send 1 grouped Teams card and 1 Desktop alert while honoring teams flag', () async {
    const multiAppHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>NorthwindApp</td><td>GetFormSummary</td><td>node19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:20</td><td>10</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>DisplayJobImage</td><td>node19</td><td>13:48:19</td><td>11</td><td>FAILED</td></tr>
    <tr><td>NorthwindApp</td><td>SYSListJobReportImages</td><td>node19</td><td>13:48:20</td><td>11</td><td>FAILED</td></tr>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>AcmeApp</td><td>GetJobs</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';

    final desktop = _RecordingDesktopNotifier();
    final teams = _RecordingTeamsNotifier();
    final controller = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: desktop,
      teams: teams,
      fetcher: (_, _) async => multiAppHtml,
    );
    addTearDown(controller.dispose);

    await controller.updateRules(await RulesStore().load());
    await controller.updateSettings(
      controller.settings.copyWith(
        monitorUrl: 'https://broker.example.com/',
        teamsEnabled: true,
        teamsWebhooks: const [
          TeamsWebhook(
            id: 'ops',
            name: 'Ops',
            url: 'https://ops.teams/hook',
            isEnabled: true,
          ),
        ],
      ),
    );

    await controller.pollNow(manual: true);

    expect(desktop.events.length, 1);
    expect(
      AlertEngine.groupRowsByApp(desktop.events.single.rows).map((g) => g.app),
      ['NorthwindApp', 'AcmeApp'],
    );
    expect(teams.sent.length, 1);
    final cardBody =
        (((teams.sent.single.$2['attachments'] as List).single as Map)['content']
            as Map)['body'] as List;
    final factSets = cardBody.where((b) => (b as Map)['type'] == 'FactSet').toList();
    expect(factSets.length, 2);

    // Verify per-rule teams=false excludes that rule's App from Teams while keeping both in Desktop.
    SharedPreferences.setMockInitialValues({});
    final desktop2 = _RecordingDesktopNotifier();
    final teams2 = _RecordingTeamsNotifier();
    final controller2 = MonitorController(
      store: SettingsStore(),
      rulesStore: RulesStore(),
      desktop: desktop2,
      teams: teams2,
      fetcher: (_, _) async => multiAppHtml,
    );
    addTearDown(controller2.dispose);

    final customizedRules = [
      for (final r in await RulesStore().load())
        r.id == 'default-failed' ? r.copyWith(teams: false) : r,
    ];
    await controller2.updateRules(customizedRules);
    await controller2.updateSettings(
      controller2.settings.copyWith(
        monitorUrl: 'https://broker.example.com/',
        teamsEnabled: true,
        teamsWebhooks: const [
          TeamsWebhook(
            id: 'ops',
            name: 'Ops',
            url: 'https://ops.teams/hook',
            isEnabled: true,
          ),
        ],
      ),
    );

    await controller2.pollNow(manual: true);

    expect(desktop2.events.length, 1);
    expect(
      AlertEngine.groupRowsByApp(desktop2.events.single.rows).map((g) => g.app),
      ['NorthwindApp', 'AcmeApp'],
    );
    expect(teams2.sent.length, 1);
    final body2 =
        (((teams2.sent.single.$2['attachments'] as List).single as Map)['content']
            as Map)['body'] as List;
    final factSets2 = body2.where((b) => (b as Map)['type'] == 'FactSet').toList();
    expect(factSets2.length, 1);
    final facts2 = ((factSets2.single as Map)['facts'] as List).cast<Map>();
    expect(facts2.any((f) => f['title'] == 'App' && f['value'] == 'NorthwindApp'), isTrue);
  });

  // Gene - Nov, 24, 2026: Verify per-rule checkClientUrlDown suppresses alerts when base URL is OK (busy), alerts when DOWN, handles recovery, offline suppression, unlisted Apps, and mixed rules.
  group('checkClientUrlDown base URL verification gate', () {
    Future<
        ({
          MonitorController controller,
          _RecordingDesktopNotifier desktop,
          _RecordingTeamsNotifier teams,
          _FakeConnectivityChecker connectivity,
        })> makeHarness({
      required String Function() getHtml,
      required Future<http.Response> Function(http.Request) onHttp,
      bool internetAlive = true,
    }) async {
      final desktop = _RecordingDesktopNotifier();
      final teams = _RecordingTeamsNotifier();
      final connectivity = _FakeConnectivityChecker(isAlive: internetAlive);
      final settingsStore = SettingsStore();
      final mockClient = MockClient(onHttp);

      final clientMonitor = ClientMonitorController(
        store: ClientUrlStore(),
        checker: ClientUrlChecker(client: mockClient),
        settingsStore: settingsStore,
        desktop: desktop,
        teams: teams,
        connectivityChecker: connectivity,
        retryDelay: Duration.zero,
      );

      final controller = MonitorController(
        store: settingsStore,
        rulesStore: RulesStore(),
        desktop: desktop,
        teams: teams,
        fetcher: (_, _) async => getHtml(),
        clientMonitor: clientMonitor,
        connectivityChecker: connectivity,
        // Gene - Nov, 24, 2026: Fast interval override for deterministic multi-check Base URL watch tests.
        clientUrlWatchIntervalOverride: const Duration(milliseconds: 10),
      );

      await controller.updateSettings(
        controller.settings.copyWith(
          monitorUrl: 'https://broker.example.com/',
          teamsEnabled: true,
          teamsWebhooks: const [
            TeamsWebhook(
              id: 'ops',
              name: 'Ops',
              url: 'https://ops.teams.example/hook',
              isEnabled: true,
            ),
          ],
        ),
      );
      clientMonitor.endpoints = [
        ClientEndpoint(url: 'https://acmeapp.example.com/'),
        ClientEndpoint(url: 'https://northwindapp.example.com/'),
      ];

      return (
        controller: controller,
        desktop: desktop,
        teams: teams,
        connectivity: connectivity,
      );
    }

    const gatedCriticalRule = Rule(
      id: 'gated-crit',
      name: 'Failed broker - restart needed',
      severity: Severity.critical,
      checkClientUrlDown: true,
      clientUrlCheckCount: 1,
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.elapse, op: ConditionOp.equalTo, value: '0'),
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      ],
    );

    const gatedMultiCheckRule = Rule(
      id: 'gated-crit-5x',
      name: 'Failed broker - restart needed',
      severity: Severity.critical,
      checkClientUrlDown: true,
      conditions: [
        Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
        Condition(field: RuleField.elapse, op: ConditionOp.equalTo, value: '0'),
        Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
      ],
    );

    test('suppresses Desktop, Teams, failingRows, and alarm when base URL returns 200 OK (busy, not down)', () async {
      final h = await makeHarness(
        getHtml: () => failedPageHtml,
        onHttp: (_) async => http.Response('OK', 200),
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedCriticalRule]);
      await h.controller.pollNow(manual: true);

      expect(h.controller.failingRows, isEmpty);
      expect(h.controller.matches, isEmpty);
      expect(h.controller.alarmActive, isFalse);
      expect(h.desktop.events, isEmpty);
      expect(h.teams.sent, isEmpty);
      expect(
        h.controller.log.any((line) => line.contains('Base URL check OK for acmeapp')),
        isTrue,
      );
    });

    test('fires alert with Client URL DOWN fact when base URL returns 503, and emits Recovered when base URL comes back 200 OK', () async {
      var acmeappStatus = 503;
      final h = await makeHarness(
        getHtml: () => failedPageHtml,
        onHttp: (_) async => http.Response(
          acmeappStatus == 200 ? 'OK' : 'Service Unavailable',
          acmeappStatus,
        ),
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedCriticalRule]);
      await h.controller.pollNow(manual: true);

      expect(h.controller.failingRows.length, 2);
      expect(h.controller.alarmActive, isTrue);
      expect(h.desktop.events.length, 1);
      expect(h.teams.sent.length, 1);

      final body =
          (((h.teams.sent.single.$2['attachments'] as List).single as Map)['content']
              as Map)['body'] as List;
      final factSet = body.firstWhere((b) => (b as Map)['type'] == 'FactSet') as Map;
      final facts = (factSet['facts'] as List).cast<Map>();
      expect(
        facts.any(
          (f) =>
              f['title'] == 'Client URL' &&
              (f['value'] as String).contains('DOWN') &&
              (f['value'] as String).contains('503'),
        ),
        isTrue,
      );

      // Base URL returns 200 OK on next poll while broker table still shows old failed rows.
      acmeappStatus = 200;
      await h.controller.pollNow(manual: true);

      expect(h.controller.failingRows, isEmpty);
      expect(h.controller.alarmActive, isFalse);
      expect(h.desktop.events.length, 2);
      expect(h.desktop.events.last.kind, AlertKind.recovered);
      expect(h.teams.sent.length, 2);
      final recBody =
          (((h.teams.sent.last.$2['attachments'] as List).single as Map)['content']
              as Map)['body'] as List;
      final recFactSet =
          recBody.firstWhere((b) => (b as Map)['type'] == 'FactSet') as Map;
      final recFacts = (recFactSet['facts'] as List).cast<Map>();
      expect(
        recFacts.any(
          (f) =>
              f['title'] == 'Client URL' &&
              (f['value'] as String).contains('OK — HTTP 200'),
        ),
        isTrue,
      );
    });

    test('suppresses alert on transport error when local internet is offline', () async {
      final h = await makeHarness(
        getHtml: () => failedPageHtml,
        onHttp: (_) async => throw const SocketException('Network unreachable'),
        internetAlive: false,
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedCriticalRule]);
      await h.controller.pollNow(manual: true);

      expect(h.controller.internetConnected, isFalse);
      expect(h.controller.failingRows, isEmpty);
      expect(h.controller.alarmActive, isFalse);
      expect(h.desktop.events, isEmpty);
      expect(h.teams.sent, isEmpty);
    });

    test('proceeds with alert for an App not configured in Client URLs', () async {
      const unlistedAppHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>UnlistedClient</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
      final h = await makeHarness(
        getHtml: () => unlistedAppHtml,
        onHttp: (_) async => http.Response('OK', 200),
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedCriticalRule]);
      await h.controller.pollNow(manual: true);

      expect(h.controller.failingRows.length, 1);
      expect(h.controller.alarmActive, isTrue);
      expect(h.desktop.events.length, 1);
      expect(h.teams.sent.length, 1);
      final body =
          (((h.teams.sent.single.$2['attachments'] as List).single as Map)['content']
              as Map)['body'] as List;
      final factSet = body.firstWhere((b) => (b as Map)['type'] == 'FactSet') as Map;
      final facts = (factSet['facts'] as List).cast<Map>();
      expect(
        facts.any(
          (f) =>
              f['title'] == 'Client URL' &&
              f['value'] == 'Not configured in Client URLs',
        ),
        isTrue,
      );
    });

    test('mixed rules suppress gated rule when URL is OK while non-gated rule still alerts cleanly', () async {
      const nonGatedWarning = Rule(
        id: 'warn-nogate',
        name: 'Non-gated warning',
        severity: Severity.warning,
        checkClientUrlDown: false,
        conditions: [
          Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed'),
          Condition(field: RuleField.elapse, op: ConditionOp.equalTo, value: '0'),
          Condition(field: RuleField.status, op: ConditionOp.contains, value: 'fail'),
        ],
      );
      final h = await makeHarness(
        getHtml: () => failedPageHtml,
        onHttp: (_) async => http.Response('OK', 200),
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedCriticalRule, nonGatedWarning]);
      await h.controller.pollNow(manual: true);

      expect(h.controller.failingRows.length, 2);
      expect(h.controller.matches.every((m) => m.rule.id == 'warn-nogate'), isTrue);
      expect(h.controller.alarmActive, isFalse);
      expect(h.desktop.events.length, 1);
      expect(h.teams.sent.length, 1);

      final body =
          (((h.teams.sent.single.$2['attachments'] as List).single as Map)['content']
              as Map)['body'] as List;
      final factSet = body.firstWhere((b) => (b as Map)['type'] == 'FactSet') as Map;
      final facts = (factSet['facts'] as List).cast<Map>();
      expect(facts.any((f) => f['title'] == 'Client URL'), isFalse);
    });

    // Gene - Nov, 24, 2026: Verify multi-check (5x) follow-up watches catch delayed URL failures, avoid re-looping after 5/5 OK, and isolate independent Apps.
    test('multi-check watch (5x): Check 1 & 2 OK then Check 3/5 DOWN triggers alert automatically', () async {
      var checkCalls = 0;
      final h = await makeHarness(
        getHtml: () => failedPageHtml,
        onHttp: (_) async {
          checkCalls++;
          // Checks 1 & 2 return 200 OK; Check 3 returns 503 Service Unavailable (confirmed on retry).
          return checkCalls <= 2
              ? http.Response('OK', 200)
              : http.Response('Service Unavailable', 503);
        },
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedMultiCheckRule]);
      await h.controller.pollNow(manual: true);

      // Initially OK -> suppressed and 5x watch scheduled.
      expect(checkCalls, 1);
      expect(h.controller.pendingBaseUrlWatchCount, 1);
      expect(h.controller.failingRows, isEmpty);
      expect(h.controller.alarmActive, isFalse);
      expect(h.desktop.events, isEmpty);
      expect(h.teams.sent, isEmpty);

      // Wait for follow-up ticks (Check 2 OK, Check 3 + retry 503).
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(h.controller.pendingBaseUrlWatchCount, 0);
      expect(h.controller.failingRows.length, 2);
      expect(h.controller.alarmActive, isTrue);
      expect(h.desktop.events.length, 1);
      expect(h.teams.sent.length, 1);

      final body =
          (((h.teams.sent.single.$2['attachments'] as List).single as Map)['content']
              as Map)['body'] as List;
      final factSet = body.firstWhere((b) => (b as Map)['type'] == 'FactSet') as Map;
      final facts = (factSet['facts'] as List).cast<Map>();
      expect(
        facts.any(
          (f) =>
              f['title'] == 'Client URL' &&
              (f['value'] as String).contains('DOWN (check 3/5)') &&
              (f['value'] as String).contains('503'),
        ),
        isTrue,
      );
    });

    test('multi-check watch (5x): all 5/5 OK suppresses permanently for identical rows, restarts only on new failure', () async {
      var html = failedPageHtml;
      var checkCalls = 0;
      final h = await makeHarness(
        getHtml: () => html,
        onHttp: (_) async {
          checkCalls++;
          return http.Response('OK', 200);
        },
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedMultiCheckRule]);
      await h.controller.pollNow(manual: false);
      expect(h.controller.pendingBaseUrlWatchCount, 1);

      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(checkCalls, 5);
      expect(h.controller.pendingBaseUrlWatchCount, 0);
      expect(h.desktop.events, isEmpty);
      expect(h.teams.sent, isEmpty);
      expect(
        h.controller.log.any((l) => l.contains('all 5 checks passed; alert suppressed')),
        isTrue,
      );

      // Subsequent non-manual poll with identical old rows does NOT restart a 5x watch.
      await h.controller.pollNow(manual: false);
      expect(checkCalls, 5);
      expect(h.controller.pendingBaseUrlWatchCount, 0);

      // New failure row (changed signature) starts a fresh check & watch.
      html = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>AcmeApp</td><td>GetJobs</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
    <tr><td>AcmeApp</td><td>SyncInvoices</td><td>WEB3</td><td>09:06:10</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
      await h.controller.pollNow(manual: false);
      expect(checkCalls, 6);
      expect(h.controller.pendingBaseUrlWatchCount, 1);
    });

    test('multi-check watch isolates concurrent Apps without suppressing immediate outages or emitting false recoveries', () async {
      const twoAppsHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmeApp</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>NorthwindApp</td><td>GetFormSummary</td><td>WEB19</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
      var northwindChecks = 0;
      final h = await makeHarness(
        getHtml: () => twoAppsHtml,
        onHttp: (req) async {
          if (req.url.host.contains('acmeapp')) {
            return http.Response('Bad Gateway', 502);
          }
          northwindChecks++;
          return northwindChecks == 1
              ? http.Response('OK', 200)
              : http.Response('Service Unavailable', 503);
        },
      );
      addTearDown(h.controller.dispose);

      await h.controller.updateRules([gatedMultiCheckRule]);
      await h.controller.pollNow(manual: true);

      // Poll 1: AcmeApp alerts immediately; NorthwindApp starts 5x watch.
      expect(h.controller.failingRows.map((r) => r.app), ['AcmeApp']);
      expect(h.controller.pendingBaseUrlWatchCount, 1);
      expect(h.teams.sent.length, 1);

      // Wait for NorthwindApp Check 2/5 to fail with 503.
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(h.controller.pendingBaseUrlWatchCount, 0);
      expect(
        h.controller.failingRows.map((r) => r.app),
        unorderedEquals(['AcmeApp', 'NorthwindApp']),
      );
      // Teams got 2 failure cards total (AcmeApp on Poll 1, NorthwindApp on Check 2/5), 0 Recovered cards!
      expect(h.desktop.events.length, 2);
      expect(h.desktop.events.every((e) => e.kind == AlertKind.newFailure), isTrue);
      expect(h.teams.sent.length, 2);
    });

    // Gene - Dec, 2, 2026: Verify checkClientUrlDown resolves non-matching broker App names through ClientEndpoint.brokerAppAliases.
    test('resolves non-matching App via brokerAppAliases when checking base URL', () async {
      const aliasBrokerHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>AcmePortal</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
      var acmeStatus = 200;
      final requestedUrls = <String>[];
      final h = await makeHarness(
        getHtml: () => aliasBrokerHtml,
        onHttp: (req) async {
          requestedUrls.add(req.url.toString());
          return http.Response(
            acmeStatus == 200 ? 'OK' : 'Service Unavailable',
            acmeStatus,
          );
        },
      );
      addTearDown(h.controller.dispose);

      h.controller.clientMonitor.endpoints = [
        ClientEndpoint(
          url: 'https://myacme.example.com/',
          brokerAppAliases: const ['AcmePortal'],
        ),
      ];
      await h.controller.updateRules([gatedCriticalRule]);

      // When the aliased endpoint returns 200 OK, the alert is suppressed.
      await h.controller.pollNow(manual: true);
      expect(requestedUrls, ['https://myacme.example.com/']);
      expect(h.controller.failingRows, isEmpty);
      expect(h.teams.sent, isEmpty);

      // When the aliased endpoint returns 503, the alert fires with the resolved Client URL.
      acmeStatus = 503;
      await h.controller.pollNow(manual: true);
      expect(h.controller.failingRows.map((r) => r.app), ['AcmePortal']);
      expect(h.teams.sent.length, 1);
      final body =
          (((h.teams.sent.single.$2['attachments'] as List).single as Map)['content']
              as Map)['body'] as List;
      final factSet = body.firstWhere((b) => (b as Map)['type'] == 'FactSet') as Map;
      final facts = (factSet['facts'] as List).cast<Map>();
      expect(
        facts.any(
          (f) =>
              f['title'] == 'Client URL' &&
              (f['value'] as String).contains('https://myacme.example.com/'),
        ),
        isTrue,
      );
    });
  });
}
