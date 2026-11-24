// Gene - Nov, 24, 2026: Imported AlertEvent and TeamsWebhook to verify per-App and multi-App grouped notifications end to end.
import 'package:broker_monitor/src/alerts/alert_engine.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/*
const failedPageHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>mitsubishirail</td><td>master</td><td></td><td>09:05:46</td><td>11</td><td>FAIL</td></tr>
  </tbody>
</table>
</body></html>
''';
*/
// Gene - Nov, 19, 2026: Updated failedPageHtml with 2 distinct failing programs under ProPest so Critical multi-program failure & alarm tests exercise the upgraded default rule.
const failedPageHtml = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>GetJobs</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
    <tr><td>mitsubishirail</td><td>master</td><td></td><td>09:05:46</td><td>11</td><td>FAIL</td></tr>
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
    <tr><td>mitsubishirail</td><td>master</td><td></td><td>09:05:46</td><td>11</td><td>FAIL</td></tr>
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
    expect(controller.failingRows.first.app, 'ProPest');
    expect(controller.alarmActive, isTrue);

    final failedRow = controller.failingRows.first;
    controller.dismissAlert(failedRow);
    */
    // Gene - Nov, 19, 2026: Dismiss both distinct failing rows for ProPest and verify alarm silences once all critical rows are dismissed.
    expect(controller.failingRows.length, 2);
    expect(controller.failingRows.first.app, 'ProPest');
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
    );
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
    );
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
    // Gene - Nov, 19, 2026: Expect both distinct-program ProPest rows initially before muting ProPest.
    expect(controller.failingRows.length, 2);

    await controller.muteApp('ProPest');

    expect(controller.failingRows, isEmpty);
    expect(controller.rules.any((r) => r.kind == RuleKind.ignore && r.name.contains('ProPest')), isTrue);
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
    );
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
    // Gene - Nov, 19, 2026: Mark all failing ProPest rows recovered and verify alarm clears.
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
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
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
    );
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
    <tr><td>WaterBrothers</td><td>GetFormSummary</td><td>myfloweb19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:20</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:19</td><td>11</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>SYSListJobReportImages</td><td>myfloweb19</td><td>13:48:20</td><td>11</td><td>FAILED</td></tr>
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

    // Poll 2 adds more failing programs for WaterBrothers.
    html = '''
<html><body>
<h3>Last hour Failed requests</h3>
<table>
  <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
  <tbody>
    <tr><td>WaterBrothers</td><td>GetFormSummary</td><td>myfloweb19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:20</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:19</td><td>11</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>SYSListJobReportImages</td><td>myfloweb19</td><td>13:48:20</td><td>11</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>GetNotes</td><td>myfloweb19</td><td>13:48:40</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>WebTimeOnSite</td><td>myfloweb19</td><td>13:48:41</td><td>10</td><td>FAILED</td></tr>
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
    <tr><td>WaterBrothers</td><td>GetFormSummary</td><td>myfloweb19</td><td>13:48:35</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:21</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:20</td><td>10</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>DisplayJobImage</td><td>myfloweb19</td><td>13:48:19</td><td>11</td><td>FAILED</td></tr>
    <tr><td>WaterBrothers</td><td>SYSListJobReportImages</td><td>myfloweb19</td><td>13:48:20</td><td>11</td><td>FAILED</td></tr>
    <tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB3</td><td>09:05:24</td><td>0</td><td>FAIL</td></tr>
    <tr><td>ProPest</td><td>GetJobs</td><td>WEB3</td><td>09:05:30</td><td>0</td><td>FAIL</td></tr>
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
      ['WaterBrothers', 'ProPest'],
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
      ['WaterBrothers', 'ProPest'],
    );
    expect(teams2.sent.length, 1);
    final body2 =
        (((teams2.sent.single.$2['attachments'] as List).single as Map)['content']
            as Map)['body'] as List;
    final factSets2 = body2.where((b) => (b as Map)['type'] == 'FactSet').toList();
    expect(factSets2.length, 1);
    final facts2 = ((factSets2.single as Map)['facts'] as List).cast<Map>();
    expect(facts2.any((f) => f['title'] == 'App' && f['value'] == 'WaterBrothers'), isTrue);
  });
}
