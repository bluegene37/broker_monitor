// Gene - Nov, 12, 2026: Created visionOS-inspired Spatial Design System for Broker Monitor (atmospheric mesh canvas, translucent frosted glass panels with BackdropFilter blur, floating glass capsule buttons, luminous glowing spatial orbs, gliding capsule toggle switches, and sleek obsidian telemetry displays).
// Gene - Nov, 12, 2026: Upgraded UI primitives to Neumorphic (Soft UI) Design System with monochromatic extruded clay surfaces, dual opposing top-left highlight & bottom-right drop shadows, and concave pressed inset wells.
import 'package:flutter/material.dart';

import '../models/client_endpoint.dart';
import 'neumorphic_widgets.dart';
export 'neumorphic_widgets.dart';

/// Theme extension defining the Spatial Design System color, glow, and materiality tokens.
@immutable
class SpatialPalette extends ThemeExtension<SpatialPalette> {
  const SpatialPalette({
    required this.isDark,
    required this.canvasBg,
    required this.headerTop,
    required this.headerBottom,
    required this.panelTop,
    required this.panelBottom,
    required this.panelAlertTop,
    required this.panelAlertBottom,
    required this.specularRim,
    required this.glassBorder,
    required this.ambientShadow,
    required this.wellBg,
    required this.telemetryBgTop,
    required this.telemetryBgBottom,
    required this.telemetryBorder,
    required this.buttonGlassTop,
    required this.buttonGlassBottom,
    required this.buttonPressedTop,
    required this.buttonPressedBottom,
    required this.primaryGradTop,
    required this.primaryGradBottom,
    required this.primaryGlow,
    required this.dangerGradTop,
    required this.dangerGradBottom,
    required this.dangerGlow,
    required this.orbEmerald,
    required this.orbRose,
    required this.orbAmber,
    required this.orbCyan,
    required this.auroraNode1,
    required this.auroraNode2,
    required this.auroraNode3,
  });

  final bool isDark;
  final Color canvasBg;
  final Color headerTop;
  final Color headerBottom;
  final Color panelTop;
  final Color panelBottom;
  final Color panelAlertTop;
  final Color panelAlertBottom;
  final Color specularRim;
  final Color glassBorder;
  final Color ambientShadow;
  final Color wellBg;
  final Color telemetryBgTop;
  final Color telemetryBgBottom;
  final Color telemetryBorder;
  final Color buttonGlassTop;
  final Color buttonGlassBottom;
  final Color buttonPressedTop;
  final Color buttonPressedBottom;
  final Color primaryGradTop;
  final Color primaryGradBottom;
  final Color primaryGlow;
  final Color dangerGradTop;
  final Color dangerGradBottom;
  final Color dangerGlow;
  final Color orbEmerald;
  final Color orbRose;
  final Color orbAmber;
  final Color orbCyan;
  final Color auroraNode1;
  final Color auroraNode2;
  final Color auroraNode3;

  /// Dark Mode: Spatial Obsidian Glass (Deep cosmic void, luminous cyan/indigo auroras, smoked glass plates)
  static const dark = SpatialPalette(
    isDark: true,
    canvasBg: Color(0xFF090D16),
    headerTop: Color(0xCC1A2333),
    headerBottom: Color(0x990F172A),
    panelTop: Color(0xD91E293B),
    panelBottom: Color(0xA6111827),
    panelAlertTop: Color(0xD9450A19),
    panelAlertBottom: Color(0xBF1F040A),
    specularRim: Color(0x66FFFFFF),
    glassBorder: Color(0x2EFFFFFF),
    ambientShadow: Color(0x59000000),
    wellBg: Color(0x800A0E17),
    telemetryBgTop: Color(0xEB070B12),
    telemetryBgBottom: Color(0xF2020408),
    telemetryBorder: Color(0x4D06B6D4),
    buttonGlassTop: Color(0x33FFFFFF),
    buttonGlassBottom: Color(0x17FFFFFF),
    buttonPressedTop: Color(0x4DFFFFFF),
    buttonPressedBottom: Color(0x26FFFFFF),
    primaryGradTop: Color(0xFF06B6D4),
    primaryGradBottom: Color(0xFF0D9488),
    primaryGlow: Color(0x6606B6D4),
    dangerGradTop: Color(0xFFF43F5E),
    dangerGradBottom: Color(0xFFBE123C),
    dangerGlow: Color(0x66F43F5E),
    orbEmerald: Color(0xFF10B981),
    orbRose: Color(0xFFF43F5E),
    orbAmber: Color(0xFFF59E0B),
    orbCyan: Color(0xFF06B6D4),
    auroraNode1: Color(0x290D9488),
    auroraNode2: Color(0x246366F1),
    auroraNode3: Color(0x1F06B6D4),
  );

