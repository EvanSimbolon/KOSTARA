import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';

class AppTheme {
  static const Color backgroundColor = Color(0xFFFFF7D4);
  static const Color primaryOrange = Color(0xFFFFB22C);
  static const Color primaryDark = Color(0xFF111111);
  static const Color cardColor = Color(0xFFF8EBD2);
  static const Color inputColor = Color(0xFFFAF7EE);

  static ThemeData themeData = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: backgroundColor,
    primaryColor: primaryOrange,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryOrange,
      primary: primaryOrange,
    ),
    // Menggunakan Google Fonts Inter
    textTheme: GoogleFonts.interTextTheme(),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: const IconThemeData(color: primaryDark),
      titleTextStyle: GoogleFonts.inter(
        color: primaryDark,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryOrange,
        foregroundColor: primaryDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF854836),
        textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFFFFFDF9),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFEDE1CC), width: 1),
      ),
      titleTextStyle: GoogleFonts.inter(
        color: const Color(0xFF2B1810),
        fontSize: 17.5,
        fontWeight: FontWeight.w800,
      ),
      contentTextStyle: GoogleFonts.inter(
        color: const Color(0xFF5D4D42),
        fontSize: 13.5,
        height: 1.45,
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: KostaraPageTransitionsBuilder(),
        TargetPlatform.iOS: KostaraPageTransitionsBuilder(),
        TargetPlatform.windows: KostaraPageTransitionsBuilder(),
        TargetPlatform.macOS: KostaraPageTransitionsBuilder(),
        TargetPlatform.linux: KostaraPageTransitionsBuilder(),
        TargetPlatform.fuchsia: KostaraPageTransitionsBuilder(),
      },
    ),
  );
}