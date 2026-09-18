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
  });
}
