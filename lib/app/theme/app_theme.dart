import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../core/privacy/privacy_settings.dart';

/// Backward-compatible clinical color constants.
///
/// Existing screens referencing static [ClinicalColors] continue compiling cleanly;
/// accessibility-aware screens should prefer [ClinicalPalette.of(context)] so colors
/// adapt across Dark/Light, High-Contrast (WCAG AAA), and Color-Blind modes.
class ClinicalColors {
  static const tealAccent = Color(0xFF2DD4BF);
  static const tealDark = Color(0xFF0F766E);
  static const urgentRed = Color(0xFFEF4444);
  static const urgentRedSurface = Color(0xFF3B1219);
  static const cautionAmber = Color(0xFFF59E0B);
  static const cautionAmberSurface = Color(0xFF36240B);
  static const clearGreen = Color(0xFF22C55E);
  static const clearGreenSurface = Color(0xFF0E2F1E);
  static const pediatricViolet = Color(0xFFA78BFA);
  static const darkBg = Color(0xFF0B1120);
  static const darkSurface = Color(0xFF111827);
  static const darkCard = Color(0xFF1A2438);
  static const darkBorder = Color(0xFF2B3954);

  static const lightBg = Color(0xFFF4F7FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFD5DFEC);
}

/// Adaptive clinical semantic palette supporting Dark/Light x High-Contrast
/// (WCAG AAA contrast + crisp borders) x Color-Blindness (Okabe-Ito / safe hues).
@immutable
class ClinicalPalette extends ThemeExtension<ClinicalPalette> {
  const ClinicalPalette({
    required this.accent,
    required this.accentSurface,
    required this.critical,
    required this.criticalSurface,
    required this.caution,
    required this.cautionSurface,
    required this.clear,
    required this.clearSurface,
    required this.pediatric,
    required this.pediatricSurface,
    required this.background,
    required this.surface,
    required this.cardSurface,
    required this.border,
    required this.strongBorder,
    required this.onSurface,
    required this.mutedText,
    required this.borderWidth,
    required this.isHighContrast,
    required this.colorBlindMode,
  });

  final Color accent;
  final Color accentSurface;
  final Color critical;
  final Color criticalSurface;
  final Color caution;
  final Color cautionSurface;
  final Color clear;
  final Color clearSurface;
  final Color pediatric;
  final Color pediatricSurface;
  final Color background;
  final Color surface;
  final Color cardSurface;
  final Color border;
  final Color strongBorder;
  final Color onSurface;
  final Color mutedText;
  final double borderWidth;
  final bool isHighContrast;
  final ColorBlindMode colorBlindMode;

  /// Convenience semantic aliases for downstream widgets.
  Color get urgent => critical;
  Color get urgentSurface => criticalSurface;
  Color get eligible => clear;
  Color get eligibleSurface => clearSurface;

