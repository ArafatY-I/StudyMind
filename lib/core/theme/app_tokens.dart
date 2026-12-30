import 'package:flutter/material.dart';

abstract final class AppColors {
  static const navy = Color(0xFF12143A);
  static const midnight = Color(0xFF0B0C1F);
  static const surfaceDark = Color(0xFF16183A);
  static const purple = Color(0xFF6C4DF6);
  static const violet = Color(0xFF9B7BFF);
  static const lavender = Color(0xFFC9BCFF);
  static const mist = Color(0xFFF6F4FF);
  static const ink = Color(0xFF191A2E);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy, Color(0xFF3B2A8C), purple],
  );
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

abstract final class AppRadius {
  static const field = 16.0;
  static const card = 24.0;
}

abstract final class AppBreakpoints {
  static const wide = 840.0;
  static const maxContent = 720.0;
}
