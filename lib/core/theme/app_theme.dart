import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic relationship / interest tones used across Contacts & Graph
enum InterestTone {
  ally('ally', '盟友 · 高度信任'),
  mutual('mutual', '互利 · 合作对齐'),
  neutral('neutral', '中立 · 持续观察'),
  caution('caution', '谨慎 · 潜在博弈'),
  conflict('conflict', '对立 · 利益冲突');

  const InterestTone(this.code, this.label);
  final String code;
  final String label;

  static InterestTone fromCode(String? code) {
    return InterestTone.values.firstWhere(
      (e) => e.code == code,
      orElse: () => InterestTone.neutral,
    );
  }
}

/// Authentic Apple spring motion curves & durations (`motion.md`).
/// Fast initial velocity + critically damped settle, zero cartoonish overshoot.
class AppleMotion {
  AppleMotion._();

  static const Curve spring = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve snappySpring = Cubic(0.18, 1.0, 0.32, 1.0);
  static const Curve gentle = Curves.easeOutCubic;

  static const Duration tap = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration sheet = Duration(milliseconds: 340);
}

/// Calibrated Apple iOS 26 concentric shapes & continuous-corner geometry.
class AppleShapes {
  AppleShapes._();

  static ContinuousRectangleBorder squircle(
    double radius, {
    BorderSide side = BorderSide.none,
  }) {
    return ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 1.25),
      side: side,
    );
  }

  static StadiumBorder capsule({BorderSide side = BorderSide.none}) {
    return StadiumBorder(side: side);
  }

  static CircleBorder circle({BorderSide side = BorderSide.none}) {
    return CircleBorder(side: side);
  }
}

/// Global iOS/macOS elastic bouncing scroll behavior (also supports smooth mouse/trackpad drag)
class AppleScrollBehavior extends MaterialScrollBehavior {
  const AppleScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

/// Authentic Apple iOS 26 Semantic Color Tokens (`color.md` & `dark-mode.md`).
/// Uses Apple's two-tier Grouped System Background hierarchy (`#F2F2F7`/`#FFFFFF` light,
/// `#000000`/`#1C1C1E` dark) + vibrant Apple System Blue accent (`#007AFF`/`#0A84FF`)
/// instead of heavy solid black/white bricks.
@immutable
class CognitivePalette extends ThemeExtension<CognitivePalette> {
  const CognitivePalette({
    required this.isDark,
    required this.canvas,
    required this.sidebar,
    required this.surface,
    required this.surfaceElevated,
    required this.sheetBackground,
    required this.fill,
    required this.fillSecondary,
    required this.border,
    required this.borderStrong,
    required this.primaryAction,
    required this.onPrimaryAction,
    required this.accentGold,
    required this.accentCobalt,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.toneAlly,
    required this.toneMutual,
    required this.toneNeutral,
    required this.toneCaution,
    required this.toneConflict,
  });

  final bool isDark;

  /// Apple `systemGroupedBackground` (`#F2F2F7` light / `#000000` dark)
  final Color canvas;

  /// Sidebar background
  final Color sidebar;

  /// Apple `secondarySystemGroupedBackground` (`#FFFFFF` light / `#1C1C1E` dark)
  final Color surface;

  /// Apple `tertiarySystemGroupedBackground` (`#F2F2F7` light / `#2C2C2E` dark)
  final Color surfaceElevated;

  /// Elevated modal sheet canvas (`#F2F2F7` light / `#1C1C1E` dark)
  final Color sheetBackground;

  /// Apple translucent `systemFill` (`rgba(118,118,128,0.12)` light / `0.24` dark)
  final Color fill;

  /// Apple `secondarySystemFill`
  final Color fillSecondary;

  /// Authentic `0.5px` iOS separator hairline
  final Color border;
  final Color borderStrong;

  /// Apple System Accent (`#007AFF` light / `#0A84FF` dark) — used sparingly per `branding.md`
  final Color primaryAction;
  final Color onPrimaryAction;

  /// Primary semantic accent (Apple Blue)
  final Color accentGold;

  /// Secondary semantic accent (Apple Indigo)
  final Color accentCobalt;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color toneAlly;
  final Color toneMutual;
  final Color toneNeutral;
  final Color toneCaution;
  final Color toneConflict;