  /// Returns a high-contrast foreground color suitable for text/icons rendered
  /// directly on a filled semantic [background] pill or button.
  Color onSemantic(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0F172A);
  }

  /// Retrieves the active [ClinicalPalette] from the widget tree's [Theme].
  static ClinicalPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<ClinicalPalette>();
    if (ext != null) return ext;
    return ClinicalPalette.resolve(brightness: Theme.of(context).brightness);
  }

  /// Resolves the full color matrix for [brightness], [highContrast], and [colorBlindMode].
  factory ClinicalPalette.resolve({
    required Brightness brightness,
    bool highContrast = false,
    ColorBlindMode colorBlindMode = ColorBlindMode.standard,
  }) {
    final isDark = brightness == Brightness.dark;

    // 1. Structural surfaces, borders, and typography contrast.
    final Color background;
    final Color surface;
    final Color cardSurface;
    final Color border;
    final Color strongBorder;
    final Color onSurface;
    final Color mutedText;
    final double borderWidth = highContrast ? 2.0 : 1.0;

    if (isDark) {
      if (highContrast) {
        background = const Color(0xFF000000);
        surface = const Color(0xFF0A0A0A);
        cardSurface = const Color(0xFF121212);
        border = const Color(0xFF94A3B8);
        strongBorder = const Color(0xFFFFFFFF);
        onSurface = const Color(0xFFFFFFFF);
        mutedText = const Color(0xFFE2E8F0);
      } else {
        background = ClinicalColors.darkBg;
        surface = ClinicalColors.darkSurface;
        cardSurface = ClinicalColors.darkCard;
        border = ClinicalColors.darkBorder;
        strongBorder = const Color(0xFF475569);
        onSurface = const Color(0xFFF8FAFC);
        mutedText = const Color(0xFFCBD5E1);
      }
    } else {
      if (highContrast) {
        background = const Color(0xFFFFFFFF);
        surface = const Color(0xFFFFFFFF);
        cardSurface = const Color(0xFFF8FAFC);
        border = const Color(0xFF334155);
        strongBorder = const Color(0xFF000000);
        onSurface = const Color(0xFF000000);
        mutedText = const Color(0xFF1E293B);
      } else {
        background = ClinicalColors.lightBg;
        surface = ClinicalColors.lightSurface;
        cardSurface = ClinicalColors.lightSurface;
        border = ClinicalColors.lightBorder;
        strongBorder = const Color(0xFF94A3B8);
        onSurface = const Color(0xFF0F172A);
        mutedText = const Color(0xFF475569);
      }
    }

    // 2. Semantic clinical colors across ColorBlindMode x Brightness x HighContrast.
    late final Color accent;
    late final Color accentSurface;
    late final Color critical;
    late final Color criticalSurface;
    late final Color caution;
    late final Color cautionSurface;
    late final Color clear;
    late final Color clearSurface;
    late final Color pediatric;
    late final Color pediatricSurface;

    switch (colorBlindMode) {
      case ColorBlindMode.standard:
        if (isDark) {
          if (highContrast) {
            // WCAG AAA (>= 8:1 against #000000 / #121212 and badge surfaces)
            accent = const Color(0xFF5EEAD4);
            accentSurface = const Color(0xFF042222);
            critical = const Color(0xFFFF8A8A);
            criticalSurface = const Color(0xFF290609);
            caution = const Color(0xFFFDE047);
            cautionSurface = const Color(0xFF241900);
            clear = const Color(0xFF6EE7B7);
            clearSurface = const Color(0xFF032114);
            pediatric = const Color(0xFFD8B4FE);
            pediatricSurface = const Color(0xFF1D0D33);
          } else {
            accent = ClinicalColors.tealAccent;
            accentSurface = const Color(0xFF0F2E2E);
            critical = const Color(0xFFF87171);
            criticalSurface = ClinicalColors.urgentRedSurface;
            caution = const Color(0xFFFBBF24);
            cautionSurface = ClinicalColors.cautionAmberSurface;
            clear = const Color(0xFF4ADE80);
            clearSurface = ClinicalColors.clearGreenSurface;
            pediatric = ClinicalColors.pediatricViolet;
            pediatricSurface = const Color(0xFF241A42);
          }
        } else {
          if (highContrast) {
            // WCAG AAA (>= 8:1 against #FFFFFF / pale badge surfaces)
            accent = const Color(0xFF0B4F4A);
            accentSurface = const Color(0xFFE6F7F5);
            critical = const Color(0xFF991B1B);
            criticalSurface = const Color(0xFFFEF2F2);
            caution = const Color(0xFF78350F);
            cautionSurface = const Color(0xFFFFFBEB);
            clear = const Color(0xFF14532D);
            clearSurface = const Color(0xFFECFDF5);
            pediatric = const Color(0xFF4C1D95);
            pediatricSurface = const Color(0xFFF5F3FF);
          } else {
            accent = ClinicalColors.tealDark;
            accentSurface = const Color(0xFFE6F7F5);
            // Darkened semantic foregrounds on soft badge surfaces (>= 5.9:1 WCAG AA/AAA).
            critical = const Color(0xFFB91C1C);
            criticalSurface = const Color(0xFFFEF2F2);
            caution = const Color(0xFF92400E);
            cautionSurface = const Color(0xFFFFFBEB);
            clear = const Color(0xFF166534);
            clearSurface = const Color(0xFFF0FDF4);
            pediatric = const Color(0xFF6D28D9);
            pediatricSurface = const Color(0xFFEDE9FE);
          }
        }
        break;

      case ColorBlindMode.protanopiaDeuteranopia:
        // Okabe-Ito inspired red-green-safe palette with clear separation between
        // Clear/COR 1 (Blue) and Accent/COR 2a (Indigo-Slate), Caution (Gold/Amber),
        // Critical (Vermilion-Orange), and Pediatric (Magenta/Purple).
        if (isDark) {
          if (highContrast) {
            accent = const Color(0xFFA5B4FC);
            accentSurface = const Color(0xFF141633);
            critical = const Color(0xFFFF9E66);
            criticalSurface = const Color(0xFF2B1103);
            caution = const Color(0xFFFEF08A);
            cautionSurface = const Color(0xFF241D00);
            clear = const Color(0xFF60A5FA);
            clearSurface = const Color(0xFF041C3A);
            pediatric = const Color(0xFFF0ABFC);
            pediatricSurface = const Color(0xFF26092D);
          } else {
            accent = const Color(0xFF818CF8);
            accentSurface = const Color(0xFF1A1E3D);
            critical = const Color(0xFFFF7849);
            criticalSurface = const Color(0xFF3B1A0B);
            caution = const Color(0xFFF0E442);
            cautionSurface = const Color(0xFF332D09);
            clear = const Color(0xFF56B4E9);
            clearSurface = const Color(0xFF0B293D);
            pediatric = const Color(0xFFE879F9);
            pediatricSurface = const Color(0xFF33143D);
          }
        } else {
          if (highContrast) {
            accent = const Color(0xFF312E81);
            accentSurface = const Color(0xFFEEF2FF);
            critical = const Color(0xFF8A2C00);
            criticalSurface = const Color(0xFFFFF3ED);
            caution = const Color(0xFF6B4400);
            cautionSurface = const Color(0xFFFFFBEB);
            clear = const Color(0xFF004B7A);
            clearSurface = const Color(0xFFE0F2FE);
            pediatric = const Color(0xFF6B1272);
            pediatricSurface = const Color(0xFFFDF2FF);
          } else {
            accent = const Color(0xFF3730A3);
            accentSurface = const Color(0xFFEEF2FF);
            critical = const Color(0xFFC2410C);
            criticalSurface = const Color(0xFFFFF7ED);
            caution = const Color(0xFF854D0E);
            cautionSurface = const Color(0xFFFEFCE8);
            clear = const Color(0xFF005A8D);
            clearSurface = const Color(0xFFEFF6FF);
            pediatric = const Color(0xFF7E22CE);
            pediatricSurface = const Color(0xFFFAF5FF);
          }
        }
        break;

      case ColorBlindMode.tritanopia:
        // Blue-yellow-safe palette along the crisp red/crimson <-> cyan/emerald axis
        // keeping Accent/COR 2a (Sky-Cyan) distinct from Clear/COR 1 (Emerald-Teal).
        if (isDark) {
          if (highContrast) {
            accent = const Color(0xFF67E8F9);
            accentSurface = const Color(0xFF032129);
            critical = const Color(0xFFFF8585);
            criticalSurface = const Color(0xFF2B0608);
            caution = const Color(0xFFF9A8D4);
            cautionSurface = const Color(0xFF2B091D);
            clear = const Color(0xFF34D399);
            clearSurface = const Color(0xFF032419);
            pediatric = const Color(0xFFFDBA74);
            pediatricSurface = const Color(0xFF2B1304);
          } else {
            accent = const Color(0xFF38BDF8);
            accentSurface = const Color(0xFF0B2A3B);
            critical = const Color(0xFFFF5A5F);
            criticalSurface = const Color(0xFF3D1016);
            caution = const Color(0xFFF472B6);
            cautionSurface = const Color(0xFF3B122A);
            clear = const Color(0xFF34D399);
            clearSurface = const Color(0xFF092B21);
            pediatric = const Color(0xFFFB923C);
            pediatricSurface = const Color(0xFF3A1C0A);
          }
        } else {
          if (highContrast) {
            accent = const Color(0xFF0C4A6E);
            accentSurface = const Color(0xFFECFEFF);
            critical = const Color(0xFF8C0F14);
            criticalSurface = const Color(0xFFFEF2F2);
            caution = const Color(0xFF831843);
            cautionSurface = const Color(0xFFFDF2F8);
            clear = const Color(0xFF065F46);
            clearSurface = const Color(0xFFECFDF5);
            pediatric = const Color(0xFF7C2D12);
            pediatricSurface = const Color(0xFFFFF7ED);
          } else {
            accent = const Color(0xFF0369A1);
            accentSurface = const Color(0xFFE0F2FE);
            critical = const Color(0xFFB91C1C);
            criticalSurface = const Color(0xFFFEF2F2);
            caution = const Color(0xFF9D174D);
            cautionSurface = const Color(0xFFFDF2F8);
            clear = const Color(0xFF047857);
            clearSurface = const Color(0xFFECFDF5);
            pediatric = const Color(0xFFC2410C);
            pediatricSurface = const Color(0xFFFFF7ED);
          }
        }
        break;
    }

    return ClinicalPalette(
      accent: accent,
      accentSurface: accentSurface,
      critical: critical,
      criticalSurface: criticalSurface,
      caution: caution,
      cautionSurface: cautionSurface,
      clear: clear,
      clearSurface: clearSurface,
      pediatric: pediatric,
      pediatricSurface: pediatricSurface,
      background: background,
      surface: surface,
      cardSurface: cardSurface,
      border: border,
      strongBorder: strongBorder,
      onSurface: onSurface,
      mutedText: mutedText,
      borderWidth: borderWidth,
      isHighContrast: highContrast,
      colorBlindMode: colorBlindMode,
    );
  }

  @override
  ClinicalPalette copyWith({
    Color? accent,
    Color? accentSurface,
    Color? critical,
    Color? criticalSurface,
    Color? caution,
    Color? cautionSurface,
    Color? clear,
    Color? clearSurface,
    Color? pediatric,
    Color? pediatricSurface,
    Color? background,
    Color? surface,
    Color? cardSurface,
    Color? border,
    Color? strongBorder,
    Color? onSurface,
    Color? mutedText,
    double? borderWidth,
    bool? isHighContrast,
    ColorBlindMode? colorBlindMode,
  }) {
    return ClinicalPalette(
      accent: accent ?? this.accent,
      accentSurface: accentSurface ?? this.accentSurface,
      critical: critical ?? this.critical,
      criticalSurface: criticalSurface ?? this.criticalSurface,
      caution: caution ?? this.caution,
      cautionSurface: cautionSurface ?? this.cautionSurface,
      clear: clear ?? this.clear,
      clearSurface: clearSurface ?? this.clearSurface,
      pediatric: pediatric ?? this.pediatric,
      pediatricSurface: pediatricSurface ?? this.pediatricSurface,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      cardSurface: cardSurface ?? this.cardSurface,
      border: border ?? this.border,
      strongBorder: strongBorder ?? this.strongBorder,
      onSurface: onSurface ?? this.onSurface,
      mutedText: mutedText ?? this.mutedText,
      borderWidth: borderWidth ?? this.borderWidth,
      isHighContrast: isHighContrast ?? this.isHighContrast,
      colorBlindMode: colorBlindMode ?? this.colorBlindMode,
    );
  }

  @override
  ClinicalPalette lerp(ThemeExtension<ClinicalPalette>? other, double t) {
    if (other is! ClinicalPalette) return this;
    return ClinicalPalette(
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSurface: Color.lerp(accentSurface, other.accentSurface, t) ?? accentSurface,
      critical: Color.lerp(critical, other.critical, t) ?? critical,
      criticalSurface: Color.lerp(criticalSurface, other.criticalSurface, t) ?? criticalSurface,
      caution: Color.lerp(caution, other.caution, t) ?? caution,
      cautionSurface: Color.lerp(cautionSurface, other.cautionSurface, t) ?? cautionSurface,
      clear: Color.lerp(clear, other.clear, t) ?? clear,
      clearSurface: Color.lerp(clearSurface, other.clearSurface, t) ?? clearSurface,
      pediatric: Color.lerp(pediatric, other.pediatric, t) ?? pediatric,
      pediatricSurface:
          Color.lerp(pediatricSurface, other.pediatricSurface, t) ?? pediatricSurface,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t) ?? cardSurface,
      border: Color.lerp(border, other.border, t) ?? border,
      strongBorder: Color.lerp(strongBorder, other.strongBorder, t) ?? strongBorder,
      onSurface: Color.lerp(onSurface, other.onSurface, t) ?? onSurface,
      mutedText: Color.lerp(mutedText, other.mutedText, t) ?? mutedText,
      borderWidth: lerpDouble(borderWidth, other.borderWidth, t) ?? borderWidth,
      isHighContrast: t < 0.5 ? isHighContrast : other.isHighContrast,
      colorBlindMode: t < 0.5 ? colorBlindMode : other.colorBlindMode,
    );
  }
}

