import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/broker_row.dart';
import '../monitor_controller.dart';
import '../rules/rule.dart';
import '../rules/rule_evaluator.dart';
import 'client_monitor_view.dart';
import 'rules_page.dart';
import 'settings_dialog.dart';

class HomePage extends StatefulWidget {
  const HomePage({required this.controller, super.key});

  final MonitorController controller;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  MonitorController get c => widget.controller;

  Future<void> _preview() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Choose a saved copy of the monitor page',
      type: FileType.custom,
      allowedExtensions: const ['html', 'htm', 'txt'],
    );
    if (picked.isEmpty) return;
    final path = picked.first.path;
    if (path == null) return;
    final html = await File(path).readAsString();
    c.loadPreview(path.split(Platform.pathSeparator).last, html);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final failing = c.failingRows;
        final clientFailingCount = c.clientMonitor.downCount;
        final hasAlert = failing.isNotEmpty || clientFailingCount > 0;
        final scheme = Theme.of(context).colorScheme;
        final previewRows = c.previewRows;

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: AppBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      'assets/app_icon.png',
                      width: 24,
                      height: 24,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.monitor_heart_outlined, size: 24),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text('Broker Monitor'),
                ],
              ),
              backgroundColor: hasAlert ? scheme.errorContainer : null,
              bottom: TabBar(
                tabs: [
                  Tab(
                    icon: Badge(
                      isLabelVisible: failing.isNotEmpty,
                      label: Text('${failing.length}'),
                      child: const Icon(Icons.table_chart_outlined),
                    ),
                    text: 'Broker Tables',
                  ),
                  Tab(
                    icon: Badge(
                      isLabelVisible: clientFailingCount > 0,
                      label: Text('$clientFailingCount'),
                      child: const Icon(Icons.language),
                    ),
                    text: 'Client URLs',
                  ),
                ],
              ),
              actions: [
                if (c.alarmActive)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                      ),
                      onPressed: c.acknowledgeAlarm,
                      icon: const Icon(Icons.notifications_off_outlined),
                      label: const Text('Acknowledge alarm'),
                    ),
                  ),
                IconButton(
                  tooltip: 'Poll now',
                  onPressed: c.polling ? null : c.pollNow,
                  icon: c.polling
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                ),
                IconButton(
                  tooltip: 'Preview a saved HTML file',
                  onPressed: _preview,
                  icon: const Icon(Icons.file_open_outlined),
                ),
                IconButton(
                  tooltip: 'Rules',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => RulesPage(controller: c)),
                  ),
                  icon: const Icon(Icons.rule),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => SettingsDialog(controller: c),
                  ),
                  icon: const Icon(Icons.settings_outlined),
                ),
                IconButton(
                  tooltip: 'About Broker Monitor',
                  onPressed: () => showAboutDialog(
                    context: context,
                    applicationName: 'Broker Monitor',
                    applicationVersion: '1.0.0+1',
                    applicationIcon: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/app_icon.png',
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.monitor_heart_outlined, size: 48),
                      ),
                    ),
                    applicationLegalese: '© 2026 local.enets',
                    children: const [
                      SizedBox(height: 12),
                      Text(
                        'Watches UniPaaS broker monitor pages and client endpoints, evaluating alert rules and raising alarms.',
                      ),
                    ],
                  ),
                  icon: const Icon(Icons.info_outline),
                ),
              ],
            ),
            body: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: scheme.outlineVariant),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: _StatusLine(controller: c),
                            ),
                            const SizedBox(width: 12),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  c.settings.brokerCheckEnabled ? 'Checking ON' : 'Checking OFF',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: c.settings.brokerCheckEnabled ? scheme.primary : scheme.outline,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Switch.adaptive(
                                  value: c.settings.brokerCheckEnabled,
                                  onChanged: (val) => c.setBrokerCheckEnabled(val),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (c.invalidRules.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Card(
                        color: scheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            '${c.invalidRules.length} rule(s) are invalid and being skipped: '
                            '${c.invalidRules.keys.map((id) => c.rules.firstWhere((r) => r.id == id).name).join(', ')}. '
                            'Open Rules to fix them.',
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _Section(
                      title: failing.isEmpty
                          ? 'No failing brokers'
                          : '${failing.length} failing broker(s) - restart needed',
                      color: failing.isEmpty ? scheme.primary : scheme.error,
                      child: failing.isEmpty
                          ? const Text('No rows match an alert rule.')
                          : _RowsTable(rows: failing, matches: c.matches),
                    ),
                    const SizedBox(height: 16),
                    if (previewRows != null)
                      _Section(
                        title: 'Preview of ${c.previewName} (${previewRows.length} rows)',
                        color: scheme.tertiary,
                        trailing: TextButton(
                          onPressed: c.closePreview,
                          child: const Text('Close preview'),
                        ),
                        child: previewRows.isEmpty
                            ? const Text('No rows parsed. Check the page scope in Settings.')
                            : _RowsTable(
                                rows: previewRows,
                                matches: RuleEvaluator(c.rules).evaluate(previewRows),
                              ),
                      ),
                    ExpansionTile(
                      title: Text('All watched rows (${c.allRows.length})'),
                      children: [
                        if (c.allRows.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Nothing parsed yet.'),
                          )
                        else
                          _RowsTable(rows: c.allRows, matches: c.matches),
                      ],
                    ),
                    ExpansionTile(
                      title: const Text('Activity log'),
                      children: [
                        for (final line in c.log.take(50))
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                line,
                                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                ClientMonitorView(controller: c.clientMonitor),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller});

  final MonitorController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;

    if (!c.settings.brokerCheckEnabled) {
      return Row(
        children: [
          Icon(Icons.pause_circle_outline, color: scheme.outline),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Broker checking is turned off (paused)',
              style: TextStyle(
                color: scheme.outline,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      );
    }

    final ok = c.lastError == null && c.lastSuccess != null;
    final warning = c.warning;
    final icon = c.polling
        ? Icons.sync
        : ok
            ? Icons.check_circle
            : Icons.error_outline;
    final color = c.polling
        ? scheme.primary
        : ok
            ? (warning == null ? Colors.green : Colors.orange)
            : scheme.error;
    final text = c.polling
        ? 'Polling ${c.settings.monitorUrl} ...'
        : c.lastSuccess == null
            ? 'No successful poll yet${c.lastError == null ? '' : ': ${c.lastError}'}'
            : ok
                ? 'Last poll ${_ago(c.lastSuccess!)}, next in up to ${c.settings.pollIntervalSeconds}s'
                    '${warning == null ? '' : ' - $warning'}'
                : 'Unreachable ${c.consecutiveFailures}x since ${_ago(c.lastSuccess!)}: ${c.lastError}';
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return '${d.inSeconds}s ago';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    return '${d.inHours}h ${d.inMinutes % 60}m ago';
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.color,
    required this.child,
    this.trailing,
  });

  final String title;
  final Color color;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: color, fontWeight: FontWeight.bold),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _RowsTable extends StatelessWidget {
  const _RowsTable({required this.rows, required this.matches});

  final List<BrokerRow> rows;
  final List<RuleMatch> matches;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final byRow = <String, List<Rule>>{};
    for (final m in matches) {
      byRow.putIfAbsent(m.row.key, () => []).add(m.rule);
    }
    Color? rowColor(List<Rule>? rules) {
      if (rules == null || rules.isEmpty) return null;
      final worst = rules.map((r) => r.severity.index).reduce((a, b) => a < b ? a : b);
      return switch (Severity.values[worst]) {
        Severity.critical => scheme.errorContainer,
        Severity.warning => scheme.tertiaryContainer,
        Severity.info => scheme.secondaryContainer,
      };
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 20,
        headingRowHeight: 36,
        dataRowMinHeight: 32,
        dataRowMaxHeight: 36,
        columns: const [
          DataColumn(label: Text('Rule')),
          DataColumn(label: Text('Table')),
          DataColumn(label: Text('App')),
          DataColumn(label: Text('Program')),
          DataColumn(label: Text('Server')),
          DataColumn(label: Text('Time')),
          DataColumn(label: Text('Elapse'), numeric: true),
          DataColumn(label: Text('Status')),
        ],
        rows: [
          for (final r in rows)
            DataRow(
              color: WidgetStatePropertyAll(rowColor(byRow[r.key])),
              cells: [
                DataCell(Text(byRow[r.key]?.map((x) => x.name).join(', ') ?? '')),
                DataCell(Text(r.tableTitle)),
                DataCell(Text(r.app)),
                DataCell(Text(r.program)),
                DataCell(Text(r.server)),
                DataCell(Text(r.time)),
                DataCell(Text('${r.elapse ?? '?'}')),
                DataCell(Text(r.status)),
              ],
            ),
        ],
      ),
    );
  }
}
