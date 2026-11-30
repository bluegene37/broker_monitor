// Gene - Nov, 12, 2026: Created Neumorphic (Soft UI) Design System for Broker Monitor (monochromatic extruded clay surfaces, dual opposing top-left highlight & bottom-right drop shadows, concave pressed inset wells, convex-to-concave tactile push buttons, carved toggle tracks with spherical thumbs, and recessed dimple status indicators).
import 'package:flutter/material.dart';

import '../models/client_endpoint.dart';

// Gene - Nov, 30, 2026: Bundled UI and telemetry monospace font family constants.
const String kUiFontFamily = 'PlusJakartaSans';
const List<String> kUiFontFallback = ['.SF Pro Text', 'Helvetica Neue', 'Segoe UI'];
const String kMonoFontFamily = 'JetBrainsMono';
const List<String> kMonoFontFallback = ['SF Mono', 'Menlo', 'Consolas', 'monospace'];

/// Theme extension defining the Neumorphic (Soft UI) surface, shadow, and extrusion tokens.
@immutable
class NeumorphicPalette extends ThemeExtension<NeumorphicPalette> {
  const NeumorphicPalette({
    required this.isDark,
    required this.baseBg,
    required this.convexTopLeft,
    required this.convexBottomRight,
    required this.concaveTopLeft,
    required this.concaveBottomRight,
    required this.shadowLight,
    required this.shadowDark,
    required this.alertTopLeft,
    required this.alertBottomRight,
    required this.rimBorder,
    required this.lcdRecessedTop,
    required this.lcdRecessedBottom,
    required this.primaryTopLeft,
    required this.primaryBottomRight,
    required this.dangerTopLeft,
    required this.dangerBottomRight,
    required this.accentEmerald,
    required this.accentRose,
    required this.accentAmber,
    required this.accentTeal,
  });

  final bool isDark;
  final Color baseBg;
  final Color convexTopLeft;
  final Color convexBottomRight;
  final Color concaveTopLeft;
  final Color concaveBottomRight;
  final Color shadowLight;
  final Color shadowDark;
  final Color alertTopLeft;
  final Color alertBottomRight;
  final Color rimBorder;
  final Color lcdRecessedTop;
  final Color lcdRecessedBottom;
  final Color primaryTopLeft;
  final Color primaryBottomRight;
  final Color dangerTopLeft;
  final Color dangerBottomRight;
  final Color accentEmerald;
  final Color accentRose;
  final Color accentAmber;
  final Color accentTeal;

  // Gene - Nov, 12, 2026: Added semantic alias getters on NeumorphicPalette for clay surface, dual shadow, concave well, and alert header tokens.
  Color get baseClay => baseBg;
  Color get lightShadow => shadowLight;
  Color get darkShadow => shadowDark;
  Color get concaveCenter => concaveTopLeft;
  Color get alertConvexTopLeft => alertTopLeft;
  Color get alertConvexBottomRight => alertBottomRight;

  // Gene - Nov, 30, 2026: Unified battery-health slate color and Crisp Cobalt/Sky-Blue semantic aliases & LCD accent helpers.
  static const Color batterySlate = Color(0xFF64748B);
  Color get accentPrimary => accentTeal;
  Color get accentBlue => accentTeal;
  Color get lcdPrimaryAccent => const Color(0xFF38BDF8);

  Color batteryColorForRatio(double ratio) {
    if (ratio >= 0.99) return accentEmerald;
    if (ratio >= 0.70) return accentAmber;
    return accentRose;
  }

  /*
  Color lcdAccentFor(Color accent) {
    if (accent == accentRose ||
        accent == Colors.red ||
        accent == const Color(0xFFEF4444)) {
      return const Color(0xFFFF6B7A);
    }
    if (accent == accentAmber ||
        accent == Colors.orange ||
        accent == Colors.amber ||
        accent == Colors.amber.shade800) {
      return const Color(0xFFFBBF24);
    }
    if (accent == accentEmerald || accent == Colors.green) {
      return const Color(0xFF34D399);
    }
    if (accent == batterySlate || accent == Colors.grey) {
      return const Color(0xFF94A3B8);
    }
    return const Color(0xFF5EEAD4);
  }
  */
  Color lcdAccentFor(Color accent) {
    if (accent == accentRose ||
        accent == Colors.red ||
        accent == const Color(0xFFEF4444)) {
      return const Color(0xFFFF6B7A);
    }
    if (accent == accentAmber ||
        accent == Colors.orange ||
        accent == Colors.amber ||
        accent == Colors.amber.shade800) {
      return const Color(0xFFFBBF24);
    }
    if (accent == accentEmerald || accent == Colors.green) {
      return const Color(0xFF34D399);
    }
    if (accent == batterySlate || accent == Colors.grey) {
      return const Color(0xFF94A3B8);
    }
    return lcdPrimaryAccent;
  }

