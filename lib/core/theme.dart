import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── Color Tokens — Slide & Monograph Palette ─────────────────────────────────
//
// Inspired by archival pathology monographs (WHO Blue Books) and H&E staining:
// - Warm ivory archival paper & stone surfaces (zero harsh clinical white)
// - Hematoxylin Plum primary & Eosin Rose micro-accent (zero AI cyan/purple)
// - Full Material 3 Expressive tonal surface ladder for crisp Android layering

class AppColors {
  AppColors._();

  // Brand — Hematoxylin Plum
  static const Color primary = Color(0xFF4A2B5C);
  static const Color primaryDark = Color(0xFFC9A7DF);
  static const Color primaryContainer = Color(0xFFEADDF0);
  static const Color primaryContainerDark = Color(0xFF392347);
  static const Color onPrimaryContainer = Color(0xFF331843);
  static const Color onPrimaryContainerDark = Color(0xFFF3E7FA);

  // Micro-accent — Eosin Rose (citations, clinical positives, subtle focus)
  static const Color accent = Color(0xFFA83258);
  static const Color accentDark = Color(0xFFE384A4);
  static const Color secondaryContainer = Color(0xFFE9DFE5);
  static const Color secondaryContainerDark = Color(0xFF362731);
  static const Color onSecondaryContainer = Color(0xFF3B2532);
  static const Color onSecondaryContainerDark = Color(0xFFF3E2EC);

  // Page backgrounds — warm archival ivory / deep obsidian-plum
  static const Color bgPage = Color(0xFFFAF8F4);
  static const Color bgPageDark = Color(0xFF141216);

  // Sidebar / Navigation drawer — warm stone
  static const Color bgSidebar = Color(0xFFF2EFE9);
  static const Color bgSidebarDark = Color(0xFF1B181F);
  static const Color bgSidebarHover = Color(0xFFEBE6DD);
  static const Color bgSidebarHoverDark = Color(0xFF26222C);
  static const Color bgSidebarActive = Color(0xFFE5DFD5);
  static const Color bgSidebarActiveDark = Color(0xFF312B38);

  // Elevated alabaster surfaces
  static const Color bgSurface = Color(0xFFFFFDF9);
  static const Color bgSurfaceDark = Color(0xFF201D25);

  // Input / Composer surface
  static const Color bgInput = Color(0xFFFFFDF9);
  static const Color bgInputDark = Color(0xFF25212B);

  // Material 3 Expressive Tonal Container Ladder (Light & Dark)
  static const Color m3ContainerLow = Color(0xFFF4F0E9);
  static const Color m3ContainerLowDark = Color(0xFF1C1920);
  static const Color m3Container = Color(0xFFEFEAE2);
  static const Color m3ContainerDark = Color(0xFF221E27);
  static const Color m3ContainerHigh = Color(0xFFEAE3D9);
  static const Color m3ContainerHighDark = Color(0xFF2A2530);
  static const Color m3ContainerHighest = Color(0xFFE3DAD0);
  static const Color m3ContainerHighestDark = Color(0xFF342E3B);

  // Text — Hematoxylin Ink hierarchy
  static const Color textPrimary = Color(0xFF1F1A24);
  static const Color textPrimaryDark = Color(0xFFF2EFEA);
  static const Color textSecondary = Color(0xFF544D5C);
  static const Color textSecondaryDark = Color(0xFFB3ABB9);
  static const Color textTertiary = Color(0xFF867E8D);
  static const Color textTertiaryDark = Color(0xFF7D7585);

  // User bubble — warm quiet neutral (replaces harsh neon blue)
  static const Color userBubble = Color(0xFFEFECE5);
  static const Color userBubbleDark = Color(0xFF2A2531);
  static const Color userBubbleText = Color(0xFF1F1A24);
  static const Color userBubbleTextDark = Color(0xFFF2EFEA);

  // Utility
  static const Color divider = Color(0xFFE5DFD5);
  static const Color dividerDark = Color(0xFF2E2935);
  static const Color ruleStrong = Color(0xFF2C2532);
  static const Color ruleStrongDark = Color(0xFFD5CEDB);
  static const Color error = Color(0xFFB83232);
  static const Color errorDark = Color(0xFFEF7A7A);

