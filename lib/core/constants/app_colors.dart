import 'package:flutter/material.dart';

class AppColors {
  // Movana Premium Palette (Cream & Deep Botanical Forest)
  static const Color primary = Color(0xFF0D2B1D);
  static const Color primaryDark = Color(0xFF091E14);
  static const Color primaryMid = Color(0xFF17442E);
  static const Color forestMid = Color(0xFF17442E);
  static const Color emerald = Color(0xFF34D399);
  static const Color secondary = Color(0xFF17442E);

  // Cream & Warm Paper Surfaces
  static const Color background = Color(0xFFFAF8F2);
  static const Color cream = Color(0xFFF3EFE0);
  static const Color creamDark = Color(0xFFEBE5D0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFE5ECE6);
  static const Color forestSoft = Color(0xFFE5ECE6);

  // Text Colors
  static const Color textPrimary = Color(0xFF0D2B1D);
  static const Color textDark = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF5F685E);
  static const Color textTertiary = Color(0xFF8B9388);
  static const Color textMuted = Color(0xFF8B9388);
  static const Color textHint = Color(0xFF9CA3AF);

  // Borders & Dividers
  static const Color border = Color(0xFFD8D5C5);
  static const Color borderLight = Color(0xFFE8E4D6);
  static const Color divider = Color(0xFFE5E1D3);

  // Status & Accent Tokens
  static const Color gold = Color(0xFFD97706);
  static const Color accentGold = Color(0xFFD97706);
  static const Color goldSoft = Color(0xFFFEF3C7);
  static const Color accentGoldLight = Color(0xFFFEF3C7);
  static const Color success = Color(0xFF15803D);
  static const Color successBg = Color(0xFFE5ECE6);
  static const Color successLight = Color(0xFFC6D8C9);
  static const Color successText = Color(0xFF0D2B1D);
  static const Color error = Color(0xFFB91C1C);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFD97706);
  static const Color info = Color(0xFF1E40AF);

  // Shadows
  static const Color shadow = Color(0x180D2B1D);
  static const Color cardShadow = Color(0x100D2B1D);

  // Botanical Forest Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0D2B1D), Color(0xFF1B4D35)],
  );
}