  /*
  /// Light Mode: Porcelain Alabaster Soft Clay
  static const light = NeumorphicPalette(
    isDark: false,
    baseBg: Color(0xFFE4EBF5),
    convexTopLeft: Color(0xFFEDF3FC),
    convexBottomRight: Color(0xFFDCE4F0),
    concaveTopLeft: Color(0xFFD0DAE8),
    concaveBottomRight: Color(0xFFF4F8FD),
    shadowLight: Color(0xFFFFFFFF),
    shadowDark: Color(0xFFBCC7D6),
    alertTopLeft: Color(0xFFFAE6E9),
    alertBottomRight: Color(0xFFF3D2D7),
    rimBorder: Color(0x66FFFFFF),
    lcdRecessedTop: Color(0xFF161C26),
    lcdRecessedBottom: Color(0xFF1F2836),
    primaryTopLeft: Color(0xFF14B8A6),
    primaryBottomRight: Color(0xFF0D9488),
    dangerTopLeft: Color(0xFFF43F5E),
    dangerBottomRight: Color(0xFFE11D48),
    accentEmerald: Color(0xFF10B981),
    accentRose: Color(0xFFF43F5E),
    accentAmber: Color(0xFFF59E0B),
    accentTeal: Color(0xFF0D9488),
  );
  */
  /*
  // Gene - Nov, 30, 2026: Softened Light-mode LCD bay tones to harmonize with Porcelain Alabaster soft clay while preserving baseClay/shadow invariants.
  /// Light Mode: Porcelain Alabaster Soft Clay
  static const light = NeumorphicPalette(
    isDark: false,
    baseBg: Color(0xFFE4EBF5),
    convexTopLeft: Color(0xFFEDF3FC),
    convexBottomRight: Color(0xFFDCE4F0),
    concaveTopLeft: Color(0xFFD0DAE8),
    concaveBottomRight: Color(0xFFF4F8FD),
    shadowLight: Color(0xFFFFFFFF),
    shadowDark: Color(0xFFBCC7D6),
    alertTopLeft: Color(0xFFFAE6E9),
    alertBottomRight: Color(0xFFF3D2D7),
    rimBorder: Color(0x66FFFFFF),
    lcdRecessedTop: Color(0xFF1E293B),
    lcdRecessedBottom: Color(0xFF273449),
    primaryTopLeft: Color(0xFF14B8A6),
    primaryBottomRight: Color(0xFF0D9488),
    dangerTopLeft: Color(0xFFF43F5E),
    dangerBottomRight: Color(0xFFE11D48),
    accentEmerald: Color(0xFF10B981),
    accentRose: Color(0xFFF43F5E),
    accentAmber: Color(0xFFF59E0B),
    accentTeal: Color(0xFF0D9488),
  );

  /// Dark Mode: Matte Obsidian Slate Soft Clay
  static const dark = NeumorphicPalette(
    isDark: true,
    baseBg: Color(0xFF1E232E),
    convexTopLeft: Color(0xFF232936),
    convexBottomRight: Color(0xFF191E28),
    concaveTopLeft: Color(0xFF141820),
    concaveBottomRight: Color(0xFF262C3A),
    shadowLight: Color(0xFF2A3140),
    shadowDark: Color(0xFF12151C),
    alertTopLeft: Color(0xFF361B22),
    alertBottomRight: Color(0xFF261217),
    rimBorder: Color(0x14FFFFFF),
    lcdRecessedTop: Color(0xFF10141C),
    lcdRecessedBottom: Color(0xFF171C27),
    primaryTopLeft: Color(0xFF14B8A6),
    primaryBottomRight: Color(0xFF0F766E),
    dangerTopLeft: Color(0xFFF43F5E),
    dangerBottomRight: Color(0xFFBE123C),
    accentEmerald: Color(0xFF10B981),
    accentRose: Color(0xFFF43F5E),
    accentAmber: Color(0xFFF59E0B),
    accentTeal: Color(0xFF14B8A6),
  );
  */
  // Gene - Nov, 30, 2026: Switched Neumorphic Light & Dark primary/LCD palettes to Crisp Cobalt Blue while preserving Porcelain Alabaster/Obsidian Slate base clay & battery health colors.
  /// Light Mode: Porcelain Alabaster Soft Clay with Crisp Cobalt Blue
  static const light = NeumorphicPalette(
    isDark: false,
    baseBg: Color(0xFFE4EBF5),
    convexTopLeft: Color(0xFFEDF3FC),
    convexBottomRight: Color(0xFFDCE4F0),
    concaveTopLeft: Color(0xFFD0DAE8),
    concaveBottomRight: Color(0xFFF4F8FD),
    shadowLight: Color(0xFFFFFFFF),
    shadowDark: Color(0xFFBCC7D6),
    alertTopLeft: Color(0xFFFAE6E9),
    alertBottomRight: Color(0xFFF3D2D7),
    rimBorder: Color(0x66FFFFFF),
    lcdRecessedTop: Color(0xFF172033),
    lcdRecessedBottom: Color(0xFF202C45),
    primaryTopLeft: Color(0xFF3B82F6),
    primaryBottomRight: Color(0xFF2563EB),
    dangerTopLeft: Color(0xFFF43F5E),
    dangerBottomRight: Color(0xFFE11D48),
    accentEmerald: Color(0xFF10B981),
    accentRose: Color(0xFFF43F5E),
    accentAmber: Color(0xFFF59E0B),
    accentTeal: Color(0xFF2563EB),
  );

