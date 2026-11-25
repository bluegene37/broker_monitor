// Gene - Nov, 13, 2026: Imported dart:convert to parse WebBrokerMonitorV2 JSON API responses in addition to HTML tables.
import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../models/broker_row.dart';

/// Extracts broker rows from the monitor page HTML.
///
/// Every `<table>` is examined. A table is used when its header row has a
/// cell containing "ela" (matches "Ela." and "Elapse") and its heading text
/// contains one of the entries in [tableTitleFilter]. Column positions are
/// found by header text, so column order on the page does not matter.
class BrokerPageParser {
  const BrokerPageParser({
    this.tableTitleFilter = defaultTableTitleFilter,
    this.tableIndexes = const <int>{},
  });

  /*
  /// The two tables the team acts on. "In Progress Requests" also has an
  /// elapse column and must never be read.
  static const defaultTableTitleFilter =
      'Last hour Failed requests, Last hour Failed App In Use requests';
  */
  // Gene - Nov, 25, 2026: Include Long Requests (>10 secs) in default watched tables while keeping In Progress Requests excluded.
  /// The three tables the team acts on: the two Failed tables plus Long
  /// Requests. "In Progress Requests" also has an elapse column and must never
  /// be read.
  static const legacyTwoTableTitleFilter =
      'Last hour Failed requests, Last hour Failed App In Use requests';
  static const defaultTableTitleFilter =
      'Last hour Failed requests, Last hour Failed App In Use requests, Long Requests';

  /// Comma-separated, case-insensitive substrings; a table qualifies when
  /// its heading contains any of them. Empty = every table with elapse.
  final String tableTitleFilter;
  final Set<int> tableIndexes;

  /// Splits [text] into trimmed, lower-cased, non-empty filter entries.
  static List<String> splitFilters(String text) => text
      .split(RegExp(r'[,\n]'))
      .map((f) => f.trim().toLowerCase())
      .where((f) => f.isNotEmpty)
      .toList();

  static final _number = RegExp(r'-?\d+');

  // Gene - Nov, 13, 2026: Ordered table definitions matching WebBrokerMonitorV2 /api/values/BrokerRequests/ JSON keys.
  static const List<({String key, String title})> _v2JsonTables = [
    (key: 'inUse', title: 'Last hour Failed App In Use requests'),
    (key: 'failed', title: 'Last hour Failed requests'),
    (key: 'inProgress', title: 'In Progress Requests'),
    (key: 'long', title: 'Long Requests (>10 secs)'),
    (key: 'autoBatch', title: 'Auto Batch Requests'),
    (key: 'latest', title: 'Latest Requests'),
  ];

  // Gene - Nov, 13, 2026: Detects client-rendered WebBrokerMonitorV2 HTML shells whose table rows are loaded from /api/values/BrokerRequests/.
  static bool looksLikeWebBrokerMonitorV2Shell(String body) {
    final trimmed = body.trimLeft();
    if (trimmed.startsWith('{')) return false;
    /*
    return body.contains('MainTableAppInUse') ||
        body.contains('MainTableFailed') ||
        body.contains('WebBrokerMonitorV2');
    */
    // Gene - Nov, 25, 2026: Also recognize MainTableLong when detecting WebBrokerMonitorV2 HTML shells.
    return body.contains('MainTableAppInUse') ||
        body.contains('MainTableFailed') ||
        body.contains('MainTableLong') ||
        body.contains('WebBrokerMonitorV2');
  }

  /*
  List<BrokerRow> parse(String html) {
  */
  /*
  List<BrokerRow> parse(String body) {
    if (body.trimLeft().startsWith('{')) {
      final jsonRows = _tryParseV2Json(body);
      if (jsonRows != null) return jsonRows;
    }
    final html = body;
    final document = html_parser.parse(html);
    final tables = document.querySelectorAll('table');
    final rows = <BrokerRow>[];
    final seen = <String>{};
    final filters = splitFilters(tableTitleFilter);

    for (var i = 0; i < tables.length; i++) {
      if (tableIndexes.isNotEmpty && !tableIndexes.contains(i)) continue;
      final table = tables[i];
      final title = titleFor(table, i);
      final lower = title.toLowerCase();
      if (filters.isNotEmpty && !filters.any(lower.contains)) continue;

      final trs = _ownRows(table);
      if (trs.isEmpty) continue;

      final headerIndex = trs.indexWhere((tr) => tr.querySelector('th') != null);
      final headerRow = trs[headerIndex < 0 ? 0 : headerIndex];
      final headers = _cells(headerRow).map(_norm).toList();
      final columns = _Columns.from(headers);
      if (columns.elapse == null) continue;

      for (var r = 0; r < trs.length; r++) {
        if (r == (headerIndex < 0 ? 0 : headerIndex)) continue;
        final cells = _cells(trs[r]).map(_text).toList();
        if (cells.length <= columns.elapse!) continue;
        final row = BrokerRow(
          tableIndex: i,
          tableTitle: title,
          app: _at(cells, columns.app),
          program: _at(cells, columns.program),
          server: _at(cells, columns.server),
          time: _at(cells, columns.time),
          elapse: _parseInt(cells[columns.elapse!]),
          status: _at(cells, columns.status),
        );
        if (row.program.isEmpty && row.server.isEmpty && row.elapse == null) {
          continue;
        }
        if (seen.add(row.key)) rows.add(row);
      }
    }
    return rows;
  }
  */
  // Gene - Nov, 13, 2026: Added parseDetailed so callers know whether matching tables existed even when empty (e.g. 0 failed requests in WebBrokerMonitorV2).
  List<BrokerRow> parse(String body) => parseDetailed(body).rows;

