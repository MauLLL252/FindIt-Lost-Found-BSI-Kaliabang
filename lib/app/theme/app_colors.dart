import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand Primaries (Neo-Brutalism Cobalt Blue & Sun Yellow)
  static const Color primary = Color(0xFF1D5AEF);
  static const Color primaryDark = Color(0xFF123EB0);
  static const Color secondary = Color(0xFF0EA5E9);
  static const Color secondaryDark = Color(0xFF0369A1);

  // Neo-Brutalism Accents & Ink
  static const Color accentYellow = Color(0xFFFACC15);
  static const Color accentYellowLight = Color(0xFFFEF08A);
  static const Color accentSky = Color(0xFF38BDF8);
  static const Color accentMint = Color(0xFF4ADE80);
  static const Color neoBorder = Color(0xFF0F172A);
  static const Color neoShadow = Color(0xFF0F172A);

  // Surface & Neutrals
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceDim = Color(0xFFE2E8F0);
  static const Color surfaceContainerLow = Color(0xFFF1F5F9);
  static const Color surfaceContainer = Color(0xFFE2E8F0);
  static const Color surfaceContainerHigh = Color(0xFFCBD5E1);
  static const Color surfaceContainerHighest = Color(0xFFCBD5E1);

  // Grid Pattern Color
  static const Color gridLine = Color(0xFFE8EEF6);

  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textTertiary = Color(0xFF94A3B8);

  // Border & Outlines
  static const Color border = Color(0xFF0F172A);
  static const Color borderSubtle = Color(0xFFCBD5E1);
  static const Color outline = Color(0xFF0F172A);
  static const Color outlineVariant = Color(0xFF94A3B8);

  // Semantic Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successContainer = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFD97706);
  static const Color warningContainer = Color(0xFFFEF3C7);

  static const Color error = Color(0xFFDC2626);
  static const Color errorContainer = Color(0xFFFEE2E2);

  static const Color info = Color(0xFF1D5AEF);
  static const Color infoContainer = Color(0xFFDBEAFE);

  static const Color secondaryContainer = Color(0xFFE0F2FE);
  static const Color onSecondaryContainer = Color(0xFF0369A1);

  /// Helper BoxDecoration khas Neo-Brutalism (border hitam tegas + hard drop shadow tanpa blur)
  static BoxDecoration neoBox({
    Color color = surface,
    double radius = 14,
    double borderWidth = 2,
    Offset shadowOffset = const Offset(3, 3),
    Color borderColor = neoBorder,
    Color shadowColor = neoShadow,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: [
        BoxShadow(
          color: shadowColor,
          offset: shadowOffset,
          blurRadius: 0,
        ),
      ],
    );
  }
}
