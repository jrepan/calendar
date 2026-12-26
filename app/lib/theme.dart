import 'package:flutter/material.dart';

// Taken from static/main.css of the web calendar.
const pageColor = Color(0xFF071026);
const textColor = Color(0xFFE6EEF8);
const headerButtonColor = Color(0xFF0F2A4A);
const headerButtonTextColor = Color(0xFFDBEAFE);
const weekdayColor = Color(0xFF05061A);
const weekdayTextColor = Color(0xFFCFE6FF);
const dayColor = Color(0xFF000000);
const dayBorderColor = Color(0x08FFFFFF);
const otherMonthColor = Color(0xFF080716);
const otherMonthTextColor = Color(0xFF6B7280);
const todayBorderColor = Color(0xFFF59E0B);
const todayNumberColor = Color(0xFFFFD8A8);
const dayNumberColor = Color(0xFFDBEAFE);
const eventColor = Color(0xFF0D2B7C);
const eventTextColor = Color(0xFFBFDBFE);
const otherMonthEventColor = Color(0x0F6366F1);
const otherMonthEventTextColor = Color(0xFFC7D2FE);
const editColor = Color(0xFFBCDFFF);
const deleteColor = Color(0xFFFFB4B4);
const saveButtonColor = Color(0xFF1E40AF);
const cancelButtonColor = Color(0x08FFFFFF);
const inputColor = Color(0x05FFFFFF);
const inputBorderColor = Color(0x0AFFFFFF);

ThemeData buildKalenderTheme() {
  const border = OutlineInputBorder(
    borderSide: BorderSide(color: inputBorderColor),
  );
  return ThemeData(
    colorScheme: const ColorScheme.dark(
      primary: editColor,
      onPrimary: pageColor,
      secondary: editColor,
      onSecondary: pageColor,
      secondaryContainer: eventColor,
      onSecondaryContainer: textColor,
      outline: Color(0x33FFFFFF),
      outlineVariant: Color(0x1FFFFFFF),
      surface: pageColor,
      onSurface: textColor,
      surfaceContainerLow: pageColor,
      surfaceContainerHigh: pageColor,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: pageColor,
      foregroundColor: textColor,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: inputColor,
      border: border,
      enabledBorder: border,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: saveButtonColor,
        foregroundColor: Colors.white,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        backgroundColor: cancelButtonColor,
        foregroundColor: weekdayTextColor,
      ),
    ),
  );
}
