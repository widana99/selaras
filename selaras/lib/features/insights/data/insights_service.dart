import 'package:supabase_flutter/supabase_flutter.dart';
import '../../finance/models/transaction.dart';
import '../../nutrition/models/food_models.dart';

class SpendingAnomaly {
  final String category;
  final double currentMonthSpending;
  final double averageSpending;
  final double percentageIncrease;

  SpendingAnomaly({
    required this.category,
    required this.currentMonthSpending,
    required this.averageSpending,
    required this.percentageIncrease,
  });
}

class CrossInsightData {
  final double foodSpendingThisMonth;
  final double totalCaloriesThisMonth;
  final double avgDailyCalories;
  final String insightTitle;
  final String insightDescription;
  final String recommendation;

  CrossInsightData({
    required this.foodSpendingThisMonth,
    required this.totalCaloriesThisMonth,
    required this.avgDailyCalories,
    required this.insightTitle,
    required this.insightDescription,
    required this.recommendation,
  });
}

class MenuRecommendation {
  final String foodName;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String servingSize;
  final String reason;

  MenuRecommendation({
    required this.foodName,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.servingSize,
    required this.reason,
  });
}

class InsightsService {
  final SupabaseClient _client;

  InsightsService(this._client);

  /// 1. Rekomendasi Menu berdasarkan sisa kalori harian
  Future<List<MenuRecommendation>> getMenuRecommendations({
    required double remainingCalories,
    required double remainingProteinG,
    required List<String> allergies,
  }) async {
    List<MenuRecommendation> recommendations = [];

    try {
      final response = await _client
          .from('food_database')
          .select()
          .lte('calories_per_serving', remainingCalories.clamp(50, 800))
          .limit(10);

      final items = (response as List).map((json) {
        return FoodItem(
          id: json['id'] ?? '',
          name: json['name'] ?? '',
          category: json['category'] ?? 'Umum',
          caloriesPerServing: (json['calories_per_serving'] as num).toDouble(),
          proteinG: (json['protein_g'] as num).toDouble(),
          carbsG: (json['carbs_g'] as num).toDouble(),
          fatG: (json['fat_g'] as num).toDouble(),
          servingSizeDesc: json['serving_size'] ?? '1 porsi',
        );
      }).toList();

      // Filter alergi
      final filtered = items.where((item) {
        final nameLower = item.name.toLowerCase();
        for (final allergy in allergies) {
          if (nameLower.contains(allergy.toLowerCase())) return false;
        }
        return true;
      }).toList();

      for (final item in filtered.take(4)) {
        recommendations.add(MenuRecommendation(
          foodName: item.name,
          calories: item.caloriesPerServing,
          proteinG: item.proteinG,
          carbsG: item.carbsG,
          fatG: item.fatG,
          servingSize: item.servingSizeDesc,
          reason: item.proteinG >= 15
              ? 'Tinggi Protein — baik untuk otot'
              : 'Kalori pas untuk sisa kuotamu',
        ));
      }
    } catch (_) {
      // Fallback lokal jika error/offline
      recommendations = [
        MenuRecommendation(
          foodName: 'Dada Ayam Bakar',
          calories: 220,
          proteinG: 28.0,
          carbsG: 3.0,
          fatG: 10.0,
          servingSize: '1 potong (100g)',
          reason: 'Tinggi Protein & Rendah Lemak',
        ),
        MenuRecommendation(
          foodName: 'Soto Ayam',
          calories: 280,
          proteinG: 22.0,
          carbsG: 18.0,
          fatG: 12.0,
          servingSize: '1 mangkok',
          reason: 'Hangat & Gizi Seimbang',
        ),
        MenuRecommendation(
          foodName: 'Tahu / Tempe Bacem',
          calories: 130,
          proteinG: 7.5,
          carbsG: 12.0,
          fatG: 4.0,
          servingSize: '1 potong',
          reason: 'Protein Nabati Murah Sehat',
        ),
      ];
    }

    if (recommendations.isEmpty) {
      recommendations = [
        MenuRecommendation(
          foodName: 'Telur Rebus (2 butir)',
          calories: 156,
          proteinG: 12.6,
          carbsG: 1.2,
          fatG: 10.6,
          servingSize: '2 butir',
          reason: 'Cemilan Protein Ringan',
        ),
      ];
    }

    return recommendations;
  }