  // AI editorial margin rule
  static const Color aiBubbleBorder = Color(0xFF4A2B5C);
  static const Color aiBubbleBorderDark = Color(0xFFC9A7DF);
}

// ── Semantic palette (theme-aware) ────────────────────────────────────────────

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.accent,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.bgPage,
    required this.bgSidebar,
    required this.bgSidebarHover,
    required this.bgSidebarActive,
    required this.bgSurface,
    required this.bgInput,
    required this.m3ContainerLow,
    required this.m3Container,
    required this.m3ContainerHigh,
    required this.m3ContainerHighest,
    required this.userBubble,
    required this.userBubbleText,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.divider,
    required this.ruleStrong,
    required this.error,
    required this.aiBubbleBorder,
  });

  final Color primary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color accent;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color bgPage;
  final Color bgSidebar;
  final Color bgSidebarHover;
  final Color bgSidebarActive;
  final Color bgSurface;
  final Color bgInput;
  final Color m3ContainerLow;
  final Color m3Container;
  final Color m3ContainerHigh;
  final Color m3ContainerHighest;
  final Color userBubble;
  final Color userBubbleText;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color divider;
  final Color ruleStrong;
  final Color error;
  final Color aiBubbleBorder;

  static const light = AppPalette(
    primary: AppColors.primary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    accent: AppColors.accent,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    bgPage: AppColors.bgPage,
    bgSidebar: AppColors.bgSidebar,
    bgSidebarHover: AppColors.bgSidebarHover,
    bgSidebarActive: AppColors.bgSidebarActive,
    bgSurface: AppColors.bgSurface,
    bgInput: AppColors.bgInput,
    m3ContainerLow: AppColors.m3ContainerLow,
    m3Container: AppColors.m3Container,
    m3ContainerHigh: AppColors.m3ContainerHigh,
    m3ContainerHighest: AppColors.m3ContainerHighest,
    userBubble: AppColors.userBubble,
    userBubbleText: AppColors.userBubbleText,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    divider: AppColors.divider,
    ruleStrong: AppColors.ruleStrong,
    error: AppColors.error,
    aiBubbleBorder: AppColors.aiBubbleBorder,
  );

  static const dark = AppPalette(
    primary: AppColors.primaryDark,
    primaryContainer: AppColors.primaryContainerDark,
    onPrimaryContainer: AppColors.onPrimaryContainerDark,
    accent: AppColors.accentDark,
    secondaryContainer: AppColors.secondaryContainerDark,
    onSecondaryContainer: AppColors.onSecondaryContainerDark,
    bgPage: AppColors.bgPageDark,
    bgSidebar: AppColors.bgSidebarDark,
    bgSidebarHover: AppColors.bgSidebarHoverDark,
    bgSidebarActive: AppColors.bgSidebarActiveDark,
    bgSurface: AppColors.bgSurfaceDark,
    bgInput: AppColors.bgInputDark,
    m3ContainerLow: AppColors.m3ContainerLowDark,
    m3Container: AppColors.m3ContainerDark,
    m3ContainerHigh: AppColors.m3ContainerHighDark,
    m3ContainerHighest: AppColors.m3ContainerHighestDark,
    userBubble: AppColors.userBubbleDark,
    userBubbleText: AppColors.userBubbleTextDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textTertiary: AppColors.textTertiaryDark,
    divider: AppColors.dividerDark,
    ruleStrong: AppColors.ruleStrongDark,
    error: AppColors.errorDark,
    aiBubbleBorder: AppColors.aiBubbleBorderDark,
  );

  @override
  AppPalette copyWith({
    Color? primary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? accent,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? bgPage,
    Color? bgSidebar,
    Color? bgSidebarHover,
    Color? bgSidebarActive,
    Color? bgSurface,
    Color? bgInput,
    Color? m3ContainerLow,
    Color? m3Container,
    Color? m3ContainerHigh,
    Color? m3ContainerHighest,
    Color? userBubble,
    Color? userBubbleText,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? divider,
    Color? ruleStrong,
    Color? error,
    Color? aiBubbleBorder,
  }) {
    return AppPalette(
      primary: primary ?? this.primary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      accent: accent ?? this.accent,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      bgPage: bgPage ?? this.bgPage,
      bgSidebar: bgSidebar ?? this.bgSidebar,
      bgSidebarHover: bgSidebarHover ?? this.bgSidebarHover,
      bgSidebarActive: bgSidebarActive ?? this.bgSidebarActive,
      bgSurface: bgSurface ?? this.bgSurface,
      bgInput: bgInput ?? this.bgInput,
      m3ContainerLow: m3ContainerLow ?? this.m3ContainerLow,
      m3Container: m3Container ?? this.m3Container,
      m3ContainerHigh: m3ContainerHigh ?? this.m3ContainerHigh,
      m3ContainerHighest: m3ContainerHighest ?? this.m3ContainerHighest,
      userBubble: userBubble ?? this.userBubble,
      userBubbleText: userBubbleText ?? this.userBubbleText,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      divider: divider ?? this.divider,
      ruleStrong: ruleStrong ?? this.ruleStrong,
      error: error ?? this.error,
      aiBubbleBorder: aiBubbleBorder ?? this.aiBubbleBorder,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      secondaryContainer:
          Color.lerp(secondaryContainer, other.secondaryContainer, t)!,
      onSecondaryContainer:
          Color.lerp(onSecondaryContainer, other.onSecondaryContainer, t)!,
      bgPage: Color.lerp(bgPage, other.bgPage, t)!,
      bgSidebar: Color.lerp(bgSidebar, other.bgSidebar, t)!,
      bgSidebarHover: Color.lerp(bgSidebarHover, other.bgSidebarHover, t)!,
      bgSidebarActive: Color.lerp(bgSidebarActive, other.bgSidebarActive, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgInput: Color.lerp(bgInput, other.bgInput, t)!,
      m3ContainerLow: Color.lerp(m3ContainerLow, other.m3ContainerLow, t)!,
      m3Container: Color.lerp(m3Container, other.m3Container, t)!,
      m3ContainerHigh: Color.lerp(m3ContainerHigh, other.m3ContainerHigh, t)!,
      m3ContainerHighest:
          Color.lerp(m3ContainerHighest, other.m3ContainerHighest, t)!,
      userBubble: Color.lerp(userBubble, other.userBubble, t)!,
      userBubbleText: Color.lerp(userBubbleText, other.userBubbleText, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      ruleStrong: Color.lerp(ruleStrong, other.ruleStrong, t)!,
      error: Color.lerp(error, other.error, t)!,
      aiBubbleBorder: Color.lerp(aiBubbleBorder, other.aiBubbleBorder, t)!,
    );
  }
}

extension PaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

// ── Radius ────────────────────────────────────────────────────────────────────

class AppRadius {
  AppRadius._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;
  static const double composer = 26;
  static const double sheet = 28;
  static const double bubble = 20;
  static const double full = 999;

  static BorderRadius get mdBr => BorderRadius.circular(md);
  static BorderRadius get lgBr => BorderRadius.circular(lg);
  static BorderRadius get bubbleBr => BorderRadius.circular(bubble);
}

// ── Typography helpers ────────────────────────────────────────────────────────
//
// Soft editorial serif (DM Serif Display) for display & report headers,
// humanist DM Sans for comfortable long-form clinical reading, and proportional
// tabular figures (no robotic uppercase monospace).

class AppTextStyles {
  AppTextStyles._();

  static Color _primary(BuildContext ctx) => ctx.palette.textPrimary;
  static Color _secondary(BuildContext ctx) => ctx.palette.textSecondary;
  static Color _tertiary(BuildContext ctx) => ctx.palette.textTertiary;

  static TextStyle display(BuildContext ctx) => GoogleFonts.dmSerifDisplay(
        fontSize: 30,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.3,
        height: 1.22,
        color: _primary(ctx),
      );

  static TextStyle title(BuildContext ctx) => GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: _primary(ctx),
      );

  static TextStyle body(BuildContext ctx) => GoogleFonts.dmSans(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.72,
        color: _primary(ctx),
      );

  static TextStyle bodyMd(BuildContext ctx) => GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.58,
        color: _primary(ctx),
      );

  static TextStyle caption(BuildContext ctx) => GoogleFonts.dmSans(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        color: _secondary(ctx),
      );

  static TextStyle tiny(BuildContext ctx) => GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: _tertiary(ctx),
      );

  static TextStyle label(BuildContext ctx) => GoogleFonts.dmSans(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: _primary(ctx),
      );

  static TextStyle tabular(BuildContext ctx, {double size = 12, Color? color}) =>
      GoogleFonts.dmSans(
        fontSize: size,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color ?? _secondary(ctx),
      );
}

