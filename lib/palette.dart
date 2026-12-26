import 'package:flutter/material.dart';

const ink = Color(0xfff5f5f7),
    paper = Color(0xff090b10),
    panelColor = Color(0xff161a22),
    muted = Color(0xffa5afbf),
    rust = Color(0xffffad83),
    line = Color(0xff2d333e),
    green = Color(0xff89e5cb);
const dusk = ColorFilter.matrix([
  1.60,
  -1.40,
  -.10,
  0,
  7,
  .49,
  -.15,
  -.20,
  0,
  9,
  .18,
  -.06,
  .04,
  0,
  18,
  0,
  0,
  0,
  1,
  0,
]);
ThemeData nightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    brightness: Brightness.dark,
    primary: green,
    onPrimary: paper,
    surface: panelColor,
    onSurface: ink,
    secondary: rust,
    outline: line,
  );
  return ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Sans',
    scaffoldBackgroundColor: paper,
    colorScheme: scheme,
    dividerColor: line,
    textSelectionTheme: const TextSelectionThemeData(cursorColor: green),
    dialogTheme: const DialogThemeData(backgroundColor: panelColor),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xff20252f),
      labelStyle: const TextStyle(color: muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: green),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: const TextStyle(
          fontFamily: 'Sans',
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
  );
}
