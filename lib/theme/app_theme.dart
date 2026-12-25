import 'package:material_ui/material_ui.dart';

/// Refined, modern, high-contrast color palette for distinguishing family branches.
class BranchPalette {
  BranchPalette._();

  /// Warm heritage gold used for the founding root ancestor.
  static const Color rootGold = Color(0xFFC28E2C);

  /// Modern, perceptually balanced branch colors.
  static const List<Color> defaults = [
    Color(0xFF0D9488), // Modern Teal
    Color(0xFF2563EB), // Royal Cobalt
    Color(0xFF7C3AED), // Soft Violet
    Color(0xFFDC2626), // Ruby Red
    Color(0xFFD97706), // Warm Amber
    Color(0xFF059669), // Emerald Green
    Color(0xFFDB2777), // Rose Pink
    Color(0xFF0284C7), // Sky Blue
    Color(0xFF4F46E5), // Indigo
    Color(0xFF65A30D), // Fresh Olive
  ];

  static const List<Color> generationColors = [
    Color(0xFFC28E2C),
    Color(0xFF0D9488),
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFFD97706),
    Color(0xFFDB2777),
    Color(0xFF0284C7),
    Color(0xFF059669),
  ];

  static const Color maleColor = Color(0xFF0D9488);
  static const Color femaleColor = Color(0xFFDB2777);

  static Color forBranchIndex(int index) {
    if (index < 0) return rootGold;
    return defaults[index % defaults.length];
  }

  static Color forGeneration(int generation) {
    if (generation <= 1) return generationColors.first;
    return generationColors[(generation - 1) % generationColors.length];
  }

  static Color tonalForDepth(Color base, int depthWithinBranch, bool isDark) {
    if (depthWithinBranch <= 0) return base;
    final hsl = HSLColor.fromColor(base);
    final shift = (depthWithinBranch.clamp(0, 4)) * (isDark ? 0.04 : 0.03);
    final newLightness = isDark
        ? (hsl.lightness + shift).clamp(0.35, 0.72)
        : (hsl.lightness + shift * 0.7).clamp(0.28, 0.56);
    final newSaturation =
        (hsl.saturation - depthWithinBranch * 0.03).clamp(0.45, 0.90);
    return hsl
        .withLightness(newLightness)
        .withSaturation(newSaturation)
        .toColor();
  }
}

class AppTheme {
  AppTheme._();

  static const Color primaryBrand = Color(0xFF0F3D3E);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color accentGold = Color(0xFFC28E2C);
  static const Color lightBg = Color(0xFFF5F7FA);
  static const Color darkBg = Color(0xFF0D1117);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: accentTeal,
      primary: primaryBrand,
      secondary: accentGold,
      surface: Colors.white,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: lightBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF0F172A),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: Color(0xFF0F172A),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE5EAF0), width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accentTeal.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? primaryBrand : const Color(0xFF64748B),
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accentTeal, width: 1.6),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryBrand,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
      surface: const Color(0xFF161B22),
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF161B22),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF161B22),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF262D36), width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF161B22),
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFF2DD4BF).withValues(alpha: 0.16),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF21262D),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.6),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentTeal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