// ── Theme builders ────────────────────────────────────────────────────────────

ThemeData buildAppTheme() {
  final base = GoogleFonts.dmSansTextTheme();
  final cs = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.accent,
    secondaryContainer: AppColors.secondaryContainer,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    surface: AppColors.bgPage,
    onSurface: AppColors.textPrimary,
    surfaceContainerLowest: AppColors.bgSurface,
    surfaceContainerLow: AppColors.m3ContainerLow,
    surfaceContainer: AppColors.m3Container,
    surfaceContainerHigh: AppColors.m3ContainerHigh,
    surfaceContainerHighest: AppColors.m3ContainerHighest,
    outline: AppColors.divider,
    outlineVariant: AppColors.divider,
    error: AppColors.error,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    textTheme: base,
    extensions: const [AppPalette.light],
    scaffoldBackgroundColor: AppColors.bgPage,
    dividerColor: AppColors.divider,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bgPage,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: AppColors.textPrimary,
      ),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.bgSidebar,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.m3ContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.bgSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.bgSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.divider),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.bgInput,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.textPrimary,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.divider),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w500, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.secondaryContainer,
        selectedForegroundColor: AppColors.onSecondaryContainer,
        foregroundColor: AppColors.textSecondary,
        side: const BorderSide(color: AppColors.divider),
        textStyle:
            GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ),
  );
}

