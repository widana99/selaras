import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../data/nutrition_repository.dart';
import '../data/weight_repository.dart';
import '../models/food_models.dart';


class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  final double _calorieTarget = 2100;

  Future<void> _showAddWeightDialog(BuildContext context) async {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Catat Berat Badan', style: AppTypography.h4),
          content: SelarasTextField(
            label: 'Berat Badan (kg)',
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            hint: 'Contoh: 65.5',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final weight = double.tryParse(controller.text) ?? 0;
                if (weight > 0) {
                  final repo = WeightRepository(Supabase.instance.client);
                  await repo.addWeightLog(weight);
                  ref.invalidate(weightLogsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.ochre),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncFoodLogs = ref.watch(todayFoodLogsProvider);
    final asyncWeightLogs = ref.watch(weightLogsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Modul Nutrisi & Kalori', style: AppTypography.h3),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () {
              ref.invalidate(todayFoodLogsProvider);
              ref.invalidate(weightLogsProvider);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await context.push<FoodLog>('/nutrition/add');
          if (result != null) {
            ref.invalidate(todayFoodLogsProvider);
          }
        },
        backgroundColor: AppColors.ochre,
        tooltip: 'Catat Makanan',
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Scanner Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.push('/scanner/food');
                    },
                    icon: const Icon(Icons.camera_enhance_rounded, size: 18),
                    label: const Text('Scan Kalori (AI)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.ochre,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      context.push('/scanner/barcode');
                    },
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                    label: const Text('Scan Barcode'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Food Logs Section — depends on Supabase
            asyncFoodLogs.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.cloud_off_rounded, color: AppColors.inkLighter, size: 40),
                      const SizedBox(height: 12),
                      Text('Data belum tersedia', style: AppTypography.bodyBold),
                      const SizedBox(height: 4),
                      Text('$err', style: AppTypography.caption, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
              data: (foodLogs) {
                final totalCalories = foodLogs.fold(0.0, (sum, f) => sum + f.calories);
                final totalProtein = foodLogs.fold(0.0, (sum, f) => sum + f.proteinG);
                final totalCarbs = foodLogs.fold(0.0, (sum, f) => sum + f.carbsG);
                final totalFat = foodLogs.fold(0.0, (sum, f) => sum + f.fatG);
                final remainingCalories = (_calorieTarget - totalCalories).clamp(0, 9999);

                final breakfastLogs = foodLogs.where((f) => f.mealType == 'breakfast').toList();
                final lunchLogs = foodLogs.where((f) => f.mealType == 'lunch').toList();
                final dinnerLogs = foodLogs.where((f) => f.mealType == 'dinner').toList();
                final snackLogs = foodLogs.where((f) => f.mealType == 'snack').toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Daily Calorie Summary Card
                    SelarasCard(
                      accentColor: AppColors.ochre,
                      accentLabel: 'RINGKASAN KALORI HARIAN',
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Terkonsumsi', style: AppTypography.caption),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppUtils.formatCalories(totalCalories),
                                    style: AppTypography.ledgerLarge.copyWith(color: AppColors.ochre),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('Sisa Kuota', style: AppTypography.caption),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppUtils.formatCalories(remainingCalories.toDouble()),
                                    style: AppTypography.ledgerMedium.copyWith(color: AppColors.inkLight),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 12),

                          // Macronutrients Breakdown
                          Row(
                            children: [
                              Expanded(
                                child: _MacroItem(
                                  label: 'Protein',
                                  amount: AppUtils.formatGrams(totalProtein),
                                  color: AppColors.brick,
                                ),
                              ),
                              Expanded(
                                child: _MacroItem(
                                  label: 'Karbo',
                                  amount: AppUtils.formatGrams(totalCarbs),
                                  color: AppColors.ochre,
                                ),
                              ),
                              Expanded(
                                child: _MacroItem(
                                  label: 'Lemak',
                                  amount: AppUtils.formatGrams(totalFat),
                                  color: AppColors.dustyBlue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Weight Tracking & Trend Section
                    asyncWeightLogs.when(
                      loading: () => const SizedBox(),
                      error: (_, __) => const SizedBox(),
                      data: (weightLogs) {
                        final latestWeight = weightLogs.isNotEmpty ? weightLogs.last.weightKg : 65.0;
                        return SelarasCard(
                          accentColor: AppColors.ochre,
                          accentLabel: 'TREN BERAT BADAN',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Berat Terakhir', style: AppTypography.caption),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$latestWeight kg',
                                        style: AppTypography.ledgerMedium.copyWith(color: AppColors.ochre),
                                      ),
                                    ],
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _showAddWeightDialog(context),
                                    icon: const Icon(Icons.monitor_weight_outlined, size: 16),
                                    label: const Text('Catat BB'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.ochre,
                                      side: const BorderSide(color: AppColors.ochre),
                                    ),
                                  ),
                                ],
                              ),
                              if (weightLogs.length >= 2) ...[
                                const SizedBox(height: 16),
                                SizedBox(
                                  height: 120,
                                  child: LineChart(
                                    LineChartData(
                                      gridData: const FlGridData(show: false),
                                      titlesData: const FlTitlesData(show: false),
                                      borderData: FlBorderData(show: false),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: weightLogs.asMap().entries.map((e) {
                                            return FlSpot(e.key.toDouble(), e.value.weightKg);
                                          }).toList(),
                                          isCurved: true,
                                          color: AppColors.ochre,
                                          barWidth: 3,
                                          isStrokeCapRound: true,
                                          dotData: const FlDotData(show: true),
                                          belowBarData: BarAreaData(
                                            show: true,
                                            color: AppColors.ochre.withValues(alpha: 0.15),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    Text('Jurnal Makanan Hari Ini', style: AppTypography.h4),
                    const SizedBox(height: 12),

                    // Meals Sections
                    _buildMealSection('Sarapan 🌅', breakfastLogs, 'breakfast'),
                    const SizedBox(height: 12),
                    _buildMealSection('Makan Siang ☀️', lunchLogs, 'lunch'),
                    const SizedBox(height: 12),
                    _buildMealSection('Makan Malam 🌙', dinnerLogs, 'dinner'),
                    const SizedBox(height: 12),
                    _buildMealSection('Cemilan 🍿', snackLogs, 'snack'),
                    const SizedBox(height: 80),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildMealSection(String title, List<FoodLog> logs, String mealType) {
    final sectionCal = logs.fold(0.0, (sum, f) => sum + f.calories);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.divider),
      ),
      child: ExpansionTile(
        initiallyExpanded: logs.isNotEmpty,
        shape: const Border(),
        title: Text(title, style: AppTypography.bodyBold),
        trailing: Text(
          AppUtils.formatCalories(sectionCal),
          style: AppTypography.ledgerSmall.copyWith(color: AppColors.ochre),
        ),
        children: [
          if (logs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Belum ada catatan', style: AppTypography.caption),
                  GestureDetector(
                    onTap: () async {
                      final result = await context.push<FoodLog>('/nutrition/add');
                      if (result != null) {
                        ref.invalidate(todayFoodLogsProvider);
                      }
                    },
                    child: Text('+ Tambah', style: AppTypography.bodySmall.copyWith(color: AppColors.ochre, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            )
          else
            Column(
              children: logs.map((item) {
                return Column(
                  children: [
                    const Divider(height: 1),
                    ListTile(
                      dense: true,
                      title: Text(item.foodName, style: AppTypography.bodyMedium),
                      subtitle: Text(
                        'P: ${item.proteinG}g • K: ${item.carbsG}g • L: ${item.fatG}g',
                        style: AppTypography.caption,
                      ),
                      trailing: Text(
                        AppUtils.formatCalories(item.calories),
                        style: AppTypography.ledgerSmall,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _MacroItem extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;

  const _MacroItem({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            amount,
            style: AppTypography.ledgerSmall.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
