// Gene - Dec, 8, 2026: click-to-copy panel listing alert descriptions sent to Teams
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../notify/sent_teams_alert.dart';
import 'skeuomorphic_widgets.dart';
import 'ui_components.dart';

/// Click-to-copy history card showing alert descriptions delivered to Teams.
class SentTeamsDescriptionsCard extends StatefulWidget {
  const SentTeamsDescriptionsCard({
    required this.history,
    super.key,
  });

  final SentTeamsAlertHistory history;

  @override
  State<SentTeamsDescriptionsCard> createState() =>
      _SentTeamsDescriptionsCardState();
}

class _SentTeamsDescriptionsCardState extends State<SentTeamsDescriptionsCard> {
  bool? _userExpanded;
  String? _lastCopiedId;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _copyItem(BuildContext context, SentTeamsAlert item) {
    Clipboard.setData(ClipboardData(text: item.message));
    setState(() => _lastCopiedId = item.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied: ${item.message}'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _clearAll() {
    setState(() {
      _lastCopiedId = null;
      _userExpanded = null;
    });
    unawaited(widget.history.clear());
  }

  static String _formatSentTime(DateTime t) {
    final local = t.toLocal();
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final sameDay =
        local.year == now.year && local.month == now.month && local.day == now.day;
    if (sameDay) {
      return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
    }
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final np = NeumorphicPalette.of(context);

    return ListenableBuilder(
      listenable: widget.history,
      builder: (context, _) {
        final items = widget.history.items;
        final expanded = _userExpanded ?? items.isNotEmpty;

        return SkeuoPanel(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => setState(() => _userExpanded = !expanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        if (items.isEmpty) ...[
                          const SkeuoLed(
                            size: 8.5,
                            color: NeumorphicPalette.batterySlate,
                            glow: false,
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.forum_outlined,
                            size: 17,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Sent Teams Descriptions',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                          SkeuoLcdDisplay(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            borderRadius: 6,
                            child: Text(
                              '0',
                              style: TextStyle(
                                fontFamily: kMonoFontFamily,
                                fontFamilyFallback: kMonoFontFallback,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: np.lcdPrimaryAccent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Sent alert descriptions appear here to click & copy',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ] else ...[
                          Expanded(
                            child: Row(
                              children: [
                                SkeuoLed(
                                  size: 8.5,
                                  color: np.accentTeal,
                                  glow: true,
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.forum_outlined,
                                  size: 17,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    'Sent Teams Descriptions',
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SkeuoLcdDisplay(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  borderRadius: 6,
                                  child: Text(
                                    '${items.length}',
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
                          ),
                          const SizedBox(width: 8),
                          SkeuoButton(
                            key: const ValueKey('copy_latest_teams_description'),
                            compact: true,
                            tooltip: 'Copy latest sent Teams description',
                            icon: const Icon(Icons.copy_rounded, size: 14),
                            label: 'Copy latest',
                            onPressed: () => _copyItem(context, items.first),
                          ),
                          const SizedBox(width: 6),
                          SkeuoButton(
                            key: const ValueKey('clear_sent_teams_descriptions'),
                            compact: true,
                            tooltip: 'Clear sent Teams descriptions',
                            icon: const Icon(
                              Icons.delete_sweep_outlined,
                              size: 14,
                            ),
                            label: 'Clear',
                            onPressed: _clearAll,
                          ),
                        ],
                        const SizedBox(width: 6),
                        Icon(
                          expanded ? Icons.expand_less : Icons.expand_more,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (expanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: items.isEmpty
                      ? SkeuoInsetWell(
                          padding: const EdgeInsets.all(14),
                          borderRadius: 12,
                          child: Text(
                            'No alert descriptions sent to Teams yet. When a Broker or Client URL alert is sent to Teams, its description will show up here so you can click to copy and paste it anywhere.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : SkeuoInsetWell(
                          padding: const EdgeInsets.all(8),
                          borderRadius: 12,
                          child: items.length <= 3
                              ? Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Column(
                                    children: [
                                      for (int i = 0; i < items.length; i++) ...[
                                        if (i > 0) const SizedBox(height: 8),
                                        _buildItemCard(context, items[i]),
                                      ],
                                    ],
                                  ),
                                )
                              : ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 280,
                                  ),
                                  child: Scrollbar(
                                    controller: _scrollController,
                                    thumbVisibility: true,
                                    child: ListView.separated(
                                      controller: _scrollController,
                                      shrinkWrap: true,
                                      padding: const EdgeInsets.fromLTRB(
                                        4,
                                        4,
                                        10,
                                        4,
                                      ),
                                      itemCount: items.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 8),
                                      itemBuilder: (ctx, i) =>
                                          _buildItemCard(ctx, items[i]),
                                    ),
                                  ),
                                ),
                        ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildItemCard(BuildContext context, SentTeamsAlert item) {
    final scheme = Theme.of(context).colorScheme;
    final np = NeumorphicPalette.of(context);
    final isCopied = _lastCopiedId == item.id;
    final isBroker = item.source == SentTeamsSource.broker;

    return SkeuoPanel(
      depth: 2.5,
      borderRadius: 12,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Material(
          type: MaterialType.transparency,
          child: Tooltip(
            message: 'Click to copy description',
            child: InkWell(
              key: ValueKey('sent_teams_item_${item.id}'),
              onTap: () => _copyItem(context, item),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _formatSentTime(item.sentAt),
                          style: TextStyle(
                            fontFamily: kMonoFontFamily,
                            fontFamilyFallback: kMonoFontFallback,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        StatusBadge(
                          label: isBroker ? 'Broker' : 'Client URL',
                          color: isBroker ? np.accentTeal : np.accentAmber,
                          isPill: false,
                        ),
                        if (item.title.isNotEmpty)
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        if (item.targets.isNotEmpty)
                          Text(
                            'to ${item.targets.join(', ')}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SkeuoInsetWell(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      borderRadius: 9,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.message,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (isCopied)
                            StatusBadge(
                              label: 'Copied',
                              color: np.accentEmerald,
                              icon: Icons.check_rounded,
                              isPill: false,
                            )
                          else
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.copy_outlined,
                                  size: 14,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Copy',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
