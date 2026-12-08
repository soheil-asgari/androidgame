import 'package:flutter/material.dart';

/// Vibrant accent palette used by the dark theme and the game cards.
abstract final class AppColors {
  static const Color background = Color(0xFF0E0B1A);
  static const Color surface = Color(0xFF1A1530);
  static const Color surfaceHigh = Color(0xFF251E42);
  static const Color onSurface = Color(0xFFF3F0FF);
  static const Color onSurfaceMuted = Color(0xFFA79FC9);

  static const Color primary = Color(0xFF7C5CFF);
  static const Color secondary = Color(0xFFFF4FA3);
  static const Color tertiary = Color(0xFFFFB347);
  static const Color cyan = Color(0xFF2DE2FF);
  static const Color lime = Color(0xFF9DFF4F);

  static const List<Color> accents = [primary, secondary, tertiary, cyan, lime];
}