  /// Dark Mode: Matte Obsidian Slate Soft Clay with Crisp Cobalt Blue
  static const dark = NeumorphicPalette(
    isDark: true,
    baseBg: Color(0xFF1E232E),
    convexTopLeft: Color(0xFF232936),
    convexBottomRight: Color(0xFF191E28),
    concaveTopLeft: Color(0xFF141820),
    concaveBottomRight: Color(0xFF262C3A),
    shadowLight: Color(0xFF2A3140),
    shadowDark: Color(0xFF12151C),
    alertTopLeft: Color(0xFF361B22),
    alertBottomRight: Color(0xFF261217),
    rimBorder: Color(0x14FFFFFF),
    lcdRecessedTop: Color(0xFF0E1422),
    lcdRecessedBottom: Color(0xFF151E31),
    primaryTopLeft: Color(0xFF3B82F6),
    primaryBottomRight: Color(0xFF1D4ED8),
    dangerTopLeft: Color(0xFFF43F5E),
    dangerBottomRight: Color(0xFFBE123C),
    accentEmerald: Color(0xFF10B981),
    accentRose: Color(0xFFF43F5E),
    accentAmber: Color(0xFFF59E0B),
    accentTeal: Color(0xFF3B82F6),
  );

  static NeumorphicPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<NeumorphicPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  NeumorphicPalette copyWith({bool? isDark}) => this;

  @override
  NeumorphicPalette lerp(
    covariant ThemeExtension<NeumorphicPalette>? other,
    double t,
  ) {
    if (other is! NeumorphicPalette) return this;
    return t < 0.5 ? this : other;
  }
}

