import 'package:flutter/material.dart';

import '../client_monitor/client_monitor_controller.dart';
import '../models/client_endpoint.dart';
import 'edit_urls_dialog.dart';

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
            ExpansionTile(
              title: const Text('Client Check Activity Log'),
              children: [
                if (c.log.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('No check logs yet.'),
                  )
                else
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
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    avatar: const Icon(Icons.language, size: 18),
                    label: Text('${c.endpoints.length} Total URLs'),
                  ),
                  Chip(
                    avatar: const Icon(Icons.check_circle, size: 18, color: Colors.green),
                    label: Text('${c.upCount} Up'),
                    backgroundColor: Colors.green.withValues(alpha: 0.1),
                    side: BorderSide(color: Colors.green.withValues(alpha: 0.3)),
                  ),
                  if (c.downCount > 0)
                    Chip(
                      avatar: const Icon(Icons.error, size: 18, color: Colors.red),
                      label: Text('${c.downCount} Down'),
                      backgroundColor: Colors.red.withValues(alpha: 0.1),
                      side: BorderSide(color: Colors.red.withValues(alpha: 0.3)),
                    ),
                  Text(
                    'Last checked: $lastCheckedStr',
                    style: TextStyle(fontSize: 12, color: scheme.outline),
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
      color: scheme.errorContainer.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.error, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error, color: scheme.error, size: 24),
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
                margin: const EdgeInsets.only(bottom: 8),
                color: scheme.surface,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.errorContainer,
                    child: Icon(Icons.warning_amber, color: scheme.error),
                  ),
                  title: Row(
                    children: [
                      Text(
                        item.subdomain,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.error ?? 'DOWN',
                          style: TextStyle(
                            color: scheme.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${item.url} • Latency: ${item.latencyMs}ms',
                    style: TextStyle(fontSize: 12, color: scheme.outline),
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
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Icon(Icons.link_off, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text(
                'No client URLs configured yet.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text('Click "Edit URLs" to paste the list of client web apps to monitor.'),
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Monitored Client Endpoints (${c.endpoints.length})',
                  style: Theme.of(context).textTheme.titleMedium,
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
                  statusBadge = const Chip(
                    label: Text('Paused', style: TextStyle(fontSize: 11)),
                    padding: EdgeInsets.zero,
                  );
                } else if (result == null) {
                  statusBadge = const Chip(
                    avatar: Icon(Icons.schedule, size: 14),
                    label: Text('Pending', style: TextStyle(fontSize: 11)),
                    padding: EdgeInsets.zero,
                  );
                } else if (result.isUp) {
                  statusBadge = Chip(
                    backgroundColor: Colors.green.withValues(alpha: 0.15),
                    avatar: const Icon(Icons.check_circle, size: 14, color: Colors.green),
                    label: Text(
                      'UP ${result.statusCode ?? 200} (${result.latencyMs}ms)',
                      style: const TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    padding: EdgeInsets.zero,
                  );
                } else {
                  statusBadge = Chip(
                    backgroundColor: Colors.red.withValues(alpha: 0.15),
                    avatar: const Icon(Icons.error, size: 14, color: Colors.red),
                    label: Text(
                      result.error ?? 'DOWN',
                      style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    padding: EdgeInsets.zero,
                  );
                }

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: endpoint.isEnabled
                        ? (result?.isUp ?? true ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2))
                        : scheme.surfaceContainerHighest,
                    child: Text(
                      endpoint.subdomain.isNotEmpty
                          ? endpoint.subdomain.substring(0, 1).toUpperCase()
                          : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: endpoint.isEnabled
                            ? (result?.isUp ?? true ? Colors.green : Colors.red)
                            : scheme.outline,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Text(
                        endpoint.subdomain,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      statusBadge,
                    ],
                  ),
                  subtitle: Text(
                    endpoint.url,
                    style: TextStyle(fontSize: 12, color: scheme.outline),
                  ),
                  trailing: Switch(
                    value: endpoint.isEnabled,
                    onChanged: (val) => controller.toggleEndpoint(endpoint, val),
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
