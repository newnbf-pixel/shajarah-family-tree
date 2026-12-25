import 'package:material_ui/material_ui.dart';

/// Strict 8pt spatial rhythm used across the entire application.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const EdgeInsets page = EdgeInsets.all(lg);
  static const EdgeInsets pageWithFab = EdgeInsets.fromLTRB(lg, lg, lg, 96);
  static const EdgeInsets card = EdgeInsets.all(lg);
  static const EdgeInsets sheetBody = EdgeInsets.fromLTRB(lg, md, lg, xl);
}

/// Only three disciplined corner radii across the whole app — zero visual randomness.
class AppRadius {
  AppRadius._();

  static const double sm = 6; // Inline tags, micro indicators
  static const double md = 10; // Cards, buttons, inputs, tiles, tree nodes
  static const double lg = 16; // Bottom sheets & dialogs only

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgTop = BorderRadius.vertical(
    top: Radius.circular(lg),
  );
}

/// Uniform component dimensions to prevent mismatched button/input/icon heights.
class AppSizes {
  AppSizes._();

  static const double buttonHeight = 48;
  static const double compactButtonHeight = 40;
  static const double inputHeight = 48;
  static const double iconBox = 40;
  static const double avatarMd = 40;
  static const double avatarLg = 48;
  static const double stripHeight = 48;
  static const double sheetHandleWidth = 36;
  static const double sheetHandleHeight = 4;
  static const double strokeHairline = 1.0;
  static const double strokeActive = 1.5;
}

/// Disciplined 5-step typographic scale (no arbitrary fractional sizes).
class AppTypography {
  AppTypography._();

  static const TextStyle titleLg = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle bodyRegular = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );

  static const TextStyle micro = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );
}

/// Calm architectural / heritage neutral surfaces & ink hierarchy.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF1B4332); // Deep Heritage Forest
  static const Color primaryDarkMode = Color(0xFF52B788); // Muted Sage
  static const Color brass = Color(0xFF8C6A32); // Antique Brass
  static const Color rose = Color(0xFF9F3A56); // Muted Crimson Rose (spouses/mother)
  static const Color slateBlue = Color(0xFF2B5B84); // Cross-family indicator
  static const Color danger = Color(0xFFB42318);

  // Light Mode Surfaces
  static const Color lightBg = Color(0xFFF5F6F3);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSubtle = Color(0xFFECEEE9);
  static const Color lightBorder = Color(0xFFDFE3DC);
  static const Color lightInk = Color(0xFF151B18);
  static const Color lightInkMuted = Color(0xFF5A6560);

  // Dark Mode Surfaces
  static const Color darkBg = Color(0xFF101412);
  static const Color darkSurface = Color(0xFF181D1B);
  static const Color darkSubtle = Color(0xFF222825);
  static const Color darkBorder = Color(0xFF2B332F);
  static const Color darkInk = Color(0xFFF0F3F1);
  static const Color darkInkMuted = Color(0xFF9CA7A1);

  static Color bg(bool isDark) => isDark ? darkBg : lightBg;
  static Color surface(bool isDark) => isDark ? darkSurface : lightSurface;
  static Color subtle(bool isDark) => isDark ? darkSubtle : lightSubtle;
  static Color border(bool isDark) => isDark ? darkBorder : lightBorder;
  static Color ink(bool isDark) => isDark ? darkInk : lightInk;
  static Color inkMuted(bool isDark) => isDark ? darkInkMuted : lightInkMuted;
  static Color brand(bool isDark) => isDark ? primaryDarkMode : primary;
}

/// Restrained, natural, high-contrast branch pigments (no neon AI colors).
class BranchPalette {
  BranchPalette._();

  /// Antique brass used for the founding root ancestor.
  static const Color rootGold = Color(0xFF8C6A32);

  /// Editorial, balanced, natural pigment palette for branches.
  static const List<Color> defaults = [
    Color(0xFF1B4332), // Deep Forest
    Color(0xFF2B5B84), // Slate Cobalt
    Color(0xFF6B4263), // Muted Plum
    Color(0xFF9A3E2D), // Terracotta
    Color(0xFF8C6A32), // Antique Ochre
    Color(0xFF2D6A4F), // Pine Green
    Color(0xFF9F3A56), // Heritage Rose
    Color(0xFF2C6E76), // Deep Petrol
    Color(0xFF4F5D75), // Steel Indigo
    Color(0xFF5B6E2D), // Olive Leaf
  ];

  static const List<Color> generationColors = [
    Color(0xFF8C6A32),
    Color(0xFF1B4332),
    Color(0xFF2B5B84),
    Color(0xFF6B4263),
    Color(0xFF9A3E2D),
    Color(0xFF2D6A4F),
    Color(0xFF2C6E76),
    Color(0xFF5B6E2D),
  ];

