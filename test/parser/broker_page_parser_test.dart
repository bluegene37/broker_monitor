import 'package:broker_monitor/src/parser/broker_page_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const samplePage = '''
<html><body>
<div class="col">
  <h3>Last hour Failed requests</h3>
  <table class="table">
    <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr></thead>
    <tbody>
      <tr><td><button>ProPest <span class="caret"></span></button></td><td>SaveJobPortal</td><td>WEB2</td><td>13:08:54</td><td>0</td><td>FAIL</td></tr>
      <tr><td><button>TagTeam</button></td><td>WebDashboardMain2</td><td>WEB18</td><td>12:44:04</td><td>5</td><td>FAIL</td></tr>
      <tr><td><button>ProPest</button></td><td>SaveJobPortal</td><td>WEB2</td><td>13:08:54</td><td>0</td><td>FAIL</td></tr>
    </tbody>
  </table>
  <h3>Last hour Failed App In Use requests</h3>
  <table>
    <tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr>
    <tr><td>Somerville</td><td>DisplayJobImage</td><td></td><td>12:55:38</td><td>10</td><td>FAIL</td></tr>
    <tr><td>Acme</td><td>ImportJobs</td><td>WEB7</td><td>12:59:00</td><td>1 s</td><td>FAIL</td></tr>
  </table>
</div>
<div class="col">
  <h3>In Progress Requests</h3>
  <table>
    <tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>Ela.</th><th>Status</th></tr>
    <tr><td>AllState</td><td>GetClientJobs</td><td>WEB15</td><td>13:13:26</td><td>1</td><td>INPR</td></tr>
  </table>
</div>
<div class="col">
  <h3>Auto Batch Requests</h3>
  <table>
    <tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th></tr>
    <tr><td>LPS</td><td>AutoBatchRequesterControl</td><td>BATCH1</td><td>13:10:00</td></tr>
  </table>
</div>
</body></html>
''';

void main() {
  group('BrokerPageParser', () {
    test('by default reads only the two "Last hour Failed" tables', () {
      final rows = const BrokerPageParser().parse(samplePage);
      expect(rows.map((r) => r.tableTitle).toSet(), {
        'Last hour Failed requests',
        'Last hour Failed App In Use requests',
      });
      expect(rows.any((r) => r.program == 'GetClientJobs'), isFalse);
    });

    test('maps columns by header text and parses elapse as a number', () {
      final rows = const BrokerPageParser().parse(samplePage);
      final save = rows.firstWhere((r) => r.program == 'SaveJobPortal');
      expect(save.app, 'ProPest');
      expect(save.server, 'WEB2');
      expect(save.time, '13:08:54');
      expect(save.elapse, 0);
      expect(save.status, 'FAIL');
      expect(save.tableIndex, 0);

      final import = rows.firstWhere((r) => r.program == 'ImportJobs');
      expect(import.elapse, 1, reason: '"1 s" should parse as 1');
    });

    test('drops duplicate rows with the same app, program and server', () {
      final rows = const BrokerPageParser().parse(samplePage);
      expect(rows.where((r) => r.program == 'SaveJobPortal').length, 1);
      expect(rows.length, 4);
      // Gene - Nov, 19, 2026: Verify duplicate HTML rows increment occurrences instead of losing repeat counts.
      final save = rows.firstWhere((r) => r.program == 'SaveJobPortal');
      expect(save.occurrences, 2);
      final tagTeam = rows.firstWhere((r) => r.app == 'TagTeam');
      expect(tagTeam.occurrences, 1);
    });

    test('elapse values parse so rules can compare them', () {
      final rows = const BrokerPageParser().parse(samplePage);
      final low = rows.where((r) => r.elapse != null && r.elapse! <= 1).map((r) => r.program);
      expect(low, unorderedEquals(['SaveJobPortal', 'ImportJobs']));
    });

    test('tableIndexes restricts which tables are read', () {
      final rows = const BrokerPageParser(tableIndexes: {1}).parse(samplePage);
      expect(rows.map((r) => r.tableIndex).toSet(), {1});
      expect(rows.length, 2);
    });

    test('filter is a comma-separated list and any entry may match', () {
      final one = const BrokerPageParser(tableTitleFilter: 'App In Use').parse(samplePage);
      expect(one.map((r) => r.tableTitle).toSet(), {'Last hour Failed App In Use requests'});
      final two = const BrokerPageParser(tableTitleFilter: ' app in use ,IN PROGRESS').parse(samplePage);
      expect(two.map((r) => r.tableTitle).toSet(),
          {'Last hour Failed App In Use requests', 'In Progress Requests'});
      expect(BrokerPageParser.splitFilters(' a, ,B\nc '), ['a', 'b', 'c']);
    });

    test('empty title filter reads every table with an elapse column', () {
      final rows = const BrokerPageParser(tableTitleFilter: '').parse(samplePage);
      expect(rows.any((r) => r.program == 'GetClientJobs'), isTrue);
      expect(rows.any((r) => r.program == 'AutoBatchRequesterControl'), isFalse,
          reason: 'table without an elapse column is skipped');
    });

    test('uses a caption as the title when present', () {
      const html = '''
