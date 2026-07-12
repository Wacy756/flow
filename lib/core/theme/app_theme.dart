import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Semantic colours (dark) ────────────────────────────────────────────────
  static const Color _dBg      = Color(0xFF0C0C0E);
  static const Color _dSurface = Color(0xFF141416);
  static const Color _dBorder  = Color(0xFF2A2A2E);
  static const Color _dText    = Color(0xFFF0F0EE);
  static const Color _dSub     = Color(0xFF888888);
  static const Color _dMuted   = Color(0xFF555558);
  static const Color _green    = Color(0xFF22C55E);
  static const Color _greenLight = Color(0xFF4ADE80);

  // ── Semantic colours (light) ───────────────────────────────────────────────
  static const Color _lBg      = Color(0xFFF5F5F7);
  static const Color _lSurface = Color(0xFFFFFFFF);
  static const Color _lBorder  = Color(0xFFE5E5EA);
  static const Color _lText    = Color(0xFF1C1C1E);
  static const Color _lSub     = Color(0xFF636366);
  static const Color _lGreen   = Color(0xFF15803D);

  // ── Role colours — kept for legacy ────────────────────────────────────────
  static const Color green = _green;

  // ── Dark theme ─────────────────────────────────────────────────────────────
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: _green,
        secondary: _greenLight,
        surface: _dSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: _dText,
        outline: _dBorder,
      ),
      scaffoldBackgroundColor: _dBg,
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge:   GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: _dText),
        displayMedium:  GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: _dText, letterSpacing: -0.5),
        displaySmall:   GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: _dText, letterSpacing: -0.4),
        headlineMedium: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: _dText, letterSpacing: -0.4),
        titleLarge:     GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: _dText, letterSpacing: -0.3),
        titleMedium:    GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: _dText),
        bodyLarge:      GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400, color: _dText),
        bodyMedium:     GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: _dText),
        bodySmall:      GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: _dSub),
        labelLarge:     GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: _dText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: _dSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _dBorder, width: 0.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _dBorder, width: 0.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _green, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
        hintStyle: GoogleFonts.inter(color: _dMuted, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _green, foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700), elevation: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: _dSurface, elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _dBorder, width: 0.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _dSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _dBg, foregroundColor: _dText, elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: _dText),
        titleTextStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: _dText, letterSpacing: -0.3),
      ),
      dividerTheme: const DividerThemeData(color: _dBorder, thickness: 0.5),
    );
  }

  // ── Light theme ────────────────────────────────────────────────────────────
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: _lGreen,
        secondary: _green,
        surface: _lSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: _lText,
        outline: _lBorder,
      ),
      scaffoldBackgroundColor: _lBg,
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).copyWith(
        displayLarge:   GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: _lText),
        displayMedium:  GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w800, color: _lText, letterSpacing: -0.5),
        displaySmall:   GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: _lText, letterSpacing: -0.4),
        headlineMedium: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: _lText, letterSpacing: -0.4),
        titleLarge:     GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: _lText, letterSpacing: -0.3),
        titleMedium:    GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: _lText),
        bodyLarge:      GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400, color: _lText),
        bodyMedium:     GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: _lText),
        bodySmall:      GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: _lSub),
        labelLarge:     GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: _lText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: _lSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _lBorder, width: 0.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _lBorder, width: 0.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _lGreen, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
        hintStyle: GoogleFonts.inter(color: _lSub, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _lGreen, foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700), elevation: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: _lSurface, elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _lBorder, width: 0.5),
        ),
        shadowColor: const Color(0x10000000),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _lSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _lBg, foregroundColor: _lText, elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: _lText),
        titleTextStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800, color: _lText, letterSpacing: -0.3),
      ),
      dividerTheme: const DividerThemeData(color: _lBorder, thickness: 0.5),
    );
  }

  // ── Backward-compat ─────────────────────────────────────────────────────────
  static const Color bgPage     = _dBg;
  static const Color bgSurface  = _dSurface;
  static const Color border     = _dBorder;
  static const Color textPrimary   = _dText;
  static const Color textSecondary = _dSub;
  static const Color textMuted     = _dMuted;
  static const Color primary     = _green;
  static const Color primaryDark = _green;
  static const Color surface     = _dSurface;
  static const Color background  = _dBg;
  static const Color darkBg      = _dBg;

  // ── Role/feature legacy colours ───────────────────────────────────────────
  /// Subtle green-tinted background (used for "active" state indicators)
  static const Color greenBg        = Color(0xFF0D2015);

  static const Color red        = Color(0xFFEF4444);
  static const Color darkBorder = _dBorder;

  /// Landlord blue accent & tinted background
  static const Color landlordGlow    = Color(0xFF3B82F6);
  static const Color landlordBg      = Color(0xFF0A0E1A);

  /// Agent purple accent & tinted background
  static const Color agentGlow      = Color(0xFFA855F7);
  static const Color agentBg        = Color(0xFF14092A);

  /// Contractor orange accent & tinted background
  static const Color contractorColor = Color(0xFFF97316);
  static const Color contractorGlow  = Color(0xFFFB923C);
  static const Color contractorBg    = Color(0xFF1A1007);

  /// Returns the role accent colour for a given role string.
  static Color roleBg(String role) => switch (role) {
    'landlord'   => const Color(0xFF3B82F6),
    'tenant'     => const Color(0xFF14B8A6),
    'contractor' => const Color(0xFFF97316),
    _            => const Color(0xFFA855F7), // agent
  };
}
