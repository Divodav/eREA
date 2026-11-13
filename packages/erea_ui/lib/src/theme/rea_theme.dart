import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import 'rea_colors.dart';
import 'rea_text_styles.dart';

class ReaTheme {
  ReaTheme._();

  static const _pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    pageTransitionsTheme: _pageTransitions,
    colorScheme: const ColorScheme.light(
      primary: ReaColors.yellow,
      onPrimary: ReaColors.black,
      secondary: ReaColors.black,
      onSecondary: ReaColors.white,
      surface: ReaColors.white,
      onSurface: ReaColors.black,
      error: ReaColors.error,
    ),
    scaffoldBackgroundColor: ReaColors.grey,
    appBarTheme: const AppBarTheme(
      backgroundColor: ReaColors.white,
      foregroundColor: ReaColors.black,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: ReaTextStyles.h3,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: ReaColors.yellow,
        foregroundColor: ReaColors.black,
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: ReaTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ReaColors.black,
        minimumSize: const Size(double.infinity, 54),
        side: const BorderSide(color: ReaColors.greyBorder, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: ReaTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w600),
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
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.greyBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.greyBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.yellow, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.error),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      labelStyle: ReaTextStyles.bodyMedium.copyWith(color: ReaColors.textMuted),
      hintStyle: ReaTextStyles.bodyMedium.copyWith(color: ReaColors.textSubtle),
    ),
    cardTheme: CardThemeData(
      color: ReaColors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: ReaColors.greyBorder, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: ReaColors.white,
      selectedColor: ReaColors.yellow,
      labelStyle: ReaTextStyles.bodySmall,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ReaColors.greyBorder),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: ReaColors.white,
      selectedItemColor: ReaColors.black,
      unselectedItemColor: ReaColors.textSubtle,
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ReaColors.white,
      elevation: 0,
      indicatorColor: ReaColors.yellow,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(
            color: ReaColors.black,
            size: 24,
          );
        }
        return const IconThemeData(
          color: Color(0xFF6B7280),
          size: 24,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: ReaColors.black,
          );
        }
        return const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF6B7280),
        );
      }),
    ),
    textTheme: const TextTheme(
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
    popupMenuTheme: PopupMenuThemeData(
      color: ReaColors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ReaColors.greyBorder, width: 1),
      ),
      textStyle: ReaTextStyles.bodyMedium.copyWith(color: ReaColors.black),
    ),
  );

  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    pageTransitionsTheme: _pageTransitions,
    colorScheme: const ColorScheme.dark(
      primary: ReaColors.yellow,
      onPrimary: ReaColors.black,
      secondary: ReaColors.yellow,
      onSecondary: ReaColors.black,
      surface: ReaColors.darkCard,
      onSurface: ReaColors.white,
      error: ReaColors.error,
    ),
    scaffoldBackgroundColor: ReaColors.black,
    appBarTheme: const AppBarTheme(
      backgroundColor: ReaColors.black,
      foregroundColor: ReaColors.white,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: ReaColors.white,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: ReaColors.yellow,
        foregroundColor: ReaColors.black,
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: ReaTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ReaColors.white,
        minimumSize: const Size(double.infinity, 54),
        side: const BorderSide(color: ReaColors.darkBorder, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: ReaTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ReaColors.yellow,
        textStyle: ReaTextStyles.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E1E22),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.yellow, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ReaColors.error),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      labelStyle: ReaTextStyles.bodyMedium.copyWith(color: const Color(0xFF9CA3AF)),
      hintStyle: ReaTextStyles.bodyMedium.copyWith(color: const Color(0xFF6B7280)),
    ),
    cardTheme: CardThemeData(
      color: ReaColors.darkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: ReaColors.darkBorder, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF1E1E22),
      selectedColor: ReaColors.yellow,
      labelStyle: const TextStyle(color: ReaColors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ReaColors.darkBorder),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ReaColors.black,
      elevation: 0,
      indicatorColor: ReaColors.yellow,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: ReaColors.black, size: 24);
        }
        return const IconThemeData(color: Color(0xFF9CA3AF), size: 24);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: ReaColors.yellow,
          );
        }
        return const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF9CA3AF),
        );
      }),
    ),
    textTheme: TextTheme(
      displayLarge: ReaTextStyles.h1.copyWith(color: ReaColors.white),
      displayMedium: ReaTextStyles.h2.copyWith(color: ReaColors.white),
      displaySmall: ReaTextStyles.h3.copyWith(color: ReaColors.white),
      headlineMedium: ReaTextStyles.h4.copyWith(color: ReaColors.white),
      bodyLarge: ReaTextStyles.bodyLarge.copyWith(color: ReaColors.white),
      bodyMedium: ReaTextStyles.bodyMedium.copyWith(color: const Color(0xFFD4D4D8)),
      bodySmall: ReaTextStyles.bodySmall.copyWith(color: const Color(0xFF9CA3AF)),
      labelLarge: ReaTextStyles.labelLarge.copyWith(color: ReaColors.white),
      labelSmall: ReaTextStyles.caption.copyWith(color: const Color(0xFF71717A)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: ReaColors.darkCard,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: ReaColors.darkBorder, width: 1),
      ),
      textStyle: ReaTextStyles.bodyMedium.copyWith(color: ReaColors.white),
    ),
  );
}
