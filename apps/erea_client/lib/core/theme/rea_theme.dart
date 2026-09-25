import 'package:flutter/material.dart';
import 'rea_colors.dart';
import 'rea_text_styles.dart';

class ReaTheme {
  ReaTheme._();

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: ReaColors.yellow,
          onPrimary: ReaColors.black,
          secondary: ReaColors.black,
          onSecondary: ReaColors.white,
          surface: ReaColors.white,
          onSurface: ReaColors.black,
          background: ReaColors.grey,
          onBackground: ReaColors.black,
          error: ReaColors.error,
        ),
        scaffoldBackgroundColor: ReaColors.grey,
        appBarTheme: const AppBarTheme(
          backgroundColor: ReaColors.white,
          foregroundColor: ReaColors.black,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: ReaTextStyles.h3,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: ReaColors.yellow,
            foregroundColor: ReaColors.black,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: ReaTextStyles.labelLarge,
            elevation: 0,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: ReaColors.black,
            minimumSize: const Size(double.infinity, 52),
            side: const BorderSide(color: ReaColors.black, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: ReaTextStyles.labelLarge,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: ReaColors.black,
            textStyle: ReaTextStyles.labelLarge,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: ReaColors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: ReaColors.yellow, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: ReaColors.error),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          labelStyle: ReaTextStyles.bodyMedium,
          hintStyle:
              ReaTextStyles.bodyMedium.copyWith(color: const Color(0xFF9CA3AF)),
        ),
        cardTheme: CardThemeData(
          color: ReaColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: EdgeInsets.zero,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: ReaColors.white,
          selectedColor: ReaColors.yellow,
          labelStyle: ReaTextStyles.bodySmall,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: ReaColors.white,
          selectedItemColor: ReaColors.yellow,
          unselectedItemColor: Color(0xFF9CA3AF),
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),
        textTheme: TextTheme(
          displayLarge: ReaTextStyles.h1,
          displayMedium: ReaTextStyles.h2,
          displaySmall: ReaTextStyles.h3,
          headlineMedium: ReaTextStyles.h4,
          bodyLarge: ReaTextStyles.bodyLarge,
          bodyMedium: ReaTextStyles.bodyMedium,
          bodySmall: ReaTextStyles.bodySmall,
          labelLarge: ReaTextStyles.labelLarge,
          labelSmall: ReaTextStyles.caption,
        ),
      );
}
