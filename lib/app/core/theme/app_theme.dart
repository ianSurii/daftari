import '../material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppColors.light);
  static ThemeData get dark => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: colors.label,
      onPrimary: colors.background == const Color(0xFF000000)
          ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
      secondary: colors.positive,
      onSecondary: const Color(0xFFFFFFFF),
      error: const Color(0xFFD70015),
      onError: const Color(0xFFFFFFFF),
      surface: colors.background,
      onSurface: colors.label,
      onSurfaceVariant: colors.secondaryLabel,
      surfaceContainerLowest: colors.card,
      surfaceContainerLow: colors.card,
      surfaceContainer: colors.card,
      surfaceContainerHigh: colors.fill,
      surfaceContainerHighest: colors.fill,
      primaryContainer: colors.fill,
      onPrimaryContainer: colors.label,
      outline: colors.separator,
      outlineVariant: colors.separator,
    );
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final text = base.textTheme.apply(
      bodyColor: colors.label, displayColor: colors.label,
    );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      useMaterial3: true,
      extensions: [colors],
      scaffoldBackgroundColor: colors.background,
      splashFactory: NoSplash.splashFactory,
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
        bodySmall: text.bodySmall?.copyWith(color: colors.secondaryLabel),
      ),
      dividerTheme: DividerThemeData(color: colors.separator, thickness: 0.5, space: 0.5),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.label,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          side: BorderSide(color: colors.separator),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.card),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.fill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.hero,
        contentTextStyle: TextStyle(color: colors.onHero),
      ),
    );
  }
}
