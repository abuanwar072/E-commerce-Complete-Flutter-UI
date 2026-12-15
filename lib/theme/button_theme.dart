import 'package:flutter/material.dart';

import '../constants.dart';

ElevatedButtonThemeData elevatedButtonThemeData = ElevatedButtonThemeData(
  style: ElevatedButton.styleFrom(
    padding: const EdgeInsets.symmetric(
      horizontal: 20,
      vertical: 15,
    ),
    backgroundColor: primaryColor,
    foregroundColor: Colors.white,
    disabledBackgroundColor: const Color(0xFFE1E7E6),
    disabledForegroundColor: const Color(0xFF8A9492),
    minimumSize: const Size(double.infinity, 52),
    maximumSize: const Size(double.infinity, 52),
    elevation: 0,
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
);

OutlinedButtonThemeData outlinedButtonTheme(
    {Color borderColor = blackColor10}) {
  return OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      minimumSize: const Size(0, 48),
      foregroundColor: primaryColor,
      side: BorderSide(width: 1, color: borderColor),
      textStyle: const TextStyle(
        fontFamily: arabicFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(defaultBorderRadious + 2),
      ),
    ),
  );
}

final textButtonThemeData = TextButtonThemeData(
  style: TextButton.styleFrom(
    foregroundColor: primaryColor,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    minimumSize: const Size(48, 44),
    textStyle: const TextStyle(
      fontFamily: arabicFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    ),
  ),
);
