import 'package:flutter/material.dart';

class AppColors {
  // ============================================================
  // Brand Colors – Mona Fashion (Black & Gold Premium)
  // ============================================================

  // Background & Surface
  static const Color background     = Color(0xFF0A0A0A); // Deep Black
  static const Color surface        = Color(0xFF1A1A1A); // Dark Surface
  static const Color surfaceLight   = Color(0xFF2A2A2A); // Card Surface
  static const Color surfaceCard    = Color(0xFF1F1F1F); // Elevated Card

  // Primary – Gold
  static const Color primary        = Color(0xFFC9A84C); // Gold
  static const Color primaryLight   = Color(0xFFE8D5A3); // Light Gold / Cream
  static const Color primaryDark    = Color(0xFFA07830); // Dark Gold
  static const Color primarySurface = Color(0xFF2A2110); // Gold tinted bg

  // Accent & Status
  static const Color accent         = Color(0xFF2ECC71); // Emerald (Success)
  static const Color warning        = Color(0xFFF39C12); // Amber (Warning)
  static const Color danger         = Color(0xFFE74C3C); // Red (Error/Delete)
  static const Color info           = Color(0xFF3498DB); // Blue (Info)

  // Text
  static const Color textPrimary    = Color(0xFFF5F5F5); // White text
  static const Color textSecondary  = Color(0xFFA0A0A0); // Gray text
  static const Color textMuted      = Color(0xFF666666); // Muted text
  static const Color textGold       = Color(0xFFC9A84C); // Gold text (price, highlight)
  static const Color textDark       = Color(0xFF0A0A0A); // Dark text (on light bg)

  // Border & Divider
  static const Color border         = Color(0xFF333333); // Standard border
  static const Color borderGold     = Color(0xFF6A5520); // Gold border (selected)
  static const Color divider        = Color(0xFF222222); // Divider line

  // Overlay & Shimmer
  static const Color overlay        = Color(0x80000000); // 50% black overlay
  static const Color shimmerBase    = Color(0xFF1E1E1E);
  static const Color shimmerHighlight = Color(0xFF2E2E2E);

  // Gradient presets (dùng trong banner, button)
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFC9A84C), Color(0xFFE8D5A3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF0A0A0A), Color(0xFF1A1A1A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [Color(0xFF1A1A1A), Color(0xFF2A2A2A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
