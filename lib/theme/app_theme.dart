import 'package:flutter/material.dart';
import 'app_tokens.dart';

/// Builds the light/dark [ThemeData] for the journal from [AppColors].
///
/// Typography is the platform's native family (San Francisco on iOS) tuned
/// for a calm editorial feel — generous line height, restrained weights, a
/// touch of negative tracking on headings. No network font fetch.
class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);

    final scheme = ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
    ).copyWith(
      surface: c.surface,
      primary: c.accent,
      error: c.danger,
    );

    final text = _textTheme(base.textTheme, c);

    return base.copyWith(
      scaffoldBackgroundColor: c.bg,
      colorScheme: scheme,
      textTheme: text,
      extensions: [c],
      splashFactory: InkSparkle.splashFactory,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceHigh,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
        elevation: 6,
      ),
      dividerTheme: DividerThemeData(color: c.hairline, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black.withValues(alpha: 0.45),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
        ),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base, AppColors c) {
    TextStyle p(TextStyle? s) => (s ?? const TextStyle()).copyWith(color: c.textPrimary);
    return base.copyWith(
      displaySmall: p(base.displaySmall).copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        height: 1.1,
      ),
      headlineMedium: p(base.headlineMedium).copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineSmall: p(base.headlineSmall).copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: p(base.titleLarge).copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleMedium: p(base.titleMedium).copyWith(fontWeight: FontWeight.w600),
      bodyLarge: p(base.bodyLarge).copyWith(height: 1.45),
      bodyMedium: p(base.bodyMedium).copyWith(height: 1.45, color: c.textSecondary),
      labelLarge: p(base.labelLarge).copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      bodySmall: (base.bodySmall ?? const TextStyle()).copyWith(color: c.textMuted),
    );
  }
}
