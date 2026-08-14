// ============================================================================
// CampusAI — Shared Theme
// ----------------------------------------------------------------------------
// IMPORTANT: The Teacher-track session must copy these EXACT values so both
// halves of the app look identical when merged.
//
// Palette (hex, do not change):
//   background            #FFFFFF  (pure white)
//   surface               #FFFFFF  (pure white)
//   surfaceVariant        #F5F2FC  (subtle lavender tint, for cards/containers)
//   secondary             #C9B3F0  (richer lavender — chips, tab indicators)
//   secondaryContainer    #C9B3F0  (same lavender)
//   primary (seed)        #7C3AED  (purple — buttons, active states, FAB, links)
//
// ColorScheme is generated with:
//   ColorScheme.fromSeed(seedColor: Color(0xFF7C3AED), brightness: Brightness.light)
// then background/surface are pinned to pure white and secondary/
// secondaryContainer are pinned to the lavender above, so Material 3's
// auto-generated tonal values never drift from this spec.
//
// Fonts (exact names — Teacher session must use the same pairing):
//   Headings: "Poppins"   (rounded/geometric sans)
//   Body:     "Inter"     (simple, neutral sans)
//
// If Poppins/Inter aren't bundled as assets, add the `google_fonts` package
// on both sides identically, or drop matching .ttf files into
// assets/fonts/ + declare them in pubspec.yaml the same way on both tracks.
// ============================================================================

import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF7C3AED);
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5F2FC);
  static const Color secondary = Color(0xFFC9B3F0);
  static const Color secondaryContainer = Color(0xFFC9B3F0);
}

class AppTheme {
  static ThemeData light() {
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    );

    final colorScheme = base.copyWith(
      background: AppColors.background,
      surface: AppColors.surface,
      secondary: AppColors.secondary,
      secondaryContainer: AppColors.secondaryContainer,
      primary: AppColors.primary,
    );

    const headingFont = 'Poppins';
    const bodyFont = 'Inter';

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: bodyFont,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w600),
        headlineMedium: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w600),
        headlineSmall: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(fontFamily: headingFont, fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(fontFamily: bodyFont),
        bodyMedium: TextStyle(fontFamily: bodyFont),
        labelLarge: TextStyle(fontFamily: bodyFont, fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: Colors.black87,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceVariant,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.secondary,
        selectedColor: AppColors.primary,
        labelStyle: const TextStyle(fontFamily: bodyFont),
        secondaryLabelStyle: const TextStyle(color: Colors.white, fontFamily: bodyFont),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: AppColors.primary,
        labelColor: AppColors.primary,
        unselectedLabelColor: Colors.black54,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  // Dark variant — only wired up because S10 asks for a theme toggle.
  // Primary/secondary hues are kept consistent with the light spec above.
  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.dark,
      fontFamily: 'Inter',
    );
  }
}
