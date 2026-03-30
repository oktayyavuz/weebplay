import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color darkBackground = Color(0xFF000000); 
  static const Color primaryPurple = Color(0xFF8B5CF6); 
  static const Color accentNeon = Color(0xFFD946EF); 
  static const Color glassWhite = Color(0x1AFFFFFF); 
  static const Color glassBorder = Color(0x33FFFFFF); 

  static ThemeData get darkTheme => getDarkTheme(accentNeon);

  static ThemeData getDarkTheme(Color dynamicAccent) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: ColorScheme.dark(
        primary: primaryPurple,
        secondary: dynamicAccent,
        surface: darkBackground,
      ),
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
    );
  }
}

