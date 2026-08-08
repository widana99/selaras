import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';

import '../../finance/data/finance_repository.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../profile/data/profile_repository.dart';
import '../data/insights_service.dart';

final insightsServiceProvider = Provider<InsightsService>((ref) {
  return InsightsService(Supabase.instance.client);
});

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  @override
  Widget build(BuildContext context) {
    final asyncProfile = ref.watch(userProfileProvider);
    final asyncTransactions = ref.watch(transactionsProvider);
    final asyncFoodLogs = ref.watch(todayFoodLogsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Rekomendasi & Insight', style: AppTypography.h3),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.teal),
            tooltip: 'Ekspor Laporan PDF',
            onPressed: () => context.push('/reports'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(userProfileProvider);
              ref.invalidate(transactionsProvider);
              ref.invalidate(todayFoodLogsProvider);
            },
          ),
        ],

      ),
      body: asyncProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Terjadi kesalahan: $err')),
        data: (profile) {
          final weight = profile?.weightKg ?? 65.0;
          final height = profile?.heightCm ?? 170.0;
          final age = profile?.age ?? 25;
          final gender = profile?.gender ?? 'male';
          final activity = profile?.activityLevel ?? 'moderate';
          final income = profile?.monthlyIncome ?? 5000000.0;
          final allergies = profile?.allergies ?? [];

          final bmr = AppUtils.calculateBMR(
            weightKg: weight,
            heightCm: height,
            age: age,
            gender: gender,
          );

          final tdee = AppUtils.calculateTDEE(
            weightKg: weight,
            heightCm: height,
            age: age,
            gender: gender,
            activityLevel: activity,
          );

          final macros = AppUtils.calculateMacros(tdee);
          final budget503020 = AppUtils.calculateBudget5030_20(income);

          final transactions = asyncTransactions.value ?? [];
          final foodLogs = asyncFoodLogs.value ?? [];

          final caloriesConsumed = foodLogs.fold(0.0, (sum, f) => sum + f.calories);
          final remainingCal = (tdee - caloriesConsumed).clamp(0, 9999).toDouble();

          final service = ref.read(insightsServiceProvider);
          final anomalies = service.detectSpendingAnomalies(transactions);
          final crossInsight = service.generateCrossInsight(
            transactions: transactions,
            foodLogs: foodLogs,
            calorieTarget: tdee,
          );

          return SingleChildScrollView(
            child: ResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                // ═══ 1. CROSS-INSIGHT FINANSIAL + KESEHATAN ═══
                SelarasCard(
                  accentColor: AppColors.ochre,
                  accentLabel: 'WAKTU WARNA & FINANSIAL-KESEHATAN',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.psychology_rounded, color: AppColors.ochre, size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(crossInsight.insightTitle, style: AppTypography.h4),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        crossInsight.insightDescription,
                        style: AppTypography.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.ochreLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lightbulb_rounded, color: AppColors.ochre, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                crossInsight.recommendation,
                                style: AppTypography.bodySmall.copyWith(color: AppColors.ochre),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ═══ 2. ANOMALI PENGELUARAN ═══
                if (anomalies.isNotEmpty) ...[
                  SelarasCard(
                    accentColor: AppColors.brick,
                    accentLabel: 'DETEKSI PENGELUARAN TIDAK WAJAR',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: AppColors.brick, size: 24),
                            const SizedBox(width: 8),
                            Text('Lonjakan Pengeluaran Terdeteksi!', style: AppTypography.h4),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...anomalies.map((anom) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(anom.category, style: AppTypography.bodyBold),
                                ),
                                Text(
                                  '${AppUtils.formatRupiah(anom.currentMonthSpending)} (+${anom.percentageIncrease.round()}%)',
                                  style: AppTypography.ledgerSmall.copyWith(color: AppColors.brick),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ═══ 3. REKOMENDASI KALORI & MAKRO ═══
                SelarasCard(
                  accentColor: AppColors.dustyBlue,
                  accentLabel: 'REKOMENDASI ENERGI HARIAN (BMR & TDEE)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('BMR (Metabolisme Dasar)', style: AppTypography.caption),
                              const SizedBox(height: 2),
                              Text(AppUtils.formatCalories(bmr), style: AppTypography.ledgerMedium),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Target TDEE Harian', style: AppTypography.caption),
                              const SizedBox(height: 2),
                              Text(
                                AppUtils.formatCalories(tdee),
                                style: AppTypography.ledgerLarge.copyWith(color: AppColors.dustyBlue),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(),
                      const SizedBox(height: 10),
                      Text('Rekomendasi Makronutrien Harian (50/20/30):', style: AppTypography.caption),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _InsightMacroTile(
                              label: 'Karbohidrat (50%)',
                              value: AppUtils.formatGrams(macros['carbs']!),
                              color: AppColors.ochre,
                            ),
                          ),
                          Expanded(
                            child: _InsightMacroTile(
                              label: 'Protein (20%)',
                              value: AppUtils.formatGrams(macros['protein']!),
                              color: AppColors.brick,
                            ),
                          ),
                          Expanded(
                            child: _InsightMacroTile(
                              label: 'Lemak (30%)',
                              value: AppUtils.formatGrams(macros['fat']!),
                              color: AppColors.dustyBlue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ═══ 4. REKOMENDASI MENU HARIAN ═══
                FutureBuilder<List<MenuRecommendation>>(
                  future: service.getMenuRecommendations(
                    remainingCalories: remainingCal,
                    remainingProteinG: macros['protein']!,
                    allergies: allergies,
                  ),
                  builder: (context, snapshot) {
                    final menuList = snapshot.data ?? [];
                    return SelarasCard(
                      accentColor: AppColors.ochre,
                      accentLabel: 'REKOMENDASI MENU UNTUK SISA KUOTA',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Sisa Kuota Kalori:', style: AppTypography.caption),
                              Text(
                                AppUtils.formatCalories(remainingCal),
                                style: AppTypography.bodyBold.copyWith(color: AppColors.ochre),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (snapshot.connectionState == ConnectionState.waiting)
                            const Center(child: CircularProgressIndicator())
                          else ...[
                            ...menuList.map((menu) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.paper,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.divider),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.restaurant_menu_rounded, color: AppColors.ochre, size: 22),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(menu.foodName, style: AppTypography.bodyBold),
                                          Text(
                                            '${menu.servingSize} • ${menu.reason}',
                                            style: AppTypography.caption,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      AppUtils.formatCalories(menu.calories),
                                      style: AppTypography.ledgerSmall.copyWith(color: AppColors.ochre),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // ═══ 5. REKOMENDASI ALOKASI BUDGET 50/30/20 ═══
                SelarasCard(
                  accentColor: AppColors.teal,
                  accentLabel: 'ALOKASI BUDGET IDEAL (METODE 50/30/20)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Pemasukan Bulanan:', style: AppTypography.caption),
                          Text(
                            AppUtils.formatRupiah(income),
                            style: AppTypography.bodyBold.copyWith(color: AppColors.teal),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _BudgetItemRow(
                        label: 'Kebutuhan Pokok (50%)',
                        amount: budget503020['kebutuhan']!,
                        desc: 'Sewa, listrik, bahan makanan, tagihan',
                        color: AppColors.teal,
                      ),
                      const SizedBox(height: 8),
                      _BudgetItemRow(
                        label: 'Keinginan & Gaya Hidup (30%)',
                        amount: budget503020['keinginan']!,
                        desc: 'Hiburan, kencan, hobi, jajan',
                        color: AppColors.ochre,
                      ),
                      const SizedBox(height: 8),
                      _BudgetItemRow(
                        label: 'Tabungan & Investasi (20%)',
                        amount: budget503020['tabungan']!,
                        desc: 'Dana darurat, target masa depan',
                        color: AppColors.dustyBlue,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        );
        },
      ),
    );
  }
}

class _InsightMacroTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _InsightMacroTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTypography.caption, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(value, style: AppTypography.ledgerSmall.copyWith(color: color)),
      ],
    );
  }
}

class _BudgetItemRow extends StatelessWidget {
  final String label;
  final double amount;
  final String desc;
  final Color color;

  const _BudgetItemRow({
    required this.label,
    required this.amount,
    required this.desc,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.bodyBold),
                Text(desc, style: AppTypography.caption),
              ],
            ),
          ),
          Text(
            AppUtils.formatRupiah(amount),
            style: AppTypography.ledgerSmall.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
