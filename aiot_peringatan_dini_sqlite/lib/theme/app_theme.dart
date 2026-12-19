import 'package:flutter/material.dart';

class AppTheme {
  static const Color seedColor = Colors.blue;
  static const Color scaffoldBackgroundColor = Color(0xFFF5F7FA);
  static const Color appBarForegroundColor = Color(0xFF172B4D);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: scaffoldBackgroundColor,
        appBarTheme: const AppBarTheme(
          backgroundColor: scaffoldBackgroundColor,
          foregroundColor: appBarForegroundColor,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
}
