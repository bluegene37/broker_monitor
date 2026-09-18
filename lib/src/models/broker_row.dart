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

  /// Identity used to decide whether two polls saw the same broker.
  String get key => '$tableIndex|$app|$program|$server';

  Map<String, Object?> toJson() => {
        'tableIndex': tableIndex,
        'tableTitle': tableTitle,
        'app': app,
        'program': program,
        'server': server,
        'time': time,
        'elapse': elapse,
        'status': status,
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
      );

  @override
  String toString() =>
      '$program on $server (app $app, elapse ${elapse ?? '?'}, $status)';
}
