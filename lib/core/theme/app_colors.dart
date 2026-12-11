import 'package:flutter/material.dart';

/// Warm Culinary Modern palette for Kiler & Sofra.
/// High-contrast, kitchen-friendly colors derived from Stitch prototypes.
abstract final class AppColors {
  // Brand Core
  static const Color primary = Color(0xFF5D181E); // Warm Burgundy
  static const Color primaryDark = Color(0xFF451015);
  static const Color primaryContainer = Color(0xFF7A2B2B);
  static const Color primarySoft = Color(0xFFF9E6E7);

  static const Color gold = Color(0xFFF4B400); // Golden Amber
  static const Color goldDark = Color(0xFF7D5700);
  static const Color goldSoft = Color(0xFFFFF4D6);
  static const Color goldBorder = Color(0xFFF6C647);

  // Canvas & Surfaces
  static const Color background = Color(0xFFFAF9F6); // Off-white Warm Cream
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceRecessed = Color(0xFFF1ECE9);
  static const Color surfaceMuted = Color(0xFFF6F2EF);
  static const Color border = Color(0xFFE8E2DE);

  // Typography
  static const Color textPrimary = Color(0xFF1E1B1B);
  static const Color textSecondary = Color(0xFF5E5654);
  static const Color textMuted = Color(0xFF8A817E);

  // Semantic Status (Available vs Missing)
  static const Color success = Color(0xFF2E7D32);
  static const Color successSoft = Color(0xFFE8F5E9);
  static const Color successBorder = Color(0xFFC8E6C9);

  static const Color error = Color(0xFFC62828);
  static const Color errorSoft = Color(0xFFFDECEC);
  static const Color errorBorder = Color(0xFFF6CACA);

  // Shadows
  static const Color warmShadow = Color(0x144A341C);
}
