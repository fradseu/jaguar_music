import 'package:flutter/material.dart';

/// Paleta "Jaguar": noite roxa profunda com acentos âmbar (pelagem da onça) e magenta.
class AppColors {
  AppColors._();

  static const primary = Color(0xFFFFA62B); // âmbar
  static const primaryDark = Color(0xFFE8890C);
  static const accent = Color(0xFFFF3D7F); // magenta
  static const accentBlue = Color(0xFF5B6CFF);

  static const background = Color(0xFF0D0A1C);
  static const backgroundTop = Color(0xFF2A1458);
  static const surface = Color(0xFF1C1736);
  static const surfaceLight = Color(0xFF2A2450);
  static const glass = Color(0x1FFFFFFF);
  static const glassBorder = Color(0x26FFFFFF);

  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xB3FFFFFF);
  static const textTertiary = Color(0x73FFFFFF);

  static const error = Color(0xFFFF5C7A);
  static const shadow = Color(0x66000000);

  static const backgroundGradient = LinearGradient(
    colors: [backgroundTop, Color(0xFF15102D), background],
    stops: [0, 0.45, 1],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const accentGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const artworkGradients = [
    [Color(0xFFFF4E50), Color(0xFFFF2D95), Color(0xFF3F5EFB)],
    [Color(0xFFFFA62B), Color(0xFFFF3D7F)],
    [Color(0xFF00C9FF), Color(0xFF5B6CFF), Color(0xFF9D4EDD)],
    [Color(0xFF7F00FF), Color(0xFFE100FF)],
    [Color(0xFF11998E), Color(0xFF38EF7D)],
    [Color(0xFFFC466B), Color(0xFF3F5EFB)],
  ];

  /// Gradiente estável por música (capas sem arte ficam coloridas e variadas).
  static List<Color> gradientFor(int seed) =>
      artworkGradients[seed.abs() % artworkGradients.length];
}