ThemeData buildDarkTheme() {
  final base = GoogleFonts.dmSansTextTheme(ThemeData.dark().textTheme);
  final cs = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.primaryDark,
    onPrimary: AppColors.bgPageDark,
    primaryContainer: AppColors.primaryContainerDark,
    onPrimaryContainer: AppColors.onPrimaryContainerDark,
    secondary: AppColors.accentDark,
    secondaryContainer: AppColors.secondaryContainerDark,
    onSecondaryContainer: AppColors.onSecondaryContainerDark,
    surface: AppColors.bgPageDark,
    onSurface: AppColors.textPrimaryDark,
    surfaceContainerLowest: AppColors.bgPageDark,
    surfaceContainerLow: AppColors.m3ContainerLowDark,
    surfaceContainer: AppColors.m3ContainerDark,
    surfaceContainerHigh: AppColors.m3ContainerHighDark,
    surfaceContainerHighest: AppColors.m3ContainerHighestDark,
    outline: AppColors.dividerDark,
    outlineVariant: AppColors.dividerDark,
    error: AppColors.errorDark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    textTheme: base,
    extensions: const [AppPalette.dark],
    scaffoldBackgroundColor: AppColors.bgPageDark,
    dividerColor: AppColors.dividerDark,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bgPageDark,
      foregroundColor: AppColors.textPrimaryDark,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: AppColors.textPrimaryDark,
      ),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.bgSidebarDark,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.m3ContainerLowDark,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.bgSurfaceDark,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.bgSurfaceDark,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.dividerDark),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.bgInputDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.dividerDark),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.dividerDark),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primaryDark, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryDark,
        foregroundColor: AppColors.bgPageDark,
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimaryDark,
        side: const BorderSide(color: AppColors.dividerDark),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w500, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryDark,
        textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w500),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.secondaryContainerDark,
        selectedForegroundColor: AppColors.onSecondaryContainerDark,
        foregroundColor: AppColors.textSecondaryDark,
        side: const BorderSide(color: AppColors.dividerDark),
        textStyle:
            GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ),
  );
}