  /// Light Mode: Spatial Luminous Crystal (Airy crystal frost, soft celestial gradient blooms)
  static const light = SpatialPalette(
    isDark: false,
    canvasBg: Color(0xFFF0F4F9),
    headerTop: Color(0xE6FFFFFF),
    headerBottom: Color(0xCCF1F5F9),
    panelTop: Color(0xF0FFFFFF),
    panelBottom: Color(0xD9F8FAFC),
    panelAlertTop: Color(0xFAFFF1F2),
    panelAlertBottom: Color(0xEBFFE4E6),
    specularRim: Color(0xFFFFFFFF),
    glassBorder: Color(0x4DCBD5E1),
    ambientShadow: Color(0x1F64748B),
    wellBg: Color(0x66E2E8F0),
    telemetryBgTop: Color(0xEB0F172A),
    telemetryBgBottom: Color(0xF2020617),
    telemetryBorder: Color(0x330EA5E9),
    buttonGlassTop: Color(0xF5FFFFFF),
    buttonGlassBottom: Color(0xD9E2E8F0),
    buttonPressedTop: Color(0xCCD1D5DB),
    buttonPressedBottom: Color(0xB39CA3AF),
    primaryGradTop: Color(0xFF0EA5E9),
    primaryGradBottom: Color(0xFF0D9488),
    primaryGlow: Color(0x4D0EA5E9),
    dangerGradTop: Color(0xFFF43F5E),
    dangerGradBottom: Color(0xFFE11D48),
    dangerGlow: Color(0x4DF43F5E),
    orbEmerald: Color(0xFF10B981),
    orbRose: Color(0xFFF43F5E),
    orbAmber: Color(0xFFF59E0B),
    orbCyan: Color(0xFF0EA5E9),
    auroraNode1: Color(0x1A38BDF8),
    auroraNode2: Color(0x17A855F7),
    auroraNode3: Color(0x1734D399),
  );

  static SpatialPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<SpatialPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  SpatialPalette copyWith({bool? isDark}) => this;

  @override
  SpatialPalette lerp(covariant ThemeExtension<SpatialPalette>? other, double t) {
    if (other is! SpatialPalette) return this;
    return t < 0.5 ? this : other;
  }
}

/// Atmospheric spatial background that generates an ethereal aurora mesh behind floating glass plates.
class SpatialAtmosphere extends StatelessWidget {
  const SpatialAtmosphere({
    required this.child,
    this.showAurora = true,
    super.key,
  });

