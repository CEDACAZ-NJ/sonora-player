import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SonoraColors {
  SonoraColors._();

  static const Color accent = Color(0xFFE87A3E);
  static const Color accentSoftLight = Color(0x1FE87A3E);
  static const Color accentSoftDark = Color(0x2AE87A3E);

  // Light palette (off-white #F8F7F4 + soft cards)
  static const Color lightBackground = Color(0xFFF8F7F4);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEFEDE8);
  static const Color lightTextPrimary = Color(0xFF1A1918);
  static const Color lightTextSecondary = Color(0xFF6E6B66);
  static const Color lightDivider = Color(0xFFE6E3DC);

  // Dark palette (matte black #121212 + soft cards)
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkCard = Color(0xFF1C1C1C);
  static const Color darkSurfaceVariant = Color(0xFF262626);
  static const Color darkTextPrimary = Color(0xFFF4F3F0);
  static const Color darkTextSecondary = Color(0xFF9C9892);
  static const Color darkDivider = Color(0xFF2A2A2A);
}

class SonoraTheme {
  SonoraTheme._();

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: SonoraColors.accent,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFCE4D6),
      onPrimaryContainer: Color(0xFF5C280B),
      secondary: SonoraColors.accent,
      onSecondary: Colors.white,
      surface: SonoraColors.lightCard,
      onSurface: SonoraColors.lightTextPrimary,
      surfaceContainerHighest: SonoraColors.lightSurfaceVariant,
      onSurfaceVariant: SonoraColors.lightTextSecondary,
      outline: SonoraColors.lightDivider,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: SonoraColors.lightBackground,
      cardColor: SonoraColors.lightCard,
      surfaceVariant: SonoraColors.lightSurfaceVariant,
      textPrimary: SonoraColors.lightTextPrimary,
      textSecondary: SonoraColors.lightTextSecondary,
      dividerColor: SonoraColors.lightDivider,
      overlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: SonoraColors.lightBackground,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: SonoraColors.accent,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF472310),
      onPrimaryContainer: Color(0xFFFFD8C2),
      secondary: SonoraColors.accent,
      onSecondary: Colors.white,
      surface: SonoraColors.darkCard,
      onSurface: SonoraColors.darkTextPrimary,
      surfaceContainerHighest: SonoraColors.darkSurfaceVariant,
      onSurfaceVariant: SonoraColors.darkTextSecondary,
      outline: SonoraColors.darkDivider,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBg: SonoraColors.darkBackground,
      cardColor: SonoraColors.darkCard,
      surfaceVariant: SonoraColors.darkSurfaceVariant,
      textPrimary: SonoraColors.darkTextPrimary,
      textSecondary: SonoraColors.darkTextSecondary,
      dividerColor: SonoraColors.darkDivider,
      overlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: SonoraColors.darkBackground,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBg,
    required Color cardColor,
    required Color surfaceVariant,
    required Color textPrimary,
    required Color textSecondary,
    required Color dividerColor,
    required SystemUiOverlayStyle overlayStyle,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      cardColor: cardColor,
      dividerColor: dividerColor,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayStyle,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        hintStyle: TextStyle(color: textSecondary, fontSize: 15),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: SonoraColors.accent,
        inactiveTrackColor: dividerColor,
        thumbColor: SonoraColors.accent,
        overlayColor: SonoraColors.accent.withValues(alpha: 0.16),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return SonoraColors.accent;
          return surfaceVariant;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          color: textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: TextStyle(
          color: textSecondary,
          fontSize: 13.5,
        ),
        labelMedium: TextStyle(
          color: textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
