import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Paletas de color disponibles en Sonora (base centralizada para Fase 2).
enum SonoraPalette {
  sonoraBase('sonora_base', 'Sonora Base', Color(0xFFC98959)),
  terracota('terracota', 'Terracota', Color(0xFFE87A3E)),
  bosque('bosque', 'Bosque', Color(0xFF5D8A72)),
  oceano('oceano', 'Océano', Color(0xFF4F7FA8));

  const SonoraPalette(this.storageKey, this.label, this.previewColor);

  final String storageKey;
  final String label;
  final Color previewColor;

  static SonoraPalette fromKey(String? key) {
    return SonoraPalette.values.firstWhere(
      (p) => p.storageKey == key,
      orElse: () => SonoraPalette.sonoraBase,
    );
  }
}

/// Tokens provisionales de la paleta base de Sonora (listos para refinar en Fase 2).
class SonoraBaseTokens {
  SonoraBaseTokens._();

  static const Color cobre = Color(0xFFC98959);
  static const Color ciruela = Color(0xFF493746);
  static const Color vinoSuave = Color(0xFF936F83);
  static const Color marfil = Color(0xFFF5EFE6);
  static const Color carbon = Color(0xFF252329);
  static const Color arena = Color(0xFFDCC5AC);
}

/// Extensión de tema centralizada para evitar colores hardcodeados en pantallas.
@immutable
class SonoraThemeExtension extends ThemeExtension<SonoraThemeExtension> {
  const SonoraThemeExtension({
    required this.scaffoldBackground,
    required this.surfaceCard,
    required this.surfacePill,
    required this.borderSubtle,
    required this.accentSoft,
    required this.brandSecondary,
    required this.brandTertiary,
    required this.textPrimary,
    required this.textSecondary,
    required this.playerScrimStart,
    required this.playerScrimEnd,
    required this.miniPlayerScrim,
  });

  final Color scaffoldBackground;
  final Color surfaceCard;
  final Color surfacePill;
  final Color borderSubtle;
  final Color accentSoft;
  final Color brandSecondary;
  final Color brandTertiary;
  final Color textPrimary;
  final Color textSecondary;
  final Color playerScrimStart;
  final Color playerScrimEnd;
  final Color miniPlayerScrim;

  static SonoraThemeExtension of(BuildContext context) {
    return Theme.of(context).extension<SonoraThemeExtension>() ??
        SonoraTheme.extensionFor(
          palette: SonoraPalette.sonoraBase,
          brightness: Theme.of(context).brightness,
        );
  }

  @override
  SonoraThemeExtension copyWith({
    Color? scaffoldBackground,
    Color? surfaceCard,
    Color? surfacePill,
    Color? borderSubtle,
    Color? accentSoft,
    Color? brandSecondary,
    Color? brandTertiary,
    Color? textPrimary,
    Color? textSecondary,
    Color? playerScrimStart,
    Color? playerScrimEnd,
    Color? miniPlayerScrim,
  }) {
    return SonoraThemeExtension(
      scaffoldBackground: scaffoldBackground ?? this.scaffoldBackground,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfacePill: surfacePill ?? this.surfacePill,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      accentSoft: accentSoft ?? this.accentSoft,
      brandSecondary: brandSecondary ?? this.brandSecondary,
      brandTertiary: brandTertiary ?? this.brandTertiary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      playerScrimStart: playerScrimStart ?? this.playerScrimStart,
      playerScrimEnd: playerScrimEnd ?? this.playerScrimEnd,
      miniPlayerScrim: miniPlayerScrim ?? this.miniPlayerScrim,
    );
  }

