// Gene - Nov, 12, 2026: Added dart:io and services imports for OS browser launching, clipboard copy, skeuomorphic rack UI, search/filter/sort, rolling LED history, and per-URL actions.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../client_monitor/client_monitor_controller.dart';
// Gene - Nov, 24, 2026: Imported client_teams_card and settings for 1-click Copy alert message formatting in ClientMonitorView.
import '../client_monitor/client_teams_card.dart';
import '../models/client_endpoint.dart';
import '../models/settings.dart';
import 'edit_urls_dialog.dart';
// Gene - Dec, 8, 2026: import SentTeamsDescriptionsCard for click-to-copy Teams descriptions
import 'sent_teams_descriptions_card.dart';
import 'skeuomorphic_widgets.dart';
import 'ui_components.dart';

enum ClientStatusFilter { all, up, down, paused }

enum ClientSortOrder { downFirst, nameAsc, latencyDesc }

typedef UrlLauncherCallback = Future<void> Function(String url);

Future<void> _defaultLaunchUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) return;
  if (Platform.isMacOS) {
    await Process.run('open', [uri.toString()]);
  } else if (Platform.isWindows) {
    await Process.run('rundll32', ['url.dll,FileProtocolHandler', uri.toString()]);
  } else if (Platform.isLinux) {
    await Process.run('xdg-open', [uri.toString()]);
  }
}

/// The Client URLs view displaying synthetic health check statuses,
/// failing subdomains, search/filter/sort controls, and URL management actions.
class ClientMonitorView extends StatelessWidget {
  const ClientMonitorView({
    required this.controller,
    this.onOpenUrl,
    super.key,
  });

  final ClientMonitorController controller;
  final UrlLauncherCallback? onOpenUrl;

  // Gene - Nov, 24, 2026: Shared helper copying the formatted check-app alert description for a ClientCheckResult to clipboard.
  static Future<void> _copyClientAlertMessage(
    BuildContext context,
    ClientMonitorController controller,
    ClientCheckResult result,
  ) async {
    var template = Settings.defaultTeamsAlertDescription;
    try {
      final loaded = await controller.settingsStore.load();
      final trimmed = loaded.teamsAlertDescription.trim();
      if (trimmed.isNotEmpty) template = trimmed;
    } catch (_) {}
    final message = formatClientTeamsAlertDescription(template, result);
    await Clipboard.setData(ClipboardData(text: message));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied: $message'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final c = controller;
        final failing = c.failingResults;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryBar(controller: c),
            const SizedBox(height: 16),
            if (failing.isNotEmpty) ...[
              _FailingClientsSection(
                failing: failing,
                controller: c,
                onOpenUrl: onOpenUrl ?? _defaultLaunchUrl,
              ),
              const SizedBox(height: 16),
            ],
            // Gene - Dec, 8, 2026: add click-to-copy area for alert descriptions sent to Teams
            SentTeamsDescriptionsCard(history: c.sentTeamsHistory),
            const SizedBox(height: 16),
            _AllClientsSection(
              controller: c,
              onOpenUrl: onOpenUrl ?? _defaultLaunchUrl,
            ),
            const SizedBox(height: 16),
            TerminalLogCard(
              title: 'Client Check Activity Log',
              lines: c.log,
            ),
          ],
        );
      },
    );
  }
}