class AppTheme {
  /// Builds an accessibility-aware [ThemeData] embedding [ClinicalPalette].
  static ThemeData build({
    required Brightness brightness,
    bool highContrast = false,
    ColorBlindMode colorBlindMode = ColorBlindMode.standard,
  }) {
    final isDark = brightness == Brightness.dark;
    final palette = ClinicalPalette.resolve(
      brightness: brightness,
      highContrast: highContrast,
      colorBlindMode: colorBlindMode,
    );

    final baseScheme = ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
      primary: palette.accent,
      surface: palette.surface,
      error: palette.critical,
    );

    final scheme = baseScheme.copyWith(
      primary: palette.accent,
      onPrimary: palette.onSemantic(palette.accent),
      tertiary: palette.caution,
      onTertiary: palette.onSemantic(palette.caution),
      surface: palette.surface,
      onSurface: palette.onSurface,
      onSurfaceVariant: palette.mutedText,
      error: palette.critical,
      onError: palette.onSemantic(palette.critical),
      outline: palette.border,
      outlineVariant: palette.border,
    );

    final cardBorderColor = highContrast ? palette.strongBorder : palette.border;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surface,
        foregroundColor: palette.onSurface,
        elevation: 0,
        centerTitle: false,
        shape: highContrast
            ? Border(bottom: BorderSide(color: palette.strongBorder, width: 1.5))
            : null,
      ),
      cardTheme: CardThemeData(
        color: palette.cardSurface,
        elevation: isDark || highContrast ? 0 : 1,
        shadowColor: const Color(0x140F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: cardBorderColor, width: palette.borderWidth),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.accent.withValues(alpha: highContrast ? 0.28 : 0.20),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? palette.accent : palette.mutedText,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? palette.accent : palette.mutedText,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.accent.withValues(alpha: highContrast ? 0.28 : 0.20),
        selectedIconTheme: IconThemeData(color: palette.accent),
        unselectedIconTheme: IconThemeData(color: palette.mutedText),
        selectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: palette.accent,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: palette.mutedText,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: palette.accent.withValues(alpha: highContrast ? 0.28 : 0.20),
        checkmarkColor: palette.accent,
        labelStyle: TextStyle(
          color: palette.onSurface,
          fontWeight: highContrast ? FontWeight.w700 : FontWeight.w600,
        ),
        side: BorderSide(
          color: highContrast ? palette.strongBorder : palette.border,
          width: highContrast ? 1.5 : 1.0,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: WidgetStatePropertyAll(
            BorderSide(
              color: highContrast ? palette.strongBorder : palette.border,
              width: highContrast ? 1.5 : 1.0,
            ),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.accent.withValues(alpha: highContrast ? 0.28 : 0.20);
            }
            return palette.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.accent;
            }
            return palette.onSurface;
          }),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: highContrast ? palette.strongBorder : palette.border,
            width: highContrast ? 1.75 : 1.0,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.accent;
          return palette.mutedText;
        }),
        trackOutlineColor: WidgetStatePropertyAll(
          highContrast ? palette.strongBorder : palette.border,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cardBorderColor, width: palette.borderWidth),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          side: highContrast
              ? BorderSide(color: palette.strongBorder, width: 1.5)
              : BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: highContrast ? 1.5 : 1.0,
      ),
    );
  }

  /// Backward-compatible dark theme builder.
  static ThemeData dark({
    bool highContrast = false,
    ColorBlindMode colorBlindMode = ColorBlindMode.standard,
  }) =>
      build(
        brightness: Brightness.dark,
        highContrast: highContrast,
        colorBlindMode: colorBlindMode,
      );

  /// Backward-compatible light theme builder.
  static ThemeData light({
    bool highContrast = false,
    ColorBlindMode colorBlindMode = ColorBlindMode.standard,
  }) =>
      build(
        brightness: Brightness.light,
        highContrast: highContrast,
        colorBlindMode: colorBlindMode,
      );
}