<table><caption>Failed things</caption>
<tr><th>Prog</th><th>Server</th><th>Elapse</th></tr>
<tr><td>P</td><td>S</td><td>abc</td></tr></table>''';
      final rows = const BrokerPageParser(tableTitleFilter: 'failed').parse(html);
      expect(rows.single.tableTitle, 'Failed things');
      expect(rows.single.elapse, isNull);
    });

    test('returns nothing for a page without tables', () {
      expect(const BrokerPageParser().parse('<html><body>hi</body></html>'), isEmpty);
    });

    // Gene - Nov, 13, 2026: Added tests for WebBrokerMonitorV2 JSON API parsing, empty-table detection, and Count: heading skipping in rendered V2 HTML.
    test('parses WebBrokerMonitorV2 JSON API payload and respects filters', () {
      const jsonPayload = '''
{
  "inUse": [
    {"rqsSubmitted":"2026-11-13T09:34:42","rqsAppName":"Somerville","rqsProgName":"DisplayJobImage","rqsServer":"myfloweb17.myflo.enets.local","rqsStatus":"FAILED","rqsElapsedTime":10,"rqsResponseText":"INF-APP-IN-USE"},
    {"rqsSubmitted":"2026-11-13T09:35:00","rqsAppName":"Somerville","rqsProgName":"DisplayJobImage","rqsServer":"myfloweb17.myflo.enets.local","rqsStatus":"FAILED","rqsElapsedTime":11,"rqsResponseText":"INF-APP-IN-USE"}
  ],
  "failed": [
    {"rqsSubmitted":"2026-11-13T10:01:02","rqsAppName":"ProPest","rqsProgName":"SaveJobPortal","rqsServer":"WEB2","rqsStatus":"FAILED","rqsElapsedTime":0,"rqsResponseText":"ERR"}
  ],
  "inProgress": [
    {"rqsSubmitted":"2026-11-13T10:32:18","rqsAppName":"ETS-EAST","rqsProgName":"WebCompleteJobMob","rqsServer":"myfloweb16","rqsStatus":"IN_PROGRESS","rqsElapsedTime":12,"rqsResponseText":"-OK"}
  ],
  "long": [],
  "autoBatch": [],
  "latest": []
}
''';
      final detailed = const BrokerPageParser().parseDetailed(jsonPayload);
      expect(detailed.hasMatchingTables, isTrue);
      expect(detailed.rows.length, 2);
      expect(detailed.rows.map((r) => r.tableTitle).toSet(), {
        'Last hour Failed App In Use requests',
        'Last hour Failed requests',
      });
      final somerville = detailed.rows.firstWhere((r) => r.app == 'Somerville');
      expect(somerville.program, 'DisplayJobImage');
      expect(somerville.server, 'myfloweb17.myflo.enets.local');
      expect(somerville.time, '09:34:42');
      expect(somerville.elapse, 10);
      expect(somerville.status, 'FAILED');
      expect(somerville.tableIndex, 0);
      // Gene - Nov, 19, 2026: Verify duplicate WebBrokerMonitorV2 JSON rows increment occurrences.
      expect(somerville.occurrences, 2);

      final propest = detailed.rows.firstWhere((r) => r.app == 'ProPest');
      expect(propest.elapse, 0);
      expect(propest.tableIndex, 1);
      expect(propest.occurrences, 1);

      const emptyFailuresJson = '{"inUse":[],"failed":[],"inProgress":[{"rqsAppName":"A","rqsProgName":"B","rqsServer":"S","rqsSubmitted":"2026-11-13T10:00:00","rqsElapsedTime":1,"rqsStatus":"IN_PROGRESS"}]}';
      final emptyDetailed = const BrokerPageParser().parseDetailed(emptyFailuresJson);
      expect(emptyDetailed.hasMatchingTables, isTrue);
      expect(emptyDetailed.rows, isEmpty);
    });

    test('skips Count: subheading in rendered WebBrokerMonitorV2 HTML', () {
      const v2Html = '''