class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.controller});

  final ClientMonitorController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    /*
    final scheme = Theme.of(context).colorScheme;
    */
    // Gene - Nov, 30, 2026: Unified _SummaryBar status badges onto NeumorphicPalette battery colors.
    final np = NeumorphicPalette.of(context);

    String lastCheckedStr = 'Never';
    if (c.lastChecked != null) {
      final diff = DateTime.now().difference(c.lastChecked!);
      lastCheckedStr = diff.inSeconds < 60
          ? '${diff.inSeconds}s ago'
          : '${diff.inMinutes}m ago';
    }

    /*
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row( ... ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Redesigned _SummaryBar as a skeuomorphic brushed-metal control header with LCD last-check readout and 3D push buttons.
    return SkeuoPanel(
      showScrews: true,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                /*
                StatusBadge(
                  label: '${c.endpoints.length} Endpoints',
                  color: scheme.primary,
                  icon: Icons.language,
                ),
                StatusBadge(
                  label: '${c.upCount} Up',
                  color: Colors.green,
                  icon: Icons.check_circle,
                ),
                if (c.downCount > 0)
                  StatusBadge(
                    label: '${c.downCount} Down',
                    color: Colors.red,
                    icon: Icons.error,
                  ),
                if (c.pausedCount > 0)
                  StatusBadge(
                    label: '${c.pausedCount} Paused',
                    color: Colors.grey,
                    icon: Icons.pause_circle_outline,
                  ),
                if (!c.internetConnected)
                  const StatusBadge(
                    label: 'No Internet (Alerts Paused)',
                    color: Colors.orange,
                    icon: Icons.wifi_off,
                  ),
                if (c.isOutsideSchedule)
                  StatusBadge(
                    label: 'Schedule Paused',
                    color: Colors.amber.shade800,
                    icon: Icons.schedule_outlined,
                  ),
                */
                // Gene - Nov, 30, 2026: Mapped _SummaryBar status badges to unified battery-health palette.
                StatusBadge(
                  label: '${c.endpoints.length} Endpoints',
                  color: np.accentTeal,
                  icon: Icons.language,
                ),
                StatusBadge(
                  label: '${c.upCount} Up',
                  color: np.accentEmerald,
                  icon: Icons.check_circle,
                ),
                if (c.downCount > 0)
                  StatusBadge(
                    label: '${c.downCount} Down',
                    color: np.accentRose,
                    icon: Icons.error,
                  ),
                if (c.pausedCount > 0)
                  StatusBadge(
                    label: '${c.pausedCount} Paused',
                    color: NeumorphicPalette.batterySlate,
                    icon: Icons.pause_circle_outline,
                  ),
                if (!c.internetConnected)
                  StatusBadge(
                    label: 'No Internet (Alerts Paused)',
                    color: np.accentAmber,
                    icon: Icons.wifi_off,
                  ),
                if (c.isOutsideSchedule)
                  StatusBadge(
                    label: 'Schedule Paused',
                    color: np.accentAmber,
                    icon: Icons.schedule_outlined,
                  ),
                SkeuoLcdDisplay(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  borderRadius: 6,
                  child: Text(
                    'CHECKED: ${lastCheckedStr.toUpperCase()}',
                    /*
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w700,
                    ),
                    */
                    // Gene - Nov, 30, 2026: Use bundled JetBrains Mono font in ClientMonitorView last-checked badge.
                    style: const TextStyle(
                      fontFamily: kMonoFontFamily,
                      fontFamilyFallback: kMonoFontFallback,
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SkeuoButton(
            tooltip: 'Check now',
            onPressed: c.checking ? null : () => c.checkNow(manual: true),
            icon: c.checking
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            label: 'Check Now',
          ),
          const SizedBox(width: 8),
          SkeuoButton(
            tone: SkeuoButtonTone.primary,
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => EditUrlsDialog(controller: c),
            ),
            icon: const Icon(Icons.edit_note),
            label: 'Edit URLs',
          ),
        ],
      ),
    );
  }
}

class _FailingClientsSection extends StatelessWidget {
  /*
  const _FailingClientsSection({required this.failing});
  final List<ClientCheckResult> failing;
  */
  // Gene - Nov, 12, 2026: Added per-client mute/retest/open actions inside skeuomorphic anodized alert panel.
  const _FailingClientsSection({
    required this.failing,
    required this.controller,
    required this.onOpenUrl,
  });

  final List<ClientCheckResult> failing;
  final ClientMonitorController controller;
  final UrlLauncherCallback onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Gene - Nov, 30, 2026: Use NeumorphicPalette battery hues inside _FailingClientsSection.
    final np = NeumorphicPalette.of(context);

