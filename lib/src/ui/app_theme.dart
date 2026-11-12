import 'package:flutter/material.dart';

// Gene - Nov, 12, 2026: Imported SkeuoPalette extension to configure Light (Brushed Aluminum) and Dark (Anodized Gunmetal) skeuomorphic console themes.
import 'skeuomorphic_widgets.dart';

/// Modern theme definitions for Broker Monitor.
class AppTheme {
  AppTheme._();

  static const _primarySeed = Color(0xFF0F766E); // Deep Teal

  static ThemeData get lightTheme {
    /*
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      brightness: Brightness.light,
      surface: const Color(0xFFF8FAFC),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF1F5F9),
      surfaceContainer: const Color(0xFFE2E8F0),
      surfaceContainerHigh: const Color(0xFFCBD5E1),
      surfaceContainerHighest: const Color(0xFF94A3B8),
    );
    */
    // Gene - Nov, 12, 2026: Updated Light theme to Brushed Aluminum skeuomorphic hardware chassis palette with SkeuoPalette ThemeExtension.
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
  }

  static ThemeData get darkTheme {
    /*
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      brightness: Brightness.dark,
      surface: const Color(0xFF0F172A), // Slate 900
      surfaceContainerLowest: const Color(0xFF020617),
      surfaceContainerLow: const Color(0xFF1E293B), // Slate 800
      surfaceContainer: const Color(0xFF334155),
      surfaceContainerHigh: const Color(0xFF475569),
      surfaceContainerHighest: const Color(0xFF64748B),
    );
    */
    // Gene - Nov, 12, 2026: Updated Dark theme to Anodized Gunmetal rackmount console palette with SkeuoPalette ThemeExtension.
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
  }
}
