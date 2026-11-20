import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic Prep404 colors. Keep this extension as the source of truth for
/// new UI; [BuildContext.palette] follows the active light/dark ThemeData.
@immutable
class Prep404Palette extends ThemeExtension<Prep404Palette> {
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color deepPlum;
  final Color cream;
  final Color sunshine;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color borderSubtle;
  final Color inputFill;
  final Color inputBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color chartBlue;
  final Color chartPurple;
  final Color chartTeal;
  final Color overlay;
  final Color inverseSurface;

  const Prep404Palette({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.deepPlum,
    required this.cream,
    required this.sunshine,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.borderSubtle,
    required this.inputFill,
    required this.inputBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.chartBlue,
    required this.chartPurple,
    required this.chartTeal,
    required this.overlay,
    required this.inverseSurface,
  });

  static const light = Prep404Palette(
    primary: Color(0xFFFF7A36),
    onPrimary: Color(0xFF542747),
    primaryContainer: Color(0xFFFFF3E6),
    deepPlum: Color(0xFF542747),
    cream: Color(0xFFFFF3E6),
    sunshine: Color(0xFFFFD166),
    success: Color(0xFF059669),
    warning: Color(0xFFF59E0B),
    error: Color(0xFFEF4444),
    info: Color(0xFF3B82F6),
    background: Color(0xFFF9FAFB),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF3F4F6),
    border: Color(0xFFE5E7EB),
    borderSubtle: Color(0xFFF3F4F6),
    inputFill: Color(0xFFF9FAFB),
    inputBorder: Color(0xFFE5E7EB),
    textPrimary: Color(0xFF111827),
    textSecondary: Color(0xFF4B5563),
    textMuted: Color(0xFF6B7280),
    chartBlue: Color(0xFF3B82F6),
    chartPurple: Color(0xFF8B5CF6),
    chartTeal: Color(0xFF0F766E),
    overlay: Color(0x52000000),
    inverseSurface: Color(0xFF1F2937),
  );

  static const dark = Prep404Palette(
    primary: Color(0xFFFF7A36),
    onPrimary: Color(0xFF542747),
    primaryContainer: Color(0xFF542747),
    deepPlum: Color(0xFF542747),
    cream: Color(0xFFFFF3E6),
    sunshine: Color(0xFFFFD166),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    info: Color(0xFF60A5FA),
    background: Color(0xFF111827),
    surface: Color(0xFF1F2937),
    surfaceElevated: Color(0xFF374151),
    border: Color(0xFF374151),
    borderSubtle: Color(0xFF2D3748),
    inputFill: Color(0xFF111827),
    inputBorder: Color(0xFF374151),
    textPrimary: Color(0xFFF9FAFB),
    textSecondary: Color(0xFFD1D5DB),
    textMuted: Color(0xFF9CA3AF),
    chartBlue: Color(0xFF60A5FA),
    chartPurple: Color(0xFFA78BFA),
    chartTeal: Color(0xFF2DD4BF),
    overlay: Color(0x99000000),
    inverseSurface: Color(0xFFF9FAFB),
  );

  @override
  Prep404Palette copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? deepPlum,
    Color? cream,
    Color? sunshine,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? borderSubtle,
    Color? inputFill,
    Color? inputBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? chartBlue,
    Color? chartPurple,
    Color? chartTeal,
    Color? overlay,
    Color? inverseSurface,
  }) =>
      Prep404Palette(
        primary: primary ?? this.primary,
        onPrimary: onPrimary ?? this.onPrimary,
        primaryContainer: primaryContainer ?? this.primaryContainer,
        deepPlum: deepPlum ?? this.deepPlum,
        cream: cream ?? this.cream,
        sunshine: sunshine ?? this.sunshine,
        success: success ?? this.success,
        warning: warning ?? this.warning,
        error: error ?? this.error,
        info: info ?? this.info,
        background: background ?? this.background,
        surface: surface ?? this.surface,
        surfaceElevated: surfaceElevated ?? this.surfaceElevated,
        border: border ?? this.border,
        borderSubtle: borderSubtle ?? this.borderSubtle,
        inputFill: inputFill ?? this.inputFill,
        inputBorder: inputBorder ?? this.inputBorder,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        chartBlue: chartBlue ?? this.chartBlue,
        chartPurple: chartPurple ?? this.chartPurple,
        chartTeal: chartTeal ?? this.chartTeal,
        overlay: overlay ?? this.overlay,
        inverseSurface: inverseSurface ?? this.inverseSurface,
      );

  @override
  Prep404Palette lerp(ThemeExtension<Prep404Palette>? other, double t) {
    if (other is! Prep404Palette) return this;
    return Prep404Palette(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      deepPlum: Color.lerp(deepPlum, other.deepPlum, t)!,
      cream: Color.lerp(cream, other.cream, t)!,
      sunshine: Color.lerp(sunshine, other.sunshine, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      chartBlue: Color.lerp(chartBlue, other.chartBlue, t)!,
      chartPurple: Color.lerp(chartPurple, other.chartPurple, t)!,
      chartTeal: Color.lerp(chartTeal, other.chartTeal, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
      inverseSurface: Color.lerp(inverseSurface, other.inverseSurface, t)!,
    );
  }
}

extension Prep404PaletteContext on BuildContext {
  Prep404Palette get palette => Theme.of(this).extension<Prep404Palette>()!;
}

abstract final class Prep404Space {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

abstract final class Prep404Radius {
  static const double sm = 8;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

abstract final class Prep404Shadows {
  static const soft = <BoxShadow>[
    BoxShadow(color: Color(0x14542047), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const card = <BoxShadow>[
    BoxShadow(color: Color(0x1A542047), blurRadius: 25, offset: Offset(0, 10)),
  ];
  static const elevated = <BoxShadow>[
    BoxShadow(color: Color(0x29542047), blurRadius: 40, offset: Offset(0, 20)),
  ];
}

abstract final class Prep404Motion {
  static const Duration quick = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration deliberate = Duration(milliseconds: 360);
  static const double springStiffness = 360;
  static const double springDamping = 25;
  static const double springMass = 1;
}

abstract final class Prep404Typography {
  static TextStyle metric({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
  }) =>
      GoogleFonts.jetBrainsMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