    return SkeuoPanel(
      isAlert: true,
      showScrews: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              /*
              const SkeuoLed(color: Color(0xFFEF4444), size: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${failing.length} Failing Client(s) - Attention Needed',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              */
              SkeuoLed(color: np.accentRose, size: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${failing.length} Failing Client(s) - Attention Needed',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: np.accentRose,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              if (controller.alarmActive)
                SkeuoButton(
                  compact: true,
                  tone: SkeuoButtonTone.danger,
                  icon: const Icon(Icons.notifications_off_outlined),
                  label: 'Mute All Client Alarms',
                  onPressed: controller.acknowledgeAlarm,
                ),
            ],
          ),
          const SizedBox(height: 12),
          SkeuoInsetWell(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                for (int i = 0; i < failing.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _buildFailingRow(context, scheme, failing[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFailingRow(
    BuildContext context,
    ColorScheme scheme,
    ClientCheckResult item,
  ) {
    final muted = controller.isEndpointAcknowledged(item.url);
    final isRetesting = controller.checkingUrls.contains(item.url);
    /*
    return SkeuoPanel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      borderRadius: 9,
      child: Row(
        children: [
          const SkeuoLed(color: Color(0xFFEF4444), size: 10),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.subdomain,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    StatusBadge(
                      label: item.error ?? 'DOWN',
                      color: Colors.red,
                      isPill: false,
                    ),
                    if (muted)
                      const StatusBadge(
                        label: 'MUTED',
                        color: Colors.grey,
                        isPill: false,
                      ),
                  ],
                ),
    */
    // Gene - Nov, 30, 2026: Reduced nested row card depth to 2.5 to prevent shadow clipping and unified battery colors.
    final np = NeumorphicPalette.of(context);
    return SkeuoPanel(
      depth: 2.5,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      borderRadius: 12,
      child: Row(
        children: [
          SkeuoLed(color: np.accentRose, size: 10),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      item.subdomain,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    StatusBadge(
                      label: item.error ?? 'DOWN',
                      color: np.accentRose,
                      isPill: false,
                    ),
                    if (muted)
                      const StatusBadge(
                        label: 'MUTED',
                        color: NeumorphicPalette.batterySlate,
                        isPill: false,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.url}  •  Latency: ${item.latencyMs}ms',
                  /*
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                  */
                  // Gene - Nov, 30, 2026: Use bundled JetBrains Mono font for failing endpoint URL/latency metadata.
                  style: TextStyle(
                    fontFamily: kMonoFontFamily,
                    fontFamilyFallback: kMonoFontFallback,
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (!muted) ...[
            SkeuoButton(
              compact: true,
              tooltip: 'Mute alert for ${item.subdomain}',
              icon: const Icon(Icons.volume_off_outlined),
              label: 'Mute',
              onPressed: () => controller.acknowledgeEndpoint(item.url),
            ),
            const SizedBox(width: 6),
          ],
          SkeuoButton(
            compact: true,
            tooltip: 'Retest ${item.subdomain}',
            icon: isRetesting
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            label: 'Retest',
            onPressed: isRetesting
                ? null
                : () => controller.checkSingleEndpoint(item.endpoint),
          ),
          const SizedBox(width: 6),
          // Gene - Nov, 24, 2026: Added 1-click Copy alert message button on failing client URL rows for quick pasting into Teams/groups/email.
          SkeuoButton(
            key: ValueKey('copy_client_alert_${item.subdomain}'),
            compact: true,
            tooltip: 'Copy alert message',
            icon: const Icon(Icons.copy_outlined),
            label: 'Copy',
            onPressed: () =>
                ClientMonitorView._copyClientAlertMessage(context, controller, item),
          ),
          const SizedBox(width: 6),
          SkeuoButton(
            compact: true,
            tooltip: 'Open ${item.subdomain} in browser',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => onOpenUrl(item.url),
          ),
        ],
      ),
    );
  }
}

/*
class _AllClientsSection extends StatelessWidget {
  const _AllClientsSection({required this.controller});
  final ClientMonitorController controller;
  ...
}
*/
// Gene - Nov, 12, 2026: Converted _AllClientsSection into a StatefulWidget with live search filtering, status filter pills (All, Up, Down, Paused), sort selector (Down First, Name A-Z, Latency), 10-LED history strip, uptime %, and per-URL quick actions.
class _AllClientsSection extends StatefulWidget {
  const _AllClientsSection({
    required this.controller,
    required this.onOpenUrl,
  });

  final ClientMonitorController controller;
  final UrlLauncherCallback onOpenUrl;

  @override
  State<_AllClientsSection> createState() => _AllClientsSectionState();
}

class _AllClientsSectionState extends State<_AllClientsSection> {
  final TextEditingController _searchCtrl = TextEditingController();
  // Gene - Nov, 12, 2026: Added dedicated ScrollController for virtualized endpoint bay so macOS Scrollbar always attaches cleanly and search/filter controls stay pinned above the scrollable well.
  final ScrollController _endpointScrollCtrl = ScrollController();
  String _query = '';
  ClientStatusFilter _statusFilter = ClientStatusFilter.all;
  ClientSortOrder _sortOrder = ClientSortOrder.downFirst;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _endpointScrollCtrl.dispose();
    super.dispose();
  }

  List<ClientEndpoint> _filteredAndSorted(ClientMonitorController c) {
    final q = _query.trim().toLowerCase();
    final filtered = c.endpoints.where((ep) {
      final res = c.latestResults[ep.url];
      final isDown = ep.isEnabled && (res != null && !res.isUp);
      final isUp = ep.isEnabled && (res != null && res.isUp);

      final matchesStatus = switch (_statusFilter) {
        ClientStatusFilter.all => true,
        ClientStatusFilter.up => isUp,
        ClientStatusFilter.down => isDown,
        ClientStatusFilter.paused => !ep.isEnabled,
      };
      if (!matchesStatus) return false;

      if (q.isEmpty) return true;
      final statusStr = !ep.isEnabled
          ? 'paused disabled'
          : res == null
              ? 'pending'
              : res.isUp
                  ? 'up ${res.statusCode ?? 200}'
                  : 'down ${res.statusCode ?? ''} ${res.error ?? ''}'.toLowerCase();
      /*
      return ep.subdomain.toLowerCase().contains(q) ||
          ep.url.toLowerCase().contains(q) ||
          statusStr.contains(q);
      */
      // Gene - Dec, 2, 2026: Include broker App aliases in Client URLs live search.
      return ep.subdomain.toLowerCase().contains(q) ||
          ep.url.toLowerCase().contains(q) ||
          ep.brokerAppAliases.any((a) => a.toLowerCase().contains(q)) ||
          statusStr.contains(q);
    }).toList();

    filtered.sort((a, b) {
      final resA = c.latestResults[a.url];
      final resB = c.latestResults[b.url];
      switch (_sortOrder) {
        case ClientSortOrder.nameAsc:
          return a.subdomain.toLowerCase().compareTo(b.subdomain.toLowerCase());
        case ClientSortOrder.latencyDesc:
          final latA = a.isEnabled ? (resA?.latencyMs ?? -1) : -2;
          final latB = b.isEnabled ? (resB?.latencyMs ?? -1) : -2;
          final cmp = latB.compareTo(latA);
          return cmp != 0
              ? cmp
              : a.subdomain.toLowerCase().compareTo(b.subdomain.toLowerCase());
        case ClientSortOrder.downFirst:
          int rank(ClientEndpoint ep, ClientCheckResult? r) {
            if (!ep.isEnabled) return 3;
            if (r != null && !r.isUp) return 0;
            if (r == null) return 1;
            return 2;
          }
          final cmp = rank(a, resA).compareTo(rank(b, resB));
          return cmp != 0
              ? cmp
              : a.subdomain.toLowerCase().compareTo(b.subdomain.toLowerCase());
      }
    });

    return filtered;
  }

  void _copyUrl(BuildContext context, String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $url'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Gene - Dec, 2, 2026: Open EditBrokerAliasesDialog and persist changes for an endpoint.
  Future<void> _editAliases(
    BuildContext context,
    ClientEndpoint endpoint,
  ) async {
    final c = widget.controller;
    final updated = await showDialog<List<String>>(
      context: context,
      builder: (_) => EditBrokerAliasesDialog(
        endpoint: endpoint,
        allEndpoints: c.endpoints,
      ),
    );
    if (updated == null) return;
    await c.updateEndpointAliases(endpoint, updated);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final scheme = Theme.of(context).colorScheme;
    // Gene - Nov, 30, 2026: Unified _AllClientsSection filter pill LEDs onto NeumorphicPalette battery colors.
    final np = NeumorphicPalette.of(context);

    if (c.endpoints.isEmpty) {
      return SkeuoPanel(
        showScrews: true,
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.link_off, size: 48, color: scheme.outline),
            const SizedBox(height: 12),
            const Text(
              'No client URLs configured yet.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Click "Edit URLs" to paste or import the list of client web apps to monitor.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            SkeuoButton(
              tone: SkeuoButtonTone.primary,
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => EditUrlsDialog(controller: c),
              ),
              icon: const Icon(Icons.add_link),
              label: 'Add Client URLs',
            ),
          ],
        ),
      );
    }

    final visibleEndpoints = _filteredAndSorted(c);

    return SkeuoPanel(
      showScrews: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.hub_outlined, size: 19, color: scheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Monitored Client Endpoints',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                  ),
                  const SizedBox(width: 8),
                  SkeuoLcdDisplay(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    borderRadius: 6,
                    child: Text(
                      '${visibleEndpoints.length}/${c.endpoints.length}',
                      /*
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF5EEAD4),
                      ),
                      */
                      // Gene - Nov, 30, 2026: Switched ClientMonitorView endpoints LCD counter to JetBrains Mono and Sky-Blue LCD accent.
                      style: TextStyle(
                        fontFamily: kMonoFontFamily,
                        fontFamilyFallback: kMonoFontFallback,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: np.lcdPrimaryAccent,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'SORT:',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  SkeuoButton(
                    compact: true,
                    isSelected: _sortOrder == ClientSortOrder.downFirst,
                    label: 'Down First',
                    onPressed: () =>
                        setState(() => _sortOrder = ClientSortOrder.downFirst),
                  ),
                  SkeuoButton(
                    compact: true,
                    isSelected: _sortOrder == ClientSortOrder.nameAsc,
                    label: 'Name A-Z',
                    onPressed: () =>
                        setState(() => _sortOrder = ClientSortOrder.nameAsc),
                  ),
                  SkeuoButton(
                    compact: true,
                    isSelected: _sortOrder == ClientSortOrder.latencyDesc,
                    label: 'Latency',
                    onPressed: () =>
                        setState(() => _sortOrder = ClientSortOrder.latencyDesc),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SkeuoSearchField(
            key: const ValueKey('client_url_search_field'),
            controller: _searchCtrl,
            hintText: 'Search client URLs by subdomain, domain, status code, or error...',
            onChanged: (val) => setState(() => _query = val),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              /*
              SkeuoFilterPill(
                label: 'All',
                count: c.endpoints.length,
                selected: _statusFilter == ClientStatusFilter.all,
                ledColor: const Color(0xFF3B82F6),
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.all),
              ),
              SkeuoFilterPill(
                label: 'Up',
                count: c.upCount,
                selected: _statusFilter == ClientStatusFilter.up,
                ledColor: const Color(0xFF10B981),
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.up),
              ),
              SkeuoFilterPill(
                label: 'Down',
                count: c.downCount,
                selected: _statusFilter == ClientStatusFilter.down,
                ledColor: const Color(0xFFEF4444),
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.down),
              ),
              SkeuoFilterPill(
                label: 'Paused',
                count: c.pausedCount,
                selected: _statusFilter == ClientStatusFilter.paused,
                ledColor: const Color(0xFF64748B),
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.paused),
              ),
              */
              // Gene - Nov, 30, 2026: Mapped endpoint filter pill LEDs to unified battery-health colors.
              SkeuoFilterPill(
                label: 'All',
                count: c.endpoints.length,
                selected: _statusFilter == ClientStatusFilter.all,
                ledColor: np.accentTeal,
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.all),
              ),
              SkeuoFilterPill(
                label: 'Up',
                count: c.upCount,
                selected: _statusFilter == ClientStatusFilter.up,
                ledColor: np.accentEmerald,
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.up),
              ),
              SkeuoFilterPill(
                label: 'Down',
                count: c.downCount,
                selected: _statusFilter == ClientStatusFilter.down,
                ledColor: np.accentRose,
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.down),
              ),
              SkeuoFilterPill(
                label: 'Paused',
                count: c.pausedCount,
                selected: _statusFilter == ClientStatusFilter.paused,
                ledColor: NeumorphicPalette.batterySlate,
                onTap: () => setState(() => _statusFilter = ClientStatusFilter.paused),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SkeuoInsetWell(
            padding: const EdgeInsets.all(8),
            child: visibleEndpoints.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.search_off_rounded, size: 34, color: scheme.outline),
                          const SizedBox(height: 8),
                          Text(
                            'No client URLs match your current search or status filter.',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SkeuoButton(
                            compact: true,
                            label: 'Reset Search & Filters',
                            icon: const Icon(Icons.filter_alt_off_outlined),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _query = '';
                                _statusFilter = ClientStatusFilter.all;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  )
                /*
                : Column(
                    children: [
                      for (int index = 0; index < visibleEndpoints.length; index++) ...[
                        if (index > 0) const SizedBox(height: 6),
                        _buildEndpointRow(
                          context,
                          scheme,
                          visibleEndpoints[index],
                          c.latestResults[visibleEndpoints[index].url],
                        ),
                      ],
                    ],
                  ),
                */
                // Gene - Nov, 12, 2026: Virtualized endpoint rows inside a bounded scrollable well with explicit ScrollController so large URL lists keep search/filter controls and activity logs in view.
                : ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          (MediaQuery.sizeOf(context).height - 500).clamp(240.0, 520.0),
                    ),
                    child: Scrollbar(
                      controller: _endpointScrollCtrl,
                      thumbVisibility: visibleEndpoints.length > 5,
                      /*
                      child: ListView.separated(
                        controller: _endpointScrollCtrl,
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(right: 6),
                        itemCount: visibleEndpoints.length,
                      */
                      // Gene - Nov, 30, 2026: Added inset padding around inner endpoint cards so soft shadows do not clip against the well edges.
                      child: ListView.separated(
                        controller: _endpointScrollCtrl,
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                        itemCount: visibleEndpoints.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (ctx, index) => _buildEndpointRow(
                          ctx,
                          scheme,
                          visibleEndpoints[index],
                          c.latestResults[visibleEndpoints[index].url],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndpointRow(
    BuildContext context,
    ColorScheme scheme,
    ClientEndpoint endpoint,
    ClientCheckResult? result,
  ) {
    final c = widget.controller;
    final history = c.historyFor(endpoint.url);
    final uptime = c.uptimePercentFor(endpoint.url);
    final isSingleChecking = c.checkingUrls.contains(endpoint.url);
    final isDown = endpoint.isEnabled && result != null && !result.isUp;
    final isMuted = c.isEndpointAcknowledged(endpoint.url);

    /*
    final (Widget statusBadge, Color ledColor) = !endpoint.isEnabled
        ? (
            const StatusBadge(
              label: 'PAUSED',
              color: Colors.grey,
              icon: Icons.pause_circle_outline,
            ),
            const Color(0xFF64748B),
          )
        : result == null
            ? (
                const StatusBadge(
                  label: 'PENDING',
                  color: Colors.blue,
                  icon: Icons.schedule,
                ),
                const Color(0xFF3B82F6),
              )
            : result.isUp
                ? (
                    StatusBadge(
                      label: 'UP ${result.statusCode ?? 200} (${result.latencyMs}ms)',
                      color: Colors.green,
                      icon: Icons.check_circle_outline,
                    ),
                    const Color(0xFF10B981),
                  )
                : (
                    StatusBadge(
                      label: result.error ?? 'DOWN',
                      color: Colors.red,
                      icon: Icons.error_outline,
                    ),
                    const Color(0xFFEF4444),
                  );

    return SkeuoPanel(
      isAlert: isDown && !isMuted,
      borderRadius: 9,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    */
    // Gene - Nov, 30, 2026: Unified endpoint status badges onto battery colors and reduced inner row card depth to 2.5 to prevent shadow clipping.
    final np = NeumorphicPalette.of(context);
    final (Widget statusBadge, Color ledColor) = !endpoint.isEnabled
        ? (
            const StatusBadge(
              label: 'PAUSED',
              color: NeumorphicPalette.batterySlate,
              icon: Icons.pause_circle_outline,
            ),
            NeumorphicPalette.batterySlate,
          )
        : result == null
            ? (
                StatusBadge(
                  label: 'PENDING',
                  color: np.accentTeal,
                  icon: Icons.schedule,
                ),
                np.accentTeal,
              )
            : result.isUp
                ? (
                    StatusBadge(
                      label: 'UP ${result.statusCode ?? 200} (${result.latencyMs}ms)',
                      color: np.accentEmerald,
                      icon: Icons.check_circle_outline,
                    ),
                    np.accentEmerald,
                  )
                : (
                    StatusBadge(
                      label: result.error ?? 'DOWN',
                      color: np.accentRose,
                      icon: Icons.error_outline,
                    ),
                    np.accentRose,
                  );

    return SkeuoPanel(
      depth: 2.5,
      isAlert: isDown && !isMuted,
      borderRadius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SkeuoLed(
            color: ledColor,
            size: 10,
            glow: endpoint.isEnabled,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      endpoint.subdomain,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: endpoint.isEnabled
                            ? scheme.onSurface
                            : scheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                    statusBadge,
                    if (uptime != null)
                      SkeuoLcdDisplay(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        borderRadius: 5,
                        child: Text(
                          '${uptime.toStringAsFixed(0)}% UP',
                          /*
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: uptime >= 99
                                ? const Color(0xFF34D399)
                                : uptime >= 80
                                    ? const Color(0xFFFBBF24)
                                    : const Color(0xFFF87171),
                          ),
                          */
                          // Gene - Nov, 30, 2026: Use JetBrains Mono tabular figures for endpoint uptime percentage and URL subtitle.
                          style: TextStyle(
                            fontFamily: kMonoFontFamily,
                            fontFamilyFallback: kMonoFontFallback,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: uptime >= 99
                                ? const Color(0xFF34D399)
                                : uptime >= 80
                                    ? const Color(0xFFFBBF24)
                                    : const Color(0xFFF87171),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  endpoint.url,
                  /*
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: scheme.outline,
                  ),
                  */
                  style: TextStyle(
                    fontFamily: kMonoFontFamily,
                    fontFamilyFallback: kMonoFontFallback,
                    fontSize: 11,
                    color: scheme.outline,
                  ),
                ),
                // Gene - Dec, 2, 2026: Show mapped broker App aliases under the endpoint URL.
                if (endpoint.brokerAppAliases.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.link_rounded,
                        size: 12,
                        color: np.accentTeal,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Broker apps: ${endpoint.brokerAppAliases.join(', ')}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: np.accentTeal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (history.isNotEmpty) ...[
            const SizedBox(width: 8),
            SkeuoHistoryStrip(history: history),
          ],
          const SizedBox(width: 8),
          if (isDown && !isMuted) ...[
            SkeuoButton(
              compact: true,
              tooltip: 'Mute alert for ${endpoint.subdomain}',
              icon: const Icon(Icons.notifications_off_outlined),
              onPressed: () => c.acknowledgeEndpoint(endpoint.url),
            ),
            const SizedBox(width: 4),
          ],
          SkeuoButton(
            compact: true,
            tooltip: 'Check ${endpoint.subdomain} now',
            icon: isSingleChecking
                ? const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            onPressed: !endpoint.isEnabled || isSingleChecking
                ? null
                : () => c.checkSingleEndpoint(endpoint),
          ),
          const SizedBox(width: 4),
          SkeuoButton(
            compact: true,
            tooltip: 'Copy URL (${endpoint.subdomain})',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () => _copyUrl(context, endpoint.url),
          ),
          const SizedBox(width: 4),
          // Gene - Nov, 24, 2026: Added 1-click Copy alert message button on endpoint rows in ClientMonitorView.
          SkeuoButton(
            key: ValueKey('copy_endpoint_alert_${endpoint.subdomain}'),
            compact: true,
            tooltip: 'Copy alert message (${endpoint.subdomain})',
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            onPressed: () => ClientMonitorView._copyClientAlertMessage(
              context,
              c,
              result ??
                  ClientCheckResult(
                    endpoint: endpoint,
                    isUp: true,
                    latencyMs: 0,
                    checkedAt: DateTime.now(),
                  ),
            ),
          ),
          const SizedBox(width: 4),
          SkeuoButton(
            compact: true,
            tooltip: 'Open ${endpoint.subdomain} in browser',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => widget.onOpenUrl(endpoint.url),
          ),
          const SizedBox(width: 4),
          // Gene - Dec, 2, 2026: Button to edit broker App aliases on each endpoint row.
          SkeuoButton(
            key: ValueKey('edit_aliases_${endpoint.subdomain}'),
            compact: true,
            isSelected: endpoint.brokerAppAliases.isNotEmpty,
            tooltip: endpoint.brokerAppAliases.isEmpty
                ? 'Map broker App names to ${endpoint.subdomain}'
                : 'Broker App aliases: ${endpoint.brokerAppAliases.join(', ')}',
            icon: const Icon(Icons.label_outline_rounded),
            onPressed: () => _editAliases(context, endpoint),
          ),
          const SizedBox(width: 10),
          SkeuoToggleSwitch(
            key: ValueKey('endpoint_switch_${endpoint.subdomain}'),
            tooltip: endpoint.isEnabled
                ? 'Pause ${endpoint.subdomain}'
                : 'Enable ${endpoint.subdomain}',
            value: endpoint.isEnabled,
            onChanged: (val) => c.toggleEndpoint(endpoint, val),
          ),
        ],
      ),
    );
  }
}
