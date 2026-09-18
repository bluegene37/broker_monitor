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

  /// The two tables the team acts on. "In Progress Requests" also has an
  /// elapse column and must never be read.
  static const defaultTableTitleFilter =
      'Last hour Failed requests, Last hour Failed App In Use requests';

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

  List<BrokerRow> parse(String html) {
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
          if (text.isNotEmpty && text.length <= 80) return text;
        }
        sibling = sibling.previousElementSibling;
      }
      node = node.parent;
    }
    return 'Table ${index + 1}';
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
