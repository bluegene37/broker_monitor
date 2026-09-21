import 'package:flutter/material.dart';

import '../client_monitor/client_monitor_controller.dart';
import '../models/client_endpoint.dart';
import 'edit_urls_dialog.dart';
import 'ui_components.dart';

/// The Client URLs view displaying synthetic health check statuses,
/// failing subdomains, and URL management actions.
class ClientMonitorView extends StatelessWidget {
  const ClientMonitorView({required this.controller, super.key});

  final ClientMonitorController controller;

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
              _FailingClientsSection(failing: failing),
              const SizedBox(height: 16),
            ],
            _AllClientsSection(controller: c),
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
    final scheme = Theme.of(context).colorScheme;

    String lastCheckedStr = 'Never';
    if (c.lastChecked != null) {
      final diff = DateTime.now().difference(c.lastChecked!);
      lastCheckedStr = diff.inSeconds < 60
          ? '${diff.inSeconds}s ago'
          : '${diff.inMinutes}m ago';
    }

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
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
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
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      'Checked: $lastCheckedStr',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.outline,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Check now',
              onPressed: c.checking ? null : c.checkNow,
              icon: c.checking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => EditUrlsDialog(controller: c),
              ),
              icon: const Icon(Icons.edit_note),
              label: const Text('Edit URLs'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FailingClientsSection extends StatelessWidget {
  const _FailingClientsSection({required this.failing});

  final List<ClientCheckResult> failing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: scheme.errorContainer.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.error.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: scheme.error, size: 22),
                const SizedBox(width: 8),
                Text(
                  '${failing.length} Failing Client(s) - Attention Needed',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in failing)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                color: scheme.surfaceContainerLowest,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.errorContainer,
                    child: Icon(Icons.warning_amber_rounded, color: scheme.error, size: 20),
                  ),
                  title: Row(
                    children: [
                      Text(
                        item.subdomain,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: item.error ?? 'DOWN',
                        color: Colors.red,
                        isPill: false,
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${item.url}  •  Latency: ${item.latencyMs}ms',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: scheme.outline,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AllClientsSection extends StatelessWidget {
  const _AllClientsSection({required this.controller});

  final ClientMonitorController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final scheme = Theme.of(context).colorScheme;

    if (c.endpoints.isEmpty) {
      return Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(Icons.link_off, size: 48, color: scheme.outline),
              const SizedBox(height: 12),
              const Text(
                'No client URLs configured yet.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Click "Edit URLs" to paste the list of client web apps to monitor.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => EditUrlsDialog(controller: c),
                ),
                icon: const Icon(Icons.add_link),
                label: const Text('Add Client URLs'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.hub_outlined, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Monitored Client Endpoints',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${c.endpoints.length}',
                    style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: c.endpoints.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final endpoint = c.endpoints[index];
                final result = c.latestResults[endpoint.url];

                Widget statusBadge;
                if (!endpoint.isEnabled) {
                  statusBadge = const StatusBadge(
                    label: 'PAUSED',
                    color: Colors.grey,
                    icon: Icons.pause_circle_outline,
                  );
                } else if (result == null) {
                  statusBadge = const StatusBadge(
                    label: 'PENDING',
                    color: Colors.blue,
                    icon: Icons.schedule,
                  );
                } else if (result.isUp) {
                  statusBadge = StatusBadge(
                    label: 'UP ${result.statusCode ?? 200} (${result.latencyMs}ms)',
                    color: Colors.green,
                    icon: Icons.check_circle_outline,
                  );
                } else {
                  statusBadge = StatusBadge(
                    label: result.error ?? 'DOWN',
                    color: Colors.red,
                    icon: Icons.error_outline,
                  );
                }

                final avatarBg = endpoint.isEnabled
                    ? (result?.isUp ?? true
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.red.withValues(alpha: 0.15))
                    : scheme.surfaceContainerHighest.withValues(alpha: 0.5);

                final avatarFg = endpoint.isEnabled
                    ? (result?.isUp ?? true ? Colors.green : Colors.red)
                    : scheme.outline;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: CircleAvatar(
                      backgroundColor: avatarBg,
                      child: Text(
                        endpoint.subdomain.isNotEmpty
                            ? endpoint.subdomain.substring(0, 1).toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: avatarFg,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Text(
                          endpoint.subdomain,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        const SizedBox(width: 8),
                        statusBadge,
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        endpoint.url,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          color: scheme.outline,
                        ),
                      ),
                    ),
                    trailing: Switch.adaptive(
                      value: endpoint.isEnabled,
                      onChanged: (val) => controller.toggleEndpoint(endpoint, val),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