  final Widget child;
  final bool showAurora;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SpatialPalette.of(context);
    return Container(
      color: p.canvasBg,
      child: Stack(
        children: [
          if (showAurora) ...[
            // Top-left ambient teal/cyan aurora node
            Positioned(
              top: -80,
              left: -60,
              width: 440,
              height: 440,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [p.auroraNode1, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            // Bottom-right ambient indigo/violet aurora node
            Positioned(
              bottom: -100,
              right: -80,
              width: 520,
              height: 520,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [p.auroraNode2, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            // Center-right subtle accent bloom
            Positioned(
              top: 180,
              right: 80,
              width: 320,
              height: 320,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [p.auroraNode3, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
          ],
          child,
        ],
      ),
    );
    */
    // Gene - Nov, 12, 2026: Routed SpatialAtmosphere to NeumorphicBackground monochromatic Soft UI clay canvas.
    return NeumorphicBackground(child: child);
  }
}

/// Floating frosted glass panel with BackdropFilter Gaussian blur, specular top reflection,
/// continuous rounded corners, and soft ambient drop shadow.
/*
class SpatialGlassPanel extends StatelessWidget {
  const SpatialGlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 18,
    this.isAlert = false,
    this.showScrews = false,
    this.accentBorderColor,
    this.blurSigma = 18.0,
    this.glowColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool isAlert;
  final bool showScrews;
  final Color? accentBorderColor;
  final double blurSigma;
  final Color? glowColor;
*/
// Gene - Nov, 30, 2026: Added optional depth parameter to SpatialGlassPanel for forwarding to NeumorphicPanel.
class SpatialGlassPanel extends StatelessWidget {
  const SpatialGlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 18,
    this.isAlert = false,
    this.showScrews = false,
    this.accentBorderColor,
    this.blurSigma = 18.0,
    this.glowColor,
    this.depth = 6.0,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool isAlert;
  final bool showScrews;
  final Color? accentBorderColor;
  final double blurSigma;
  final Color? glowColor;
  final double depth;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SpatialPalette.of(context);
    final topColor = isAlert ? p.panelAlertTop : p.panelTop;
    final bottomColor = isAlert ? p.panelAlertBottom : p.panelBottom;
    final borderColor = accentBorderColor ??
        (isAlert
            ? const Color(0xFFF43F5E).withValues(alpha: 0.65)
            : p.glassBorder);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          // Soft ambient spatial shadow
          BoxShadow(
            color: p.ambientShadow,
            blurRadius: 24,
            offset: const Offset(0, 8),
            spreadRadius: -2,
          ),
          // Subtle contact rim shadow
          BoxShadow(
            color: p.isDark ? Colors.black26 : const Color(0x0A000000),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
          if (isAlert)
            BoxShadow(
              color: const Color(0xFFF43F5E).withValues(alpha: 0.25),
              blurRadius: 20,
              spreadRadius: 1,
            ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: 0.25),
              blurRadius: 20,
              spreadRadius: 1,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topColor, bottomColor],
              ),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: borderColor, width: 1.0),
            ),
            child: Stack(
              children: [
                // Top specular highlight rim
                Positioned(
                  top: 0,
                  left: 14,
                  right: 14,
                  height: 1.2,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            p.specularRim,
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: padding,
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    */
    /*
    // Gene - Nov, 12, 2026: Routed SpatialGlassPanel to NeumorphicPanel extruded convex Soft UI card with dual opposing shadows.
    return NeumorphicPanel(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      isAlert: isAlert,
      accentBorderColor: accentBorderColor,
      child: child,
    );
    */
    // Gene - Nov, 30, 2026: Forward depth to NeumorphicPanel.
    return NeumorphicPanel(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      isAlert: isAlert,
      accentBorderColor: accentBorderColor,
      depth: depth,
      child: child,
    );
  }
}

typedef SpatialPanel = SpatialGlassPanel;

/// Recessed sunken glass bay for lists, tables, search fields, and detail containers.
class SpatialInsetWell extends StatelessWidget {
  const SpatialInsetWell({
    required this.child,
    this.padding = const EdgeInsets.all(10),
    this.borderRadius = 14,
    this.backgroundColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SpatialPalette.of(context);
    final bg = backgroundColor ?? p.wellBg;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: p.glassBorder, width: 0.9),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Routed SpatialInsetWell to NeumorphicInsetWell concave pressed well with inner top-left shadows.
    return NeumorphicInsetWell(
      padding: padding,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      child: child,
    );
  }
}



/// Smoked obsidian glass telemetry display tile for numeric metrics, status, and monospace readouts.
class SpatialLcdDisplay extends StatelessWidget {
  const SpatialLcdDisplay({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.borderRadius = 8,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SpatialPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.telemetryBgTop, p.telemetryBgBottom],
        ),
        border: Border.all(color: p.telemetryBorder, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: p.telemetryBorder.withValues(alpha: 0.15),
            blurRadius: 4,
            spreadRadius: 0,
          ),
        ],
      ),
      child: child,
    );
    */
    // Gene - Nov, 12, 2026: Routed SpatialLcdDisplay to NeumorphicLcdDisplay carved telemetry readout bay.
    return NeumorphicLcdDisplay(
      padding: padding,
      borderRadius: borderRadius,
      child: child,
    );
  }
}

