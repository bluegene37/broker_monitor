/// One row from a watched table on the broker monitor page.
class BrokerRow {
  const BrokerRow({
    required this.tableIndex,
    required this.tableTitle,
    required this.app,
    required this.program,
    required this.server,
    required this.time,
    required this.elapse,
    required this.status,
    // Gene - Nov, 19, 2026: Added occurrences count so duplicate rows from the same poll contribute to per-App repeat thresholds.
    this.occurrences = 1,
  });

  final int tableIndex;
  final String tableTitle;
  final String app;
  final String program;
  final String server;
  final String time;

  /// Null when the cell held no number.
  final int? elapse;
  final String status;

  // Gene - Nov, 19, 2026: Number of identical (tableIndex, app, program, server) rows seen during the same poll.
  final int occurrences;

  /// Identity used to decide whether two polls saw the same broker.
  String get key => '$tableIndex|$app|$program|$server';

  /*
  // Gene - Nov, 19, 2026: Added copyWith for updating occurrence counts when deduplicating rows during parsing.
  BrokerRow copyWith({int? occurrences}) => BrokerRow(
        tableIndex: tableIndex,
        tableTitle: tableTitle,
        app: app,
        program: program,
        server: server,
        time: time,
        elapse: elapse,
        status: status,
        occurrences: occurrences ?? this.occurrences,
      );
  */
  // Gene - Nov, 25, 2026: Expanded copyWith to also update time, elapse, and status when merging duplicate Long Request rows.
  BrokerRow copyWith({
    String? time,
    int? elapse,
    String? status,
    int? occurrences,
  }) =>
      BrokerRow(
        tableIndex: tableIndex,
        tableTitle: tableTitle,
        app: app,
        program: program,
        server: server,
        time: time ?? this.time,
        elapse: elapse ?? this.elapse,
        status: status ?? this.status,
        occurrences: occurrences ?? this.occurrences,
      );

  Map<String, Object?> toJson() => {
        'tableIndex': tableIndex,
        'tableTitle': tableTitle,
        'app': app,
        'program': program,
        'server': server,
        'time': time,
        'elapse': elapse,
        'status': status,
        // Gene - Nov, 19, 2026: Persist row occurrences count in serialized AlertState.
        'occurrences': occurrences,
      };

  static BrokerRow fromJson(Map<String, Object?> json) => BrokerRow(
        tableIndex: json['tableIndex'] as int? ?? 0,
        tableTitle: json['tableTitle'] as String? ?? '',
        app: json['app'] as String? ?? '',
        program: json['program'] as String? ?? '',
        server: json['server'] as String? ?? '',
        time: json['time'] as String? ?? '',
        elapse: json['elapse'] as int?,
        status: json['status'] as String? ?? '',
        // Gene - Nov, 19, 2026: Restore occurrences count (defaulting to 1 for older saved AlertState entries).
        occurrences: (json['occurrences'] as int?) ?? 1,
      );

  @override
  String toString() =>
      '$program on $server (app $app, elapse ${elapse ?? '?'}, $status)';
}
