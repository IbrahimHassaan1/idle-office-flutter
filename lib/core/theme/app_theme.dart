import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralised design tokens for Idle Office Tycoon, transcribed 1:1 from the
/// approved Figma UI Kit (v1.0.0 — "Corporate clarity with playful energy",
/// Flutter · Material 3). Every screen should pull colour / radius / spacing
/// from here instead of hard-coding hex values.
class AppColors {
  AppColors._();

  // Core surfaces
  static const Color bg = Color(0xFF0F172A); // screen background (slate-900)
  static const Color surface = Color(0xFF172236);
  static const Color surface2 = Color(0xFF1E293B); // cards (slate-800)
  static const Color surface3 = Color(0xFF28364B);
  static const Color border = Color(0xFF334155); // hairline borders

  // Brand + semantic accents
  static const Color primary = Color(0xFF10B981); // emerald — income / CTA
  static const Color primaryDark = Color(0xFF059669);
  static const Color gold = Color(0xFFF59E0B); // amber — premium / boost / VIP
  static const Color danger = Color(0xFFF87171); // red — risk / events

  // Currency-specific
  static const Color mint = Color(0xFF6EE7B7); // bright income numbers
  static const Color gem = Color(0xFF8B5CF6); // violet — hard currency
  static const Color gemLight = Color(0xFFC4B5FD);
  static const Color gemDark = Color(0xFF6D28D9);

  // Text
  static const Color text = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Low-alpha tint helper for chips / icon tiles (spec uses 7–13% fills).
  static Color tint(Color base, [double opacity = 0.13]) =>
      base.withValues(alpha: opacity);
}

/// Radius / spacing scales from the Figma spec (radius 12·16·20·24,
/// spacing 4·8·12·16·24·32, 48px min touch target).
class AppRadius {
  AppRadius._();
  static const double r12 = 12;
  static const double r16 = 16;
  static const double r20 = 20;
  static const double r24 = 24;
}

/// Neon "accent glow" elevation language (spec uses `0 0 5–25px accent`).
class AppGlow {
  AppGlow._();
  static BoxShadow glow(Color color, {double blur = 16, double spread = 0}) =>
      BoxShadow(
        color: color.withValues(alpha: 0.27),
        blurRadius: blur,
        spreadRadius: spread,
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData data() {
    const scheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      onSecondary: Color(0xFF3B2501),
      surface: AppColors.surface2,
      onSurface: AppColors.text,
      error: AppColors.danger,
      onError: Colors.white,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
    );

    final textTheme = GoogleFonts.outfitTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.outfit(
        fontWeight: FontWeight.w900,
        color: AppColors.text,
      ),
      titleLarge: GoogleFonts.outfit(
        fontWeight: FontWeight.w800,
        color: AppColors.text,
      ),
      bodyMedium: GoogleFonts.outfit(
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
      labelSmall: GoogleFonts.outfit(
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: AppColors.textSecondary,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.textSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.r12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
    );
  }
}