/// Continuous monochromatic soft-clay background canvas for Neumorphic screens.
class NeumorphicBackground extends StatelessWidget {
  const NeumorphicBackground({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    return ColoredBox(
      color: p.baseBg,
      child: child,
    );
  }
}

/// Extruded convex Neumorphic panel molded from the background surface with dual opposing
/// top-left highlight shadow and bottom-right ambient shadow.
class NeumorphicPanel extends StatelessWidget {
  const NeumorphicPanel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 20,
    this.isAlert = false,
    this.accentBorderColor,
    this.depth = 6.0,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool isAlert;
  final Color? accentBorderColor;
  final double depth;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    final topLeft = isAlert ? p.alertTopLeft : p.convexTopLeft;
    final bottomRight = isAlert ? p.alertBottomRight : p.convexBottomRight;
    final borderColor = accentBorderColor ??
        (isAlert
            ? p.accentRose.withValues(alpha: 0.45)
            : p.rimBorder);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topLeft, bottomRight],
        ),
        border: Border.all(color: borderColor, width: 0.9),
        boxShadow: [
          // Bottom-right dark drop shadow
          BoxShadow(
            color: p.shadowDark,
            offset: Offset(depth, depth),
            blurRadius: depth * 2.2,
          ),
          // Top-left bright highlight shadow
          BoxShadow(
            color: p.shadowLight,
            offset: Offset(-depth, -depth),
            blurRadius: depth * 2.2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// Concave pressed/carved Neumorphic well with simulated inner top-left shadow
/// and bottom-right catch-light.
class NeumorphicInsetWell extends StatelessWidget {
  const NeumorphicInsetWell({
    required this.child,
    this.padding = const EdgeInsets.all(10),
    this.borderRadius = 15,
    this.backgroundColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: backgroundColor == null
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [p.concaveTopLeft, p.concaveBottomRight],
              )
            : null,
        color: backgroundColor,
        border: Border.all(
          color: p.shadowDark.withValues(alpha: p.isDark ? 0.85 : 0.65),
          width: 1.0,
        ),
        boxShadow: [
          // Bottom-right outer rim catch-light
          BoxShadow(
            color: p.shadowLight.withValues(alpha: p.isDark ? 0.45 : 0.85),
            offset: const Offset(1.2, 1.2),
            blurRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((borderRadius - 1).clamp(0, 40)),
        child: Stack(
          children: [
            Padding(
              padding: padding,
              child: child,
            ),
            // Top inner shadow band
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 7,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.shadowDark.withValues(alpha: p.isDark ? 0.72 : 0.52),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Left inner shadow band
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: 7,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        p.shadowDark.withValues(alpha: p.isDark ? 0.62 : 0.42),
                        Colors.transparent,
                      ],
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

/// Recessed Neumorphic telemetry display bay with carved rim and high-contrast readout surface.
class NeumorphicLcdDisplay extends StatelessWidget {
  const NeumorphicLcdDisplay({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.borderRadius = 10,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.lcdRecessedTop, p.lcdRecessedBottom],
        ),
        border: Border.all(
          color: p.shadowDark,
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadowLight.withValues(alpha: p.isDark ? 0.45 : 0.9),
            offset: const Offset(1.2, 1.2),
            blurRadius: 1.5,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Recessed Neumorphic dimple socket housing a soft-diffused status indicator dome.
class NeumorphicLed extends StatelessWidget {
  const NeumorphicLed({
    required this.color,
    this.size = 11,
    this.glow = true,
    super.key,
  });

  final Color color;
  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    final hsl = HSLColor.fromColor(color);
    final softHighlight =
        hsl.withLightness((hsl.lightness + 0.25).clamp(0.0, 0.95)).toColor();

    return Container(
      width: size + 5,
      height: size + 5,
      padding: const EdgeInsets.all(2.2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.concaveTopLeft, p.concaveBottomRight],
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadowDark,
            offset: const Offset(-1, -1),
            blurRadius: 2,
          ),
          BoxShadow(
            color: p.shadowLight,
            offset: const Offset(1, 1),
            blurRadius: 2,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.3),
            radius: 0.85,
            colors: [softHighlight, color],
          ),
          boxShadow: [
            if (glow)
              BoxShadow(
                color: color.withValues(alpha: 0.55),
                blurRadius: size * 0.7,
                spreadRadius: 0.5,
              ),
          ],
        ),
      ),
    );
  }
}

enum NeumorphicButtonTone { neutral, primary, danger }

/// Tactile Soft UI button that extrudes from the surface when idle and physically
/// inverts into a concave recessed well when pressed or selected.
class NeumorphicButton extends StatefulWidget {
  const NeumorphicButton({
    this.label,
    this.icon,
    this.trailing,
    this.onPressed,
    this.tooltip,
    this.tone = NeumorphicButtonTone.neutral,
    this.isSelected = false,
    this.compact = false,
    super.key,
  });

  final String? label;
  final Widget? icon;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final String? tooltip;
  final NeumorphicButtonTone tone;
  final bool isSelected;
  final bool compact;

  @override
  State<NeumorphicButton> createState() => _NeumorphicButtonState();
}

class _NeumorphicButtonState extends State<NeumorphicButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;
    final sunken = (_pressed && enabled) || widget.isSelected;

    final (Color topLeft, Color bottomRight, Color fg) = switch (widget.tone) {
      NeumorphicButtonTone.primary => (
          sunken ? p.primaryBottomRight : p.primaryTopLeft,
          sunken ? p.primaryTopLeft : p.primaryBottomRight,
          Colors.white,
        ),
      NeumorphicButtonTone.danger => (
          sunken ? p.dangerBottomRight : p.dangerTopLeft,
          sunken ? p.dangerTopLeft : p.dangerBottomRight,
          Colors.white,
        ),
      NeumorphicButtonTone.neutral => (
          sunken ? p.concaveTopLeft : p.convexTopLeft,
          sunken ? p.concaveBottomRight : p.convexBottomRight,
          widget.isSelected ? scheme.primary : scheme.onSurface,
        ),
    };

    final padH = widget.label == null
        ? (widget.compact ? 8.0 : 10.0)
        : (widget.compact ? 11.0 : 14.0);
    final padV = widget.compact ? 6.0 : 8.0;
    final radius = widget.compact ? 12.0 : 14.0;
    final depth = widget.compact ? 3.2 : 4.2;

    Widget buttonBody = AnimatedContainer(
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: enabled
              ? [topLeft, bottomRight]
              : [
                  topLeft.withValues(alpha: 0.5),
                  bottomRight.withValues(alpha: 0.5),
                ],
        ),
        border: Border.all(
          color: widget.isSelected
              ? scheme.primary.withValues(alpha: 0.55)
              : (sunken
                  ? p.shadowDark.withValues(alpha: 0.7)
                  : p.rimBorder),
          width: 0.9,
        ),
        boxShadow: !enabled
            ? const []
            : sunken
                ? [
                    // Subtle bottom-right rim highlight when pressed into surface
                    BoxShadow(
                      color: p.shadowLight.withValues(alpha: p.isDark ? 0.35 : 0.8),
                      offset: const Offset(1, 1),
                      blurRadius: 1,
                    ),
                  ]
                : [
                    // Extruded Soft UI dual opposing shadows
                    BoxShadow(
                      color: p.shadowDark,
                      offset: Offset(depth, depth),
                      blurRadius: depth * 2.0,
                    ),
                    BoxShadow(
                      color: p.shadowLight,
                      offset: Offset(-depth, -depth),
                      blurRadius: depth * 2.0,
                    ),
                  ],
      ),
      child: IconTheme(
        data: IconThemeData(
          size: widget.compact ? 15 : 17,
          color: enabled ? fg : fg.withValues(alpha: 0.42),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: widget.compact ? 11.5 : 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
            color: enabled ? fg : fg.withValues(alpha: 0.42),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) widget.icon!,
              if (widget.icon != null && widget.label != null)
                const SizedBox(width: 6),
              if (widget.label != null) Text(widget.label!),
              if (widget.trailing != null) ...[
                const SizedBox(width: 6),
                widget.trailing!,
              ],
            ],
          ),
        ),
      ),
    );

    buttonBody = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: widget.onPressed,
        child: buttonBody,
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(message: widget.tooltip!, child: buttonBody);
    }
    return buttonBody;
  }
}

