import 'package:flutter/material.dart';

/// Prep404 Official Brand Colors & Design System Palette
/// Based on the Prep404 Mascot & Visual Identity System
class Prep404Colors {
  Prep404Colors._();

  // Core Brand Tokens
  static const Color warmTangerine = Color(0xFFFF7A36); // Primary Brand / CTA
  static const Color deepPlum = Color(0xFF542747); // Secondary brand / headings
  static const Color softCream = Color(0xFFFFF3E6); // Primary tint container
  static const Color goldenOrange = Color(0xFFFFD166); // Sunshine accent
  static const Color softPeach = Color(0xFFFFF3E6); // Subtle badge and chip fill

  // Dark Mode Tokens
  static const Color darkPlumBg = Color(0xFF111827);
  static const Color darkSurface = Color(0xFF1F2937);
  static const Color darkElevated = Color(0xFF374151);
  static const Color darkBorder = Color(0xFF374151);
  static const Color darkTextPrimary = Color(0xFFF9FAFB);

  // Semantic Status Tokens
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Brand Gradients
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFD166),
      Color(0xFFFF7A36),
      Color(0xFFF28C28),
    ],
  );

  static const LinearGradient heroCreamGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFFFFFF),
      Color(0xFFF9FAFB),
    ],
  );

  static const LinearGradient battleArenaGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1F2937),
      Color(0xFF542747),
      Color(0xFF111827),
    ],
  );
}
