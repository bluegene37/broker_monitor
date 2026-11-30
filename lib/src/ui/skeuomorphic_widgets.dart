// Gene - Nov, 12, 2026: Created skeuomorphic tactile hardware control console design system (brushed aluminum Light & anodized gunmetal Dark palettes, beveled panels, recessed inset wells, glowing jewel LEDs, tactile 3D push buttons, knurled toggle switches, and 10-check micro-LED history strips).
// Gene - Nov, 12, 2026: Upgraded design system to visionOS-inspired Spatial Design System with frosted glass BackdropFilter blur, luminous glowing orbs, floating glass capsule controls, and deep atmospheric canvas.
// Gene - Nov, 12, 2026: Transitioned design system to Neumorphism (Soft UI) with monochromatic extruded soft-clay surfaces, dual opposing light/dark drop shadows, and concave pressed inset wells.
import 'package:flutter/material.dart';

import '../models/client_endpoint.dart';
import 'spatial_widgets.dart';
export 'spatial_widgets.dart';

@immutable
class SkeuoPalette extends ThemeExtension<SkeuoPalette> {
  const SkeuoPalette({
    required this.isDark,
    required this.chassisBg,
    required this.headerTop,
    required this.headerBottom,
    required this.panelTop,
    required this.panelBottom,
    required this.panelAlertTop,
    required this.panelAlertBottom,
    required this.bevelHighlight,
    required this.bevelShadow,
    required this.borderDark,
    required this.wellBg,
    required this.wellInnerShadow,
    required this.lcdBgTop,
    required this.lcdBgBottom,
    required this.lcdBorder,
    required this.buttonTop,
    required this.buttonBottom,
    required this.buttonPressedTop,
    required this.buttonPressedBottom,
    required this.primaryTop,
    required this.primaryBottom,
    required this.dangerTop,
    required this.dangerBottom,
    required this.screwFill,
    required this.screwSlot,
  });

  final bool isDark;
  final Color chassisBg;
  final Color headerTop;
  final Color headerBottom;
  final Color panelTop;
  final Color panelBottom;
  final Color panelAlertTop;
  final Color panelAlertBottom;
  final Color bevelHighlight;
  final Color bevelShadow;
  final Color borderDark;
  final Color wellBg;
  final Color wellInnerShadow;
  final Color lcdBgTop;
  final Color lcdBgBottom;
  final Color lcdBorder;
  final Color buttonTop;
  final Color buttonBottom;
  final Color buttonPressedTop;
  final Color buttonPressedBottom;
  final Color primaryTop;
  final Color primaryBottom;
  final Color dangerTop;
  final Color dangerBottom;
  final Color screwFill;
  final Color screwSlot;

