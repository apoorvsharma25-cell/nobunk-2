import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF4ADE80);
  static const Color secondaryColor = Color(0xFF38BDF8);
  static const Color accentColor = Color(0xFFF59E0B);
  static const Color successColor = Color(0xFF22C55E);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color errorColor = Color(0xFFEF4444);

  static const Color darkBackground = Color(0xFF0B0F14);
  static const Color darkSurface = Color(0xFF121821);
  static const Color darkCard = Color(0xFF161D28);
  static const Color darkOutline = Color(0xFF2A3342);
  static const Color darkOnSurface = Color(0xFFE5E7EB);
  static const Color darkOnSurfaceMuted = Color(0xFFA7B0BE);

  static TextTheme _buildTextTheme(TextTheme base) {
    final body = GoogleFonts.manropeTextTheme(base);
    return body.copyWith(
      displayLarge: GoogleFonts.spaceGrotesk(
        textStyle: body.displayLarge,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      displayMedium: GoogleFonts.spaceGrotesk(
        textStyle: body.displayMedium,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      displaySmall: GoogleFonts.spaceGrotesk(
        textStyle: body.displaySmall,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        textStyle: body.headlineMedium,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: GoogleFonts.spaceGrotesk(
        textStyle: body.headlineSmall,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: GoogleFonts.spaceGrotesk(
        textStyle: body.titleLarge,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
      primary: primaryColor,
      secondary: secondaryColor,
      tertiary: accentColor,
      surface: const Color(0xFFF6F7FB),
    ),
    scaffoldBackgroundColor: const Color(0xFFF6F7FB),
    textTheme: _buildTextTheme(ThemeData.light().textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF101827),
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.spaceGrotesk(
        color: const Color(0xFF101827),
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black.withOpacity(0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: const Color(0xFF0B0F14),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD7DAE0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD7DAE0)),
      ),
      labelStyle: const TextStyle(color: Color(0xFF4B5563)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: primaryColor.withOpacity(0.16),
      selectedColor: primaryColor,
      labelStyle: GoogleFonts.manrope(fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFFEAECF0)),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: primaryColor,
      onPrimary: Color(0xFF0B0F14),
      secondary: secondaryColor,
      onSecondary: Color(0xFF0B0F14),
      tertiary: accentColor,
      onTertiary: Color(0xFF0B0F14),
      error: errorColor,
      onError: Color(0xFFFFFFFF),
      surface: darkSurface,
      onSurface: darkOnSurface,
      surfaceContainerHighest: darkCard,
      onSurfaceVariant: darkOnSurfaceMuted,
      outline: darkOutline,
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFFE5E7EB),
      onInverseSurface: Color(0xFF0B0F14),
      inversePrimary: Color(0xFF16A34A),
    ),
    scaffoldBackgroundColor: darkBackground,
    textTheme: _buildTextTheme(ThemeData.dark().textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: darkBackground,
      foregroundColor: darkOnSurface,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.spaceGrotesk(
        color: darkOnSurface,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: darkCard,
      elevation: 8,
      shadowColor: Colors.black.withOpacity(0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: const Color(0xFF0B0F14),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkCard,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkOutline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkOutline),
      ),
      labelStyle: const TextStyle(color: darkOnSurfaceMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: darkOutline,
      selectedColor: primaryColor,
      labelStyle: GoogleFonts.manrope(color: darkOnSurface, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    dividerTheme: const DividerThemeData(color: darkOutline),
    splashColor: primaryColor.withOpacity(0.12),
    highlightColor: primaryColor.withOpacity(0.08),
  );

  // Subject colors for visual differentiation
  static const List<Color> subjectColors = [
    Color(0xFF38BDF8),
    Color(0xFF4ADE80),
    Color(0xFFF59E0B),
    Color(0xFFFB7185),
    Color(0xFF22D3EE),
    Color(0xFF60A5FA),
    Color(0xFFA78BFA),
    Color(0xFFF97316),
  ];

  static Color getSubjectColor(int index) {
    return subjectColors[index % subjectColors.length];
  }

  static Color getAttendanceColor(double percentage) {
    if (percentage >= 75) return successColor;
    if (percentage >= 60) return warningColor;
    return errorColor;
  }
}
