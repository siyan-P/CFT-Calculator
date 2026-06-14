import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  AppTextStyles._();

  // Headings
  static TextStyle h1 = GoogleFonts.inter(
    fontSize: 28.0,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
  );

  static TextStyle h2 = GoogleFonts.inter(
    fontSize: 22.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );

  static TextStyle h3 = GoogleFonts.inter(
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
  );

  // Body text
  static TextStyle bodyLarge = GoogleFonts.inter(
    fontSize: 16.0,
    fontWeight: FontWeight.normal,
  );

  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 14.0,
    fontWeight: FontWeight.normal,
  );

  static TextStyle bodySmall = GoogleFonts.inter(
    fontSize: 12.0,
    fontWeight: FontWeight.normal,
  );

  // Interactive element styles
  static TextStyle button = GoogleFonts.inter(
    fontSize: 15.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  static TextStyle inputLabel = GoogleFonts.inter(
    fontSize: 14.0,
    fontWeight: FontWeight.w500,
  );

  static TextStyle displayLarge = GoogleFonts.inter(
    fontSize: 32.0,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
  );

  static TextStyle titleLarge = GoogleFonts.inter(
    fontSize: 22.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );

  static TextStyle titleMedium = GoogleFonts.inter(
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
  );

  static TextStyle labelLarge = GoogleFonts.inter(
    fontSize: 14.0,
    fontWeight: FontWeight.w500,
  );

  static TextStyle labelSmall = GoogleFonts.inter(
    fontSize: 11.0,
    fontWeight: FontWeight.w500,
  );
}