  /*
  /// Light Mode: Brushed Aluminum / Studio Silver Hardware Chassis
  static const light = SkeuoPalette(
    isDark: false,
    chassisBg: Color(0xFFDDE3EC),
    headerTop: Color(0xFFF5F7FB),
    headerBottom: Color(0xFFD5DCE8),
    panelTop: Color(0xFFF7F9FC),
    panelBottom: Color(0xFFE3E8F1),
    panelAlertTop: Color(0xFFFFF2F2),
    panelAlertBottom: Color(0xFFF9DADA),
    bevelHighlight: Color(0xFFFFFFFF),
    bevelShadow: Color(0xFFA1AEBF),
    borderDark: Color(0xFFB1BDCE),
    wellBg: Color(0xFFCED6E3),
    wellInnerShadow: Color(0xFF93A1B5),
    lcdBgTop: Color(0xFF162028),
    lcdBgBottom: Color(0xFF0E161C),
    lcdBorder: Color(0xFF334152),
    buttonTop: Color(0xFFFCFDFF),
    buttonBottom: Color(0xFFDCE3EF),
    buttonPressedTop: Color(0xFFC5CFDF),
    buttonPressedBottom: Color(0xFFDDE3EE),
    primaryTop: Color(0xFF159A8E),
    primaryBottom: Color(0xFF0B6B62),
    dangerTop: Color(0xFFE03E3E),
    dangerBottom: Color(0xFFA82020),
    screwFill: Color(0xFFC1CBD9),
    screwSlot: Color(0xFF7D8A9E),
  );

  /// Dark Mode: Anodized Gunmetal / Rackmount Server Console
  static const dark = SkeuoPalette(
    isDark: true,
    chassisBg: Color(0xFF141820),
    headerTop: Color(0xFF2B3342),
    headerBottom: Color(0xFF1B202B),
    panelTop: Color(0xFF262D3B),
    panelBottom: Color(0xFF1B202B),
    panelAlertTop: Color(0xFF3D1D23),
    panelAlertBottom: Color(0xFF281217),
    bevelHighlight: Color(0xFF3E4A5E),
    bevelShadow: Color(0xFF07090D),
    borderDark: Color(0xFF0D1017),
    wellBg: Color(0xFF0F131A),
    wellInnerShadow: Color(0xFF05070B),
    lcdBgTop: Color(0xFF0B1117),
    lcdBgBottom: Color(0xFF070B0F),
    lcdBorder: Color(0xFF2B3545),
    buttonTop: Color(0xFF333D4F),
    buttonBottom: Color(0xFF202734),
    buttonPressedTop: Color(0xFF151A23),
    buttonPressedBottom: Color(0xFF222937),
    primaryTop: Color(0xFF19A99C),
    primaryBottom: Color(0xFF0E746B),
    dangerTop: Color(0xFFE54848),
    dangerBottom: Color(0xFF9E1F1F),
    screwFill: Color(0xFF343E50),
    screwSlot: Color(0xFF11151D),
  );
  */
  /*
  // Gene - Nov, 12, 2026: Updated SkeuoPalette to Spatial Design translucent frosted glass & atmospheric luminous tokens (Light: Crystal Frost, Dark: Obsidian Glass).
  static const light = SkeuoPalette(
    isDark: false,
    chassisBg: Color(0xFFF0F4F9),
    headerTop: Color(0xE6FFFFFF),
    headerBottom: Color(0xCCF1F5F9),
    panelTop: Color(0xF0FFFFFF),
    panelBottom: Color(0xD9F8FAFC),
    panelAlertTop: Color(0xFAFFF1F2),
    panelAlertBottom: Color(0xEBFFE4E6),
    bevelHighlight: Color(0xFFFFFFFF),
    bevelShadow: Color(0x1F64748B),
    borderDark: Color(0x4DCBD5E1),
    wellBg: Color(0x66E2E8F0),
    wellInnerShadow: Color(0x1A94A3B8),
    lcdBgTop: Color(0xEB0F172A),
    lcdBgBottom: Color(0xF2020617),
    lcdBorder: Color(0x330EA5E9),
    buttonTop: Color(0xF5FFFFFF),
    buttonBottom: Color(0xD9E2E8F0),
    buttonPressedTop: Color(0xCCD1D5DB),
    buttonPressedBottom: Color(0xB39CA3AF),
    primaryTop: Color(0xFF0EA5E9),
    primaryBottom: Color(0xFF0D9488),
    dangerTop: Color(0xFFF43F5E),
    dangerBottom: Color(0xFFE11D48),
    screwFill: Colors.transparent,
    screwSlot: Colors.transparent,
  );

  static const dark = SkeuoPalette(
    isDark: true,
    chassisBg: Color(0xFF090D16),
    headerTop: Color(0xCC1A2333),
    headerBottom: Color(0x990F172A),
    panelTop: Color(0xD91E293B),
    panelBottom: Color(0xA6111827),
    panelAlertTop: Color(0xD9450A19),
    panelAlertBottom: Color(0xBF1F040A),
    bevelHighlight: Color(0x66FFFFFF),
    bevelShadow: Color(0x59000000),
    borderDark: Color(0x2EFFFFFF),
    wellBg: Color(0x800A0E17),
    wellInnerShadow: Color(0x33000000),
    lcdBgTop: Color(0xEB070B12),
    lcdBgBottom: Color(0xF2020408),
    lcdBorder: Color(0x4D06B6D4),
    buttonTop: Color(0x33FFFFFF),
    buttonBottom: Color(0x17FFFFFF),
    buttonPressedTop: Color(0x4DFFFFFF),
    buttonPressedBottom: Color(0x26FFFFFF),
    primaryTop: Color(0xFF06B6D4),
    primaryBottom: Color(0xFF0D9488),
    dangerTop: Color(0xFFF43F5E),
    dangerBottom: Color(0xFFBE123C),
    screwFill: Colors.transparent,
    screwSlot: Colors.transparent,
  );
  */
  // Gene - Nov, 12, 2026: Updated SkeuoPalette to Neumorphic Soft Clay tokens (Light: Porcelain Alabaster Clay, Dark: Matte Obsidian Slate Clay).
  static const light = SkeuoPalette(
    isDark: false,
    chassisBg: Color(0xFFE4EBF5),
    headerTop: Color(0xFFEDF2FA),
    headerBottom: Color(0xFFDCE4F0),
    panelTop: Color(0xFFEDF2FA),
    panelBottom: Color(0xFFDCE4F0),
    panelAlertTop: Color(0xFFF9E5E9),
    panelAlertBottom: Color(0xFFEED3D9),
    bevelHighlight: Color(0xFFFFFFFF),
    bevelShadow: Color(0xFFBCC7D6),
    borderDark: Color(0xFFD0DAE8),
    wellBg: Color(0xFFDDE5F1),
    wellInnerShadow: Color(0xFFBCC7D6),
    lcdBgTop: Color(0xFF1A2230),
    lcdBgBottom: Color(0xFF121822),
    lcdBorder: Color(0xFFCBD5E1),
    buttonTop: Color(0xFFF0F5FC),
    buttonBottom: Color(0xFFD9E2EF),
    buttonPressedTop: Color(0xFFCED8E7),
    buttonPressedBottom: Color(0xFFECF1F9),
    primaryTop: Color(0xFF14B8A6),
    primaryBottom: Color(0xFF0D9488),
    dangerTop: Color(0xFFF43F5E),
    dangerBottom: Color(0xFFE11D48),
    screwFill: Color(0xFFD4DEEC),
    screwSlot: Color(0xFFA0AEC0),
  );