/// Luminous spatial orb indicator with multi-layer radial bloom, vivid glowing core, and specular reflection.
class SpatialOrb extends StatelessWidget {
  const SpatialOrb({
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
    /*
    final hsl = HSLColor.fromColor(color);
    final coreGlow =
        hsl.withLightness((hsl.lightness + 0.32).clamp(0.0, 0.98)).toColor();

    return Container(
      width: size + 2,
      height: size + 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          if (glow)
            BoxShadow(
              color: color.withValues(alpha: 0.65),
              blurRadius: size * 1.1,
              spreadRadius: size * 0.2,
            ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.25, -0.3),
            radius: 0.85,
            colors: [coreGlow, color],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.35),
            width: 0.7,
          ),
        ),
        child: Align(
          alignment: const Alignment(-0.35, -0.4),
          child: Container(
            width: size * 0.28,
            height: size * 0.28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Routed SpatialOrb to NeumorphicLed recessed dimple socket indicator.
    return NeumorphicLed(
      color: color,
      size: size,
      glow: glow,
    );
  }
}

typedef SpatialLed = SpatialOrb;

// enum SpatialButtonTone { neutral, primary, danger }
// Gene - Nov, 12, 2026: Aliased SpatialButtonTone to NeumorphicButtonTone for unified Neumorphic push button tone types.
typedef SpatialButtonTone = NeumorphicButtonTone;

/// Floating frosted glass capsule button with smooth hover/press interaction and specular rim lighting.
class SpatialButton extends StatefulWidget {
  const SpatialButton({
    this.label,
    this.icon,
    this.trailing,
    this.onPressed,
    this.tooltip,
    this.tone = SpatialButtonTone.neutral,
    this.isSelected = false,
    this.compact = false,
    super.key,
  });

  final String? label;
  final Widget? icon;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final String? tooltip;
  final SpatialButtonTone tone;
  final bool isSelected;
  final bool compact;

  @override
  State<SpatialButton> createState() => _SpatialButtonState();
}

class _SpatialButtonState extends State<SpatialButton> {
  // bool _pressed = false;
  // bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SpatialPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;
    final active = (_pressed && enabled) || widget.isSelected;

    final (Color topC, Color botC, Color fg, Color? glow) = switch (widget.tone) {
      SpatialButtonTone.primary => (
          widget.isSelected ? p.primaryGradBottom : p.primaryGradTop,
          widget.isSelected ? p.primaryGradTop : p.primaryGradBottom,
          Colors.white,
          p.primaryGlow,
        ),
      SpatialButtonTone.danger => (
          widget.isSelected ? p.dangerGradBottom : p.dangerGradTop,
          widget.isSelected ? p.dangerGradTop : p.dangerGradBottom,
          Colors.white,
          p.dangerGlow,
        ),
      SpatialButtonTone.neutral => (
          active ? p.buttonPressedTop : (_hovered ? p.buttonGlassTop : p.buttonGlassTop.withValues(alpha: 0.85)),
          active ? p.buttonPressedBottom : (_hovered ? p.buttonGlassBottom : p.buttonGlassBottom.withValues(alpha: 0.85)),
          scheme.onSurface,
          null,
        ),
    };

    final padH = widget.label == null
        ? (widget.compact ? 8.0 : 10.0)
        : (widget.compact ? 11.0 : 14.0);
    final padV = widget.compact ? 6.0 : 8.0;

    final borderRadius = BorderRadius.circular(widget.compact ? 16 : 20);

    Widget capsule = AnimatedScale(
      scale: active ? 0.96 : (_hovered && enabled ? 1.02 : 1.0),
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: enabled
                ? [topC, botC]
                : [
                    topC.withValues(alpha: 0.4),
                    botC.withValues(alpha: 0.4),
                  ],
          ),
          border: Border.all(
            color: widget.isSelected
                ? scheme.primary
                : (_hovered ? Colors.white.withValues(alpha: p.isDark ? 0.4 : 0.9) : p.glassBorder),
            width: 1,
          ),
          boxShadow: [
            if (glow != null && enabled)
              BoxShadow(
                color: glow,
                blurRadius: 12,
                offset: const Offset(0, 3),
              )
            else if (enabled && !_pressed)
              BoxShadow(
                color: p.ambientShadow.withValues(alpha: p.isDark ? 0.35 : 0.15),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: IconTheme(
          data: IconThemeData(
            size: widget.compact ? 15 : 17,
            color: enabled ? fg : fg.withValues(alpha: 0.45),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontSize: widget.compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
              color: enabled ? fg : fg.withValues(alpha: 0.45),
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
      ),
    );

    capsule = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
      onExit: enabled ? (_) => setState(() => _hovered = false) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: widget.onPressed,
        child: capsule,
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(message: widget.tooltip!, child: capsule);
    }
    return capsule;
    */
    // Gene - Nov, 12, 2026: Routed SpatialButton to NeumorphicButton for convex-to-concave soft-clay push button physics.
    return NeumorphicButton(
      label: widget.label,
      icon: widget.icon,
      trailing: widget.trailing,
      onPressed: widget.onPressed,
      tooltip: widget.tooltip,
      tone: widget.tone,
      isSelected: widget.isSelected,
      compact: widget.compact,
    );
  }
}

/// visionOS style floating glass capsule sliding toggle switch.
class SpatialToggleSwitch extends StatelessWidget {
  const SpatialToggleSwitch({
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
    /*
    final p = SpatialPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final enabled = onChanged != null;

    Widget control = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          SpatialOrb(
            size: 8,
            color: value ? p.orbEmerald : const Color(0xFF64748B),
            glow: value,
          ),
          const SizedBox(width: 7),
          Text(
            label!,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: value ? scheme.onSurface : scheme.outline,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Container(
          width: 44,
          height: 24,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: value
                ? p.primaryGradBottom.withValues(alpha: p.isDark ? 0.45 : 0.25)
                : p.wellBg,
            border: Border.all(
              color: value
                  ? p.primaryGradTop.withValues(alpha: 0.8)
                  : p.glassBorder,
              width: 1,
            ),
            boxShadow: [
              if (value)
                BoxShadow(
                  color: p.primaryGlow.withValues(alpha: 0.4),
                  blurRadius: 8,
                ),
            ],
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 19,
              height: 19,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: value
                      ? [Colors.white, const Color(0xFFD1FAE5)]
                      : [p.buttonGlassTop, p.buttonGlassBottom],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.7),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    offset: const Offset(0, 1.5),
                    blurRadius: 3,
                  ),
                ],
              ),
              child: Center(
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? p.orbEmerald : Colors.transparent,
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
    */
    // Gene - Nov, 12, 2026: Routed SpatialToggleSwitch to NeumorphicToggleSwitch for carved concave track and spherical soft-clay thumb.
    return NeumorphicToggleSwitch(
      value: value,
      onChanged: onChanged,
      label: label,
      tooltip: tooltip,
    );
  }
}

/// Spatial floating filter pill with embedded glowing status orb and count badge.
class SpatialFilterPill extends StatelessWidget {
  const SpatialFilterPill({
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
    /*
    final p = SpatialPalette.of(context);
    return SpatialButton(
      compact: true,
      isSelected: selected,
      onPressed: onTap,
      icon: SpatialOrb(
        size: 8,
        color: ledColor,
        glow: selected || (count > 0 && ledColor == const Color(0xFFEF4444)),
      ),
      label: label,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: BoxDecoration(
          color: p.telemetryBgTop.withValues(alpha: p.isDark ? 0.9 : 0.85),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.telemetryBorder, width: 0.8),
        ),
        child: Text(
          '$count',
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFFE2E8F0),
          ),
        ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Routed SpatialFilterPill to NeumorphicFilterPill.
    return NeumorphicFilterPill(
      label: label,
      count: count,
      selected: selected,
      ledColor: ledColor,
      onTap: onTap,
    );
  }
}

/// Floating spatial glass search field with glowing focus outline and clear button.
class SpatialSearchField extends StatelessWidget {
  const SpatialSearchField({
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
    /*
    final scheme = Theme.of(context).colorScheme;
    return SpatialInsetWell(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      borderRadius: 18,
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
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
                border: InputBorder.none,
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
    */
    // Gene - Nov, 12, 2026: Routed SpatialSearchField to NeumorphicSearchField for pressed inset soft-clay search input.
    return NeumorphicSearchField(
      controller: controller,
      hintText: hintText,
      onChanged: onChanged,
      onClear: onClear,
    );
  }
}

/// Compact 10-segment spatial micro-orb history bar showing recent endpoint check outcomes.
class SpatialHistoryStrip extends StatelessWidget {
  const SpatialHistoryStrip({
    required this.history,
    this.slots = 10,
    super.key,
  });

  final List<ClientCheckResult> history;
  final int slots;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SpatialPalette.of(context);
    final paddedCount = slots - history.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
      decoration: BoxDecoration(
        color: p.telemetryBgBottom,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.telemetryBorder, width: 0.8),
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
                color: const Color(0xFF334155).withValues(alpha: 0.4),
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
                  color: item.isUp ? p.orbEmerald : p.orbRose,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: (item.isUp ? p.orbEmerald : p.orbRose)
                          .withValues(alpha: 0.6),
                      blurRadius: 3,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    */
    // Gene - Nov, 12, 2026: Routed SpatialHistoryStrip to NeumorphicHistoryStrip.
    return NeumorphicHistoryStrip(
      history: history,
      slots: slots,
    );
  }
}


