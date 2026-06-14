import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// AaharAI cold steel-blue design tokens — from the design handoff
/// (`_design_ref/design_handoff_aahar_ai/README.md`).
class AppColors {
  AppColors._();

  // Background layers
  static const bg = Color(0xFF080A12); // deepest background
  static const surface = Color(0xFF0D1220); // card surface
  static const card = Color(0xFF111828); // nested cards
  static const border = Color(0x1A506EC8); // ~rgba(80,110,200,0.10)

  // Accent (primary)
  static const accent = Color(0xFF4F7DC4); // steel blue
  static const accentDk = Color(0xFF3561A8); // darker blue (gradients)
  static const accentLt = Color(0xFF7BA3DC); // lighter blue (labels, links)

  // Text
  static const textHigh = Color(0xFFDCE4F5);
  static const textDim = Color(0x73B4C8F0); // ~45%
  static const textFaint = Color(0x40A0B4DC); // ~25%

  // Macro colors (cool-toned)
  static const cal = Color(0xFF5B8ED4);
  static const protein = Color(0xFF8B7FD4);
  static const carbs = Color(0xFF4F9BBF);
  static const fat = Color(0xFF6BACC8);
  static const streak = Color(0xFFB8A4E8);

  // Semantic
  static const error = Color(0xFFC88282);
  static const errorBg = Color(0x1AB46464);

  /// Full-screen auth background gradient (bg → #0C1228 → #0A0F22).
  static const authBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bg, Color(0xFF0C1228), Color(0xFF0A0F22)],
    stops: [0.0, 0.55, 1.0],
  );

  /// Primary CTA gradient (accent → accentDk).
  static const ctaGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent, accentDk],
  );

  /// Glow shadow used under primary buttons.
  static List<BoxShadow> ctaGlow({double opacity = 0.38, double blur = 24}) => [
        BoxShadow(
          color: const Color(0xFF4F7DC4).withOpacity(opacity),
          blurRadius: blur,
          offset: const Offset(0, 6),
        ),
      ];
}

/// Builds the app-wide Material 3 dark theme mapped to [AppColors].
ThemeData buildAppTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      secondary: AppColors.accentLt,
      surface: AppColors.surface,
      onSurface: AppColors.textHigh,
      error: AppColors.error,
    ),
    textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textHigh,
      displayColor: AppColors.textHigh,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
    ),
  );
}
