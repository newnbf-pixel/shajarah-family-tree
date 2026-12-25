import 'package:material_ui/material_ui.dart';

/// Heritage-inspired, high-contrast color palette for distinguishing family branches.
class BranchPalette {
  BranchPalette._();

  /// Royal gold used for the founding root ancestor.
  static const Color rootGold = Color(0xFFC08A28);

  /// Curated perceptually distinct branch colors (look great on both parchment light & dark canvases).
  static const List<Color> defaults = [
    Color(0xFF0F766E), // Emerald Teal
    Color(0xFF1D4ED8), // Sapphire Blue
    Color(0xFF9333EA), // Royal Amethyst
    Color(0xFFB91C1C), // Crimson Terracotta
    Color(0xFFD97706), // Warm Amber Bronze
    Color(0xFF4D7C0F), // Olive Heritage Green
    Color(0xFFBE185D), // Deep Rose Burgundy
    Color(0xFF0369A1), // Ocean Cerulean
    Color(0xFF4338CA), // Deep Indigo
    Color(0xFF047857), // Forest Jade
  ];

  /// Distinct generation colors when viewing in "By Generation" mode.
  static const List<Color> generationColors = [
    Color(0xFFC08A28), // Gen 1 - Gold
    Color(0xFF0F766E), // Gen 2 - Emerald
    Color(0xFF1D4ED8), // Gen 3 - Sapphire
    Color(0xFF7E22CE), // Gen 4 - Amethyst
    Color(0xFFB45309), // Gen 5 - Bronze
    Color(0xFFBE185D), // Gen 6 - Rose
    Color(0xFF0369A1), // Gen 7 - Ocean
    Color(0xFF4D7C0F), // Gen 8 - Olive
  ];

  static const Color maleColor = Color(0xFF0F766E);
  static const Color femaleColor = Color(0xFF9D174D);

  static Color forBranchIndex(int index) {
    if (index < 0) return rootGold;
    return defaults[index % defaults.length];
  }

  static Color forGeneration(int generation) {
    if (generation <= 1) return generationColors.first;
    return generationColors[(generation - 1) % generationColors.length];
  }

  /// Applies a subtle, logical tonal shift for deeper sub-generations within the same branch
  /// so siblings share branch DNA while deeper levels remain visually layered.
  static Color tonalForDepth(Color base, int depthWithinBranch, bool isDark) {
    if (depthWithinBranch <= 0) return base;
    final hsl = HSLColor.fromColor(base);
    final shift = (depthWithinBranch.clamp(0, 4)) * (isDark ? 0.04 : 0.035);
    final newLightness = isDark
        ? (hsl.lightness + shift).clamp(0.32, 0.72)
        : (hsl.lightness + shift * 0.75).clamp(0.24, 0.56);
    final newSaturation = (hsl.saturation - depthWithinBranch * 0.03).clamp(0.45, 0.90);
    return hsl.withLightness(newLightness).withSaturation(newSaturation).toColor();
  }
}

class AppTheme {
  AppTheme._();

  static const Color primaryDark = Color(0xFF132A2E);
  static const Color accentGold = Color(0xFFC6933A);
  static const Color parchmentBg = Color(0xFFF7F4EC);
  static const Color darkCanvasBg = Color(0xFF0E1619);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F766E),
      primary: primaryDark,
      secondary: accentGold,
      surface: const Color(0xFFFFFFFF),
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: parchmentBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1.5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF3EFE6),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF0F766E), width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF14B8A6),
      primary: const Color(0xFF2DD4BF),
      secondary: accentGold,
      surface: const Color(0xFF162226),
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkCanvasBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF121E22),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF18262B),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1E2F35),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF0F766E),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
