import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Faith's palette (white, black, pastel purple, grey, pastel pink).
///
/// Light and dark mode: every colour is a getter that reads [dark], so the
/// whole app switches when Settings > Appearance changes it (see
/// AppState.setThemeMode and GemApp in main.dart).
///
/// In dark mode the background is a soft charcoal (not pure black), text is
/// off-white, and main buttons use Faith's purple instead of white so the
/// screen does not look harsh.
class AppColors {
  static bool dark = false;

  static Color _p(int light, int night) => Color(dark ? night : light);

  static Color get ink => _p(0xFF121212, 0xFFE8E8EC); // main text
  static Color get muted => _p(0xFF636369, 0xFFA1A1AA); // secondary text
  static Color get line => _p(0xFFE5E5EA, 0xFF2E2E35); // borders
  static Color get bg => _p(0xFFF7F7F8, 0xFF141418); // page background
  static Color get white => _p(0xFFFFFFFF, 0xFF1F1F25); // cards / surfaces

  /// Filled main buttons, selected chips, live card: black in light mode,
  /// purple in dark mode. Text on them is always [onSolid].
  static Color get solid => _p(0xFF121212, 0xFF7059B8);
  static const onSolid = Color(0xFFFFFFFF);

  static Color get lavenderTint => _p(0xFFEDE5F8, 0xFF2B2440);
  static Color get lavender => _p(0xFFCDBBEA, 0xFF6B58A0);
  static Color get purple => _p(0xFF5B4691, 0xFFC9B8F0);
  static Color get purpleSoft => _p(0xFFEEE8F8, 0xFF2B2440);
  static const purpleDot = Color(0xFF8E6CCB);

  static const pink = Color(0xFFF2B3CA);
  static Color get pinkText => _p(0xFFA33B68, 0xFFF29BC0);
  static Color get pinkSoft => _p(0xFFFCE7EF, 0xFF3B2230);
  static const stockPink = Color(0xFFE0789F);

  // Status colours (custom orders)
  static const orange = Color(0xFFF59E0B);
  static Color get orangeText => _p(0xFFB45309, 0xFFF7B866);
  static Color get orangeSoft => _p(0xFFFFEDD5, 0xFF3A2A12);
  static const green = Color(0xFF34A853);
  static Color get greenText => _p(0xFF22783F, 0xFF74D392);
  static Color get greenSoft => _p(0xFFE2F4E7, 0xFF173322);

  static Color get red => _p(0xFFB3261E, 0xFFF2867D);
  static Color get redBorder => _p(0xFFE7B4AE, 0xFF5A2E3E);
  static const gold = Color(0xFFE2B04A);
}

class AppText {
  /// Headings: Bricolage Grotesque.
  static TextStyle heading(double size,
          {Color? color, FontWeight weight = FontWeight.w700}) =>
      GoogleFonts.getFont('Bricolage Grotesque',
          fontSize: size,
          fontWeight: weight,
          color: color ?? AppColors.ink,
          height: 1.15);

  /// Body: Plus Jakarta Sans.
  static TextStyle body(double size,
          {Color? color, FontWeight weight = FontWeight.w400}) =>
      GoogleFonts.plusJakartaSans(
          fontSize: size, fontWeight: weight, color: color ?? AppColors.ink);

  static TextStyle get label =>
      body(12, color: AppColors.muted, weight: FontWeight.w700)
          .copyWith(letterSpacing: 0.4);
}

class AppTheme {
  /// Builds the theme for the current mode (AppColors.dark).
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF5B4691),
        brightness: AppColors.dark ? Brightness.dark : Brightness.light,
        primary: AppColors.solid,
        onPrimary: AppColors.onSolid,
        secondary: AppColors.purple,
        surface: AppColors.white,
        onSurface: AppColors.ink,
      ),
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.bg,
      bottomSheetTheme:
          BottomSheetThemeData(backgroundColor: AppColors.white),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
          .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: AppText.body(15, color: AppColors.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.ink, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.solid,
        behavior: SnackBarBehavior.floating,
        contentTextStyle: AppText.body(14, color: AppColors.onSolid),
      ),
      dividerColor: AppColors.line,
    );
  }
}