  Color colorForTone(InterestTone tone) {
    switch (tone) {
      case InterestTone.ally:
        return toneAlly;
      case InterestTone.mutual:
        return toneMutual;
      case InterestTone.neutral:
        return toneNeutral;
      case InterestTone.caution:
        return toneCaution;
      case InterestTone.conflict:
        return toneConflict;
    }
  }

  /// Whisper-soft ambient card separation (zero Material elevation)
  List<BoxShadow> get cardShadow => isDark
      ? const []
      : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ];

  /// Apple iOS 26 Light Appearance (`systemGroupedBackground` + pure white grouped cards)
  static const light = CognitivePalette(
    isDark: false,
    canvas: Color(0xFFF2F2F7),
    sidebar: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEBEBF0),
    sheetBackground: Color(0xFFF2F2F7),
    fill: Color(0x1F767680), // 12% iOS systemFill
    fillSecondary: Color(0x14767680), // 8% iOS secondarySystemFill
    border: Color(0x213C3C43), // 13% iOS separator
    borderStrong: Color(0x383C3C43),
    primaryAction: Color(0xFF007AFF), // Apple System Blue
    onPrimaryAction: Color(0xFFFFFFFF),
    accentGold: Color(0xFF007AFF),
    accentCobalt: Color(0xFF5856D6),
    textPrimary: Color(0xFF000000), // 21:1
    textSecondary: Color(0xFF515158), // 7.9:1
    textMuted: Color(0xFF6E6E73), // 5.0:1 (WCAG AA)
    toneAlly: Color(0xFF248A3D), // Apple Accessible Green
    toneMutual: Color(0xFF007AFF), // Apple Blue
    toneNeutral: Color(0xFF636366), // Apple System Gray
    toneCaution: Color(0xFFC93400), // Apple Accessible Orange
    toneConflict: Color(0xFFD70015), // Apple Accessible Red
  );

  /// Apple iOS 26 Light High-Contrast
  static const lightHighContrast = CognitivePalette(
    isDark: false,
    canvas: Color(0xFFEEEEF3),
    sidebar: Color(0xFFEEEEF3),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFE5E5EA),
    sheetBackground: Color(0xFFEEEEF3),
    fill: Color(0x2E767680),
    fillSecondary: Color(0x20767680),
    border: Color(0x4D3C3C43),
    borderStrong: Color(0x733C3C43),
    primaryAction: Color(0xFF0040DD),
    onPrimaryAction: Color(0xFFFFFFFF),
    accentGold: Color(0xFF0040DD),
    accentCobalt: Color(0xFF3634A3),
    textPrimary: Color(0xFF000000),
    textSecondary: Color(0xFF2C2C2E),
    textMuted: Color(0xFF48484A),
    toneAlly: Color(0xFF14532D),
    toneMutual: Color(0xFF0040DD),
    toneNeutral: Color(0xFF3A3A3C),
    toneCaution: Color(0xFF9A3412),
    toneConflict: Color(0xFFA6000F),
  );

  /// Apple iOS 26 Dark Appearance (True OLED `#000000` + `#1C1C1E` grouped cards)
  static const dark = CognitivePalette(
    isDark: true,
    canvas: Color(0xFF000000),
    sidebar: Color(0xFF111113),
    surface: Color(0xFF1C1C1E),
    surfaceElevated: Color(0xFF2C2C2E),
    sheetBackground: Color(0xFF1C1C1E),
    fill: Color(0x3D787880), // 24% iOS dark systemFill
    fillSecondary: Color(0x29787880), // 16% iOS dark secondarySystemFill
    border: Color(0x52545458), // iOS dark separator
    borderStrong: Color(0x7A545458),
    primaryAction: Color(0xFF0A84FF), // Apple System Blue Dark
    onPrimaryAction: Color(0xFFFFFFFF),
    accentGold: Color(0xFF0A84FF),
    accentCobalt: Color(0xFF5E5CE6),
    textPrimary: Color(0xFFFFFFFF), // 16.9:1 on #1C1C1E
    textSecondary: Color(0xFFAEAEB2), // 8.1:1
    textMuted: Color(0xFF8E8E93), // 5.2:1 (WCAG AA)
    toneAlly: Color(0xFF30D158), // Apple Dark Green
    toneMutual: Color(0xFF0A84FF), // Apple Dark Blue
    toneNeutral: Color(0xFF98989D), // Apple Dark Gray
    toneCaution: Color(0xFFFF9F0A), // Apple Dark Orange
    toneConflict: Color(0xFFFF453A), // Apple Dark Red
  );

  /// Apple iOS 26 Dark High-Contrast
  static const darkHighContrast = CognitivePalette(
    isDark: true,
    canvas: Color(0xFF000000),
    sidebar: Color(0xFF0C0C0E),
    surface: Color(0xFF1C1C1E),
    surfaceElevated: Color(0xFF323236),
    sheetBackground: Color(0xFF1C1C1E),
    fill: Color(0x52787880),
    fillSecondary: Color(0x3D787880),
    border: Color(0x808E8E93),
    borderStrong: Color(0xB3AEAEB2),
    primaryAction: Color(0xFF409CFF),
    onPrimaryAction: Color(0xFF000000),
    accentGold: Color(0xFF409CFF),
    accentCobalt: Color(0xFF7D7AFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFE5E5EA),
    textMuted: Color(0xFFC7C7CC),
    toneAlly: Color(0xFF30D158),
    toneMutual: Color(0xFF409CFF),
    toneNeutral: Color(0xFFC7C7CC),
    toneCaution: Color(0xFFFFB340),
    toneConflict: Color(0xFFFF6961),
  );

  @override
  CognitivePalette copyWith({
    bool? isDark,
    Color? canvas,
    Color? sidebar,
    Color? surface,
    Color? surfaceElevated,
    Color? sheetBackground,
    Color? fill,
    Color? fillSecondary,
    Color? border,
    Color? borderStrong,
    Color? primaryAction,
    Color? onPrimaryAction,
    Color? accentGold,
    Color? accentCobalt,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? toneAlly,
    Color? toneMutual,
    Color? toneNeutral,
    Color? toneCaution,
    Color? toneConflict,
  }) {
    return CognitivePalette(
      isDark: isDark ?? this.isDark,
      canvas: canvas ?? this.canvas,
      sidebar: sidebar ?? this.sidebar,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      sheetBackground: sheetBackground ?? this.sheetBackground,
      fill: fill ?? this.fill,
      fillSecondary: fillSecondary ?? this.fillSecondary,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      primaryAction: primaryAction ?? this.primaryAction,
      onPrimaryAction: onPrimaryAction ?? this.onPrimaryAction,
      accentGold: accentGold ?? this.accentGold,
      accentCobalt: accentCobalt ?? this.accentCobalt,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      toneAlly: toneAlly ?? this.toneAlly,
      toneMutual: toneMutual ?? this.toneMutual,
      toneNeutral: toneNeutral ?? this.toneNeutral,
      toneCaution: toneCaution ?? this.toneCaution,
      toneConflict: toneConflict ?? this.toneConflict,
    );
  }

  @override
  CognitivePalette lerp(ThemeExtension<CognitivePalette>? other, double t) {
    if (other is! CognitivePalette) return this;
    return CognitivePalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      sidebar: Color.lerp(sidebar, other.sidebar, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      sheetBackground: Color.lerp(sheetBackground, other.sheetBackground, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      fillSecondary: Color.lerp(fillSecondary, other.fillSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      primaryAction: Color.lerp(primaryAction, other.primaryAction, t)!,
      onPrimaryAction: Color.lerp(onPrimaryAction, other.onPrimaryAction, t)!,
      accentGold: Color.lerp(accentGold, other.accentGold, t)!,
      accentCobalt: Color.lerp(accentCobalt, other.accentCobalt, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      toneAlly: Color.lerp(toneAlly, other.toneAlly, t)!,
      toneMutual: Color.lerp(toneMutual, other.toneMutual, t)!,
      toneNeutral: Color.lerp(toneNeutral, other.toneNeutral, t)!,
      toneCaution: Color.lerp(toneCaution, other.toneCaution, t)!,
      toneConflict: Color.lerp(toneConflict, other.toneConflict, t)!,
    );
  }
}

extension CognitiveThemeContext on BuildContext {
  CognitivePalette get palette =>
      Theme.of(this).extension<CognitivePalette>() ?? CognitivePalette.light;

  bool get reduceTransparency => MediaQuery.highContrastOf(this);
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);

  /// Inter + PingFang SC tabular-aligned numeric typography
  TextStyle get monoStyle => TextStyle(
        fontFamily: GoogleFonts.inter().fontFamily,
        fontFamilyFallback: const [
          'PingFang SC',
          'SF Pro Display',
          'Microsoft YaHei UI',
          'sans-serif',
        ],
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.15,
        color: palette.textSecondary,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

class AppTheme {
  static const List<String> _cjkFallback = [
    'PingFang SC',
    '-apple-system',
    'SF Pro Text',
    'Microsoft YaHei UI',
    'Noto Sans SC',
    'sans-serif',
  ];

  static ThemeData lightTheme() =>
      _build(Brightness.light, CognitivePalette.light);

  static ThemeData darkTheme() => _build(Brightness.dark, CognitivePalette.dark);

  static ThemeData highContrastLightTheme() =>
      _build(Brightness.light, CognitivePalette.lightHighContrast);

  static ThemeData highContrastDarkTheme() =>
      _build(Brightness.dark, CognitivePalette.darkHighContrast);

  static ThemeData _build(Brightness brightness, CognitivePalette p) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: p.primaryAction,
      onPrimary: p.onPrimaryAction,
      secondary: p.accentCobalt,
      onSecondary: Colors.white,
      error: p.toneConflict,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
      outline: p.border,
      outlineVariant: p.borderStrong,
      surfaceContainerHighest: p.surfaceElevated,
    );

    final interFamily = GoogleFonts.inter().fontFamily;
    final interBase = (isDark
            ? Typography.material2021().white
            : Typography.material2021().black)
        .apply(
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
      fontFamily: interFamily,
      fontFamilyFallback: _cjkFallback,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      cardColor: p.surface,
      dividerColor: p.border,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: p.textPrimary.withValues(alpha: 0.03),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: p.primaryAction,
        scaffoldBackgroundColor: p.canvas,
        barBackgroundColor: p.surface.withValues(alpha: 0.75),
      ),
      extensions: [p],
      // Authentic Apple iOS Dynamic Type hierarchy (`typography.md › Large (default)`)
      textTheme: interBase.copyWith(
        displaySmall: interBase.displaySmall?.copyWith(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.8,
          height: 1.18,
          color: p.textPrimary,
        ),
        headlineMedium: interBase.headlineMedium?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          height: 1.25,
          color: p.textPrimary,
        ),
        titleLarge: interBase.titleLarge?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: p.textPrimary,
        ),
        titleMedium: interBase.titleMedium?.copyWith(
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: p.textPrimary,
        ),
        titleSmall: interBase.titleSmall?.copyWith(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
          color: p.textPrimary,
        ),
        bodyMedium: interBase.bodyMedium?.copyWith(
          fontSize: 15.5,
          height: 1.5,
          letterSpacing: -0.15,
          color: p.textPrimary,
        ),
        bodySmall: interBase.bodySmall?.copyWith(
          fontSize: 13,
          height: 1.45,
          color: p.textSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: interFamily,
          fontFamilyFallback: _cjkFallback,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.35,
          color: p.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: AppleShapes.squircle(18),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.sheetBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: AppleShapes.squircle(24),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.fill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: TextStyle(color: p.textMuted, fontSize: 15),
        labelStyle: TextStyle(color: p.textSecondary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primaryAction, width: 1.5),
        ),
      ),
      // Apple iOS Tinted / Prominent Buttons — NEVER harsh solid black/white bricks!
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primaryAction.withValues(alpha: isDark ? 0.22 : 0.12),
          foregroundColor: p.primaryAction,
          elevation: 0,
          splashFactory: NoSplash.splashFactory,
          minimumSize: const Size(44, 38),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
            letterSpacing: -0.2,
          ),
        ),
      ),
      // Secondary actions use soft translucent system fill — NEVER bordered white stickers!
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          backgroundColor: p.fill,
          splashFactory: NoSplash.splashFactory,
          minimumSize: const Size(44, 38),
          side: BorderSide.none,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
            letterSpacing: -0.15,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primaryAction,
          splashFactory: NoSplash.splashFactory,
          minimumSize: const Size(44, 38),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: -0.2,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.primaryAction,
          splashFactory: NoSplash.splashFactory,
          minimumSize: const Size(44, 44),
          shape: const CircleBorder(),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.fill,
        selectedColor: p.primaryAction.withValues(alpha: isDark ? 0.24 : 0.14),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        labelStyle: TextStyle(fontSize: 13.5, color: p.textSecondary),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? const Color(0xFF2C2C2E) : const Color(0xFF1C1C1E),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const StadiumBorder(),
      ),
    );
  }
}