/// Neumorphic Soft UI toggle switch with a carved concave trough and an extruded
/// convex spherical thumb.
class NeumorphicToggleSwitch extends StatelessWidget {
  const NeumorphicToggleSwitch({
    required this.value,
    required this.onChanged,
    this.label,
    this.tooltip,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final enabled = onChanged != null;

    Widget control = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          NeumorphicLed(
            size: 8,
            color: value ? p.accentEmerald : const Color(0xFF64748B),
            glow: value,
          ),
          const SizedBox(width: 7),
          Text(
            label!,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: value ? scheme.onSurface : scheme.outline,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Container(
          width: 46,
          height: 25,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: value
                  ? [
                      p.accentTeal.withValues(alpha: p.isDark ? 0.38 : 0.25),
                      p.concaveBottomRight,
                    ]
                  : [p.concaveTopLeft, p.concaveBottomRight],
            ),
            border: Border.all(
              color: value
                  ? p.accentTeal.withValues(alpha: 0.55)
                  : p.shadowDark.withValues(alpha: 0.75),
              width: 1.0,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 19,
              height: 19,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [p.convexTopLeft, p.convexBottomRight],
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.shadowDark,
                    offset: const Offset(2, 2),
                    blurRadius: 3.5,
                  ),
                  BoxShadow(
                    color: p.shadowLight,
                    offset: const Offset(-1.5, -1.5),
                    blurRadius: 3,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: 5.5,
                  height: 5.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? p.accentEmerald : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    control = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: control,
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: control);
    }
    return control;
  }
}

/// Neumorphic filter pill with soft dimple indicator and recessed counter badge.
class NeumorphicFilterPill extends StatelessWidget {
  const NeumorphicFilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.ledColor,
    required this.onTap,
    super.key,
  });

  final String label;
  final int count;
  final bool selected;
  final Color ledColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    return NeumorphicButton(
      compact: true,
      isSelected: selected,
      onPressed: onTap,
      icon: NeumorphicLed(
        size: 8,
        color: ledColor,
        glow: selected || (count > 0 && ledColor == const Color(0xFFEF4444)),
      ),
      label: label,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: BoxDecoration(
          color: p.lcdRecessedTop,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.shadowDark, width: 0.8),
        ),
        child: Text(
          '$count',
          /*
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFFE2E8F0),
          ),
          */
          // Gene - Nov, 30, 2026: Use bundled JetBrains Mono font family on filter pill counters.
          style: const TextStyle(
            fontFamily: kMonoFontFamily,
            fontFamilyFallback: kMonoFontFallback,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFFE2E8F0),
          ),
        ),
      ),
    );
  }
}

