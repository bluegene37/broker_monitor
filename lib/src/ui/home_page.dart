import 'dart:io';
// import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
// Gene - Nov, 19, 2026: Imported services, settings, and teams_notifier for copying formatted failing-broker chat messages to clipboard.
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../models/broker_row.dart';
import '../models/settings.dart';
import '../monitor_controller.dart';
import '../notify/teams_notifier.dart';
import '../rules/rule.dart';
import '../rules/rule_evaluator.dart';
import '../update/update_controller.dart';
import 'client_monitor_view.dart';
import 'rules_page.dart';
// Gene - Dec, 8, 2026: import SentTeamsDescriptionsCard for click-to-copy Teams descriptions
import 'sent_teams_descriptions_card.dart';
import 'settings_dialog.dart';
// Gene - Nov, 12, 2026: Imported skeuomorphic hardware console primitives and spatial glass widgets.
import 'skeuomorphic_widgets.dart';
import 'ui_components.dart';
import 'update_check_button.dart';

class HomePage extends StatefulWidget {
  // Gene - Dec, 8, 2026: accept optional UpdateController for manual update checks
  // const HomePage({required this.controller, super.key});
  const HomePage({
    required this.controller,
    this.updateController,
    super.key,
  });

  final MonitorController controller;
  final UpdateController? updateController;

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
    /*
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
          child: Scaffold( ... ),
        );
      },
    );
    */
    // Gene - Nov, 12, 2026: Upgraded HomePage to a skeuomorphic brushed-metal / gunmetal hardware console, hiding the Broker Tables tab and broker-only toolbar actions cleanly when Broker Tables is disabled, and adding live search/filtering to All Watched Rows.
    return ListenableBuilder(
      listenable: Listenable.merge([c, c.clientMonitor]),
      builder: (context, _) {
        final brokerEnabled = c.settings.brokerCheckEnabled;
        final failing = brokerEnabled ? c.failingRows : const <BrokerRow>[];
        final clientFailingCount = c.clientMonitor.downCount;
        // final hasAlert = failing.isNotEmpty || clientFailingCount > 0;
        // Gene - Dec, 9, 2026: include active broker URL unreachable alerts in top-level alert state
        final brokerUrlAlert =
            brokerEnabled && c.isBrokerUrlUnreachableAlertActive;
        final hasAlert =
            failing.isNotEmpty || clientFailingCount > 0 || brokerUrlAlert;
        final scheme = Theme.of(context).colorScheme;
        /*
        final p = SkeuoPalette.of(context);
        */
        // Gene - Nov, 30, 2026: Standardized HomePage theme lookup on NeumorphicPalette.
        final np = NeumorphicPalette.of(context);
        final previewRows = c.previewRows;

        /*
        final appBar = AppBar(
          flexibleSpace: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: hasAlert
                    ? [p.panelAlertTop, p.panelAlertBottom]
                    : [p.headerTop, p.headerBottom],
              ),
              border: Border(
                top: BorderSide(
                  color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.35 : 0.9),
                  width: 1,
                ),
                bottom: BorderSide(color: p.borderDark, width: 1.2),
              ),
            ),
          ),
          backgroundColor: Colors.transparent,
        */
        /*
        // Gene - Nov, 12, 2026: Upgraded AppBar to a floating visionOS frosted glass header with BackdropFilter blur, top specular light rim, and translucent glass styling.
        final appBar = AppBar(
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20.0, sigmaY: 20.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: hasAlert
                        ? [p.panelAlertTop, p.panelAlertBottom]
                        : [p.headerTop, p.headerBottom],
                  ),
                  border: Border(
                    top: BorderSide(
                      color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.35 : 0.9),
                      width: 1,
                    ),
                    bottom: BorderSide(color: p.borderDark, width: 1.0),
                  ),
                ),
              ),
            ),
          ),
          backgroundColor: Colors.transparent,
        */
        /*
        // Gene - Nov, 12, 2026: Updated AppBar to a Neumorphic extruded soft-clay top header with subtle convex gradient and soft bottom shadow.
        final np = NeumorphicPalette.of(context);
        final appBar = AppBar(
          flexibleSpace: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: hasAlert
                    ? [np.alertConvexTopLeft, np.alertConvexBottomRight]
                    : [np.convexTopLeft, np.convexBottomRight],
              ),
              border: Border(
                top: BorderSide(
                  color: np.lightShadow.withValues(alpha: np.isDark ? 0.65 : 0.95),
                  width: 1.0,
                ),
                bottom: BorderSide(color: np.darkShadow.withValues(alpha: 0.7), width: 1.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: np.darkShadow.withValues(alpha: np.isDark ? 0.6 : 0.45),
                  offset: const Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          backgroundColor: Colors.transparent,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: p.wellBg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: p.borderDark),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6.5),
                  child: Image.asset(
                    'assets/app_icon.png',
                    width: 24,
                    height: 24,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.monitor_heart_outlined, size: 24),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              /*
              const Text('Broker Monitor'),
              */
              // Gene - Nov, 12, 2026: Wrapped AppBar title in Flexible with ellipsis so narrow desktop/test viewports (e.g. 800px) never overflow horizontally alongside console toolbar controls.
              const Flexible(
                child: Text(
                  'Broker Monitor',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              SkeuoLed(
                size: 9,
                color: hasAlert
                    ? const Color(0xFFEF4444)
                    : (!c.internetConnected || !c.clientMonitor.internetConnected)
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFF10B981),
              ),
            ],
          ),
        */
        // Gene - Nov, 30, 2026: Styled AppBar icon socket and status LED using NeumorphicPalette carved well and battery colors.
        final appBar = AppBar(
          flexibleSpace: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: hasAlert
                    ? [np.alertConvexTopLeft, np.alertConvexBottomRight]
                    : [np.convexTopLeft, np.convexBottomRight],
              ),
              border: Border(
                top: BorderSide(
                  color: np.lightShadow.withValues(alpha: np.isDark ? 0.65 : 0.95),
                  width: 1.0,
                ),
                bottom: BorderSide(color: np.darkShadow.withValues(alpha: 0.7), width: 1.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: np.darkShadow.withValues(alpha: np.isDark ? 0.6 : 0.45),
                  offset: const Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          backgroundColor: Colors.transparent,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [np.concaveTopLeft, np.concaveBottomRight],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: np.shadowDark.withValues(alpha: np.isDark ? 0.85 : 0.65),
                    width: 0.9,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: np.shadowLight.withValues(alpha: np.isDark ? 0.35 : 0.85),
                      offset: const Offset(1, 1),
                      blurRadius: 1,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.asset(
                    'assets/app_icon.png',
                    width: 24,
                    height: 24,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.monitor_heart_outlined, size: 24),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Gene - Nov, 12, 2026: Wrapped AppBar title in Flexible with ellipsis so narrow desktop/test viewports (e.g. 800px) never overflow horizontally alongside console toolbar controls.
              const Flexible(
                child: Text(
                  'Broker Monitor',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              SkeuoLed(
                size: 9,
                color: hasAlert
                    ? np.accentRose
                    : (!c.internetConnected || !c.clientMonitor.internetConnected)
                        ? np.accentAmber
                        : np.accentEmerald,
              ),
            ],
          ),
          bottom: brokerEnabled
              ? TabBar(
                  tabs: [
                    Tab(
                      icon: Badge(
                        // isLabelVisible: failing.isNotEmpty,
                        // label: Text('${failing.length}'),
                        // Gene - Dec, 9, 2026: badge Broker Tables tab during active broker URL unreachable alerts
                        isLabelVisible: failing.isNotEmpty || brokerUrlAlert,
                        label: Text(
                          failing.isNotEmpty ? '${failing.length}' : '!',
                        ),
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
                )
              : null,
          actions: [
            if (c.alarmActive)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: SkeuoButton(
                  compact: true,
                  tone: SkeuoButtonTone.danger,
                  onPressed: c.acknowledgeAlarm,
                  icon: const Icon(Icons.notifications_off_outlined),
                  label: 'Acknowledge alarm',
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: SkeuoToggleSwitch(
                key: const ValueKey('top_broker_tables_toggle'),
                label: 'Broker Tables',
                tooltip: brokerEnabled
                    ? 'Disable Broker Tables module'
                    : 'Enable Broker Tables module',
                value: brokerEnabled,
                onChanged: (val) => c.setBrokerCheckEnabled(val),
              ),
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: SkeuoButton(
                compact: true,
                tooltip: 'Poll now',
                onPressed: c.isRefreshing ? null : c.refreshAll,
                icon: c.isRefreshing
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
            ),
            if (brokerEnabled) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SkeuoButton(
                  compact: true,
                  tooltip: 'Preview a saved HTML file',
                  onPressed: _preview,
                  icon: const Icon(Icons.file_open_outlined),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SkeuoButton(
                  compact: true,
                  tooltip: 'Rules',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RulesPage(controller: c),
                    ),
                  ),
                  icon: const Icon(Icons.rule),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: SkeuoButton(
                compact: true,
                tooltip: 'Settings',
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => SettingsDialog(controller: c),
                ),
                icon: const Icon(Icons.settings_outlined),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: SkeuoButton(
                compact: true,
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
            ),
            // Gene - Dec, 8, 2026: add check-for-updates button and use AppInfo in About dialog
            if (widget.updateController != null &&
                !widget.updateController!.updatesDisabled)
              UpdateCheckButton(controller: widget.updateController!),
            Padding(
              padding: const EdgeInsets.only(left: 3, right: 10),
              child: SkeuoButton(
                compact: true,
                tooltip: 'About Broker Monitor',
                onPressed: () => showAboutDialog(
                  context: context,
                  applicationName: AppInfo.appName,
                  applicationVersion: AppInfo.appVersion,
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
                  applicationLegalese: '© 2026 ${AppInfo.publisher}',
                  children: const [
                    SizedBox(height: 12),
                    Text(
                      'Watches UniPaaS broker monitor pages and client endpoints, evaluating alert rules and raising alarms.',
                    ),
                  ],
                ),
                icon: const Icon(Icons.info_outline),
              ),
            ),
          ],
        );

        // Standalone Client URLs view when Broker Tables is disabled
        /*
        if (!brokerEnabled) {
          return Scaffold(
            appBar: appBar,
            body: ClientMonitorView(controller: c.clientMonitor),
          );
        }
        */
        // Gene - Nov, 12, 2026: Wrapped standalone ClientMonitorView in SpatialAtmosphere with transparent scaffold for visionOS living ambient glass lighting.
        if (!brokerEnabled) {
          return SpatialAtmosphere(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: appBar,
              body: ClientMonitorView(controller: c.clientMonitor),
            ),
          );
        }

        final brokerDashboard = ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _EngineStatusBar(controller: c),
            const SizedBox(height: 14),
            _DashboardKpiRow(controller: c),
            if (c.invalidRules.isNotEmpty) ...[
              const SizedBox(height: 14),
              SkeuoPanel(
                isAlert: true,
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
            ],
            const SizedBox(height: 16),
            // if (failing.isEmpty) _HealthyBrokersBanner() else ...[
            // Gene - Dec, 9, 2026: show broker URL down banner instead of healthy banner while URL fails
            if (c.isBrokerUrlDown) ...[
              _BrokerUrlDownBanner(
                key: const ValueKey('broker_url_down_banner'),
                controller: c,
              ),
              if (failing.isNotEmpty) const SizedBox(height: 14),
            ],
            if (failing.isEmpty && !c.isBrokerUrlDown)
              _HealthyBrokersBanner()
            else if (failing.isNotEmpty) ...[
              // Gene - Nov, 19, 2026: Differentiate non-critical same-program warnings from Critical multi-program broker failures in the failing section header.
              Builder(
                builder: (context) {
                  final hasCriticalFailing = c.matches.any(
                    (m) =>
                        !c.isIncidentDismissed(m.row) &&
                        m.rule.severity == Severity.critical,
                  );
                  return _Section(
                    /*
                    title: '${failing.length} failing broker(s) - restart needed',
                    color: scheme.error,
                    */
                    /*
                    title: hasCriticalFailing
                        ? '${failing.length} failing broker(s) - restart needed'
                        : '${failing.length} failing request(s) - non-critical warning',
                    color: hasCriticalFailing ? scheme.error : scheme.tertiary,
                    */
                    // Gene - Nov, 30, 2026: Unified failing section accent hue with battery rose/amber palette.
                    title: hasCriticalFailing
                        ? '${failing.length} failing broker(s) - restart needed'
                        : '${failing.length} failing request(s) - non-critical warning',
                    color: hasCriticalFailing ? np.accentRose : np.accentAmber,
                    trailing: SkeuoButton(
                      compact: true,
                      onPressed: () async {
                        final recovered = await c.checkAllRecovered();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                recovered > 0
                                    ? '✅ $recovered broker(s) recovered!'
                                    : 'Polled live page. ${c.failingRows.length} failing broker(s) remaining.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.sync, size: 15),
                      label: 'Check all for recovery',
                    ),
                    child: _RowsTable(
                      rows: failing,
                      matches: c.matches,
                      controller: c,
                      isFailingSection: true,
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 16),
            // Gene - Dec, 8, 2026: add click-to-copy area for alert descriptions sent to Teams
            SentTeamsDescriptionsCard(history: c.sentTeamsHistory),
            const SizedBox(height: 16),
            if (previewRows != null) ...[
              _Section(
                title: 'Preview of ${c.previewName} (${previewRows.length} rows)',
                color: scheme.tertiary,
                trailing: SkeuoButton(
                  compact: true,
                  onPressed: c.closePreview,
                  label: 'Close preview',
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
            _WatchedBrokerRowsPanel(controller: c),
            const SizedBox(height: 16),
            TerminalLogCard(
              title: 'Broker Activity Log',
              lines: c.log,
            ),
          ],
        );

        /*
        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: appBar,
            body: TabBarView(
              children: [
                brokerDashboard,
                ClientMonitorView(controller: c.clientMonitor),
              ],
            ),
          ),
        );
        */
        // Gene - Nov, 12, 2026: Wrapped BrokerMonitor dashboard in SpatialAtmosphere with transparent scaffold for frosted glass depth layering.
        return SpatialAtmosphere(
          child: DefaultTabController(
            length: 2,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: appBar,
              body: TabBarView(
                children: [
                  brokerDashboard,
                  ClientMonitorView(controller: c.clientMonitor),
                ],
              ),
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
    /*
    final scheme = Theme.of(context).colorScheme;
    */
    // Gene - Nov, 30, 2026: Unified _EngineStatusBar colors onto NeumorphicPalette battery hues.
    final np = NeumorphicPalette.of(context);

    final isPaused = !c.settings.brokerCheckEnabled;
    final isOffline = !c.internetConnected;
    final isOutsideSchedule = c.isOutsideSchedule;
    final isOk = c.lastError == null && c.lastSuccess != null;
    final hasWarning = c.warning != null;

    /*
    final statusLabel = isPaused
        ? 'PAUSED'
        : isOutsideSchedule
            ? 'SCHEDULE PAUSED'
            : c.polling
                ? 'POLLING'
                : isOk
                    ? (hasWarning ? 'WARNING' : 'OPERATIONAL')
                    : (c.lastSuccess == null ? 'WAITING' : 'ALERT');
    */
    /*
    // Gene - Nov, 12, 2026: Added OFFLINE status awareness and skeuomorphic rack panel styling to _EngineStatusBar.
    final statusLabel = isPaused
        ? 'PAUSED'
        : isOffline
            ? 'NO INTERNET'
            : isOutsideSchedule
                ? 'SCHEDULE PAUSED'
                : c.polling
                    ? 'POLLING'
                    : isOk
                        ? (hasWarning ? 'WARNING' : 'OPERATIONAL')
                        : (c.lastSuccess == null ? 'WAITING' : 'ALERT');
    */
    // Gene - Dec, 9, 2026: show URL DOWN or UNREACHABLE instead of WAITING when first poll fails
    final statusLabel = isPaused
        ? 'PAUSED'
        : isOffline
            ? 'NO INTERNET'
            : isOutsideSchedule
                ? 'SCHEDULE PAUSED'
                : c.polling
                    ? 'POLLING'
                    : isOk
                        ? (hasWarning ? 'WARNING' : 'OPERATIONAL')
                        : c.lastError != null
                            ? (c.isBrokerUrlUnreachableAlertActive
                                ? 'URL DOWN'
                                : 'UNREACHABLE')
                            : 'WAITING';

    /*
    final statusColor = isPaused
        ? scheme.outline
        : isOffline
            ? Colors.orange
            : isOutsideSchedule
                ? Colors.amber.shade800
                : c.polling
                    ? scheme.primary
                    : isOk
                        ? (hasWarning ? Colors.orange : Colors.green)
                        : scheme.error;
    */
    /*
    // Gene - Nov, 30, 2026: Map engine status badge colors to battery-health palette (emerald/amber/rose/teal/slate).
    final statusColor = isPaused
        ? NeumorphicPalette.batterySlate
        : isOffline
            ? np.accentAmber
            : isOutsideSchedule
                ? np.accentAmber
                : c.polling
                    ? np.accentTeal
                    : isOk
                        ? (hasWarning ? np.accentAmber : np.accentEmerald)
                        : np.accentRose;
    */
    // Gene - Dec, 9, 2026: color waiting teal, retrying/alerts-off amber, and active URL down rose
    final statusColor = isPaused
        ? NeumorphicPalette.batterySlate
        : isOffline
            ? np.accentAmber
            : isOutsideSchedule
                ? np.accentAmber
                : c.polling
                    ? np.accentTeal
                    : isOk
                        ? (hasWarning ? np.accentAmber : np.accentEmerald)
                        : c.isBrokerUrlUnreachableAlertActive
                            ? np.accentRose
                            : c.lastError != null
                                ? np.accentAmber
                                : np.accentTeal;

    final statusIcon = isPaused
        ? Icons.pause_circle_outline
        : isOffline
            ? Icons.wifi_off_rounded
            : isOutsideSchedule
                ? Icons.schedule_outlined
                : c.polling
                    ? Icons.sync
                    : isOk
                        ? Icons.check_circle_outline
                        : Icons.error_outline;

    /*
    final detailText = isPaused
        ? 'Broker background polling is disabled.'
        : isOffline
            ? 'Local internet disconnected. Unreachable Teams alerts are suppressed.'
            : isOutsideSchedule
                ? 'Outside scheduled run hours (${c.settings.scheduleStartTime} - ${c.settings.scheduleEndTime}). Automatic polling is paused.'
                : c.polling
                    ? 'Fetching live monitor page from ${c.settings.monitorUrl} ...'
                    : c.lastSuccess == null
                        ? (c.lastError != null
                            ? 'No successful poll yet: ${c.lastError}'
                            : (c.warning ?? 'No successful poll yet'))
                        : isOk
                            ? 'Last poll ${_ago(c.lastSuccess!)}, next in up to ${c.settings.pollIntervalSeconds}s'
                                '${c.warning == null ? '' : ' • ${c.warning}'}'
                            : 'Unreachable ${c.consecutiveFailures}x since ${_ago(c.lastSuccess!)}: ${c.lastError}';
    */
    // Gene - Nov, 20, 2026: Display the active working broker URL/host in the status banner during polling and after successful polls.
    final activeHost = c.activeMonitorHost;
    final detailText = isPaused
        ? 'Broker background polling is disabled.'
        : isOffline
            ? 'Local internet disconnected. Unreachable Teams alerts are suppressed.'
            : isOutsideSchedule
                ? 'Outside scheduled run hours (${c.settings.scheduleStartTime} - ${c.settings.scheduleEndTime}). Automatic polling is paused.'
                : c.polling
                    ? 'Fetching live monitor page from ${c.effectiveMonitorUrl} ...'
                    : c.lastSuccess == null
                        ? (c.lastError != null
                            ? 'No successful poll yet: ${c.lastError}'
                            : (c.warning ?? 'No successful poll yet'))
                        : isOk
                            ? 'Last poll ${_ago(c.lastSuccess!)}${activeHost == null ? '' : ' via $activeHost'}, next in up to ${c.settings.pollIntervalSeconds}s'
                                '${c.warning == null ? '' : ' • ${c.warning}'}'
                            : 'Unreachable ${c.consecutiveFailures}x since ${_ago(c.lastSuccess!)}: ${c.lastError}';

    return SkeuoPanel(
      showScrews: true,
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
                    fontWeight: FontWeight.w600,
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          /*
          const SizedBox(width: 12),
          SkeuoToggleSwitch(
            label: c.settings.brokerCheckEnabled ? 'Auto-check' : 'Disabled',
            value: c.settings.brokerCheckEnabled,
            onChanged: (val) => c.setBrokerCheckEnabled(val),
          ),
          */
          // Gene - Nov, 30, 2026: Replaced duplicate Auto-check toggle (already in top AppBar) with a compact live Poll action button.
          // Gene - Dec, 9, 2026: add quick on/off toggle for broker URL unreachable alerts
          const SizedBox(width: 12),
          SkeuoToggleSwitch(
            key: const ValueKey('broker_unreachable_alerts_toggle'),
            label: 'URL Alerts',
            tooltip: c.settings.unreachableAlerts
                ? 'Alerting when Broker URL is unreachable or down (after ${c.settings.unreachableAfterFailures} failed poll(s)). Click to turn off.'
                : 'Broker URL unreachable alerts are turned off. Click to turn on.',
            value: c.settings.unreachableAlerts,
            onChanged: (val) => c.setUnreachableAlertsEnabled(val),
          ),
          const SizedBox(width: 12),
          SkeuoButton(
            compact: true,
            tooltip: 'Poll broker tables now',
            onPressed: c.polling || isPaused ? null : () => c.pollNow(manual: true),
            icon: c.polling
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: 'Poll',
          ),
        ],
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
    /*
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
    */
    // Gene - Nov, 30, 2026: Added battery-style health gauges and severity-aware Amber vs Rose colors across all 4 dashboard KPI cards.
    final np = NeumorphicPalette.of(context);
    final failingCount = c.failingRows.length;
    final clientFailing = c.clientMonitor.downCount;
    final hasCriticalFailing = c.matches.any(
      (m) => !c.isIncidentDismissed(m.row) && m.rule.severity == Severity.critical,
    );
    final enabledClients =
        c.clientMonitor.endpoints.where((e) => e.isEnabled).length;
    final clientUpRatio = enabledClients == 0
        ? 1.0
        : (c.clientMonitor.upCount / enabledClients).clamp(0.0, 1.0);
    final healthyBrokerRatio = c.allRows.isEmpty
        ? 1.0
        : ((c.allRows.length - failingCount) / c.allRows.length).clamp(0.0, 1.0);

    final uniqueTables = c.allRows.map((r) => r.tableTitle).toSet().length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;

        final cards = [
          KpiMetricCard(
            title: 'Watched Brokers',
            value: '${c.allRows.length}',
            icon: Icons.dns_outlined,
            accentColor: np.accentTeal,
            subtitle: uniqueTables > 0
                ? 'Across $uniqueTables table(s)'
                : 'No active tables',
            batteryRatio: healthyBrokerRatio,
            batteryColor: failingCount == 0
                ? np.accentEmerald
                : (hasCriticalFailing ? np.accentRose : np.accentAmber),
          ),
          /*
          KpiMetricCard(
            title: 'Broker Alerts',
            value: '$failingCount',
            icon: Icons.warning_amber_rounded,
            accentColor: failingCount == 0
                ? np.accentEmerald
                : (hasCriticalFailing ? np.accentRose : np.accentAmber),
            subtitle: failingCount == 0
                ? 'All healthy'
                : (hasCriticalFailing ? 'Restart required' : 'Warning active'),
            batteryRatio: failingCount == 0
                ? 1.0
                : (hasCriticalFailing ? 0.15 : 0.5),
          ),
          */
          // Gene - Dec, 9, 2026: show broker URL down/retrying state in Broker Alerts KPI when no rows are failing
          KpiMetricCard(
            title: 'Broker Alerts',
            value: failingCount > 0
                ? '$failingCount'
                : (c.isBrokerUrlUnreachableAlertActive
                    ? 'DOWN'
                    : (c.isBrokerUrlDown ? 'ERR' : '0')),
            icon: Icons.warning_amber_rounded,
            accentColor: failingCount > 0
                ? (hasCriticalFailing ? np.accentRose : np.accentAmber)
                : (c.isBrokerUrlUnreachableAlertActive
                    ? np.accentRose
                    : (c.isBrokerUrlDown ? np.accentAmber : np.accentEmerald)),
            subtitle: failingCount > 0
                ? (hasCriticalFailing ? 'Restart required' : 'Warning active')
                : (c.isBrokerUrlUnreachableAlertActive
                    ? 'Broker URL unreachable'
                    : (c.isBrokerUrlDown
                        ? (c.settings.unreachableAlerts
                            ? 'Retrying (${c.consecutiveFailures}/${c.settings.unreachableAfterFailures})'
                            : 'URL down (alerts off)')
                        : 'All healthy')),
            batteryRatio: failingCount > 0
                ? (hasCriticalFailing ? 0.15 : 0.5)
                : (c.isBrokerUrlUnreachableAlertActive
                    ? 0.15
                    : (c.isBrokerUrlDown ? 0.5 : 1.0)),
          ),
          KpiMetricCard(
            title: 'Client URLs',
            value: '${c.clientMonitor.endpoints.length}',
            icon: Icons.language_outlined,
            accentColor: clientFailing == 0 ? np.accentEmerald : np.accentRose,
            subtitle: '${c.clientMonitor.upCount} up • $clientFailing down',
            batteryRatio: clientUpRatio,
            batteryColor: clientFailing == 0
                ? np.accentEmerald
                : np.batteryColorForRatio(clientUpRatio),
          ),
          KpiMetricCard(
            title: 'Poll Interval',
            value: c.settings.brokerCheckEnabled
                ? '${c.settings.pollIntervalSeconds}s'
                : 'Paused',
            icon: Icons.timer_outlined,
            accentColor: c.settings.brokerCheckEnabled
                ? np.accentTeal
                : NeumorphicPalette.batterySlate,
            subtitle: c.lastSuccess == null
                ? 'No success yet'
                : 'Polled ${_ago(c.lastSuccess!)}',
            batteryRatio: c.settings.brokerCheckEnabled ? 1.0 : 0.0,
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
    /*
    return Card(
      elevation: 0,
      color: Colors.green.withValues(alpha: 0.08),
      ...
    );
    */
    /*
    // Gene - Nov, 12, 2026: Styled _HealthyBrokersBanner as a skeuomorphic anodized emerald status module.
    return SkeuoPanel(
      showScrews: true,
      accentBorderColor: const Color(0xFF10B981).withValues(alpha: 0.55),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          const SkeuoLed(color: Color(0xFF10B981), size: 14),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Watched Brokers Operational',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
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
    );
    */
    // Gene - Nov, 30, 2026: Aligned _HealthyBrokersBanner emerald accent with NeumorphicPalette.
    final np = NeumorphicPalette.of(context);
    return SkeuoPanel(
      showScrews: true,
      accentBorderColor: np.accentEmerald.withValues(alpha: 0.55),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          SkeuoLed(color: np.accentEmerald, size: 14),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All Watched Brokers Operational',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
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
          StatusBadge(
            label: 'HEALTHY',
            color: np.accentEmerald,
            icon: Icons.verified_outlined,
          ),
        ],
      ),
    );
  }
}

// Gene - Dec, 9, 2026: banner shown when the broker monitor URL is failing or down
class _BrokerUrlDownBanner extends StatelessWidget {
  const _BrokerUrlDownBanner({required this.controller, super.key});

  final MonitorController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final np = NeumorphicPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final alertActive = c.isBrokerUrlUnreachableAlertActive;
    final alertsOff = !c.settings.unreachableAlerts;

    final accent = alertActive ? np.accentRose : np.accentAmber;
    final title = alertActive
        ? 'Broker URL Unreachable / Down'
        : alertsOff
            ? 'Broker URL Unreachable (Alerts Off)'
            : 'Broker URL Unreachable (${c.consecutiveFailures}/${c.settings.unreachableAfterFailures} before alert)';
    final badgeLabel = alertActive
        ? 'URL DOWN'
        : alertsOff
            ? 'ALERTS OFF'
            : 'RETRYING';
    final badgeIcon = alertActive
        ? Icons.cloud_off_outlined
        : alertsOff
            ? Icons.notifications_off_outlined
            : Icons.sync_problem_outlined;
    final targetUrl = c.effectiveMonitorUrl;
    final detail = alertActive || alertsOff
        ? 'Failed ${c.consecutiveFailures}x${targetUrl.isEmpty ? '' : ' ($targetUrl)'}: ${c.lastError}'
        : '${targetUrl.isEmpty ? 'Broker URL' : targetUrl}: ${c.lastError}';

    return SkeuoPanel(
      showScrews: true,
      isAlert: alertActive,
      accentBorderColor: accent.withValues(alpha: 0.6),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          SkeuoLed(color: accent, size: 14),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          StatusBadge(
            label: badgeLabel,
            color: accent,
            icon: badgeIcon,
          ),
          const SizedBox(width: 10),
          SkeuoButton(
            compact: true,
            onPressed: c.polling ? null : () => c.pollNow(manual: true),
            icon: const Icon(Icons.refresh, size: 15),
            label: 'Retry',
          ),
        ],
      ),
    );
  }
}

enum _BrokerRowFilter { all, matching, normal }

// Gene - Nov, 12, 2026: Added _WatchedBrokerRowsPanel with skeuomorphic search field and rule-match filter pills for All Watched Rows.
class _WatchedBrokerRowsPanel extends StatefulWidget {
  const _WatchedBrokerRowsPanel({required this.controller});

  final MonitorController controller;

  @override
  State<_WatchedBrokerRowsPanel> createState() =>
      _WatchedBrokerRowsPanelState();
}

class _WatchedBrokerRowsPanelState extends State<_WatchedBrokerRowsPanel> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _BrokerRowFilter _filter = _BrokerRowFilter.all;
  bool _expanded = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    // Gene - Nov, 30, 2026: Use NeumorphicPalette battery colors for All Watched Rows filter pills.
    final np = NeumorphicPalette.of(context);
    final matchedKeys = {for (final m in c.matches) m.row.key};
    final rulesByRow = <String, List<Rule>>{};
    for (final m in c.matches) {
      rulesByRow.putIfAbsent(m.row.key, () => []).add(m.rule);
    }

    final q = _query.trim().toLowerCase();
    final filtered = c.allRows.where((r) {
      final isMatch = matchedKeys.contains(r.key);
      final passFilter = switch (_filter) {
        _BrokerRowFilter.all => true,
        _BrokerRowFilter.matching => isMatch,
        _BrokerRowFilter.normal => !isMatch,
      };
      if (!passFilter) return false;
      if (q.isEmpty) return true;
      final ruleText =
          (rulesByRow[r.key] ?? const []).map((rl) => rl.name.toLowerCase()).join(' ');
      return r.app.toLowerCase().contains(q) ||
          r.program.toLowerCase().contains(q) ||
          r.server.toLowerCase().contains(q) ||
          r.tableTitle.toLowerCase().contains(q) ||
          r.status.toLowerCase().contains(q) ||
          ruleText.contains(q);
    }).toList();

    final matchingCount =
        c.allRows.where((r) => matchedKeys.contains(r.key)).length;

    return SkeuoPanel(
      showScrews: true,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(Icons.table_chart_outlined, size: 19, color: scheme.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'All Watched Rows',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  const SizedBox(width: 8),
                  SkeuoLcdDisplay(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    borderRadius: 6,
                    child: Text(
                      '${filtered.length}/${c.allRows.length}',
                      /*
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF5EEAD4),
                      ),
                      */
                      // Gene - Nov, 30, 2026: Switched watched rows LCD counter to JetBrains Mono and Sky-Blue LCD accent.
                      style: TextStyle(
                        fontFamily: kMonoFontFamily,
                        fontFamilyFallback: kMonoFontFallback,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: np.lcdPrimaryAccent,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: c.allRows.isEmpty
                  ? SkeuoInsetWell(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'No broker rows parsed yet.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeuoSearchField(
                          key: const ValueKey('broker_rows_search_field'),
                          controller: _searchCtrl,
                          hintText:
                              'Search broker rows by App, Program, Server, Table, Status, or Rule...',
                          onChanged: (v) => setState(() => _query = v),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            /*
                            SkeuoFilterPill(
                              label: 'All',
                              count: c.allRows.length,
                              selected: _filter == _BrokerRowFilter.all,
                              ledColor: const Color(0xFF3B82F6),
                              onTap: () =>
                                  setState(() => _filter = _BrokerRowFilter.all),
                            ),
                            SkeuoFilterPill(
                              label: 'Matching Rules',
                              count: matchingCount,
                              selected: _filter == _BrokerRowFilter.matching,
                              ledColor: const Color(0xFFEF4444),
                              onTap: () => setState(
                                () => _filter = _BrokerRowFilter.matching,
                              ),
                            ),
                            SkeuoFilterPill(
                              label: 'Healthy',
                              count: c.allRows.length - matchingCount,
                              selected: _filter == _BrokerRowFilter.normal,
                              ledColor: const Color(0xFF10B981),
                              onTap: () => setState(
                                () => _filter = _BrokerRowFilter.normal,
                              ),
                            ),
                            */
                            // Gene - Nov, 30, 2026: Unified filter pill LED colors onto NeumorphicPalette battery hues.
                            SkeuoFilterPill(
                              label: 'All',
                              count: c.allRows.length,
                              selected: _filter == _BrokerRowFilter.all,
                              ledColor: np.accentTeal,
                              onTap: () =>
                                  setState(() => _filter = _BrokerRowFilter.all),
                            ),
                            SkeuoFilterPill(
                              label: 'Matching Rules',
                              count: matchingCount,
                              selected: _filter == _BrokerRowFilter.matching,
                              ledColor: np.accentRose,
                              onTap: () => setState(
                                () => _filter = _BrokerRowFilter.matching,
                              ),
                            ),
                            SkeuoFilterPill(
                              label: 'Healthy',
                              count: c.allRows.length - matchingCount,
                              selected: _filter == _BrokerRowFilter.normal,
                              ledColor: np.accentEmerald,
                              onTap: () => setState(
                                () => _filter = _BrokerRowFilter.normal,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (filtered.isEmpty)
                          SkeuoInsetWell(
                            padding: const EdgeInsets.all(18),
                            child: Center(
                              child: Text(
                                'No watched broker rows match your search filter.',
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                            ),
                          )
                        else
                          _RowsTable(rows: filtered, matches: c.matches),
                      ],
                    ),
            ),
        ],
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
    final scheme = Theme.of(context).colorScheme;
    /*
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      ...
    );
    */
    /*
    // Gene - Nov, 12, 2026: Upgraded _Section to a skeuomorphic beveled rack module.
    final isAlertSection = color == scheme.error;
    return SkeuoPanel(
      isAlert: isAlertSection,
      showScrews: true,
      padding: const EdgeInsets.all(15),
    */
    // Gene - Nov, 30, 2026: Highlight critical alert sections with rose panel tint and warning sections with amber accent border.
    final np = NeumorphicPalette.of(context);
    final isAlertSection = color == scheme.error || color == np.accentRose;
    final isWarnSection = !isAlertSection && color == np.accentAmber;
    return SkeuoPanel(
      isAlert: isAlertSection,
      accentBorderColor: isWarnSection
          ? np.accentAmber.withValues(alpha: np.isDark ? 0.55 : 0.65)
          : null,
      showScrews: true,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeuoLed(color: color, size: 10.5),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: color, fontWeight: FontWeight.w800),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _RowsTable extends StatelessWidget {
  const _RowsTable({
    required this.rows,
    required this.matches,
    this.controller,
    this.isFailingSection = false,
  });

  final List<BrokerRow> rows;
  final List<RuleMatch> matches;
  final MonitorController? controller;
  final bool isFailingSection;

  Future<void> _handleCheckRecovery(BuildContext context, BrokerRow row) async {
    if (controller == null) return;
    final scaffold = ScaffoldMessenger.of(context);
    scaffold.showSnackBar(
      SnackBar(
        content: Text('Checking recovery for ${row.app} on ${row.server}...'),
        duration: const Duration(seconds: 2),
      ),
    );
    final recovered = await controller!.checkRecovery(row);
    if (!context.mounted) return;
    if (recovered) {
      scaffold.showSnackBar(
        SnackBar(
          content: Text('✅ ${row.app} has recovered! Row is no longer on the monitor page.'),
          backgroundColor: Colors.green.shade800,
        ),
      );
    } else {
      final now = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      final timeStr = '${two(now.hour)}:${two(now.minute)}:${two(now.second)}';
      final mark = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Recovery Check'),
          content: Text(
            'Checked at $timeStr.\n\n'
            'The UniPaaS monitor page still logs the earlier failure from ${row.time} '
            '(UniPaaS keeps failed requests in this table for up to 1 hour).\n\n'
            'If you have restarted the broker and verified it is running healthy, would you like to mark it as Recovered and clear this alert?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep Watching'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.check_circle_outline, size: 18),
              onPressed: () => Navigator.pop(ctx, true),
              label: const Text('Mark as Recovered'),
            ),
          ],
        ),
      );
      if (mark == true && context.mounted) {
        await controller!.markRecovered(row);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Marked ${row.app} as recovered. Alert cleared.'),
              backgroundColor: Colors.green.shade800,
            ),
          );
        }
      }
    }
  }

  /*
  // Gene - Nov, 19, 2026: Copy formatted alert description for a failing broker row to the clipboard.
  void _handleCopyAlertMessage(BuildContext context, BrokerRow row) {
    final template = controller?.settings.teamsAlertDescription.trim() ?? '';
    final effectiveTemplate =
        template.isNotEmpty ? template : Settings.defaultTeamsAlertDescription;
    final message = formatTeamsAlertDescription(effectiveTemplate, row);
    Clipboard.setData(ClipboardData(text: message));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied: $message'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
  */
  // Gene - Nov, 30, 2026: Prefer the highest-severity matching rule's custom Teams alert description when copying a failing row message.
  void _handleCopyAlertMessage(
    BuildContext context,
    BrokerRow row, {
    List<Rule>? matchingRules,
  }) {
    Rule? primaryRule;
    if (matchingRules != null) {
      for (final r in matchingRules) {
        if (primaryRule == null || r.severity.index < primaryRule.severity.index) {
          primaryRule = r;
        }
      }
    }
    final ruleTemplate = primaryRule?.teamsAlertDescription?.trim() ?? '';
    final globalTemplate =
        controller?.settings.teamsAlertDescription.trim() ?? '';
    final effectiveTemplate = ruleTemplate.isNotEmpty
        ? ruleTemplate
        : (globalTemplate.isNotEmpty
            ? globalTemplate
            : Settings.defaultTeamsAlertDescription);
    final message = formatTeamsAlertDescription(effectiveTemplate, row);
    Clipboard.setData(ClipboardData(text: message));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied: $message'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleDisableAlert(
      BuildContext context, BrokerRow row, String action) async {
    if (controller == null) return;
    if (action == 'dismiss') {
      controller!.dismissAlert(row);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Alert disabled for ${row.app} (${row.time})')),
        );
      }
    } else if (action == 'mute_server') {
      await controller!.muteServer(row.server);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server ${row.server} muted via Ignore rule')),
        );
      }
    } else if (action == 'mute_app') {
      await controller!.muteApp(row.app);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('App ${row.app} muted via Ignore rule')),
        );
      }
    }
  }

  // Gene - Nov, 30, 2026: Map broker request status labels to battery-health colors.
  static Color? _statusChipColor(String status, NeumorphicPalette np) {
    final s = status.trim().toLowerCase();
    if (s.contains('fail') || s.contains('err')) return np.accentRose;
    if (s.contains('in_progress') || s.contains('warn') || s.contains('timeout')) {
      return np.accentAmber;
    }
    if (s == 'ok' || s.contains('done') || s.contains('success')) {
      return np.accentEmerald;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Gene - Nov, 30, 2026: Unified row highlight, full-width DataTable, Neumorphic row actions, and battery-colored status/elapse cells.
    final np = NeumorphicPalette.of(context);
    final byRow = <String, List<Rule>>{};
    for (final m in matches) {
      byRow.putIfAbsent(m.row.key, () => []).add(m.rule);
    }

    /*
    Color? rowColor(List<Rule>? rules) {
      if (rules == null || rules.isEmpty) return null;
      final worst = rules.map((r) => r.severity.index).reduce((a, b) => a < b ? a : b);
      return switch (Severity.values[worst]) {
        Severity.critical => scheme.errorContainer.withValues(alpha: 0.35),
        Severity.warning => scheme.tertiaryContainer.withValues(alpha: 0.35),
        Severity.info => scheme.secondaryContainer.withValues(alpha: 0.35),
      };
    }
    */
    Color? rowColor(List<Rule>? rules) {
      if (rules == null || rules.isEmpty) return null;
      final worst = rules.map((r) => r.severity.index).reduce((a, b) => a < b ? a : b);
      final alpha = np.isDark ? 0.16 : 0.12;
      return switch (Severity.values[worst]) {
        Severity.critical => np.accentRose.withValues(alpha: alpha),
        Severity.warning => np.accentAmber.withValues(alpha: alpha),
        Severity.info => np.accentTeal.withValues(alpha: alpha),
      };
    }

    final showActions = isFailingSection && controller != null;

    /*
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
    */
    /*
    // Gene - Nov, 19, 2026: One-click Copy button to copy formatted alert description for pasting into another chat group.
    IconButton(
      key: ValueKey('copy_alert_message_${r.key}'),
      icon: const Icon(Icons.copy_outlined, size: 18),
      tooltip: 'Copy alert message',
      onPressed: () => _handleCopyAlertMessage(context, r),
    ),
    */
    /*
    // Gene - Nov, 12, 2026: Enclosed _RowsTable inside a recessed SkeuoInsetWell bay.
    return SkeuoInsetWell(
      padding: EdgeInsets.zero,
      borderRadius: 9,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 18,
          headingRowHeight: 40,
          dataRowMinHeight: 36,
          dataRowMaxHeight: 44,
          columns: [
            if (showActions) const DataColumn(label: Text('Actions')),
            const DataColumn(label: Text('Rule')),
            const DataColumn(label: Text('Table')),
            const DataColumn(label: Text('App')),
            const DataColumn(label: Text('Program')),
            const DataColumn(label: Text('Server')),
            const DataColumn(label: Text('Time')),
            const DataColumn(label: Text('Elapse'), numeric: true),
            const DataColumn(label: Text('Status')),
          ],
          rows: [
            for (final r in rows)
              DataRow(
                color: WidgetStatePropertyAll(rowColor(byRow[r.key])),
                cells: [
                  if (showActions)
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.sync, size: 18),
                            tooltip: 'Check if recovered',
                            onPressed: () => _handleCheckRecovery(context, r),
                          ),
                          // Gene - Nov, 30, 2026: Pass matching rules for this row so Copy alert message uses any per-rule template override.
                          IconButton(
                            key: ValueKey('copy_alert_message_${r.key}'),
                            icon: const Icon(Icons.copy_outlined, size: 18),
                            tooltip: 'Copy alert message',
                            onPressed: () => _handleCopyAlertMessage(
                              context,
                              r,
                              matchingRules: byRow[r.key],
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'Disable or mute alert',
                            icon: const Icon(Icons.notifications_off_outlined, size: 18),
                            onSelected: (val) => _handleDisableAlert(context, r, val),
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(
                                value: 'dismiss',
                                child: Row(
                                  children: [
                                    Icon(Icons.close, size: 16),
                                    SizedBox(width: 8),
                                    Text('Dismiss this alert'),
                                  ],
                                ),
                              ),
                              if (r.server.isNotEmpty)
                                PopupMenuItem(
                                  value: 'mute_server',
                                  child: Row(
                                    children: [
                                      const Icon(Icons.volume_off_outlined, size: 16),
                                      const SizedBox(width: 8),
                                      Text('Mute server ${r.server}'),
                                    ],
                                  ),
                                ),
                              if (r.app.isNotEmpty)
                                PopupMenuItem(
                                  value: 'mute_app',
                                  child: Row(
                                    children: [
                                      const Icon(Icons.block_outlined, size: 16),
                                      const SizedBox(width: 8),
                                      Text('Mute app ${r.app}'),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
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
    */
    // Gene - Nov, 30, 2026: Full-width Neumorphic DataTable inside SkeuoInsetWell with battery-semantic row highlights, status chips, elapse colors, and compact NeumorphicButton actions.
    return SkeuoInsetWell(
      padding: EdgeInsets.zero,
      borderRadius: 12,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              columnSpacing: 18,
              headingRowHeight: 40,
              dataRowMinHeight: 36,
              dataRowMaxHeight: 46,
              columns: [
                if (showActions) const DataColumn(label: Text('Actions')),
                const DataColumn(label: Text('Rule')),
                const DataColumn(label: Text('Table')),
                const DataColumn(label: Text('App')),
                const DataColumn(label: Text('Program')),
                const DataColumn(label: Text('Server')),
                const DataColumn(label: Text('Time')),
                const DataColumn(label: Text('Elapse'), numeric: true),
                const DataColumn(label: Text('Status')),
              ],
              rows: [
                for (final r in rows)
                  DataRow(
                    color: WidgetStatePropertyAll(rowColor(byRow[r.key])),
                    cells: [
                      if (showActions)
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NeumorphicButton(
                                compact: true,
                                icon: const Icon(Icons.sync),
                                tooltip: 'Check if recovered',
                                onPressed: () => _handleCheckRecovery(context, r),
                              ),
                              const SizedBox(width: 6),
                              NeumorphicButton(
                                key: ValueKey('copy_alert_message_${r.key}'),
                                compact: true,
                                icon: const Icon(Icons.copy_outlined),
                                tooltip: 'Copy alert message',
                                onPressed: () => _handleCopyAlertMessage(
                                  context,
                                  r,
                                  matchingRules: byRow[r.key],
                                ),
                              ),
                              const SizedBox(width: 6),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      np.convexTopLeft,
                                      np.convexBottomRight,
                                    ],
                                  ),
                                  border: Border.all(
                                    color: np.rimBorder,
                                    width: 0.9,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: np.shadowDark,
                                      offset: const Offset(2.5, 2.5),
                                      blurRadius: 5,
                                    ),
                                    BoxShadow(
                                      color: np.shadowLight,
                                      offset: const Offset(-2.5, -2.5),
                                      blurRadius: 5,
                                    ),
                                  ],
                                ),
                                /*
                                child: PopupMenuButton<String>(
                                  tooltip: 'Disable or mute alert',
                                  padding: const EdgeInsets.all(6),
                                  constraints: const BoxConstraints(
                                    minWidth: 31,
                                    minHeight: 27,
                                  ),
                                  icon: Icon(
                                    Icons.notifications_off_outlined,
                                    size: 15,
                                    color: scheme.onSurface,
                                  ),
                                */
                                /*
                                // Gene - Nov, 30, 2026: Shrink-wrap PopupMenuButton tap target so its height matches adjacent compact NeumorphicButtons inside DataRow.
                                child: Theme(
                                  data: Theme.of(context).copyWith(
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: PopupMenuButton<String>(
                                    tooltip: 'Disable or mute alert',
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 31,
                                      minHeight: 27,
                                    ),
                                    icon: Icon(
                                      Icons.notifications_off_outlined,
                                      size: 15,
                                      color: scheme.onSurface,
                                    ),
                                */
                                // Gene - Nov, 30, 2026: Use child Padding+Icon on PopupMenuButton so it renders a compact InkWell matching the 27px height of adjacent NeumorphicButtons.
                                child: PopupMenuButton<String>(
                                  tooltip: 'Disable or mute alert',
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    child: Icon(
                                      Icons.notifications_off_outlined,
                                      size: 15,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  onSelected: (val) =>
                                      _handleDisableAlert(context, r, val),
                                  itemBuilder: (ctx) => [
                                    const PopupMenuItem(
                                      value: 'dismiss',
                                      child: Row(
                                        children: [
                                          Icon(Icons.close, size: 16),
                                          SizedBox(width: 8),
                                          Text('Dismiss this alert'),
                                        ],
                                      ),
                                    ),
                                    if (r.server.isNotEmpty)
                                      PopupMenuItem(
                                        value: 'mute_server',
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.volume_off_outlined,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 8),
                                            Text('Mute server ${r.server}'),
                                          ],
                                        ),
                                      ),
                                    if (r.app.isNotEmpty)
                                      PopupMenuItem(
                                        value: 'mute_app',
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.block_outlined,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 8),
                                            Text('Mute app ${r.app}'),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                /* ), */
                              ),
                            ],
                          ),
                        ),
                      DataCell(
                        byRow[r.key] != null && byRow[r.key]!.isNotEmpty
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final rule in byRow[r.key]!) ...[
                                    StatusBadge(
                                      label: rule.name,
                                      color: switch (rule.severity) {
                                        Severity.critical => np.accentRose,
                                        Severity.warning => np.accentAmber,
                                        Severity.info => np.accentTeal,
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
                          /*
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontFeatures: [FontFeature.tabularFigures()],
                            fontSize: 12,
                          ),
                          */
                          // Gene - Nov, 30, 2026: Use JetBrains Mono tabular numerals for table Time and Elapse cells.
                          style: const TextStyle(
                            fontFamily: kMonoFontFamily,
                            fontFamilyFallback: kMonoFontFallback,
                            fontFeatures: [FontFeature.tabularFigures()],
                            fontSize: 12,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${r.elapse ?? '?'}${r.elapse != null ? 's' : ''}',
                          /*
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: (r.elapse != null && r.elapse! <= 1)
                                ? np.accentRose
                                : (r.elapse != null && r.elapse! >= 600)
                                    ? np.accentAmber
                                    : null,
                          ),
                          */
                          style: TextStyle(
                            fontFamily: kMonoFontFamily,
                            fontFamilyFallback: kMonoFontFallback,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: (r.elapse != null && r.elapse! <= 1)
                                ? np.accentRose
                                : (r.elapse != null && r.elapse! >= 600)
                                    ? np.accentAmber
                                    : null,
                          ),
                        ),
                      ),
                      DataCell(
                        Builder(
                          builder: (context) {
                            final statusColor = _statusChipColor(r.status, np);
                            final textColor = statusColor == null
                                ? scheme.onSurface
                                : (np.isDark
                                    ? HSLColor.fromColor(statusColor)
                                        .withLightness(
                                          (HSLColor.fromColor(statusColor)
                                                      .lightness +
                                                  0.18)
                                              .clamp(0.65, 0.92),
                                        )
                                        .toColor()
                                    : HSLColor.fromColor(statusColor)
                                        .withLightness(
                                          (HSLColor.fromColor(statusColor)
                                                      .lightness -
                                                  0.16)
                                              .clamp(0.18, 0.40),
                                        )
                                        .toColor());
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor != null
                                    ? statusColor.withValues(
                                        alpha: np.isDark ? 0.2 : 0.14,
                                      )
                                    : np.concaveTopLeft.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: statusColor != null
                                      ? statusColor.withValues(alpha: 0.45)
                                      : np.shadowDark.withValues(alpha: 0.45),
                                  width: 0.9,
                                ),
                              ),
                              child: Text(
                                r.status,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
