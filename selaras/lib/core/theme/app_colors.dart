import 'package:flutter/material.dart';

/// Selaras Design System — Color Tokens
/// Terinspirasi dari bullet journal / planner analog
class AppColors {
  AppColors._();

  // === Core ===
  /// Latar belakang utama — putih kertas hangat
  static const Color paper = Color(0xFFF8F6F1);

  /// Teks utama — hampir hitam, nuansa hangat
  static const Color ink = Color(0xFF24261F);

  /// Variant ink yang lebih ringan
  static const Color inkLight = Color(0xFF6B6D63);

  /// Variant ink yang sangat ringan (placeholder, hint)
  static const Color inkLighter = Color(0xFFA8AAA0);

  // === Module Accents ===
  /// Modul keuangan — kestabilan, kepercayaan
  static const Color teal = Color(0xFF1C4E45);
  static const Color tealLight = Color(0xFFE6F0EE);
  static const Color tealMedium = Color(0xFF2D7A6D);

  /// Modul nutrisi/kalori — kehangatan, energi
  static const Color ochre = Color(0xFF9C6A1F);
  static const Color ochreLight = Color(0xFFFFF3E0);
  static const Color ochreMedium = Color(0xFFD4952B);

  /// Modul hidrasi & vitamin — ketenangan
  static const Color dustyBlue = Color(0xFF3C5C77);
  static const Color dustyBlueLight = Color(0xFFE8EFF5);
  static const Color dustyBlueMedium = Color(0xFF5A8AAE);

  /// Peringatan — limit budget, kalori berlebih
  static const Color brick = Color(0xFF8C3A28);
  static const Color brickLight = Color(0xFFFDE8E4);

  // === Neutral ===
  static const Color divider = Color(0xFFE5E2DB);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFCFBF8);

  // === Dark Mode Tokens ===
  static const Color paperDark = Color(0xFF181A16);
  static const Color inkDark = Color(0xFFE8EAE3);
  static const Color inkLightDark = Color(0xFFA0A398);
  static const Color cardBackgroundDark = Color(0xFF22251F);
  static const Color dividerDark = Color(0xFF34382F);

  // === Semantic ===
  static const Color success = Color(0xFF2E7D32);
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color income = teal;
  static const Color expense = brick;
}

