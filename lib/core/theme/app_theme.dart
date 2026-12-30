import 'package:flutter/material.dart';

import 'app_tokens.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? AppColors.violet : AppColors.purple,
      onPrimary: Colors.white,
      surface: isDark ? AppColors.midnight : AppColors.mist,
      onSurface: isDark ? const Color(0xFFEDEBFA) : AppColors.ink,
      surfaceContainer: isDark ? AppColors.surfaceDark : Colors.white,
      outlineVariant:
          isDark ? const Color(0xFF2C2F5C) : const Color(0xFFE4DFF8),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'PlusJakartaSans',
      scaffoldBackgroundColor: scheme.surface,
    );
    TextStyle? display(TextStyle? style) => style?.copyWith(
          fontFamily: 'Fraunces',
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
        );
    final text = base.textTheme;

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: text.copyWith(
        displaySmall: display(text.displaySmall),
        headlineMedium: display(text.headlineMedium),
        headlineSmall: display(text.headlineSmall),
        titleLarge: display(text.titleLarge),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: border(scheme.outlineVariant),
        enabledBorder: border(scheme.outlineVariant),
        focusedBorder: border(scheme.primary, 2),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 2),
      ),
    );
  }
}
