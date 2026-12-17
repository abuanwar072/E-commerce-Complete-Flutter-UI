import 'package:flutter/material.dart';
import 'package:shop/theme/button_theme.dart';
import 'package:shop/theme/input_decoration_theme.dart';

import '../constants.dart';
import 'checkbox_themedata.dart';
import 'theme_data.dart';

class AppTheme {
  static ThemeData lightTheme(BuildContext context) {
    const fontFallback = <String>[arabicFontFamily];
    return ThemeData(
      brightness: Brightness.light,
      useMaterial3: true,
      fontFamily: arabicFontFamily,
      fontFamilyFallback: fontFallback,
      primarySwatch: primaryMaterialColor,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: appBackgroundColor,
      canvasColor: Colors.white,
      dividerColor: const Color(0xFFEAF0EF),
      focusColor: primaryColor.withOpacity(0.10),
      hoverColor: primaryColor.withOpacity(0.05),
      highlightColor: primaryColor.withOpacity(0.08),
      splashColor: primaryColor.withOpacity(0.12),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        primary: primaryColor,
        secondary: accentColor,
        surface: Colors.white,
        onSurface: blackColor,
      ),
      iconTheme: const IconThemeData(color: blackColor80),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 40,
          fontWeight: FontWeight.w800,
          height: 1.12,
          letterSpacing: -0.8,
          color: blackColor,
        ),
        displayMedium: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 34,
          fontWeight: FontWeight.w800,
          height: 1.14,
          letterSpacing: -0.6,
          color: blackColor,
        ),
        headlineLarge: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          height: 1.2,
          color: blackColor,
        ),
        headlineMedium: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.25,
          color: blackColor,
        ),
        headlineSmall: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.3,
          color: blackColor,
        ),
        titleLarge: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          height: 1.35,
          color: blackColor,
        ),
        titleMedium: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.4,
          color: blackColor,
        ),
        titleSmall: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.4,
          color: blackColor80,
        ),
        bodyLarge: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 16,
          fontWeight: FontWeight.w500,
          height: 1.55,
          color: blackColor,
        ),
        bodyMedium: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.55,
          color: blackColor80,
        ),
        bodySmall: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 1.45,
          color: blackColor60,
        ),
        labelLarge: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: blackColor,
        ),
        labelMedium: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: blackColor60,
        ),
        labelSmall: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.2,
          color: blackColor60,
        ),
      ),
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: Color(0xFFE7ECEB)),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEAF0EF),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: blackColor,
        contentTextStyle: TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          color: Colors.white,
          fontSize: 14,
          height: 1.4,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
          TargetPlatform.macOS: ZoomPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        },
      ),
      elevatedButtonTheme: elevatedButtonThemeData,
      textButtonTheme: textButtonThemeData,
      outlinedButtonTheme: outlinedButtonTheme(),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: const Color(0xFF201500),
          disabledBackgroundColor: const Color(0xFFE1E7E6),
          disabledForegroundColor: const Color(0xFF8A9492),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          minimumSize: const Size(48, 52),
          textStyle: const TextStyle(
            fontFamily: arabicFontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(defaultBorderRadious + 4),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: blackColor80,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.all(10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accentColor,
        foregroundColor: Color(0xFF201500),
        elevation: 3,
        focusElevation: 4,
        hoverElevation: 5,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      inputDecorationTheme: lightInputDecorationTheme,
      checkboxTheme: checkboxThemeData.copyWith(
        side: const BorderSide(color: blackColor40),
      ),
      appBarTheme: appBarLightTheme,
      scrollbarTheme: scrollbarThemeData,
      dataTableTheme: dataTableLightThemeData,
    );
  }

  static ThemeData darkTheme(BuildContext context) {
    const fontFallback = <String>[arabicFontFamily];
    const background = Color(0xFF0B1420);
    const surface = Color(0xFF121F2D);
    const outline = Color(0xFF26384A);
    const text = Color(0xFFE7EEF5);
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      fontFamily: arabicFontFamily,
      fontFamilyFallback: fontFallback,
      primaryColor: const Color(0xFF82B7E3),
      scaffoldBackgroundColor: background,
      canvasColor: surface,
      dividerColor: outline,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF82B7E3),
        brightness: Brightness.dark,
        primary: const Color(0xFF82B7E3),
        secondary: accentColor,
        surface: surface,
        onSurface: text,
      ),
      iconTheme: const IconThemeData(color: text),
      appBarTheme: appBarDarkTheme.copyWith(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: const CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: outline),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: Color(0xFFB5C6D7),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      dividerTheme: const DividerThemeData(color: outline, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surface,
        contentTextStyle: const TextStyle(
          fontFamily: arabicFontFamily,
          fontFamilyFallback: fontFallback,
          color: text,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: darkInputDecorationTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: const Color(0xFF201500),
          minimumSize: const Size(48, 52),
          textStyle: const TextStyle(
            fontFamily: arabicFontFamily,
            fontWeight: FontWeight.w700,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: const Color(0xFF201500),
        ),
      ),
      textButtonTheme: textButtonThemeData,
      outlinedButtonTheme: outlinedButtonTheme(),
      checkboxTheme: checkboxThemeData,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
          TargetPlatform.macOS: ZoomPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        },
      ),
    );
  }
}
