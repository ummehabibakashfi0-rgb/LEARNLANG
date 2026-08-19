import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color accent = Color(0xFF17A398);
  static const Color accentDark = Color(0xFF0F7A70);
  static const Color coral = Color(0xFFFF7A59);
  static const Color coralDark = Color(0xFFE85F3D);
  static const Color background = Color(0xFFF7F5F2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF2B2B2B);
  static const Color textSecondary = Color(0xFF757575);
  static const Color error = Color(0xFFD9534F);
  static const Color aiBubble = Color(0xFFEDEBE7);
  static const Color userBubble = accent;

  static const List<Color> heroGradient = [accent, Color(0xFF12857A)];

  /// Rotating accent colors used behind each conversation's flag avatar.
  static const List<Color> tileAccents = [
    accent,
    coral,
    Color(0xFF6C63FF),
    Color(0xFFE0A62D),
    Color(0xFF3D8BFF),
  ];

  static Color tileAccentFor(String seed) =>
      tileAccents[seed.hashCode.abs() % tileAccents.length];
}