  static const dark = SkeuoPalette(
    isDark: true,
    chassisBg: Color(0xFF1E232E),
    headerTop: Color(0xFF232936),
    headerBottom: Color(0xFF1A1E28),
    panelTop: Color(0xFF232936),
    panelBottom: Color(0xFF1A1E28),
    panelAlertTop: Color(0xFF311B24),
    panelAlertBottom: Color(0xFF24131A),
    bevelHighlight: Color(0xFF2A3140),
    bevelShadow: Color(0xFF12151C),
    borderDark: Color(0xFF252B39),
    wellBg: Color(0xFF191D27),
    wellInnerShadow: Color(0xFF12151C),
    lcdBgTop: Color(0xFF11151E),
    lcdBgBottom: Color(0xFF0B0E14),
    lcdBorder: Color(0xFF2A3140),
    buttonTop: Color(0xFF252B39),
    buttonBottom: Color(0xFF191E28),
    buttonPressedTop: Color(0xFF161A23),
    buttonPressedBottom: Color(0xFF232936),
    primaryTop: Color(0xFF14B8A6),
    primaryBottom: Color(0xFF0D9488),
    dangerTop: Color(0xFFF43F5E),
    dangerBottom: Color(0xFFBE123C),
    screwFill: Color(0xFF232936),
    screwSlot: Color(0xFF12151C),
  );

  static SkeuoPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<SkeuoPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  SkeuoPalette copyWith({bool? isDark}) => this;

  @override
  SkeuoPalette lerp(covariant ThemeExtension<SkeuoPalette>? other, double t) {
    if (other is! SkeuoPalette) return this;
    return t < 0.5 ? this : other;
  }
}