  @override
  SonoraThemeExtension lerp(
    covariant ThemeExtension<SonoraThemeExtension>? other,
    double t,
  ) {
    if (other is! SonoraThemeExtension) return this;
    return SonoraThemeExtension(
      scaffoldBackground:
          Color.lerp(scaffoldBackground, other.scaffoldBackground, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfacePill: Color.lerp(surfacePill, other.surfacePill, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      brandSecondary: Color.lerp(brandSecondary, other.brandSecondary, t)!,
      brandTertiary: Color.lerp(brandTertiary, other.brandTertiary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      playerScrimStart:
          Color.lerp(playerScrimStart, other.playerScrimStart, t)!,
      playerScrimEnd: Color.lerp(playerScrimEnd, other.playerScrimEnd, t)!,
      miniPlayerScrim: Color.lerp(miniPlayerScrim, other.miniPlayerScrim, t)!,
    );
  }
}

class SonoraTheme {
  SonoraTheme._();

  static ThemeData build({
    required Brightness brightness,
    required SonoraPalette palette,
    Color? systemAccentColor,
    bool useDynamicSystemColor = false,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final bool useSystem = useDynamicSystemColor && systemAccentColor != null;

    final ColorScheme colorScheme = useSystem
        ? _buildDynamicColorScheme(systemAccentColor, brightness)
        : _buildPaletteColorScheme(palette, brightness);

    final SonoraThemeExtension tokens = useSystem
        ? _extensionFromColorScheme(colorScheme, brightness)
        : extensionFor(palette: palette, brightness: brightness);

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: tokens.scaffoldBackground,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.scaffoldBackground,
      cardColor: tokens.surfaceCard,
      dividerColor: tokens.borderSubtle,
      splashFactory: InkRipple.splashFactory,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.scaffoldBackground,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayStyle,
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfacePill,
        hintStyle: TextStyle(color: tokens.textSecondary, fontSize: 15),
        prefixIconColor: tokens.textSecondary,
        suffixIconColor: tokens.textSecondary,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: tokens.borderSubtle,
        thumbColor: colorScheme.primary,
        overlayColor: colorScheme.primary.withValues(alpha: 0.16),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return tokens.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return tokens.surfacePill;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(48, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          side: BorderSide(color: tokens.borderSubtle),
          minimumSize: const Size(48, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? tokens.surfacePill : tokens.textPrimary,
        contentTextStyle: TextStyle(
          color: isDark ? tokens.textPrimary : tokens.scaffoldBackground,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: tokens.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: TextStyle(
          color: tokens.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: tokens.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: tokens.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        bodyMedium: TextStyle(
          color: tokens.textSecondary,
          fontSize: 13.5,
        ),
        labelMedium: TextStyle(
          color: tokens.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Aplica suavemente un ColorScheme derivado de la portada dentro del reproductor.
  static ThemeData applyArtworkAccent(
    ThemeData base,
    ColorScheme? artworkScheme,
  ) {
    if (artworkScheme == null) return base;
    final tokens = base.extension<SonoraThemeExtension>();
    final primary = artworkScheme.primary;
    final onPrimary = artworkScheme.onPrimary;

    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: primary,
        onPrimary: onPrimary,
        secondary: artworkScheme.secondary,
        primaryContainer: artworkScheme.primaryContainer,
        onPrimaryContainer: artworkScheme.onPrimaryContainer,
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: primary,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.18),
      ),
      extensions: [
        if (tokens != null)
          tokens.copyWith(
            accentSoft: primary.withValues(
              alpha: base.brightness == Brightness.dark ? 0.24 : 0.16,
            ),
          ),
      ],
    );
  }

  static ColorScheme _buildDynamicColorScheme(
    Color seedColor,
    Brightness brightness,
  ) {
    final generated = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    if (brightness == Brightness.dark) {
      return generated.copyWith(
        surface: Color.alphaBlend(
          generated.primary.withValues(alpha: 0.05),
          const Color(0xFF1A191E),
        ),
      );
    }
    return generated;
  }

  static ColorScheme _buildPaletteColorScheme(
    SonoraPalette palette,
    Brightness brightness,
  ) {
    final bool isDark = brightness == Brightness.dark;
    switch (palette) {
      case SonoraPalette.sonoraBase:
        if (!isDark) {
          return const ColorScheme.light(
            primary: SonoraBaseTokens.cobre,
            onPrimary: Color(0xFFFFFBF7),
            primaryContainer: SonoraBaseTokens.arena,
            onPrimaryContainer: SonoraBaseTokens.ciruela,
            secondary: SonoraBaseTokens.ciruela,
            onSecondary: SonoraBaseTokens.marfil,
            tertiary: SonoraBaseTokens.vinoSuave,
            onTertiary: Colors.white,
            surface: Color(0xFFFCF9F4),
            onSurface: SonoraBaseTokens.carbon,
            surfaceContainerHighest: Color(0xFFEAE1D5),
            onSurfaceVariant: Color(0xFF6B5D66),
            outline: Color(0xFFDFD2C3),
          );
        }
        return const ColorScheme.dark(
          primary: SonoraBaseTokens.cobre,
          onPrimary: Color(0xFF1F1611),
          primaryContainer: SonoraBaseTokens.ciruela,
          onPrimaryContainer: SonoraBaseTokens.arena,
          secondary: SonoraBaseTokens.vinoSuave,
          onSecondary: SonoraBaseTokens.marfil,
          tertiary: SonoraBaseTokens.arena,
          onTertiary: SonoraBaseTokens.carbon,
          surface: Color(0xFF2F2B34),
          onSurface: SonoraBaseTokens.marfil,
          surfaceContainerHighest: Color(0xFF3A3440),
          onSurfaceVariant: Color(0xFFBBAEB6),
          outline: Color(0xFF453D4B),
        );

      case SonoraPalette.terracota:
        return isDark
            ? const ColorScheme.dark(
                primary: Color(0xFFE87A3E),
                onPrimary: Colors.white,
                primaryContainer: Color(0xFF472310),
                onPrimaryContainer: Color(0xFFFFD8C2),
                secondary: Color(0xFFE87A3E),
                onSecondary: Colors.white,
                surface: Color(0xFF1C1C1C),
                onSurface: Color(0xFFF4F3F0),
                surfaceContainerHighest: Color(0xFF262626),
                onSurfaceVariant: Color(0xFF9C9892),
                outline: Color(0xFF2E2E2E),
              )
            : const ColorScheme.light(
                primary: Color(0xFFE87A3E),
                onPrimary: Colors.white,
                primaryContainer: Color(0xFFFCE4D6),
                onPrimaryContainer: Color(0xFF5C280B),
                secondary: Color(0xFFE87A3E),
                onSecondary: Colors.white,
                surface: Color(0xFFFFFFFF),
                onSurface: Color(0xFF1A1918),
                surfaceContainerHighest: Color(0xFFEFEDE8),
                onSurfaceVariant: Color(0xFF6E6B66),
                outline: Color(0xFFE6E3DC),
              );

      case SonoraPalette.bosque:
        return ColorScheme.fromSeed(
          seedColor: const Color(0xFF5D8A72),
          brightness: brightness,
        );

      case SonoraPalette.oceano:
        return ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F7FA8),
          brightness: brightness,
        );
    }
  }

  static SonoraThemeExtension extensionFor({
    required SonoraPalette palette,
    required Brightness brightness,
  }) {
    final bool isDark = brightness == Brightness.dark;
    switch (palette) {
      case SonoraPalette.sonoraBase:
        if (!isDark) {
          return SonoraThemeExtension(
            scaffoldBackground: SonoraBaseTokens.marfil,
            surfaceCard: const Color(0xFFFCF9F4),
            surfacePill: const Color(0xFFEBE2D6),
            borderSubtle: SonoraBaseTokens.arena.withValues(alpha: 0.72),
            accentSoft: SonoraBaseTokens.cobre.withValues(alpha: 0.16),
            brandSecondary: SonoraBaseTokens.ciruela,
            brandTertiary: SonoraBaseTokens.vinoSuave,
            textPrimary: SonoraBaseTokens.carbon,
            textSecondary: const Color(0xFF6A5E66),
            playerScrimStart: SonoraBaseTokens.marfil.withValues(alpha: 0.70),
            playerScrimEnd: SonoraBaseTokens.marfil.withValues(alpha: 0.94),
            miniPlayerScrim: const Color(0xFFFCF9F4).withValues(alpha: 0.80),
          );
        }
        return SonoraThemeExtension(
          scaffoldBackground: SonoraBaseTokens.carbon,
          surfaceCard: const Color(0xFF2F2B34),
          surfacePill: const Color(0xFF3A3440),
          borderSubtle: const Color(0xFF473E4C),
          accentSoft: SonoraBaseTokens.cobre.withValues(alpha: 0.22),
          brandSecondary: SonoraBaseTokens.ciruela,
          brandTertiary: SonoraBaseTokens.vinoSuave,
          textPrimary: SonoraBaseTokens.marfil,
          textSecondary: const Color(0xFFBBAEB6),
          playerScrimStart: SonoraBaseTokens.carbon.withValues(alpha: 0.62),
          playerScrimEnd: SonoraBaseTokens.carbon.withValues(alpha: 0.94),
          miniPlayerScrim: const Color(0xFF2B2630).withValues(alpha: 0.78),
        );

      case SonoraPalette.terracota:
        if (!isDark) {
          return SonoraThemeExtension(
            scaffoldBackground: const Color(0xFFF8F7F4),
            surfaceCard: const Color(0xFFFFFFFF),
            surfacePill: const Color(0xFFEFEDE8),
            borderSubtle: const Color(0xFFE6E3DC),
            accentSoft: const Color(0x1FE87A3E),
            brandSecondary: const Color(0xFF472310),
            brandTertiary: const Color(0xFFC98959),
            textPrimary: const Color(0xFF1A1918),
            textSecondary: const Color(0xFF6E6B66),
            playerScrimStart: const Color(0xFFF8F7F4).withValues(alpha: 0.70),
            playerScrimEnd: const Color(0xFFF8F7F4).withValues(alpha: 0.95),
            miniPlayerScrim: Colors.white.withValues(alpha: 0.82),
          );
        }
        return SonoraThemeExtension(
          scaffoldBackground: const Color(0xFF121212),
          surfaceCard: const Color(0xFF1C1C1C),
          surfacePill: const Color(0xFF262626),
          borderSubtle: const Color(0xFF2E2E2E),
          accentSoft: const Color(0x2AE87A3E),
          brandSecondary: const Color(0xFF472310),
          brandTertiary: const Color(0xFFC98959),
          textPrimary: const Color(0xFFF4F3F0),
          textSecondary: const Color(0xFF9C9892),
          playerScrimStart: const Color(0xFF121212).withValues(alpha: 0.62),
          playerScrimEnd: const Color(0xFF121212).withValues(alpha: 0.94),
          miniPlayerScrim: const Color(0xFF1C1C1C).withValues(alpha: 0.78),
        );

      case SonoraPalette.bosque:
      case SonoraPalette.oceano:
        final scheme = _buildPaletteColorScheme(palette, brightness);
        return _extensionFromColorScheme(scheme, brightness);
    }
  }

  static SonoraThemeExtension _extensionFromColorScheme(
    ColorScheme scheme,
    Brightness brightness,
  ) {
    final bool isDark = brightness == Brightness.dark;
    final scaffoldBg = isDark
        ? Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.04),
            const Color(0xFF141418),
          )
        : Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.04),
            const Color(0xFFF7F6F2),
          );
    final cardBg = isDark
        ? Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.08),
            const Color(0xFF1E1D23),
          )
        : Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.015),
            Colors.white,
          );
    final pillBg = isDark
        ? Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.12),
            const Color(0xFF27262E),
          )
        : Color.alphaBlend(
            scheme.primary.withValues(alpha: 0.08),
            const Color(0xFFECEAE4),
          );

    return SonoraThemeExtension(
      scaffoldBackground: scaffoldBg,
      surfaceCard: cardBg,
      surfacePill: pillBg,
      borderSubtle: scheme.outline.withValues(alpha: isDark ? 0.35 : 0.45),
      accentSoft: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.15),
      brandSecondary: scheme.secondary,
      brandTertiary: scheme.tertiary,
      textPrimary: scheme.onSurface,
      textSecondary: scheme.onSurfaceVariant,
      playerScrimStart: scaffoldBg.withValues(alpha: isDark ? 0.62 : 0.70),
      playerScrimEnd: scaffoldBg.withValues(alpha: 0.94),
      miniPlayerScrim: cardBg.withValues(alpha: 0.80),
    );
  }
}
