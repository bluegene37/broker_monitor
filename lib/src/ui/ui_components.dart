import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Gene - Nov, 12, 2026: Imported skeuomorphic hardware primitives for beveled KPI modules, jewel LED status badges, stamped metallic tags, and smoked-glass CRT log console.
import 'skeuomorphic_widgets.dart';

/*
/// Clean KPI metric card for dashboard overview stats.
class KpiMetricCard extends StatelessWidget {
  const KpiMetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.accentColor,
    this.subtitle,
    this.trailing,
    this.onTap,
    super.key,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color? accentColor;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
*/
// Gene - Nov, 30, 2026: Added optional batteryRatio and batteryColor parameters to KpiMetricCard for segmented battery health gauges.
/// Clean KPI metric card for dashboard overview stats.
class KpiMetricCard extends StatelessWidget {
  const KpiMetricCard({
    required this.title,
    required this.value,
    required this.icon,
    this.accentColor,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.batteryRatio,
    this.batteryColor,
    super.key,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color? accentColor;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double? batteryRatio;
  final Color? batteryColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = accentColor ?? scheme.primary;
    /*
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.outline,
                        fontSize: 11,
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    */
    /*
    // Gene - Nov, 12, 2026: Redesigned KpiMetricCard as a skeuomorphic brushed-metal instrument gauge with jewel LED indicator and recessed smoked-glass LCD readout.
    final p = SkeuoPalette.of(context);
    final lcdValueColor = color == Colors.red
        ? const Color(0xFFFF6B6B)
        : color == Colors.green
            ? const Color(0xFF34D399)
            : const Color(0xFF5EEAD4);

    Widget panel = SkeuoPanel(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      showScrews: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: p.wellBg,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: p.wellInnerShadow, width: 0.9),
                ),
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 0.7,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SkeuoLed(size: 8.5, color: color),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: SkeuoLcdDisplay(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: lcdValueColor,
                      ),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
    */
    // Gene - Nov, 30, 2026: Replaced SkeuoPalette references in KpiMetricCard with NeumorphicPalette carved sockets, unified battery colors, tabular digits, and optional NeumorphicBatteryBar.
    final np = NeumorphicPalette.of(context);
    final lcdValueColor = np.lcdAccentFor(color);

    Widget panel = SkeuoPanel(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      showScrews: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5.5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [np.concaveTopLeft, np.concaveBottomRight],
                  ),
                  borderRadius: BorderRadius.circular(9),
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
                child: Icon(icon, size: 15, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 0.7,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SkeuoLed(size: 8.5, color: color),
              if (trailing != null) ...[
                const SizedBox(width: 6),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: SkeuoLcdDisplay(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          /*
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: lcdValueColor,
                          ),
                          */
                          // Gene - Nov, 30, 2026: Use JetBrains Mono telemetry font in KPI LCD readouts.
                          style: TextStyle(
                            fontFamily: kMonoFontFamily,
                            fontFamilyFallback: kMonoFontFallback,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: lcdValueColor,
                          ),
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF94A3B8),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (batteryRatio != null) ...[
                    const SizedBox(height: 6),
                    NeumorphicBatteryBar(
                      ratio: batteryRatio!,
                      activeColor: batteryColor != null
                          ? np.lcdAccentFor(batteryColor!)
                          : lcdValueColor,
                      height: 5,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      panel = GestureDetector(onTap: onTap, child: panel);
    }
    return panel;
  }
}

/// A compact pill badge for severity, health, and status indicators.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.color,
    this.icon,
    this.isPill = true,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool isPill;

  @override
  Widget build(BuildContext context) {
    /*
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(isPill ? 16 : 6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
    */
    /*
    // Gene - Nov, 12, 2026: Upgraded StatusBadge to a skeuomorphic anodized bezel housing a 3D jewel LED lamp and high-contrast status label.
    final p = SkeuoPalette.of(context);
    final effectiveTextColor = p.isDark
        ? HSLColor.fromColor(color)
            .withLightness(
              (HSLColor.fromColor(color).lightness + 0.18).clamp(0.65, 0.92),
            )
            .toColor()
        : HSLColor.fromColor(color)
            .withLightness(
              (HSLColor.fromColor(color).lightness - 0.14).clamp(0.18, 0.42),
            )
            .toColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: p.isDark ? 0.24 : 0.18),
            color.withValues(alpha: p.isDark ? 0.12 : 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(isPill ? 16 : 6),
        border: Border.all(color: color.withValues(alpha: 0.48), width: 1),
        boxShadow: [
          BoxShadow(
            color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.12 : 0.55),
            offset: const Offset(0, -0.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeuoLed(
            size: 7.5,
            color: color,
            glow: color != Colors.grey,
          ),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(icon, size: 12, color: effectiveTextColor),
          ],
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.25,
              color: effectiveTextColor,
            ),
          ),
        ],
      ),
    );
    */
    // Gene - Nov, 30, 2026: Switched StatusBadge from SkeuoPalette to NeumorphicPalette with soft clay shadows and battery-slate inactive check.
    final np = NeumorphicPalette.of(context);
    final effectiveTextColor = np.isDark
        ? HSLColor.fromColor(color)
            .withLightness(
              (HSLColor.fromColor(color).lightness + 0.18).clamp(0.65, 0.92),
            )
            .toColor()
        : HSLColor.fromColor(color)
            .withLightness(
              (HSLColor.fromColor(color).lightness - 0.16).clamp(0.18, 0.40),
            )
            .toColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: np.isDark ? 0.22 : 0.16),
            color.withValues(alpha: np.isDark ? 0.11 : 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(isPill ? 16 : 8),
        border: Border.all(color: color.withValues(alpha: 0.42), width: 1),
        boxShadow: [
          BoxShadow(
            color: np.shadowDark.withValues(alpha: 0.45),
            offset: const Offset(1.5, 1.5),
            blurRadius: 3,
          ),
          BoxShadow(
            color: np.shadowLight.withValues(alpha: np.isDark ? 0.35 : 0.75),
            offset: const Offset(-1, -1),
            blurRadius: 3,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeuoLed(
            size: 7.5,
            color: color,
            glow: color != Colors.grey && color != NeumorphicPalette.batterySlate,
          ),
          if (icon != null) ...[
            const SizedBox(width: 4),
            Icon(icon, size: 12, color: effectiveTextColor),
          ],
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.25,
              color: effectiveTextColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact monospace tag for metadata (apps, servers, codes).
class TagPill extends StatelessWidget {
  const TagPill({required this.text, this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    /*
    final p = SkeuoPalette.of(context);
    */
    /*
    // Gene - Nov, 12, 2026: Styled TagPill as an embossed metallic nameplate tag.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.buttonTop, p.buttonBottom],
        ),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color ?? p.borderDark, width: 0.9),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
    );
    */
    // Gene - Nov, 30, 2026: Upgraded TagPill to a soft convex Neumorphic clay pill with dual shadows and tabular figures.
    final np = NeumorphicPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [np.convexTopLeft, np.convexBottomRight],
        ),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: color?.withValues(alpha: 0.55) ?? np.rimBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: np.shadowDark.withValues(alpha: 0.65),
            offset: const Offset(1.5, 1.5),
            blurRadius: 3,
          ),
          BoxShadow(
            color: np.shadowLight.withValues(alpha: np.isDark ? 0.45 : 0.85),
            offset: const Offset(-1.5, -1.5),
            blurRadius: 3,
          ),
        ],
      ),
      child: Text(
        text,
        /*
        style: TextStyle(
          fontFamily: 'monospace',
          fontFeatures: const [FontFeature.tabularFigures()],
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        */
        // Gene - Nov, 30, 2026: Use JetBrains Mono font for TagPill badges.
        style: TextStyle(
          fontFamily: kMonoFontFamily,
          fontFamilyFallback: kMonoFontFallback,
          fontFeatures: const [FontFeature.tabularFigures()],
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}

/// Modern console terminal card for activity logs.
class TerminalLogCard extends StatefulWidget {
  const TerminalLogCard({
    required this.title,
    required this.lines,
    this.emptyMessage = 'No activity logged yet.',
    this.maxLinesVisible = 50,
    super.key,
  });

  final String title;
  final List<String> lines;
  final String emptyMessage;
  final int maxLinesVisible;

  @override
  State<TerminalLogCard> createState() => _TerminalLogCardState();
}

class _TerminalLogCardState extends State<TerminalLogCard> {
  bool _expanded = false;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _copy(BuildContext context) {
    final text = widget.lines.take(widget.maxLinesVisible).join('\n');
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Log copied to clipboard'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    /*
    final p = SkeuoPalette.of(context);
    */
    // Gene - Nov, 30, 2026: Switched TerminalLogCard recessed console viewport and log severity hues from SkeuoPalette to NeumorphicPalette.
    final np = NeumorphicPalette.of(context);
    final displayLines = widget.lines.take(widget.maxLinesVisible).toList();
    /*
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [ ... ],
      ),
    );
    */
    // Gene - Nov, 12, 2026: Upgraded TerminalLogCard into a skeuomorphic rackmount CRT/OLED diagnostic console with smoked-glass recessed log viewport.
    return SkeuoPanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  SkeuoLed(
                    size: 8.5,
                    color: widget.lines.isNotEmpty
                        ? np.accentEmerald
                        : NeumorphicPalette.batterySlate,
                    glow: widget.lines.isNotEmpty,
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.terminal_outlined, size: 17, color: scheme.primary),
                  const SizedBox(width: 7),
                  Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 8),
                  SkeuoLcdDisplay(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    borderRadius: 6,
                    child: Text(
                      '${widget.lines.length}',
                      /*
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF5EEAD4),
                      ),
                      */
                      // Gene - Nov, 30, 2026: Switched TerminalLogCard count badge to JetBrains Mono and Sky-Blue LCD accent.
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
                  if (widget.lines.isNotEmpty) ...[
                    SkeuoButton(
                      compact: true,
                      tooltip: 'Copy visible log lines',
                      icon: const Icon(Icons.copy_outlined, size: 14),
                      label: 'Copy',
                      onPressed: () => _copy(context),
                    ),
                    const SizedBox(width: 8),
                  ],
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
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 280),
                /*
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [p.lcdBgTop, p.lcdBgBottom],
                  ),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: p.lcdBorder, width: 1.2),
                ),
                */
                // Gene - Nov, 30, 2026: Styled expanded TerminalLogCard bay with Neumorphic recessed LCD tones and soft outer catch-light.
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [np.lcdRecessedTop, np.lcdRecessedBottom],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: np.shadowDark, width: 1.1),
                  boxShadow: [
                    BoxShadow(
                      color: np.shadowLight.withValues(alpha: np.isDark ? 0.4 : 0.85),
                      offset: const Offset(1.2, 1.2),
                      blurRadius: 1.5,
                    ),
                  ],
                ),
                child: displayLines.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          widget.emptyMessage,
                          /*
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                          */
                          // Gene - Nov, 30, 2026: Use JetBrains Mono font in TerminalLogCard empty state.
                          style: const TextStyle(
                            fontFamily: kMonoFontFamily,
                            fontFamilyFallback: kMonoFontFallback,
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      )
                    : Scrollbar(
                        controller: _scrollController,
                        thumbVisibility: true,
                        child: ListView.builder(
                          controller: _scrollController,
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(12),
                          itemCount: displayLines.length,
                          itemBuilder: (context, index) {
                            final line = displayLines[index];
                            final isAlertLine = line.contains('🔴') ||
                                line.contains('Alert:') ||
                                line.contains('failed');
                            final isWarnLine = line.contains('⚠️');
                            final isOkLine = line.contains('🟢');
                            final lineColor = isAlertLine
                                ? np.lcdAccentFor(np.accentRose)
                                : isWarnLine
                                    ? np.lcdAccentFor(np.accentAmber)
                                    : isOkLine
                                        ? np.lcdAccentFor(np.accentEmerald)
                                        : const Color(0xFFCBD5E1);
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 34,
                                    child: Text(
                                      '${index + 1}'.padLeft(2, '0'),
                                      /*
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                      */
                                      // Gene - Nov, 30, 2026: Use JetBrains Mono tabular figures in TerminalLogCard line numbers and console output.
                                      style: const TextStyle(
                                        fontFamily: kMonoFontFamily,
                                        fontFamilyFallback: kMonoFontFallback,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      line,
                                      /*
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        color: lineColor,
                                      ),
                                      */
                                      style: TextStyle(
                                        fontFamily: kMonoFontFamily,
                                        fontFamilyFallback: kMonoFontFallback,
                                        fontSize: 12,
                                        color: lineColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