/// Raised 3D brushed-metal hardware panel with top specular bevel, machined border,
/// layered drop shadow, and optional corner rackmount screw heads.
/*
class SkeuoPanel extends StatelessWidget {
  const SkeuoPanel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.borderRadius = 12,
    this.isAlert = false,
    this.showScrews = false,
    this.accentBorderColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool isAlert;
  final bool showScrews;
  final Color? accentBorderColor;
*/
// Gene - Nov, 30, 2026: Added optional depth parameter to SkeuoPanel so nested row cards avoid shadow clipping.
class SkeuoPanel extends StatelessWidget {
  const SkeuoPanel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.borderRadius = 12,
    this.isAlert = false,
    this.showScrews = false,
    this.accentBorderColor,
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
  final double depth;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SkeuoPalette.of(context);
    final topColor = isAlert ? p.panelAlertTop : p.panelTop;
    final bottomColor = isAlert ? p.panelAlertBottom : p.panelBottom;
    final borderColor = accentBorderColor ??
        (isAlert ? const Color(0xFFD93838).withValues(alpha: 0.75) : p.borderDark);

    Widget content = Padding(
      padding: padding,
      child: child,
    );

    if (showScrews) {
      content = Stack(
        children: [
          content,
          const Positioned(top: 6, left: 6, child: _RackScrew()),
          const Positioned(top: 6, right: 6, child: _RackScrew()),
          const Positioned(bottom: 6, left: 6, child: _RackScrew()),
          const Positioned(bottom: 6, right: 6, child: _RackScrew()),
        ],
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ),
        border: Border.all(color: borderColor, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: p.bevelShadow.withValues(alpha: p.isDark ? 0.65 : 0.42),
            offset: const Offset(0, 3),
            blurRadius: 6,
          ),
          BoxShadow(
            color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.14 : 0.8),
            offset: const Offset(0, -1),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.45 : 0.92),
                width: 1.1,
              ),
            ),
          ),
          child: content,
        ),
      ),
    );
    */
    /*
    // Gene - Nov, 12, 2026: Upgraded SkeuoPanel to SpatialGlassPanel floating visionOS frosted glass plate with BackdropFilter blur, top specular light reflection, and ambient atmospheric drop shadow.
    return SpatialGlassPanel(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      isAlert: isAlert,
      showScrews: showScrews,
      accentBorderColor: accentBorderColor,
      child: child,
    );
    */
    // Gene - Nov, 30, 2026: Forward depth to SpatialGlassPanel/NeumorphicPanel.
    return SpatialGlassPanel(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      isAlert: isAlert,
      showScrews: showScrews,
      accentBorderColor: accentBorderColor,
      depth: depth,
      child: child,
    );
  }
}

/*
class _RackScrew extends StatelessWidget {
  const _RackScrew();

  @override
  Widget build(BuildContext context) {
    final p = SkeuoPalette.of(context);
    return IgnorePointer(
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: p.screwFill,
          border: Border.all(color: p.screwSlot.withValues(alpha: 0.7), width: 0.8),
          boxShadow: [
            BoxShadow(
              color: p.bevelHighlight.withValues(alpha: 0.4),
              offset: const Offset(0, 0.6),
              blurRadius: 0.5,
            ),
          ],
        ),
        child: Center(
          child: Transform.rotate(
            angle: -0.5,
            child: Container(
              width: 4.5,
              height: 0.9,
              color: p.screwSlot,
            ),
          ),
        ),
      ),
    );
  }
}
*/

