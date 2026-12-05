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

/// Global iOS/macOS elastic bouncing scroll behavior (also enables smooth mouse drag)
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

/// High-contrast minimalist neutral palette (Apple / Linear / Vercel inspired)
@immutable
class CognitivePalette extends ThemeExtension<CognitivePalette> {
  const CognitivePalette({
    required this.isDark,
    required this.canvas,
    required this.sidebar,
    required this.surface,
    required this.surfaceElevated,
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
  final Color canvas;
  final Color sidebar;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color borderStrong;

  /// High-contrast primary button fill (#111111 in Light, #FFFFFF in Dark)
  final Color primaryAction;
  final Color onPrimaryAction;

  /// Subtle semantic accent (Apple Blue)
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

  /// Wide low-opacity diffused ambient shadow (zero heavy Material elevation)
  List<BoxShadow> get cardShadow => isDark
      ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ]
      : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ];

  /// Pure White Canvas + #F5F5F7 Surface + #111111 Primary Action + WCAG AA contrast
  static const light = CognitivePalette(
    isDark: false,
    canvas: Color(0xFFFFFFFF),
    sidebar: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF5F5F7),
    border: Color(0x0F000000), // Colors.black.withValues(alpha: 0.06)
    borderStrong: Color(0x1F000000),
    primaryAction: Color(0xFF111111),
    onPrimaryAction: Color(0xFFFFFFFF),
    accentGold: Color(0xFF007AFF),
    accentCobalt: Color(0xFF5856D6),
    textPrimary: Color(0xFF111111), // 18.8:1 on white
    textSecondary: Color(0xFF525257), // 7.8:1 on white (WCAG AAA)
    textMuted: Color(0xFF6E6E73), // 5.0:1 on white, 4.6:1 on #F5F5F7 (WCAG AA)
    toneAlly: Color(0xFF15803D),
    toneMutual: Color(0xFF0066CC),
    toneNeutral: Color(0xFF5E5E66),
    toneCaution: Color(0xFFB45309),
    toneConflict: Color(0xFFC81E1E),
  );

  /// Light High-Contrast variant (Increase Contrast / Reduce Transparency)
  static const lightHighContrast = CognitivePalette(
    isDark: false,
    canvas: Color(0xFFFFFFFF),
    sidebar: Color(0xFFEEEEF2),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEEEEF2),
    border: Color(0x38000000),
    borderStrong: Color(0x66000000),
    primaryAction: Color(0xFF000000),
    onPrimaryAction: Color(0xFFFFFFFF),
    accentGold: Color(0xFF0040DD),
    accentCobalt: Color(0xFF3634A3),
    textPrimary: Color(0xFF000000),
    textSecondary: Color(0xFF333338),
    textMuted: Color(0xFF4A4A50),
    toneAlly: Color(0xFF14532D),
    toneMutual: Color(0xFF0040DD),
    toneNeutral: Color(0xFF3F3F46),
    toneCaution: Color(0xFF92400E),
    toneConflict: Color(0xFF991B1B),
  );

  /// #0A0A0A Deep Canvas + #161618 Cards + #FFFFFF Primary Action + WCAG AA contrast
  static const dark = CognitivePalette(
    isDark: true,
    canvas: Color(0xFF0A0A0A),
    sidebar: Color(0xFF111113),
    surface: Color(0xFF161618),
    surfaceElevated: Color(0xFF202024),
    border: Color(0x14FFFFFF), // 8% white 1px hairline
    borderStrong: Color(0x29FFFFFF),
    primaryAction: Color(0xFFFFFFFF),
    onPrimaryAction: Color(0xFF111111),
    accentGold: Color(0xFF0A84FF),
    accentCobalt: Color(0xFF7D7AFF),
    textPrimary: Color(0xFFF5F5F7), // 16.5:1 on #161618
    textSecondary: Color(0xFFAEAEB2), // 8.4:1 on #161618 (Apple secondaryLabel)
    textMuted: Color(0xFF8E8E93), // 5.4:1 on #161618 (Apple systemGray)
    toneAlly: Color(0xFF30D158),
    toneMutual: Color(0xFF409CFF),
    toneNeutral: Color(0xFF98989D),
    toneCaution: Color(0xFFFFB340),
    toneConflict: Color(0xFFFF6961),
  );

  /// Dark High-Contrast variant (Increase Contrast / Reduce Transparency)
  static const darkHighContrast = CognitivePalette(
    isDark: true,
    canvas: Color(0xFF000000),
    sidebar: Color(0xFF0D0D0F),
    surface: Color(0xFF141416),
    surfaceElevated: Color(0xFF222226),
    border: Color(0x3DFFFFFF),
    borderStrong: Color(0x70FFFFFF),
    primaryAction: Color(0xFFFFFFFF),
    onPrimaryAction: Color(0xFF000000),
    accentGold: Color(0xFF409CFF),
    accentCobalt: Color(0xFF9E9BFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFD1D1D6),
    textMuted: Color(0xFFAEAEB2),
    toneAlly: Color(0xFF30D158),
    toneMutual: Color(0xFF64B5F6),
    toneNeutral: Color(0xFFC7C7CC),
    toneCaution: Color(0xFFFFD426),
    toneConflict: Color(0xFFFF8A80),
  );

  @override
  CognitivePalette copyWith({
    bool? isDark,
    Color? canvas,
    Color? sidebar,
    Color? surface,
    Color? surfaceElevated,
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

  /// Apple HIG accessibility cues (Flutter maps Reduce Transparency to highContrast)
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
        fontSize: 12,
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
      // Completely remove Material Android ripple / splash
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: p.textPrimary.withValues(alpha: 0.03),
      extensions: [p],
      textTheme: interBase.copyWith(
        displaySmall: interBase.displaySmall?.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.7,
          height: 1.2,
          color: p.textPrimary,
        ),
        headlineMedium: interBase.headlineMedium?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.55,
          height: 1.25,
          color: p.textPrimary,
        ),
        titleLarge: interBase.titleLarge?.copyWith(
          fontSize: 18.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.45,
          color: p.textPrimary,
        ),
        titleMedium: interBase.titleMedium?.copyWith(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
          color: p.textPrimary,
        ),
        titleSmall: interBase.titleSmall?.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.15,
          color: p.textPrimary,
        ),
        bodyMedium: interBase.bodyMedium?.copyWith(
          fontSize: 15,
          height: 1.55,
          letterSpacing: -0.12,
          color: p.textPrimary,
        ),
        bodySmall: interBase.bodySmall?.copyWith(
          fontSize: 13,
          height: 1.5,
          color: p.textSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(36),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(44),
          side: BorderSide(color: p.borderStrong, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceElevated,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: TextStyle(color: p.textMuted, fontSize: 13.5),
        labelStyle: TextStyle(color: p.textSecondary, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primaryAction, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primaryAction,
          foregroundColor: p.onPrimaryAction,
          elevation: 0,
          splashFactory: NoSplash.splashFactory,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          backgroundColor: p.surface,
          splashFactory: NoSplash.splashFactory,
          side: BorderSide(color: p.borderStrong, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 13,
            letterSpacing: -0.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.textPrimary,
          splashFactory: NoSplash.splashFactory,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            letterSpacing: -0.1,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceElevated,
        selectedColor: p.primaryAction,
        side: BorderSide(color: p.border, width: 1),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        labelStyle: TextStyle(fontSize: 12.5, color: p.textSecondary),
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.primaryAction,
        contentTextStyle: TextStyle(color: p.onPrimaryAction, fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
    );
  }
}