/// Deeply carved concave Neumorphic search field with instant clear button.
class NeumorphicSearchField extends StatelessWidget {
  const NeumorphicSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.onClear,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return NeumorphicInsetWell(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      borderRadius: 16,
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
              /*
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.72),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
              */
              // Gene - Nov, 30, 2026: Explicitly disable filled background inside NeumorphicInsetWell so AppTheme inputDecorationTheme does not paint a nested box.
              decoration: InputDecoration(
                filled: false,
                hintText: hintText,
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.72),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              tooltip: 'Clear search',
              icon: Icon(Icons.cancel_rounded, size: 16, color: scheme.outline),
              onPressed: () {
                controller.clear();
                onChanged('');
                onClear?.call();
              },
            ),
        ],
      ),
    );
  }
}

/// Recessed 10-slot Neumorphic micro-indicator strip showing recent endpoint check outcomes.
class NeumorphicHistoryStrip extends StatelessWidget {
  const NeumorphicHistoryStrip({
    required this.history,
    this.slots = 10,
    super.key,
  });

  final List<ClientCheckResult> history;
  final int slots;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    final paddedCount = slots - history.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
      decoration: BoxDecoration(
        color: p.lcdRecessedTop,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: p.shadowDark, width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < paddedCount; i++)
            Container(
              width: 4,
              height: 11,
              margin: const EdgeInsets.symmetric(horizontal: 1.2),
              decoration: BoxDecoration(
                color: const Color(0xFF334155).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          for (final item in history.skip(history.length > slots ? history.length - slots : 0))
            Tooltip(
              message:
                  '${item.isUp ? "UP" : "DOWN"} • ${item.statusCode ?? item.error ?? "-"} • ${item.latencyMs}ms',
              child: Container(
                width: 4,
                height: 11,
                margin: const EdgeInsets.symmetric(horizontal: 1.2),
                decoration: BoxDecoration(
                  color: item.isUp ? p.accentEmerald : p.accentRose,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: (item.isUp ? p.accentEmerald : p.accentRose)
                          .withValues(alpha: 0.5),
                      blurRadius: 2.5,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Gene - Nov, 30, 2026: Segmented battery-style health bar with glowing lit cells and terminal cap for Neumorphic KPI displays.
/// Compact segmented battery gauge showing health ratio inside recessed LCD bays.
class NeumorphicBatteryBar extends StatelessWidget {
  const NeumorphicBatteryBar({
    required this.ratio,
    this.activeColor,
    this.segments = 10,
    this.height = 5.0,
    super.key,
  });

  final double ratio;
  final Color? activeColor;
  final int segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = NeumorphicPalette.of(context);
    final clamped = ratio.clamp(0.0, 1.0);
    final litCount = (clamped * segments).round();
    final litColor = activeColor ?? p.lcdAccentFor(p.batteryColorForRatio(clamped));

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1120).withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 0.7,
              ),
            ),
            child: Row(
              children: [
                for (int i = 0; i < segments; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    child: Container(
                      height: height,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: i < litCount
                            ? litColor
                            : const Color(0xFF334155).withValues(alpha: 0.45),
                        boxShadow: i < litCount
                            ? [
                                BoxShadow(
                                  color: litColor.withValues(alpha: 0.45),
                                  blurRadius: 3,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 1.5),
        Container(
          width: 2.5,
          height: height + 1,
          decoration: BoxDecoration(
            color: (litCount == segments ? litColor : const Color(0xFF475569))
                .withValues(alpha: 0.75),
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(1.5),
            ),
          ),
        ),
      ],
    );
  }
}