/// Concave recessed bay with simulated top/left inner shadow and bottom catch-light.
/// Used for search bars, data tables, endpoint bays, and digital readouts.
class SkeuoInsetWell extends StatelessWidget {
  const SkeuoInsetWell({
    required this.child,
    this.padding = const EdgeInsets.all(10),
    this.borderRadius = 10,
    this.backgroundColor,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    // final p = SkeuoPalette.of(context);
    // final bg = backgroundColor ?? p.wellBg;

    /*
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border(
          top: BorderSide(color: p.wellInnerShadow, width: 1.3),
          left: BorderSide(color: p.wellInnerShadow.withValues(alpha: 0.85), width: 1.1),
          right: BorderSide(
            color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.22 : 0.75),
            width: 1.0,
          ),
          bottom: BorderSide(
            color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.3 : 0.9),
            width: 1.2,
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((borderRadius - 1).clamp(0, 32)),
        child: Stack(
          children: [
            Padding(padding: padding, child: child),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 6,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.wellInnerShadow.withValues(alpha: p.isDark ? 0.55 : 0.28),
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
    */
    /*
    // Gene - Nov, 12, 2026: Replaced non-uniform Border on rounded BoxDecoration with uniform machined border + bottom catch-light shadow and inner top/left cavity gradients so Flutter's BoxDecoration borderRadius assertion never triggers.
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: p.wellInnerShadow, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.28 : 0.88),
            offset: const Offset(0, 1.2),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((borderRadius - 1).clamp(0, 32)),
        child: Stack(
          children: [
            Padding(padding: padding, child: child),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 6,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.wellInnerShadow.withValues(alpha: p.isDark ? 0.55 : 0.28),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              width: 5,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        p.wellInnerShadow.withValues(alpha: p.isDark ? 0.42 : 0.2),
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
    */
    /*
    // Gene - Nov, 12, 2026: Upgraded SkeuoInsetWell to Spatial Design translucent sunken glass bay.
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: p.isDark ? const Color(0x2EFFFFFF) : const Color(0x4DCBD5E1),
          width: 0.9,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((borderRadius - 1).clamp(0, 32)),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Delegated SkeuoInsetWell to SpatialInsetWell (which routes to NeumorphicInsetWell concave pressed bay).
    return SpatialInsetWell(
      padding: padding,
      borderRadius: borderRadius,
      backgroundColor: backgroundColor,
      child: child,
    );
  }
}

/// Smoked-glass digital LCD / CRT readout enclosure.
class SkeuoLcdDisplay extends StatelessWidget {
  const SkeuoLcdDisplay({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.borderRadius = 8,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SkeuoPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.lcdBgTop, p.lcdBgBottom],
        ),
        border: Border.all(color: p.lcdBorder, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.18 : 0.65),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
    */
    // Gene - Nov, 12, 2026: Delegated SkeuoLcdDisplay to SpatialLcdDisplay (which routes to NeumorphicLcdDisplay concave digital readout bay).
    return SpatialLcdDisplay(
      padding: padding,
      borderRadius: borderRadius,
      child: child,
    );
  }
}

/// Physical 3D spherical jewel LED indicator lamp with metallic collar,
/// radial luminous core, outer glow bloom, and top-left specular gloss dot.
class SkeuoLed extends StatelessWidget {
  const SkeuoLed({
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
    final brightCore =
        hsl.withLightness((hsl.lightness + 0.28).clamp(0.0, 0.95)).toColor();
    final deepRim =
        hsl.withLightness((hsl.lightness - 0.22).clamp(0.05, 1.0)).toColor();

    return Container(
      width: size + 3,
      height: size + 3,
      padding: const EdgeInsets.all(1.4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF1A2029),
        boxShadow: [
          if (glow)
            BoxShadow(
              color: color.withValues(alpha: 0.58),
              blurRadius: size * 0.65,
              spreadRadius: 0.6,
            ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.35),
            radius: 0.85,
            colors: [brightCore, color, deepRim],
          ),
        ),
        child: Align(
          alignment: const Alignment(-0.38, -0.42),
          child: Container(
            width: size * 0.28,
            height: size * 0.28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.82),
            ),
          ),
        ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Upgraded SkeuoLed to SpatialOrb luminous glowing spatial bead with multi-layer radial bloom and core specular reflection.
    return SpatialOrb(
      color: color,
      size: size,
      glow: glow,
    );
  }
}

/*
enum SkeuoButtonTone { neutral, primary, danger }
*/
// Gene - Nov, 12, 2026: Aliased SkeuoButtonTone to SpatialButtonTone for seamless Spatial Design interoperability.
typedef SkeuoButtonTone = SpatialButtonTone;

/// Tactile 3D push-button cap that physically depresses on press or active selection.
class SkeuoButton extends StatefulWidget {
  const SkeuoButton({
    this.label,
    this.icon,
    this.trailing,
    this.onPressed,
    this.tooltip,
    this.tone = SkeuoButtonTone.neutral,
    this.isSelected = false,
    this.compact = false,
    super.key,
  });