  static const Color maleColor = Color(0xFF1B4332);
  static const Color femaleColor = Color(0xFF9F3A56);

  static Color forBranchIndex(int index) {
    if (index < 0) return rootGold;
    return defaults[index % defaults.length];
  }

  static Color forGeneration(int generation) {
    if (generation <= 1) return generationColors.first;
    return generationColors[(generation - 1) % generationColors.length];
  }

  static Color tonalForDepth(Color base, int depthWithinBranch, bool isDark) {
    if (depthWithinBranch <= 0) {
      if (!isDark) return base;
      final hsl = HSLColor.fromColor(base);
      return hsl.withLightness((hsl.lightness + 0.16).clamp(0.42, 0.66)).toColor();
    }
    final hsl = HSLColor.fromColor(base);
    final shift = (depthWithinBranch.clamp(0, 4)) * (isDark ? 0.04 : 0.03);
    final newLightness = isDark
        ? (hsl.lightness + 0.16 + shift).clamp(0.42, 0.72)
        : (hsl.lightness + shift * 0.8).clamp(0.24, 0.52);
    final newSaturation =
        (hsl.saturation - depthWithinBranch * 0.025).clamp(0.32, 0.72);
    return hsl
        .withLightness(newLightness)
        .withSaturation(newSaturation)
        .toColor();
  }
}

class AppTheme {
  AppTheme._();

  static const Color primaryBrand = AppColors.primary;
  static const Color accentTeal = AppColors.primary;
  static const Color accentGold = AppColors.brass;
  static const Color lightBg = AppColors.lightBg;
  static const Color darkBg = AppColors.darkBg;

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.brass,
      surface: AppColors.lightSurface,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightBg,
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorder,
        thickness: AppSizes.strokeHairline,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightSurface,
        foregroundColor: AppColors.lightInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 56,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.lightInk,
        ),
        shape: Border(
          bottom: BorderSide(
            color: AppColors.lightBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(
            color: AppColors.lightBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.primary.withValues(alpha: 0.10),
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? AppColors.primary : AppColors.lightInkMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.lightInkMuted,
          );
        }),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSubtle,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(
            color: AppColors.lightBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(
            color: AppColors.lightBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(
            color: AppColors.primary,
            width: AppSizes.strokeActive,
          ),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 14,
          color: AppColors.lightInkMuted,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: AppTypography.body,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.lightInk,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: const BorderSide(
            color: AppColors.lightBorder,
            width: AppSizes.strokeHairline,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: AppTypography.body,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, AppSizes.compactButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: AppTypography.body,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, AppSizes.compactButtonHeight),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.lightBorder),
          ),
          textStyle: const WidgetStatePropertyAll(AppTypography.caption),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightSubtle,
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
        side: const BorderSide(
          color: AppColors.lightBorder,
          width: AppSizes.strokeHairline,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        labelStyle: AppTypography.caption.copyWith(color: AppColors.lightInk),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
          side: BorderSide(color: AppColors.lightBorder),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primaryDarkMode,
      primary: AppColors.primaryDarkMode,
      secondary: AppColors.brass,
      surface: AppColors.darkSurface,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Tajawal',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBg,
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: AppSizes.strokeHairline,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkInk,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 56,
        titleTextStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.darkInk,
        ),
        shape: Border(
          bottom: BorderSide(
            color: AppColors.darkBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(
            color: AppColors.darkBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.primaryDarkMode.withValues(alpha: 0.14),
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? AppColors.primaryDarkMode : AppColors.darkInkMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primaryDarkMode : AppColors.darkInkMuted,
          );
        }),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSubtle,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(
            color: AppColors.darkBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(
            color: AppColors.darkBorder,
            width: AppSizes.strokeHairline,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: BorderSide(
            color: AppColors.primaryDarkMode,
            width: AppSizes.strokeActive,
          ),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 14,
          color: AppColors.darkInkMuted,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDarkMode,
          foregroundColor: AppColors.darkBg,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: AppTypography.body,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkInk,
          minimumSize: const Size(0, AppSizes.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: const BorderSide(
            color: AppColors.darkBorder,
            width: AppSizes.strokeHairline,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: AppTypography.body,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryDarkMode,
          minimumSize: const Size(0, AppSizes.compactButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: AppTypography.body,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, AppSizes.compactButtonHeight),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.darkBorder),
          ),
          textStyle: const WidgetStatePropertyAll(AppTypography.caption),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSubtle,
        selectedColor: AppColors.primaryDarkMode.withValues(alpha: 0.16),
        side: const BorderSide(
          color: AppColors.darkBorder,
          width: AppSizes.strokeHairline,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        labelStyle: AppTypography.caption.copyWith(color: AppColors.darkInk),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primaryDarkMode,
        foregroundColor: AppColors.darkBg,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
          side: BorderSide(color: AppColors.darkBorder),
        ),
      ),
    );
  }
}
