import 'package:flutter/material.dart';

class AppTheme {
  // Botanik renk paleti
  static const Color primaryGreen = Color(0xFF2D6A4F);
  static const Color lightGreen = Color(0xFF52B788);
  static const Color mintGreen = Color(0xFF95D5B2);
  static const Color creamWhite = Color(0xFFF8F9F3);
  static const Color soilBrown = Color(0xFF8B5E3C);
  static const Color warmYellow = Color(0xFFF4C430);
  static const Color alertRed = Color(0xFFD62828);
  static const Color deepForest = Color(0xFF1B4332);
  static const Color paleLeaf = Color(0xFFD8F3DC);

  // Seçenek 1 (Figma Tasarım2): turuncu + mint, Plus Jakarta Sans.
  static const Color _ink = Color(0xFF1E3B30);
  static const Color _orange = Color(0xFFEB8E2C);
  static const Color _line = Color(0xFFE3ECE7);
  static const Color _red = Color(0xFFC2410C);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        fontFamily: 'PlusJakartaSans',
        colorScheme: ColorScheme.fromSeed(
          seedColor: _orange,
          primary: _orange,
          onPrimary: Colors.white,
          secondary: const Color(0xFF5CC45A),
          surface: Colors.white,
          onSurface: _ink,
          error: _red,
        ),
        scaffoldBackgroundColor: Colors.white,
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: _orange,
          selectionColor: _orange.withValues(alpha: 0.25),
          selectionHandleColor: _orange,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: const TextStyle(color: Color(0xFF87938D)),
          floatingLabelStyle: const TextStyle(color: _orange),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: _line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: _line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: _orange, width: 1.5)),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          titleTextStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 19, fontWeight: FontWeight.w700, color: _ink),
          contentTextStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14, color: Color(0xFF56625C), height: 1.45),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: _orange, textStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600, fontSize: 15)),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          showDragHandle: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        ),
        listTileTheme: const ListTileThemeData(iconColor: _ink, textColor: _ink),
        progressIndicatorTheme: const ProgressIndicatorThemeData(color: _orange),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: lightGreen,
          brightness: Brightness.dark,
          primary: lightGreen,
          secondary: mintGreen,
          surface: const Color(0xFF1A2E22),
        ),
        scaffoldBackgroundColor: const Color(0xFF0F1A14),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1B4332),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A2E22),
          elevation: 2,
          shadowColor: Colors.black38,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        fontFamily: 'Roboto',
      );
}