  final String? label;
  final Widget? icon;
  final Widget? trailing;
  final VoidCallback? onPressed;
  final String? tooltip;
  final SkeuoButtonTone tone;
  final bool isSelected;
  final bool compact;

  @override
  State<SkeuoButton> createState() => _SkeuoButtonState();
}

class _SkeuoButtonState extends State<SkeuoButton> {
  /*
  bool _pressed = false;
  bool _hovered = false;
  */

  @override
  Widget build(BuildContext context) {
    /*
    final p = SkeuoPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;
    final sunken = (_pressed && enabled) || widget.isSelected;

    final (Color topC, Color botC, Color fg) = switch (widget.tone) {
      SkeuoButtonTone.primary => (
          sunken ? p.primaryBottom : p.primaryTop,
          sunken ? p.primaryTop : p.primaryBottom,
          Colors.white,
        ),
      SkeuoButtonTone.danger => (
          sunken ? p.dangerBottom : p.dangerTop,
          sunken ? p.dangerTop : p.dangerBottom,
          Colors.white,
        ),
      SkeuoButtonTone.neutral => (
          sunken ? p.buttonPressedTop : p.buttonTop,
          sunken ? p.buttonPressedBottom : p.buttonBottom,
          scheme.onSurface,
        ),
    };

    final padH = widget.label == null
        ? (widget.compact ? 7.0 : 9.0)
        : (widget.compact ? 10.0 : 13.0);
    final padV = widget.compact ? 5.5 : 7.5;

    Widget cap = AnimatedContainer(
      duration: const Duration(milliseconds: 80),
      transform: Matrix4.translationValues(0, sunken ? 1.1 : 0, 0),
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.compact ? 7 : 9),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: enabled
              ? [topC, botC]
              : [
                  topC.withValues(alpha: 0.45),
                  botC.withValues(alpha: 0.45),
                ],
        ),
        border: Border.all(
          color: widget.isSelected
              ? scheme.primary.withValues(alpha: 0.85)
              : p.borderDark,
          width: 1,
        ),
        boxShadow: sunken || !enabled
            ? const []
            : [
                BoxShadow(
                  color: p.bevelShadow.withValues(alpha: p.isDark ? 0.65 : 0.45),
                  offset: const Offset(0, 2),
                  blurRadius: 3,
                ),
                BoxShadow(
                  color: p.bevelHighlight.withValues(alpha: p.isDark ? 0.16 : 0.75),
                  offset: const Offset(0, -0.6),
                  blurRadius: 0,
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
            fontWeight: FontWeight.w700,
            letterSpacing: 0.15,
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
    );

    cap = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: widget.onPressed,
        child: cap,
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(message: widget.tooltip!, child: cap);
    }
    return cap;
  }
  */
    // Gene - Nov, 12, 2026: Upgraded SkeuoButton to visionOS floating glass capsule with interactive hover/press scaling, specular glass gradient, and luminous accent blooms.
    return SpatialButton(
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

/// Tactile hardware sliding toggle switch with recessed slot and knurled metallic thumb.
class SkeuoToggleSwitch extends StatelessWidget {
  const SkeuoToggleSwitch({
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
    final p = SkeuoPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final enabled = onChanged != null;

    Widget control = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          SkeuoLed(
            size: 8,
            color: value ? const Color(0xFF10B981) : const Color(0xFF64748B),
            glow: value,
          ),
          const SizedBox(width: 6),
          Text(
            label!,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: value ? scheme.onSurface : scheme.outline,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(width: 7),
        ],
        Container(
          width: 44,
          height: 23,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: value
                ? const Color(0xFF0E746B).withValues(alpha: p.isDark ? 0.55 : 0.3)
                : p.wellBg,
            border: Border.all(
              color: value
                  ? const Color(0xFF14968B).withValues(alpha: 0.7)
                  : p.wellInnerShadow,
              width: 1.1,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 19,
              height: 17,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.buttonTop, p.buttonBottom],
                ),
                border: Border.all(color: p.borderDark, width: 0.9),
                boxShadow: [
                  BoxShadow(
                    color: p.bevelShadow.withValues(alpha: 0.55),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < 3; i++)
                      Container(
                        width: 1,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 0.8),
                        color: p.screwSlot.withValues(alpha: 0.55),
                      ),
                  ],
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
    // Gene - Nov, 12, 2026: Upgraded SkeuoToggleSwitch to SpatialToggleSwitch visionOS floating glass capsule track with glowing thumb and luminous indicator.
    return SpatialToggleSwitch(
      value: value,
      onChanged: onChanged,
      label: label,
      tooltip: tooltip,
    );
  }
}

/// Hardware status filter button with jewel LED and digital count badge.
class SkeuoFilterPill extends StatelessWidget {
  const SkeuoFilterPill({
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
    final p = SkeuoPalette.of(context);
    return SkeuoButton(
      compact: true,
      isSelected: selected,
      onPressed: onTap,
      icon: SkeuoLed(
        size: 8,
        color: ledColor,
        glow: selected || (count > 0 && ledColor == const Color(0xFFEF4444)),
      ),
      label: label,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(
          color: p.lcdBgTop.withValues(alpha: p.isDark ? 0.85 : 0.88),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: p.lcdBorder, width: 0.8),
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
    // Gene - Nov, 12, 2026: Delegated SkeuoFilterPill to SpatialFilterPill (which routes to NeumorphicFilterPill).
    return SpatialFilterPill(
      label: label,
      count: count,
      selected: selected,
      ledColor: ledColor,
      onTap: onTap,
    );
  }
}

/// Recessed skeuomorphic search field with instant clear button.
class SkeuoSearchField extends StatelessWidget {
  const SkeuoSearchField({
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
    return SkeuoInsetWell(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      borderRadius: 9,
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 17, color: scheme.onSurfaceVariant),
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
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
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
    // Gene - Nov, 12, 2026: Upgraded SkeuoSearchField to SpatialSearchField floating glass capsule search input.
    return SpatialSearchField(
      controller: controller,
      hintText: hintText,
      onChanged: onChanged,
      onClear: onClear,
    );
  }
}

/// Compact 10-segment micro-LED history bar showing recent endpoint check outcomes.
class SkeuoHistoryStrip extends StatelessWidget {
  const SkeuoHistoryStrip({
    required this.history,
    this.slots = 10,
    super.key,
  });

  final List<ClientCheckResult> history;
  final int slots;

  @override
  Widget build(BuildContext context) {
    /*
    final p = SkeuoPalette.of(context);
    final paddedCount = slots - history.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: p.lcdBgBottom,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: p.lcdBorder, width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < paddedCount; i++)
            Container(
              width: 3.5,
              height: 11,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: const Color(0xFF334155).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          for (final item in history.skip(history.length > slots ? history.length - slots : 0))
            Tooltip(
              message:
                  '${item.isUp ? "UP" : "DOWN"} • ${item.statusCode ?? item.error ?? "-"} • ${item.latencyMs}ms',
              child: Container(
                width: 3.5,
                height: 11,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: item.isUp
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(1.5),
                  boxShadow: [
                    BoxShadow(
                      color: (item.isUp
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444))
                          .withValues(alpha: 0.45),
                      blurRadius: 2.5,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    */
    // Gene - Nov, 12, 2026: Upgraded SkeuoHistoryStrip to SpatialHistoryStrip glowing spatial micro-orb track.
    return SpatialHistoryStrip(
      history: history,
      slots: slots,
    );
  }
}