  /// 2. Deteksi Pengeluaran Tidak Wajar
  List<SpendingAnomaly> detectSpendingAnomalies(List<Transaction> transactions) {
    final now = DateTime.now();
    final currentMonth = now.month;
    final currentYear = now.year;

    final thisMonthExpenses = transactions.where((t) =>
        t.type == 'expense' &&
        t.transactionDate.month == currentMonth &&
        t.transactionDate.year == currentYear);

    final pastExpenses = transactions.where((t) =>
        t.type == 'expense' &&
        !(t.transactionDate.month == currentMonth && t.transactionDate.year == currentYear));

    // Grouping per description / category
    final Map<String, double> thisMonthSum = {};
    for (final t in thisMonthExpenses) {
      final desc = t.description ?? '';
      final key = desc.isNotEmpty ? desc : 'Pengeluaran Umum';
      thisMonthSum[key] = (thisMonthSum[key] ?? 0) + t.amount;
    }

    final Map<String, List<double>> pastMonthSums = {};
    for (final t in pastExpenses) {
      final desc = t.description ?? '';
      final key = desc.isNotEmpty ? desc : 'Pengeluaran Umum';
      pastMonthSums.putIfAbsent(key, () => []).add(t.amount);
    }

    final List<SpendingAnomaly> anomalies = [];

    thisMonthSum.forEach((key, currentAmount) {
      final pastList = pastMonthSums[key] ?? [];
      final avgPast = pastList.isNotEmpty
          ? pastList.reduce((a, b) => a + b) / pastList.length
          : 0.0;

      if (avgPast > 0 && currentAmount > (avgPast * 1.4)) {
        final increasePct = ((currentAmount - avgPast) / avgPast) * 100;
        anomalies.add(SpendingAnomaly(
          category: key,
          currentMonthSpending: currentAmount,
          averageSpending: avgPast,
          percentageIncrease: increasePct,
        ));
      }
    });

    return anomalies;
  }

  /// 3. Cross-Insight Finansial + Kesehatan
  CrossInsightData generateCrossInsight({
    required List<Transaction> transactions,
    required List<FoodLog> foodLogs,
    required double calorieTarget,
  }) {
    final now = DateTime.now();

    // Spend makanan bulan ini
    final foodExpenses = transactions.where((t) {
      final desc = (t.description ?? '').toLowerCase();
      return t.type == 'expense' &&
          t.transactionDate.month == now.month &&
          t.transactionDate.year == now.year &&
          (desc.contains('makan') ||
              desc.contains('kuliner') ||
              desc.contains('kopi') ||
              desc.contains('gofood') ||
              desc.contains('grabfood'));
    });

    final totalFoodSpend = foodExpenses.fold(0.0, (sum, t) => sum + t.amount);

    // Total kalori bulan ini
    final totalCalories = foodLogs.fold(0.0, (sum, f) => sum + f.calories);
    final loggedDays = foodLogs.map((f) => f.loggedAt.day).toSet().length.clamp(1, 31);
    final avgDailyCal = totalCalories / loggedDays;

    String title = 'Pola Makan & Pengeluaranmu Seimbang! 🎯';
    String desc =
        'Asupan kalori rata-rata harianmu ($avgDailyCal kcal) sesuai dengan target ($calorieTarget kcal), dan pengeluaran makananmu terkontrol.';
    String rec = 'Pertahankan kebiasaan baik ini untuk stabilitas dompet & kesehatan tubuh.';

    if (totalFoodSpend > 1500000 && avgDailyCal > (calorieTarget + 200)) {
      title = '🚨 Peringatan: Tingginya Jajan vs Kelebihan Kalori';
      desc =
          'Bulan ini kamu menghabiskan Rp ${totalFoodSpend.toStringAsFixed(0)} untuk makanan/jajan, bersamaan dengan kelebihan kalori harian (+${(avgDailyCal - calorieTarget).round()} kcal).';
      rec =
          'Membawa bekal makanan dari rumah dapat menghemat hingga 40% pengeluaran makanan sekaligus mengontrol porsi kalori.';
    } else if (totalFoodSpend > 1000000 && avgDailyCal < (calorieTarget - 300)) {
      title = '💡 Pengeluaran Makanan Tinggi, tapi Asupan Kurang';
      desc =
          'Pengeluaran kulinermu mencapai Rp ${totalFoodSpend.toStringAsFixed(0)}, namun rata-rata kalori harianmu ($avgDailyCal kcal) masih di bawah kebutuhan.';
      rec =
          'Coba alokasikan anggaran untuk makanan bergizi seimbang (protein & serat) dibanding kopi manis / minuman berkalori kosong.';
    }

    return CrossInsightData(
      foodSpendingThisMonth: totalFoodSpend,
      totalCaloriesThisMonth: totalCalories,
      avgDailyCalories: avgDailyCal,
      insightTitle: title,
      insightDescription: desc,
      recommendation: rec,
    );
  }
}
