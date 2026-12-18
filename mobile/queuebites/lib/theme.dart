import 'package:material_ui/material_ui.dart';

const queueMaroon = Color(0xFF70243A);
const queueDeepMaroon = Color(0xFF4D1729);
const queueGold = Color(0xFFE7B64F);
const queueCream = Color(0xFFFFFAF2);
const queueCanvas = Color(0xFFF8F4F2);

final queueBitesTheme = ThemeData(
  useMaterial3: true,
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: queueMaroon,
        brightness: Brightness.light,
      ).copyWith(
        primary: queueMaroon,
        onPrimary: Colors.white,
        secondary: queueGold,
        onSecondary: queueDeepMaroon,
        surface: Colors.white,
      ),
  scaffoldBackgroundColor: queueCanvas,
  appBarTheme: const AppBarTheme(
    backgroundColor: queueCanvas,
    foregroundColor: queueDeepMaroon,
    centerTitle: false,
    elevation: 0,
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: Color(0xFFEDE4E0)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: queueCanvas,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE9DFDA)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: queueMaroon, width: 1.5),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: queueMaroon,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: queueMaroon,
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);