<html><head><title>Home Page - WebBrokerMonitorV2</title></head><body>
<div class="dash-panel">
  <button type="button" class="btn dropright"><h5>LAST HOUR FAILED APP IN USE REQUESTS</h5></button>
  <h6>Count: <span id="CountAppInUse">1</span></h6>
  <div class="collapse show" id="divInUse">
    <table class="table table-danger table-sm" id="MainTableAppInUse">
      <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>ELA</th><th>Status</th></tr></thead>
      <tbody><tr><td>Somerville</td><td>DisplayJobImage</td><td>WEB17</td><td>09:34:42</td><td>10</td><td>FAILED</td></tr></tbody>
    </table>
  </div>
</div>
</body></html>
''';
      final rows = const BrokerPageParser().parse(v2Html);
      expect(rows.length, 1);
      expect(rows.single.tableTitle, 'LAST HOUR FAILED APP IN USE REQUESTS');
      expect(rows.single.app, 'Somerville');
      expect(rows.single.elapse, 10);
    });

    // Gene - Nov, 25, 2026: Verify Long Requests (>10 secs) is read by default across HTML, V2 JSON, shell detection, and max-elapse duplicate merging.
    test('reads Long Requests (>10 secs) by default in V2 HTML while still ignoring In Progress and Auto Batch', () {
      const htmlWithLong = '''
<html><head><title>Home Page - WebBrokerMonitorV2</title></head><body>
<div class="dash-panel">
  <button type="button" class="btn dropright"><h5>LAST HOUR FAILED REQUESTS</h5></button>
  <h6>Count: <span>1</span></h6>
  <table id="MainTableFailed">
    <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>ELA</th><th>Status</th></tr></thead>
    <tbody><tr><td>ProPest</td><td>SaveJobPortal</td><td>WEB2</td><td>13:08:54</td><td>0</td><td>FAILED</td></tr></tbody>
  </table>
  <button type="button" class="btn dropright"><h5>LONG REQUESTS (&gt;10 SECS)</h5></button>
  <h6>Count: <span>2</span></h6>
  <table id="MainTableLong">
    <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>ELA</th><th>Status</th></tr></thead>
    <tbody>
      <tr><td>WaterBrothers</td><td>master</td><td>myfloweb19</td><td>16:40:38</td><td>17</td><td>IN_PROGRESS</td></tr>
      <tr><td>Chips</td><td>DisplayJobImage</td><td>myfloweb18</td><td>15:52:06</td><td>2924</td><td>IN_PROGRESS</td></tr>
    </tbody>
  </table>
  <button type="button" class="btn dropright"><h5>IN PROGRESS REQUESTS</h5></button>
  <h6>Count: <span>1</span></h6>
  <table>
    <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>ELA</th><th>Status</th></tr></thead>
    <tbody><tr><td>AllState</td><td>GetClientJobs</td><td>WEB15</td><td>13:13:26</td><td>1</td><td>IN_PROGRESS</td></tr></tbody>
  </table>
  <button type="button" class="btn dropright"><h5>AUTO BATCH REQUESTS</h5></button>
  <table>
    <thead><tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th></tr></thead>
    <tbody><tr><td>LPS</td><td>AutoBatchRequesterControl</td><td>BATCH1</td><td>13:10:00</td></tr></tbody>
  </table>
