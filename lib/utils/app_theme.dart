import 'package:flutter/material.dart';

// Цветовата палитра и тема на приложението
// Автор: Никола Лазаров
class AppColors {
  static const Color gold       = Color(0xFFC8860A);
  static const Color goldLight  = Color(0xFFFFD54F);
  static const Color darkBg     = Color(0xFF1A0A00);
  static const Color darkMid    = Color(0xFF2E1A00);
  static const Color darkCard   = Color(0xFF1E1200);
  static const Color blue       = Color(0xFF1B4F8A);
  static const Color green      = Color(0xFF2E7D32);
  static const Color purple     = Color(0xFF6A1B9A);
  static const Color red        = Color(0xFFB71C1C);
  static const Color textLight  = Color(0xFFF5E6C8);
  static const Color textMuted  = Color(0xFF888888);

  // Цветове по епоха
  static const Color thraceColor   = Color(0xFFC8860A); // Охра
  static const Color bulgarColor   = Color(0xFF2E7D32); // Зелено
  static const Color medievalColor = Color(0xFF1B4F8A); // Синьо
}

class AppTheme {
  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkBg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.gold,
      secondary: AppColors.blue,
      surface: AppColors.darkCard,
      error: AppColors.red,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontFamily: 'serif',
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: AppColors.gold,
        letterSpacing: 1,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.gold,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textLight,
      ),
      bodyLarge: TextStyle(
        fontSize: 14,
        color: AppColors.textLight,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 12,
        color: AppColors.textMuted,
        height: 1.4,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.gold,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.darkCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
    ),
  );
}
