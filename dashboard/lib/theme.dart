import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color primaryColor = Colors.deepOrange;
  static const Color accentColor = Color(0xFFFFAB40);
  
  // Neutral Colors (Inspired by "Mealz" UI)
  static const Color scaffoldBackground = Color(0xFFF8F9FD);
  static const Color sidebarColor = Colors.white;
  static const Color cardColor = Colors.white;
  static const Color textColor = Color(0xFF2D3748);
  static const Color secondaryTextColor = Color(0xFF718096);
  static const Color borderColor = Color(0xFFEDF2F7);

  // Status Colors
  static const Color success = Color(0xFF48BB78);
  static const Color error = Color(0xFFF56565);
  static const Color warning = Color(0xFFECC94B);
  static const Color info = Color(0xFF4299E1);

  // Dark Mode colors
  static const Color scaffoldBackgroundDark = Color(0xFF1A202C);
  static const Color cardColorDark = Color(0xFF2D3748);
  static const Color textColorDark = Color(0xFFF7FAFC);
  static const Color secondaryTextColorDark = Color(0xFFA0AEC0);
  static const Color borderColorDark = Color(0xFF4A5568);

  static ThemeData get lightTheme {
    return _buildTheme(
      Brightness.light,
      scaffoldBackground,
      cardColor,
      textColor,
      secondaryTextColor,
      borderColor,
    );
  }

  static ThemeData get darkTheme {
    return _buildTheme(
      Brightness.dark,
      scaffoldBackgroundDark,
      cardColorDark,
      textColorDark,
      secondaryTextColorDark,
      borderColorDark,
    );
  }

  static ThemeData _buildTheme(
    Brightness brightness,
    Color bg,
    Color card,
    Color text,
    Color secondaryText,
    Color border,
  ) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: bg,
      textTheme: GoogleFonts.outfitTextTheme().apply(
        bodyColor: text,
        displayColor: text,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: brightness,
        primary: primaryColor,
        secondary: accentColor,
        surface: card,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: text),
      ),
      cardTheme: CardTheme(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light ? Colors.white : card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // Shadow tokens
  static List<BoxShadow> softShadow(Brightness brightness) => [
        BoxShadow(
          color: brightness == Brightness.light 
              ? Colors.black.withOpacity(0.04)
              : Colors.black.withOpacity(0.2),
          blurRadius: 20,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> mediumShadow(Brightness brightness) => [
        BoxShadow(
          color: brightness == Brightness.light 
              ? Colors.black.withOpacity(0.06)
              : Colors.black.withOpacity(0.3),
          blurRadius: 30,
          offset: const Offset(0, 10),
        ),
      ];
}
