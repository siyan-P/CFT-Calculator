import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Core Brand Colors
  static const Color primary = Color(0xff1B6CA8);     // Deep Blue
  static const Color accent = Color(0xff27AE60);      // Accent Green (Success/Confirm)
  static const Color warning = Color(0xffE67E22);     // Warning Amber
  static const Color danger = Color(0xffC0392B);      // Danger/Alert Red
  static const Color thirdClass = Color(0xff95A5A6);  // Muted Grey for Third Class Log

  // Theme Surface & Background Colors
  static const Color backgroundLight = Color(0xffF8F9FA);
  static const Color surfaceLight = Colors.white;
  static const Color backgroundDark = Color(0xff121212);
  static const Color surfaceDark = Color(0xff1E1E1E);

  // Text Colors
  static const Color textPrimaryLight = Color(0xff2C3E50);
  static const Color textSecondaryLight = Color(0xff7F8C8D);
  static const Color textPrimaryDark = Color(0xffECF0F1);
  static const Color textSecondaryDark = Color(0xffBDC3C7);

  // Border Colors
  static const Color borderLight = Color(0xffE2E8F0);
  static const Color borderDark = Color(0xff2D3748);
}