</div>
</body></html>
''';
      final rows = const BrokerPageParser().parse(htmlWithLong);
      expect(rows.length, 3);
      expect(rows.map((r) => r.tableTitle).toSet(), {
        'LAST HOUR FAILED REQUESTS',
        'LONG REQUESTS (>10 SECS)',
      });
      expect(rows.any((r) => r.program == 'GetClientJobs'), isFalse);
      expect(rows.any((r) => r.program == 'AutoBatchRequesterControl'), isFalse);

      final chips = rows.firstWhere((r) => r.app == 'Chips');
      expect(chips.program, 'DisplayJobImage');
      expect(chips.server, 'myfloweb18');
      expect(chips.time, '15:52:06');
      expect(chips.elapse, 2924);
      expect(chips.status, 'IN_PROGRESS');

      final waterBrothers = rows.firstWhere((r) => r.app == 'WaterBrothers');
      expect(waterBrothers.elapse, 17);
      expect(waterBrothers.status, 'IN_PROGRESS');
    });

    test('reads WebBrokerMonitorV2 JSON "long" table by default and detects MainTableLong shell', () {
      expect(
        BrokerPageParser.looksLikeWebBrokerMonitorV2Shell('<table id="MainTableLong"></table>'),
        isTrue,
      );

      const jsonWithLong = '''
{
  "inUse": [],
  "failed": [],
  "inProgress": [
    {"rqsSubmitted":"2026-11-25T16:40:00","rqsAppName":"IgnoredApp","rqsProgName":"QuickProg","rqsServer":"WEB1","rqsStatus":"IN_PROGRESS","rqsElapsedTime":1,"rqsResponseText":""}
  ],
  "long": [
    {"rqsSubmitted":"2026-11-25T16:40:38","rqsAppName":"WaterBrothers","rqsProgName":"master","rqsServer":"myfloweb19","rqsStatus":"IN_PROGRESS","rqsElapsedTime":17,"rqsResponseText":""},
    {"rqsSubmitted":"2026-11-25T15:52:06","rqsAppName":"Chips","rqsProgName":"DisplayJobImage","rqsServer":"myfloweb18","rqsStatus":"IN_PROGRESS","rqsElapsedTime":2924,"rqsResponseText":""}
  ],
  "autoBatch": [],
  "latest": []
}
''';
      final detailed = const BrokerPageParser().parseDetailed(jsonWithLong);
      expect(detailed.hasMatchingTables, isTrue);
      expect(detailed.rows.length, 2);
      expect(detailed.rows.any((r) => r.app == 'IgnoredApp'), isFalse);

      final chips = detailed.rows.firstWhere((r) => r.app == 'Chips');
      expect(chips.tableIndex, 3);
      expect(chips.tableTitle, 'Long Requests (>10 secs)');
      expect(chips.elapse, 2924);
      expect(chips.status, 'IN_PROGRESS');
    });

    test('keeps the highest elapse when merging duplicate Long Request rows', () {
      const htmlDupes = '''
<html><body>
<h3>LONG REQUESTS (>10 SECS)</h3>
<table>
  <tr><th>App</th><th>Prog</th><th>Server</th><th>Time</th><th>ELA</th><th>Status</th></tr>
  <tr><td>Chips</td><td>DisplayJobImage</td><td>myfloweb18</td><td>16:40:00</td><td>17</td><td>IN_PROGRESS</td></tr>
  <tr><td>Chips</td><td>DisplayJobImage</td><td>myfloweb18</td><td>15:52:06</td><td>2924</td><td>IN_PROGRESS</td></tr>
  <tr><td>Chips</td><td>DisplayJobImage</td><td>myfloweb18</td><td>16:39:00</td><td>45</td><td>IN_PROGRESS</td></tr>
</table>
</body></html>
''';
      final htmlRows = const BrokerPageParser().parse(htmlDupes);
      expect(htmlRows.length, 1);
      expect(htmlRows.single.elapse, 2924);
      expect(htmlRows.single.time, '15:52:06');
      expect(htmlRows.single.occurrences, 3);

      const jsonDupes = '''
{
  "inUse": [],
  "failed": [],
  "long": [
    {"rqsSubmitted":"2026-11-25T16:40:00","rqsAppName":"Chips","rqsProgName":"DisplayJobImage","rqsServer":"myfloweb18","rqsStatus":"IN_PROGRESS","rqsElapsedTime":17},
    {"rqsSubmitted":"2026-11-25T15:52:06","rqsAppName":"Chips","rqsProgName":"DisplayJobImage","rqsServer":"myfloweb18","rqsStatus":"IN_PROGRESS","rqsElapsedTime":2924}
  ]
}
''';
      final jsonRows = const BrokerPageParser().parse(jsonDupes);
      expect(jsonRows.length, 1);
      expect(jsonRows.single.elapse, 2924);
      expect(jsonRows.single.time, '15:52:06');
      expect(jsonRows.single.occurrences, 2);
    });
  });
}
