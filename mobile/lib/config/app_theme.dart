import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color deepNavy = Color(0xFF2A2D54);
  static const Color warmCloud = Color(0xFFF7F6F2);
  static const Color borderLight = Color(0xFFE8E9F0);
  static const Color textInactive = Color(0xFF9DA1B8);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: warmCloud,

      colorScheme: ColorScheme.fromSeed(
        seedColor: deepNavy,
        primary: deepNavy,
        onPrimary: Colors.white,
        secondary: const Color(0xFFF5D565),
        onSecondary: deepNavy,
        surface: Colors.white,
        onSurface: deepNavy,
      ),

      // Font Utama: Plus Jakarta Sans
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.light().textTheme,
      ).apply(bodyColor: deepNavy, displayColor: deepNavy),

      appBarTheme: const AppBarTheme(
        backgroundColor: warmCloud,
        foregroundColor: deepNavy,
        elevation: 0,
        centerTitle: false,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: deepNavy, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textInactive),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: deepNavy,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderLight, width: 1),
        ),
      ),
    );
  }
}