  ({List<BrokerRow> rows, bool hasMatchingTables}) parseDetailed(String body) {
    if (body.trimLeft().startsWith('{')) {
      final jsonResult = _tryParseV2Json(body);
      if (jsonResult != null) return jsonResult;
    }
    final html = body;
    final document = html_parser.parse(html);
    final tables = document.querySelectorAll('table');
    final rows = <BrokerRow>[];
    /*
    final seen = <String>{};
    */
    // Gene - Nov, 19, 2026: Track first row index per key in HTML tables so duplicate rows increment occurrences.
    final indexByKey = <String, int>{};
    final filters = splitFilters(tableTitleFilter);
    var hasMatchingTables = false;

    for (var i = 0; i < tables.length; i++) {
      if (tableIndexes.isNotEmpty && !tableIndexes.contains(i)) continue;
      final table = tables[i];
      final title = titleFor(table, i);
      final lower = title.toLowerCase();
      if (filters.isNotEmpty && !filters.any(lower.contains)) continue;

      final trs = _ownRows(table);
      if (trs.isEmpty) continue;

      final headerIndex = trs.indexWhere((tr) => tr.querySelector('th') != null);
      final headerRow = trs[headerIndex < 0 ? 0 : headerIndex];
      final headers = _cells(headerRow).map(_norm).toList();
      final columns = _Columns.from(headers);
      if (columns.elapse == null) continue;
      hasMatchingTables = true;

      for (var r = 0; r < trs.length; r++) {
        if (r == (headerIndex < 0 ? 0 : headerIndex)) continue;
        final cells = _cells(trs[r]).map(_text).toList();
        if (cells.length <= columns.elapse!) continue;
        final row = BrokerRow(
          tableIndex: i,
          tableTitle: title,
          app: _at(cells, columns.app),
          program: _at(cells, columns.program),
          server: _at(cells, columns.server),
          time: _at(cells, columns.time),
          elapse: _parseInt(cells[columns.elapse!]),
          status: _at(cells, columns.status),
        );
        if (row.program.isEmpty && row.server.isEmpty && row.elapse == null) {
          continue;
        }
        /*
        if (seen.add(row.key)) rows.add(row);
        */
        // Gene - Nov, 19, 2026: Deduplicate HTML rows while counting repeated occurrences.
        final existingIndex = indexByKey[row.key];
        if (existingIndex == null) {
          indexByKey[row.key] = rows.length;
          rows.add(row);
        } else {
          final existing = rows[existingIndex];
          /*
          rows[existingIndex] = existing.copyWith(
            occurrences: existing.occurrences + 1,
          );
          */
          // Gene - Nov, 25, 2026: Merge duplicate rows via _mergeDuplicate so Long Request rows preserve the highest elapse.
          rows[existingIndex] = _mergeDuplicate(existing, row);
        }
      }
    }
    return (rows: rows, hasMatchingTables: hasMatchingTables);
  }

  /// Human-readable heading for a table: its caption, else the nearest
  /// preceding heading-like element, else "Table N".
  static String titleFor(Element table, int index) {
    final caption = table.querySelector('caption');
    if (caption != null && _text(caption).isNotEmpty) return _text(caption);

    Element? node = table;
    for (var depth = 0; depth < 4 && node != null; depth++) {
      var sibling = node.previousElementSibling;
      while (sibling != null) {
        if (sibling.querySelector('table') == null) {
          final text = _text(sibling);
          /*
          if (text.isNotEmpty && text.length <= 80) return text;
          */
          // Gene - Nov, 13, 2026: Skip "Count: N" metadata headings (used in WebBrokerMonitorV2) so the actual section title above it is picked up.
          if (text.isNotEmpty &&
              text.length <= 80 &&
              !_countLabelPattern.hasMatch(text)) {
            return text;
          }
        }
        sibling = sibling.previousElementSibling;
      }
      node = node.parent;
    }
    return 'Table ${index + 1}';
  }

  static final _countLabelPattern = RegExp(r'^count\s*:', caseSensitive: false);

