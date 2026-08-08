import 'package:intl/intl.dart';

/// Utility functions for formatting and calculations
class AppUtils {
  AppUtils._();

  // ========== FORMAT ==========

  /// Format angka ke format Rupiah: Rp 1.500.000
  static String formatRupiah(double amount, {bool showSymbol = true}) {
    final formatter = NumberFormat('#,##0', 'id_ID');
    final formatted = formatter.format(amount.abs());
    if (showSymbol) {
      return 'Rp $formatted';
    }
    return formatted;
  }

  /// Format angka ke format ringkas: 1.5jt, 500rb
  static String formatRupiahCompact(double amount) {
    if (amount.abs() >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(1)}jt';
    } else if (amount.abs() >= 1000) {
      return 'Rp ${(amount / 1000).toStringAsFixed(0)}rb';
    }
    return formatRupiah(amount);
  }

  /// Format kalori: 1.850 kcal
  static String formatCalories(double cal) {
    final formatter = NumberFormat('#,##0', 'id_ID');
    return '${formatter.format(cal.round())} kcal';
  }

  /// Format gram: 45.2 g
  static String formatGrams(double g) {
    return '${g.toStringAsFixed(1)} g';
  }

  /// Format mililiter: 1.500 ml
  static String formatMl(int ml) {
    final formatter = NumberFormat('#,##0', 'id_ID');
    return '${formatter.format(ml)} ml';
  }

  /// Format tanggal Indonesia: 1 Agustus 2026
  static String formatDateIndo(DateTime date) {
    try {
      return DateFormat('d MMMM yyyy', 'id_ID').format(date);
    } catch (_) {
      try {
        return DateFormat('d MMMM yyyy').format(date);
      } catch (_) {
        return '${date.day}/${date.month}/${date.year}';
      }
    }
  }

  /// Format tanggal singkat: 1 Agu
  static String formatDateShort(DateTime date) {
    try {
      return DateFormat('d MMM', 'id_ID').format(date);
    } catch (_) {
      try {
        return DateFormat('d MMM').format(date);
      } catch (_) {
        return '${date.day}/${date.month}';
      }
    }
  }

  /// Format waktu: 08:30
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  // ========== KALKULASI BMR & TDEE ==========

  /// Hitung BMR (Basal Metabolic Rate) dengan rumus Mifflin-St Jeor
  /// gender: 'male' atau 'female'
  static double calculateBMR({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
  }) {
    if (gender == 'male') {
      return (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5;
    } else {
      return (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 161;
    }
  }

  /// Multiplier aktivitas untuk TDEE
  static double activityMultiplier(String activityLevel) {
    switch (activityLevel) {
      case 'sedentary':
        return 1.2;
      case 'light':
        return 1.375;
      case 'moderate':
        return 1.55;
      case 'active':
        return 1.725;
      case 'very_active':
        return 1.9;
      default:
        return 1.2;
    }
  }

  /// Hitung TDEE (Total Daily Energy Expenditure)
  static double calculateTDEE({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
    required String activityLevel,
  }) {
    final bmr = calculateBMR(
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
      gender: gender,
    );
    return bmr * activityMultiplier(activityLevel);
  }

  // ========== TARGET AIR MINUM ==========

  /// Target air minum harian (ml) = BB × 35
  static int calculateWaterTarget(double weightKg) {
    return (weightKg * 35).round();
  }

  // ========== BUDGET 50/30/20 ==========

  /// Rekomendasi budget bulanan berdasarkan prinsip 50/30/20
  static Map<String, double> calculateBudget5030_20(double monthlyIncome) {
    return {
      'kebutuhan': monthlyIncome * 0.50, // 50% needs
      'keinginan': monthlyIncome * 0.30, // 30% wants
      'tabungan': monthlyIncome * 0.20,  // 20% savings
    };
  }

  // ========== MAKRONUTRIEN HARIAN ==========

  /// Distribusi makronutrien harian dari TDEE (dalam gram)
  /// Standar: 50% karbo, 20% protein, 30% lemak
  static Map<String, double> calculateMacros(double tdee) {
    return {
      'carbs': (tdee * 0.50) / 4,    // 1g karbo = 4 kcal
      'protein': (tdee * 0.20) / 4,  // 1g protein = 4 kcal
      'fat': (tdee * 0.30) / 9,      // 1g lemak = 9 kcal
    };
  }
}
