import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Selaras Design System — Typography
/// Sora (heading), Plus Jakarta Sans (body), JetBrains Mono (ledger/angka)
class AppTypography {
  AppTypography._();

  /// Heading font — Sora: geometris, tegas, modern-flat
  static TextStyle heading({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.sora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  /// Body font — Plus Jakarta Sans: humanis, terbaca
  static TextStyle body({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  /// Ledger font — JetBrains Mono: angka nominal, kalori, makro
  /// Kesan "tercatat" seperti buku catatan, tabular figures
  static TextStyle ledger({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w500,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  // === Preset Styles ===

  // Headings
  static TextStyle get h1 => heading(fontSize: 28, fontWeight: FontWeight.w700);
  static TextStyle get h2 => heading(fontSize: 22, fontWeight: FontWeight.w600);
  static TextStyle get h3 => heading(fontSize: 18, fontWeight: FontWeight.w600);
  static TextStyle get h4 => heading(fontSize: 16, fontWeight: FontWeight.w600);

  // Body
  static TextStyle get bodyLarge => body(fontSize: 16, fontWeight: FontWeight.w400);
  static TextStyle get bodyMedium => body(fontSize: 14, fontWeight: FontWeight.w400);
  static TextStyle get bodySmall => body(fontSize: 12, fontWeight: FontWeight.w400);
  static TextStyle get bodyBold => body(fontSize: 14, fontWeight: FontWeight.w600);
  static TextStyle get caption => body(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.inkLight,
      );

  // Ledger
  static TextStyle get ledgerLarge => ledger(fontSize: 28, fontWeight: FontWeight.w700);
  static TextStyle get ledgerMedium => ledger(fontSize: 18, fontWeight: FontWeight.w600);
  static TextStyle get ledgerSmall => ledger(fontSize: 14, fontWeight: FontWeight.w500);

  // Button
  static TextStyle get button => body(fontSize: 14, fontWeight: FontWeight.w600);
  static TextStyle get buttonSmall => body(fontSize: 12, fontWeight: FontWeight.w600);

  // Label
  static TextStyle get label => body(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.inkLight,
      );
}