  // Gene - Nov, 13, 2026: Parses WebBrokerMonitorV2 /api/values/BrokerRequests/ JSON payloads using the same tableTitleFilter, tableIndexes, and deduplication rules as HTML parsing.
  ({List<BrokerRow> rows, bool hasMatchingTables})? _tryParseV2Json(String jsonText) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      return null;
    }
    if (decoded is! Map) return null;
    final map = decoded;
    final hasAnyV2Key = _v2JsonTables.any((t) => map.containsKey(t.key));
    if (!hasAnyV2Key) return null;

    final rows = <BrokerRow>[];
    /*
    final seen = <String>{};
    */
    // Gene - Nov, 19, 2026: Track first row index per key in WebBrokerMonitorV2 JSON payloads to preserve repeated row counts.
    final indexByKey = <String, int>{};
    final filters = splitFilters(tableTitleFilter);
    var hasMatchingTables = false;

    for (var i = 0; i < _v2JsonTables.length; i++) {
      if (tableIndexes.isNotEmpty && !tableIndexes.contains(i)) continue;
      final spec = _v2JsonTables[i];
      final lower = spec.title.toLowerCase();
      if (filters.isNotEmpty && !filters.any(lower.contains)) continue;

      final rawList = map[spec.key];
      if (rawList is! List) continue;
      hasMatchingTables = true;

      for (final entry in rawList) {
        if (entry is! Map) continue;
        final rawSubmitted = (entry['rqsSubmitted'] ?? '').toString().trim();
        final tIndex = rawSubmitted.indexOf('T');
        final time = tIndex >= 0
            ? rawSubmitted.substring(tIndex + 1)
            : rawSubmitted;
        final rawElapse = entry['rqsElapsedTime'];
        final int? elapse = switch (rawElapse) {
          final int v => v,
          final num v => v.toInt(),
          final String s => _parseInt(s),
          _ => null,
        };
        final row = BrokerRow(
          tableIndex: i,
          tableTitle: spec.title,
          app: (entry['rqsAppName'] ?? '').toString().trim(),
          program: (entry['rqsProgName'] ?? '').toString().trim(),
          server: (entry['rqsServer'] ?? '').toString().trim(),
          time: time,
          elapse: elapse,
          status: (entry['rqsStatus'] ?? '').toString().trim(),
        );
        if (row.program.isEmpty && row.server.isEmpty && row.elapse == null) {
          continue;
        }
        /*
        if (seen.add(row.key)) rows.add(row);
        */
        // Gene - Nov, 19, 2026: Deduplicate WebBrokerMonitorV2 JSON rows while counting repeated occurrences.
        final existingIndex = indexByKey[row.key];
        if (existingIndex == null) {
          indexByKey[row.key] = rows.length;
          rows.add(row);
        } else {
          final existing = rows[existingIndex];
          /*
          rows[existingIndex] = existing.copyWith(
            occurrences: existing.occurrences + 1,
          );
          */
          // Gene - Nov, 25, 2026: Merge duplicate JSON rows via _mergeDuplicate so Long Request rows preserve the highest elapse.
          rows[existingIndex] = _mergeDuplicate(existing, row);
        }
      }
    }
    return (rows: rows, hasMatchingTables: hasMatchingTables);
  }

  // Gene - Nov, 25, 2026: Increment occurrences on duplicate rows and keep the highest elapse (with matching time/status) for Long Requests tables.
  static BrokerRow _mergeDuplicate(BrokerRow existing, BrokerRow incoming) {
    final nextOccurrences = existing.occurrences + 1;
    if (existing.tableTitle.toLowerCase().contains('long') &&
        incoming.elapse != null &&
        (existing.elapse == null || incoming.elapse! > existing.elapse!)) {
      return existing.copyWith(
        time: incoming.time,
        elapse: incoming.elapse,
        status: incoming.status,
        occurrences: nextOccurrences,
      );
    }
    return existing.copyWith(occurrences: nextOccurrences);
  }

  static List<Element> _ownRows(Element table) => table
      .querySelectorAll('tr')
      .where((tr) => _closestTable(tr) == table)
      .toList();

  static Element? _closestTable(Element e) {
    var p = e.parent;
    while (p != null) {
      if (p.localName == 'table') return p;
      p = p.parent;
    }
    return null;
  }

  static List<Element> _cells(Element tr) =>
      tr.children.where((c) => c.localName == 'td' || c.localName == 'th').toList();

  static String _text(Element e) => e.text.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _norm(Element e) =>
      _text(e).toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

  static String _at(List<String> cells, int? index) =>
      index == null || index >= cells.length ? '' : cells[index];

  static int? _parseInt(String text) {
    final m = _number.firstMatch(text);
    return m == null ? null : int.tryParse(m.group(0)!);
  }
}

class _Columns {
  _Columns({
    this.app,
    this.program,
    this.server,
    this.time,
    this.elapse,
    this.status,
  });

  final int? app;
  final int? program;
  final int? server;
  final int? time;
  final int? elapse;
  final int? status;

  static _Columns from(List<String> headers) {
    int? find(List<String> keys) {
      for (final key in keys) {
        final i = headers.indexWhere((h) => h.contains(key));
        if (i >= 0) return i;
      }
      return null;
    }

    return _Columns(
      app: find(['app']),
      program: find(['prog']),
      server: find(['server']),
      time: find(['time']),
      elapse: find(['ela']),
      status: find(['status']),
    );
  }
}
