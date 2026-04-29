import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Backgrounds ────────────────────────────────────────────────────────────
  static const kBg = Color(0xFFFDF6F0);
  static const kBeige = Color(0xFFF5E6D3);
  static const kBeigeLight = Color(0xFFFAF0E6);
  static const kCard = Color(0xFFFFFFFF);

  // ── Pink family ────────────────────────────────────────────────────────────
  static const kPink = Color(0xFFFFD6E0);
  static const kPinkLight = Color(0xFFFFF0F5);
  static const kPinkDeep = Color(0xFFE8829A);

  // ── Green family ──────────────────────────────────────────────────────────
  static const kGreenPastel = Color(0xFFD4EDD4);
  static const kGreenLight = Color(0xFFEEF7EE);
  static const kGreenDeep = Color(0xFF6BAE75);

  // ── Blue family ───────────────────────────────────────────────────────────
  static const kBlueLight = Color(0xFFE8F4FD);
  static const kBluePastel = Color(0xFFC2DFF5);
  static const kBlueMid = Color(0xFF7BAFD4);
  static const kBlueDeep = Color(0xFF3D7FB5);

  // ── Text & UI ─────────────────────────────────────────────────────────────
  static const kText = Color(0xFF1B2C2C);
  static const kSubtext = Color(0xFFAA9090);

  // ── Semantic aliases (used throughout the app) ────────────────────────────
  static const kSurface = kBeigeLight;
  static const kBorder = kBluePastel;
  static const kAccent = kBlueDeep;
  static const kAccentGreen = kGreenDeep;
  static const kAccentOrange = Color(0xFFD4956A);
  static const kAccentRed = kPinkDeep;
  static const kTextPrimary = kText;
  static const kTextSecondary = kSubtext;
  static const kTextMuted = Color(0xFFCCBBBB);

  // ── Risk colors ───────────────────────────────────────────────────────────
  static const kLow = kGreenDeep;
  static const kMedium = Color(0xFFD4956A);
  static const kHigh = Color(0xFFD32F2F);

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: kBg,
      colorScheme: const ColorScheme.light(
        primary: kBlueDeep,
        secondary: kGreenDeep,
        surface: kBeigeLight,
        error: kPinkDeep,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme)
          .copyWith(
            displayLarge: GoogleFonts.poppins(
              color: kText,
              fontWeight: FontWeight.w700,
            ),
            headlineMedium: GoogleFonts.poppins(
              color: kText,
              fontWeight: FontWeight.w600,
            ),
            bodyLarge: GoogleFonts.poppins(color: kText),
            bodyMedium: GoogleFonts.poppins(color: kSubtext),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: kBg,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          color: kText,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
        iconTheme: const IconThemeData(color: kSubtext),
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: kCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kBluePastel, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kBlueDeep,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          textStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: kBlueDeep,
          side: const BorderSide(color: kBlueMid),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          textStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kBluePastel),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kBluePastel),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kBlueDeep, width: 1.5),
        ),
        labelStyle: const TextStyle(color: kSubtext),
        hintStyle: const TextStyle(color: kTextMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: kBlueLight,
        selectedColor: kBluePastel,
        labelStyle: const TextStyle(color: kText, fontSize: 12),
        side: const BorderSide(color: kBluePastel),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: kCard,
        indicatorColor: kBluePastel,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.poppins(
              color: kBlueDeep,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            );
          }
          return GoogleFonts.poppins(color: kSubtext, fontSize: 11);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: kBlueDeep);
          }
          return const IconThemeData(color: kSubtext);
        }),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: kCard,
        contentTextStyle: GoogleFonts.poppins(color: kText),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(color: kBluePastel, thickness: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: GoogleFonts.poppins(
          color: kText,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
        contentTextStyle: GoogleFonts.poppins(color: kSubtext, fontSize: 14),
      ),
    );
  }

  // Keep dark as fallback alias
  static ThemeData get dark => light;
}
