import 'package:flutter/material.dart';

// Gene - Nov, 12, 2026: Imported SkeuoPalette extension to configure Light (Brushed Aluminum) and Dark (Anodized Gunmetal) skeuomorphic console themes.
// Gene - Nov, 12, 2026: Imported SpatialPalette & spatial widgets (re-exported via skeuomorphic_widgets.dart) to configure Spatial Design (Luminous Crystal Frost & Obsidian Glass) themes.
// Gene - Nov, 12, 2026: Imported NeumorphicPalette (re-exported via skeuomorphic_widgets.dart) to configure Neumorphic Soft Clay (Porcelain Alabaster & Matte Obsidian Slate) themes.
import 'skeuomorphic_widgets.dart';

/// Modern theme definitions for Broker Monitor.
class AppTheme {
  AppTheme._();

  // static const _primarySeed = Color(0xFF0EA5E9); // Electric Cyan / Radiant Teal
  // Gene - Nov, 12, 2026: Updated primary seed to Soft Teal for Neumorphic Soft Clay themes.
  static const _primarySeed = Color(0xFF0D9488);

  static ThemeData get lightTheme {
    /*
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      brightness: Brightness.light,
      surface: SkeuoPalette.light.chassisBg,
      surfaceContainerLowest: SkeuoPalette.light.panelTop,
      surfaceContainerLow: SkeuoPalette.light.panelBottom,
      surfaceContainer: SkeuoPalette.light.wellBg,
      surfaceContainerHigh: const Color(0xFFC2CCD9),
      surfaceContainerHighest: const Color(0xFF96A4B8),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [SkeuoPalette.light],
      scaffoldBackgroundColor: SkeuoPalette.light.chassisBg,
      appBarTheme: AppBarTheme(
        backgroundColor: SkeuoPalette.light.headerBottom,
        foregroundColor: colorScheme.onSurface,
        elevation: 2,
        shadowColor: SkeuoPalette.light.bevelShadow,
        scrolledUnderElevation: 3,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shadowColor: SkeuoPalette.light.bevelShadow.withValues(alpha: 0.45),
        color: SkeuoPalette.light.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: SkeuoPalette.light.borderDark),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: SkeuoPalette.light.borderDark.withValues(alpha: 0.65),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SkeuoPalette.light.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: SkeuoPalette.light.borderDark, width: 1.2),
        ),
        elevation: 10,
        shadowColor: SkeuoPalette.light.bevelShadow,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SkeuoPalette.light.buttonBottom,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: SkeuoPalette.light.borderDark),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(SkeuoPalette.light.headerBottom),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
    );
    */
    /*
    // Gene - Nov, 12, 2026: Upgraded Light theme to Spatial Luminous Crystal Frost palette with SpatialPalette and SkeuoPalette extensions.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      brightness: Brightness.light,
      surface: SpatialPalette.light.canvasBg,
      surfaceContainerLowest: SpatialPalette.light.panelTop,
      surfaceContainerLow: SpatialPalette.light.panelBottom,
      surfaceContainer: SpatialPalette.light.wellBg,
      surfaceContainerHigh: const Color(0xFFE2E8F0),
      surfaceContainerHighest: const Color(0xFFCBD5E1),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [SpatialPalette.light, SkeuoPalette.light],
      scaffoldBackgroundColor: SpatialPalette.light.canvasBg,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: SpatialPalette.light.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: SpatialPalette.light.glassBorder),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: SpatialPalette.light.glassBorder.withValues(alpha: 0.5),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SpatialPalette.light.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: SpatialPalette.light.glassBorder, width: 1.0),
        ),
        elevation: 16,
        shadowColor: SpatialPalette.light.ambientShadow,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SpatialPalette.light.buttonGlassBottom,
        shape: const StadiumBorder(),
        side: BorderSide(color: SpatialPalette.light.glassBorder),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(SpatialPalette.light.headerBottom),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Updated Light theme to Neumorphic Porcelain Alabaster Soft Clay palette with NeumorphicPalette, SpatialPalette, and SkeuoPalette extensions.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      brightness: Brightness.light,
      surface: NeumorphicPalette.light.baseClay,
      surfaceContainerLowest: NeumorphicPalette.light.convexTopLeft,
      surfaceContainerLow: NeumorphicPalette.light.convexBottomRight,
      surfaceContainer: NeumorphicPalette.light.concaveCenter,
      surfaceContainerHigh: const Color(0xFFD5DFED),
      surfaceContainerHighest: const Color(0xFFBCC7D6),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [NeumorphicPalette.light, SpatialPalette.light, SkeuoPalette.light],
      scaffoldBackgroundColor: NeumorphicPalette.light.baseClay,
      appBarTheme: AppBarTheme(
        backgroundColor: NeumorphicPalette.light.baseClay,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: NeumorphicPalette.light.baseClay,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: NeumorphicPalette.light.lightShadow.withValues(alpha: 0.7)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: NeumorphicPalette.light.darkShadow.withValues(alpha: 0.45),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: NeumorphicPalette.light.baseClay,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: NeumorphicPalette.light.lightShadow, width: 1.2),
        ),
        elevation: 14,
        shadowColor: NeumorphicPalette.light.darkShadow,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: NeumorphicPalette.light.baseClay,
        shape: const StadiumBorder(),
        side: BorderSide(color: NeumorphicPalette.light.lightShadow),
      ),
      /*
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(NeumorphicPalette.light.concaveCenter),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
    );
      */
      // Gene - Nov, 30, 2026: Added unified Neumorphic input, switch, and checkbox themes alongside dataTableTheme in Light mode.
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(NeumorphicPalette.light.concaveCenter),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
      inputDecorationTheme: _inputDecorationTheme(NeumorphicPalette.light),
      switchTheme: _switchTheme(NeumorphicPalette.light),
      checkboxTheme: _checkboxTheme(NeumorphicPalette.light),
    );
  }

  static ThemeData get darkTheme {
    /*
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      brightness: Brightness.dark,
      surface: SkeuoPalette.dark.chassisBg,
      surfaceContainerLowest: SkeuoPalette.dark.wellBg,
      surfaceContainerLow: SkeuoPalette.dark.panelBottom,
      surfaceContainer: SkeuoPalette.dark.panelTop,
      surfaceContainerHigh: const Color(0xFF333D4F),
      surfaceContainerHighest: const Color(0xFF56637A),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [SkeuoPalette.dark],
      scaffoldBackgroundColor: SkeuoPalette.dark.chassisBg,
      appBarTheme: AppBarTheme(
        backgroundColor: SkeuoPalette.dark.headerBottom,
        foregroundColor: colorScheme.onSurface,
        elevation: 3,
        shadowColor: Colors.black,
        scrolledUnderElevation: 4,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 3,
        shadowColor: Colors.black,
        color: SkeuoPalette.dark.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: SkeuoPalette.dark.borderDark),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: SkeuoPalette.dark.bevelHighlight.withValues(alpha: 0.35),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SkeuoPalette.dark.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: SkeuoPalette.dark.bevelHighlight, width: 1.1),
        ),
        elevation: 12,
        shadowColor: Colors.black,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SkeuoPalette.dark.buttonBottom,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: SkeuoPalette.dark.bevelHighlight),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(SkeuoPalette.dark.headerTop),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
    );
    */
    /*
    // Gene - Nov, 12, 2026: Upgraded Dark theme to Spatial Obsidian Glass palette with SpatialPalette and SkeuoPalette extensions.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      brightness: Brightness.dark,
      surface: SpatialPalette.dark.canvasBg,
      surfaceContainerLowest: SpatialPalette.dark.wellBg,
      surfaceContainerLow: SpatialPalette.dark.panelBottom,
      surfaceContainer: SpatialPalette.dark.panelTop,
      surfaceContainerHigh: const Color(0xFF1E293B),
      surfaceContainerHighest: const Color(0xFF334155),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [SpatialPalette.dark, SkeuoPalette.dark],
      scaffoldBackgroundColor: SpatialPalette.dark.canvasBg,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: SpatialPalette.dark.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: SpatialPalette.dark.glassBorder),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: SpatialPalette.dark.glassBorder.withValues(alpha: 0.35),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SpatialPalette.dark.panelTop,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: SpatialPalette.dark.specularRim.withValues(alpha: 0.3), width: 1.0),
        ),
        elevation: 20,
        shadowColor: Colors.black,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SpatialPalette.dark.buttonGlassBottom,
        shape: const StadiumBorder(),
        side: BorderSide(color: SpatialPalette.dark.glassBorder),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(SpatialPalette.dark.headerTop),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
    );
    */
    // Gene - Nov, 12, 2026: Updated Dark theme to Neumorphic Matte Obsidian Slate Soft Clay palette with NeumorphicPalette, SpatialPalette, and SkeuoPalette extensions.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF14B8A6),
      brightness: Brightness.dark,
      surface: NeumorphicPalette.dark.baseClay,
      surfaceContainerLowest: NeumorphicPalette.dark.concaveCenter,
      surfaceContainerLow: NeumorphicPalette.dark.convexBottomRight,
      surfaceContainer: NeumorphicPalette.dark.convexTopLeft,
      surfaceContainerHigh: const Color(0xFF282F3E),
      surfaceContainerHighest: const Color(0xFF343D50),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [NeumorphicPalette.dark, SpatialPalette.dark, SkeuoPalette.dark],
      scaffoldBackgroundColor: NeumorphicPalette.dark.baseClay,
      appBarTheme: AppBarTheme(
        backgroundColor: NeumorphicPalette.dark.baseClay,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: NeumorphicPalette.dark.baseClay,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: NeumorphicPalette.dark.lightShadow.withValues(alpha: 0.7)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: NeumorphicPalette.dark.lightShadow.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: NeumorphicPalette.dark.baseClay,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: NeumorphicPalette.dark.lightShadow, width: 1.2),
        ),
        elevation: 18,
        shadowColor: NeumorphicPalette.dark.darkShadow,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: NeumorphicPalette.dark.baseClay,
        shape: const StadiumBorder(),
        side: BorderSide(color: NeumorphicPalette.dark.lightShadow),
      ),
      /*
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(NeumorphicPalette.dark.concaveCenter),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
    );
      */
      // Gene - Nov, 30, 2026: Added unified Neumorphic input, switch, and checkbox themes alongside dataTableTheme in Dark mode.
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(NeumorphicPalette.dark.concaveCenter),
        headingTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
        dataTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 12.5,
        ),
      ),
      inputDecorationTheme: _inputDecorationTheme(NeumorphicPalette.dark),
      switchTheme: _switchTheme(NeumorphicPalette.dark),
      checkboxTheme: _checkboxTheme(NeumorphicPalette.dark),
    );
  }

  // Gene - Nov, 30, 2026: Shared Neumorphic concave input, switch, and checkbox themes for dialogs and forms.
  static InputDecorationTheme _inputDecorationTheme(NeumorphicPalette np) {
    final baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: np.darkShadow.withValues(alpha: np.isDark ? 0.9 : 0.7),
      ),
    );
    return InputDecorationTheme(
      filled: true,
      fillColor: np.isDark
          ? np.concaveTopLeft.withValues(alpha: 0.72)
          : np.concaveTopLeft.withValues(alpha: 0.35),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: baseBorder,
      enabledBorder: baseBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: np.accentTeal, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: np.accentRose, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: np.accentRose, width: 1.5),
      ),
    );
  }

  static SwitchThemeData _switchTheme(NeumorphicPalette np) => SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return np.isDark ? const Color(0xFFF8FAFC) : Colors.white;
          }
          return np.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return np.accentTeal.withValues(alpha: np.isDark ? 0.55 : 0.45);
          }
          return np.concaveTopLeft;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return np.accentTeal.withValues(alpha: 0.8);
          }
          return np.darkShadow.withValues(alpha: 0.8);
        }),
      );

  static CheckboxThemeData _checkboxTheme(NeumorphicPalette np) =>
      CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4.5)),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return np.accentTeal;
          }
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: BorderSide(color: np.darkShadow, width: 1.3),
      );
}
