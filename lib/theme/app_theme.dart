import 'package:flutter/material.dart';

// 1. Define the color palette based on the "Floating UI" design
class AppColors {
  static const mustardBackground = Color(0xFFEAB32A);
  static const mustardCard = Color(0xFFD69E26);
  static const darkBrown = Color(0xFF241C10);
  static const textDark = Color(0xFF3E3018);
  static const textLight = Color(0xFF6D5D3E);

  // Keep some legacy/utility colors if needed, but mapped to new scheme or defaults
  static const primaryGold = mustardBackground;
  static const iconColor = Colors.white54;
  static const primaryTextColor = Colors.white;
}

// 2. Create the ThemeData
final appTheme = ThemeData(
  brightness: Brightness
      .light, // The design is technically light/gold based, but components are dark.
  primaryColor: AppColors.mustardBackground,
  scaffoldBackgroundColor: AppColors.mustardBackground,

  colorScheme: const ColorScheme.light(
    primary: AppColors.darkBrown, // For interactive elements
    secondary: AppColors.mustardCard, // For accents
    surface: AppColors.mustardCard, // For cards
    onSurface: AppColors.textDark, // Text on cards
    background: AppColors.mustardBackground,
    onBackground: AppColors.textDark,
    error: Colors.redAccent,
  ),

  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    elevation: 0,
    iconTheme: IconThemeData(color: AppColors.textDark),
    titleTextStyle: TextStyle(
      color: AppColors.textDark,
      fontSize: 28,
      fontWeight: FontWeight.bold,
      letterSpacing: -0.5,
    ),
  ),

  textTheme: const TextTheme(
    displayMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      color: AppColors.textDark,
      letterSpacing: -0.5,
    ),
    headlineSmall: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: AppColors.textDark,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    ),
    bodyMedium: TextStyle(fontSize: 14, color: AppColors.textDark),
    bodySmall: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w500,
      color: AppColors.textLight,
    ),
  ),

  iconTheme: const IconThemeData(color: AppColors.textDark),

  cardTheme: CardThemeData(
    color: AppColors.mustardCard,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
);
