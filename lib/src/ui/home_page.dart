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
import 'ui_components.dart';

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
                    borderRadius: BorderRadius.circular(8),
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
                  onPressed: c.polling ? null : () => c.pollNow(manual: true),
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
                  tooltip: Theme.of(context).brightness == Brightness.dark
                      ? 'Switch to Light mode'
                      : 'Switch to Dark mode',
                  onPressed: () => c.toggleTheme(Theme.of(context).brightness),
                  icon: Icon(
                    Theme.of(context).brightness == Brightness.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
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
                    _EngineStatusBar(controller: c),
                    const SizedBox(height: 14),
                    _DashboardKpiRow(controller: c),
                    if (c.invalidRules.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Card(
                        elevation: 0,
                        color: scheme.errorContainer.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: scheme.error),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${c.invalidRules.length} rule(s) are invalid and being skipped: '
                                  '${c.invalidRules.keys.map((id) => c.rules.firstWhere((r) => r.id == id).name).join(', ')}. '
                                  'Open Rules to fix them.',
                                  style: TextStyle(color: scheme.onErrorContainer),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (failing.isEmpty)
                      _HealthyBrokersBanner()
                    else
                      _Section(
                        title: '${failing.length} failing broker(s) - restart needed',
                        color: scheme.error,
                        child: _RowsTable(rows: failing, matches: c.matches),
                      ),
                    const SizedBox(height: 16),
                    if (previewRows != null) ...[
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
                      const SizedBox(height: 16),
                    ],
                    Card(
                      elevation: 0,
                      clipBehavior: Clip.antiAlias,
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: true,
                          leading: const Icon(Icons.table_chart_outlined, size: 20),
                          title: Row(
                            children: [
                              const Text(
                                'All Watched Rows',
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${c.allRows.length}',
                                  style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                                ),
                              ),
                            ],
                          ),
                          children: [
                            if (c.allRows.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(20),
                                child: Text('No broker rows parsed yet.'),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                                child: _RowsTable(rows: c.allRows, matches: c.matches),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TerminalLogCard(
                      title: 'Broker Activity Log',
                      lines: c.log,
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

/// Top status card with auto-check toggle and target URL status.
class _EngineStatusBar extends StatelessWidget {
  const _EngineStatusBar({required this.controller});

  final MonitorController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;

    final isPaused = !c.settings.brokerCheckEnabled;
    final isOutsideSchedule = c.isOutsideSchedule;
    final isOk = c.lastError == null && c.lastSuccess != null;
    final hasWarning = c.warning != null;

    final statusLabel = isPaused
        ? 'PAUSED'
        : isOutsideSchedule
            ? 'SCHEDULE PAUSED'
            : c.polling
                ? 'POLLING'
                : isOk
                    ? (hasWarning ? 'WARNING' : 'OPERATIONAL')
                    : (c.lastSuccess == null ? 'WAITING' : 'ALERT');

    final statusColor = isPaused
        ? scheme.outline
        : isOutsideSchedule
            ? Colors.amber.shade800
            : c.polling
                ? scheme.primary
                : isOk
                    ? (hasWarning ? Colors.orange : Colors.green)
                    : scheme.error;

    final statusIcon = isPaused
        ? Icons.pause_circle_outline
        : isOutsideSchedule
            ? Icons.schedule_outlined
            : c.polling
                ? Icons.sync
                : isOk
                    ? Icons.check_circle_outline
                    : Icons.error_outline;

    final detailText = isPaused
        ? 'Broker background polling is disabled.'
        : isOutsideSchedule
            ? 'Outside scheduled run hours (${c.settings.scheduleStartTime} - ${c.settings.scheduleEndTime}). Automatic polling is paused.'
            : c.polling
                ? 'Fetching live monitor page from ${c.settings.monitorUrl} ...'
                : c.lastSuccess == null
                    ? 'No successful poll yet${c.lastError == null ? '' : ': ${c.lastError}'}'
                    : isOk
                        ? 'Last poll ${_ago(c.lastSuccess!)}, next in up to ${c.settings.pollIntervalSeconds}s'
                            '${c.warning == null ? '' : ' • ${c.warning}'}'
                        : 'Unreachable ${c.consecutiveFailures}x since ${_ago(c.lastSuccess!)}: ${c.lastError}';

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            StatusBadge(
              label: statusLabel,
              color: statusColor,
              icon: statusIcon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                detailText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  c.settings.brokerCheckEnabled ? 'Auto-check' : 'Disabled',
                  style: TextStyle(
                    fontSize: 12,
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
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return '${d.inSeconds}s ago';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    return '${d.inHours}h ${d.inMinutes % 60}m ago';
  }
}

/// Responsive row of 4 KPI Metric summary cards.
class _DashboardKpiRow extends StatelessWidget {
  const _DashboardKpiRow({required this.controller});

  final MonitorController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;
    final failingCount = c.failingRows.length;
    final clientFailing = c.clientMonitor.downCount;

    final uniqueTables = c.allRows.map((r) => r.tableTitle).toSet().length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;

        final cards = [
          KpiMetricCard(
            title: 'Watched Brokers',
            value: '${c.allRows.length}',
            icon: Icons.dns_outlined,
            accentColor: scheme.primary,
            subtitle: uniqueTables > 0 ? 'Across $uniqueTables table(s)' : 'No active tables',
          ),
          KpiMetricCard(
            title: 'Broker Alerts',
            value: '$failingCount',
            icon: Icons.warning_amber_rounded,
            accentColor: failingCount == 0 ? Colors.green : Colors.red,
            subtitle: failingCount == 0 ? 'All healthy' : 'Restart required',
          ),
          KpiMetricCard(
            title: 'Client URLs',
            value: '${c.clientMonitor.endpoints.length}',
            icon: Icons.language_outlined,
            accentColor: clientFailing == 0 ? Colors.green : Colors.red,
            subtitle: '${c.clientMonitor.upCount} up • $clientFailing down',
          ),
          KpiMetricCard(
            title: 'Poll Interval',
            value: c.settings.brokerCheckEnabled ? '${c.settings.pollIntervalSeconds}s' : 'Paused',
            icon: Icons.timer_outlined,
            accentColor: scheme.secondary,
            subtitle: c.lastSuccess == null ? 'No success yet' : 'Polled ${_ago(c.lastSuccess!)}',
          ),
        ];

        if (isWide) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }

        return Column(
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 12),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: 12),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        );
      },
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return '${d.inSeconds}s ago';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    return '${d.inHours}h ${d.inMinutes % 60}m ago';
  }
}

/// Reassuring card displayed when no broker alert rules are triggered.
class _HealthyBrokersBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: Colors.green.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.green.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_outline, color: Colors.green, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'All Watched Brokers Operational',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'No broker rows currently match an active alert rule.',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const StatusBadge(
              label: 'HEALTHY',
              color: Colors.green,
              icon: Icons.verified_outlined,
            ),
          ],
        ),
      ),
    );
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
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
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
            const SizedBox(height: 12),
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
        Severity.critical => scheme.errorContainer.withValues(alpha: 0.35),
        Severity.warning => scheme.tertiaryContainer.withValues(alpha: 0.35),
        Severity.info => scheme.secondaryContainer.withValues(alpha: 0.35),
      };
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 18,
          headingRowHeight: 40,
          dataRowMinHeight: 36,
          dataRowMaxHeight: 44,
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
                  DataCell(
                    byRow[r.key] != null && byRow[r.key]!.isNotEmpty
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final rule in byRow[r.key]!) ...[
                                StatusBadge(
                                  label: rule.name,
                                  color: switch (rule.severity) {
                                    Severity.critical => Colors.red,
                                    Severity.warning => Colors.orange,
                                    Severity.info => Colors.blue,
                                  },
                                  isPill: false,
                                ),
                                const SizedBox(width: 4),
                              ],
                            ],
                          )
                        : const Text('-'),
                  ),
                  DataCell(
                    Text(
                      r.tableTitle,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  DataCell(TagPill(text: r.app)),
                  DataCell(TagPill(text: r.program)),
                  DataCell(TagPill(text: r.server)),
                  DataCell(
                    Text(
                      r.time,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                  DataCell(
                    Text(
                      '${r.elapse ?? '?'}${r.elapse != null ? 's' : ''}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: (r.elapse != null && r.elapse! <= 1) ? scheme.error : null,
                      ),
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        r.status,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
