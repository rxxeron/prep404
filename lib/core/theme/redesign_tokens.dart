import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact design tokens from Figma "System — color, spacing, type (Redesign)".
///
/// Key accessibility rule: Primary button labels use deep plum (#2A1424) on
/// tangerine orange (#FF7A36) for 6.6:1 WCAG AA contrast (replacing white on orange).
@immutable
class RedesignColors {
  final Color bgPage;
  final Color bgSubtle;
  final Color surfaceCard;
  final Color surfaceHero;
  final Color surfacePrimarySoft;
  final Color surfacePlumSoft;
  final Color surfaceReviewSoft;
  final Color borderDefault;
  final Color borderStrong;
  final Color borderFocus;

  final Color actionPrimary;
  final Color actionPrimaryPressed;
  final Color actionReview;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnPrimary;
  final Color textOnDark;
  final Color textBrand;
  final Color textLink;
  final Color textReview;

  final Color successContainer;
  final Color successText;
  final Color warningContainer;
  final Color warningText;
  final Color errorContainer;
  final Color errorText;
  final Color infoContainer;
  final Color infoText;
  final Color accentSunshine;
  final Color neutralTrack;

  const RedesignColors({
    required this.bgPage,
    required this.bgSubtle,
    required this.surfaceCard,
    required this.surfaceHero,
    required this.surfacePrimarySoft,
    required this.surfacePlumSoft,
    required this.surfaceReviewSoft,
    required this.borderDefault,
    required this.borderStrong,
    required this.borderFocus,
    required this.actionPrimary,
    required this.actionPrimaryPressed,
    required this.actionReview,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnPrimary,
    required this.textOnDark,
    required this.textBrand,
    required this.textLink,
    required this.textReview,
    required this.successContainer,
    required this.successText,
    required this.warningContainer,
    required this.warningText,
    required this.errorContainer,
    required this.errorText,
    required this.infoContainer,
    required this.infoText,
    required this.accentSunshine,
    required this.neutralTrack,
  });

  static const light = RedesignColors(
    bgPage: Color(0xFFF9FAFB),
    bgSubtle: Color(0xFFF3F4F6),
    surfaceCard: Color(0xFFFFFFFF),
    surfaceHero: Color(0xFF542747),
    surfacePrimarySoft: Color(0xFFFFF4ED),
    surfacePlumSoft: Color(0xFFFBF4F8),
    surfaceReviewSoft: Color(0xFFEFFCF9),
    borderDefault: Color(0xFFE5E7EB),
    borderStrong: Color(0xFFCBC5BD),
    borderFocus: Color(0xFF542747),
    actionPrimary: Color(0xFFFF7A36),
    actionPrimaryPressed: Color(0xFFE85D14),
    actionReview: Color(0xFF0F766E),
    textPrimary: Color(0xFF1A1715),
    textSecondary: Color(0xFF5C5650),
    textMuted: Color(0xFF7A736B),
    textOnPrimary: Color(0xFF2A1424),
    textOnDark: Color(0xFFFFFFFF),
    textBrand: Color(0xFF542747),
    textLink: Color(0xFFC2410C),
    textReview: Color(0xFF115E59),
    successContainer: Color(0xFFECFDF5),
    successText: Color(0xFF047857),
    warningContainer: Color(0xFFFFFBEB),
    warningText: Color(0xFFB45309),
    errorContainer: Color(0xFFFEF2F2),
    errorText: Color(0xFFB91C1C),
    infoContainer: Color(0xFFEFF6FF),
    infoText: Color(0xFF1D4ED8),
    accentSunshine: Color(0xFFFFD166),
    neutralTrack: Color(0xFFEFECE8),
  );

  static const dark = RedesignColors(
    bgPage: Color(0xFF111827),
    bgSubtle: Color(0xFF1F2937),
    surfaceCard: Color(0xFF1F2937),
    surfaceHero: Color(0xFF542747),
    surfacePrimarySoft: Color(0xFF332018),
    surfacePlumSoft: Color(0xFF321B2B),
    surfaceReviewSoft: Color(0xFF132D2A),
    borderDefault: Color(0xFF374151),
    borderStrong: Color(0xFF4B5563),
    borderFocus: Color(0xFFFF7A36),
    actionPrimary: Color(0xFFFF7A36),
    actionPrimaryPressed: Color(0xFFE85D14),
    actionReview: Color(0xFF14998D),
    textPrimary: Color(0xFFF9FAFB),
    textSecondary: Color(0xFFD1D5DB),
    textMuted: Color(0xFFA9B1BC),
    textOnPrimary: Color(0xFF2A1424),
    textOnDark: Color(0xFFFFFFFF),
    textBrand: Color(0xFFE6C6D9),
    textLink: Color(0xFFFFA770),
    textReview: Color(0xFF64D6C6),
    successContainer: Color(0xFF0F2E24),
    successText: Color(0xFF6EE7B7),
    warningContainer: Color(0xFF2E2312),
    warningText: Color(0xFFFCD34D),
    errorContainer: Color(0xFF32171A),
    errorText: Color(0xFFFCA5A5),
    infoContainer: Color(0xFF16243D),
    infoText: Color(0xFF93C5FD),
    accentSunshine: Color(0xFFFFD166),
    neutralTrack: Color(0xFF374151),
  );

  static RedesignColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class RedesignRadii {
  static const double md = 12;
  static const double lg = 20;
  static const double full = 999;
}

class RedesignSpacing {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
}

class RedesignShadows {
  static const List<BoxShadow> raised = [
    BoxShadow(
      color: Color(0x142A1424),
      offset: Offset(0, 4),
      blurRadius: 16,
    ),
  ];
}

class RedesignTypography {
  static TextStyle displayH2(Color color) => GoogleFonts.plusJakartaSans(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 28 / 22,
        color: color,
      );

  static TextStyle displayH3(Color color) => GoogleFonts.plusJakartaSans(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 22 / 17,
        color: color,
      );

  static TextStyle labelButton(Color color) => GoogleFonts.plusJakartaSans(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 20 / 15,
        color: color,
      );

  static TextStyle labelOverline(Color color) => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        height: 16 / 12,
        letterSpacing: 0.88,
        color: color,
      );

  static TextStyle bodyRegular(Color color) => GoogleFonts.dmSans(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        color: color,
      );

  static TextStyle bodyCaption(Color color) => GoogleFonts.dmSans(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 18 / 13,
        color: color,
      );

  static TextStyle banglaTitle(Color color) => GoogleFonts.hindSiliguri(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 28 / 18,
        color: color,
      );

  static TextStyle banglaBody(Color color) => GoogleFonts.hindSiliguri(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 24 / 16,
        color: color,
      );
}
