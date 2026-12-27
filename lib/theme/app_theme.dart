import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// App-wide Material 3 themes inspired by Sidi Bou Said (day & night).
class AppTheme {
  const AppTheme._();

  /// Set to `'Cairo'` once local Cairo `.ttf` files are placed in `assets/fonts/`
  /// and declared in `pubspec.yaml`.
  static const String? fontFamily = null;

  static ThemeData build() => _buildFor(SidiPalette.light, Brightness.dark);

  static ThemeData buildDark() => _buildFor(SidiPalette.dark, Brightness.dark);

  static ThemeData _buildFor(SidiPalette palette, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.sidiBlue,
      brightness: brightness,
      primary: palette.accentBlue,
      onPrimary: isDark ? const Color(0xFF061529) : Colors.white,
      secondary: AppColors.saffron,
      onSecondary: AppColors.ink,
      error: palette.terracottaText,
      onError: isDark ? const Color(0xFF2B0B07) : Colors.white,
      surface: palette.surface,
      onSurface: palette.ink,
    );

    final baseTextTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: scheme,
    ).textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: palette.wall,
      extensions: [palette],
      dividerColor: palette.border,
      textTheme: baseTextTheme.apply(
        bodyColor: palette.ink,
        displayColor: palette.heading,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Color.lerp(palette.wall, palette.accentBlue, 0.07),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: palette.border, width: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          backgroundColor: AppColors.sidiBlue,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: (isDark ? Colors.black : AppColors.deepBlue)
              .withValues(alpha: 0.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          foregroundColor: palette.heading,
          backgroundColor: palette.surface,
          side: BorderSide(color: palette.accentBlue, width: 1.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: palette.accentBlue,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? palette.tile : palette.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.border, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.border, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.accentBlue, width: 2.2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: AppColors.sidiBlue,
        labelStyle: TextStyle(
          color: palette.heading,
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border, width: 1.2),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.tile,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.accentBlue,
        selectionColor: palette.accentBlue.withValues(alpha: 0.35),
        selectionHandleColor: palette.accentBlue,
      ),
      dividerTheme: DividerThemeData(color: palette.border),
      iconTheme: IconThemeData(color: palette.ink),
    );
  }
}
