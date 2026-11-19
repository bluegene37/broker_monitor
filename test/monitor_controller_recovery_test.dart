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
}
