import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';

import '../../finance/data/finance_repository.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../hydration/data/hydration_repository.dart';
import '../../profile/data/profile_repository.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final int _vitaminsTaken = 0;
  final int _vitaminTarget = 1;

  @override
  Widget build(BuildContext context) {
    final todayStr = AppUtils.formatDateIndo(DateTime.now());

    final asyncTransactions = ref.watch(transactionsProvider);
    final asyncFood = ref.watch(todayFoodLogsProvider);
    final asyncWater = ref.watch(todayWaterProvider);
    final asyncProfile = ref.watch(userProfileProvider);

    // Calculated stats
    final transactions = asyncTransactions.value ?? [];
    final foodLogs = asyncFood.value ?? [];
    final waterMl = asyncWater.value ?? 0;
    final profile = asyncProfile.value;

    final todayIncome = transactions
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);
    final todayExpense = transactions
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);

    final caloriesConsumed = foodLogs.fold(0.0, (sum, f) => sum + f.calories);

    final weight = profile?.weightKg ?? 65.0;
    final height = profile?.heightCm ?? 170.0;
    final age = profile?.age ?? 25;
    final gender = profile?.gender ?? 'male';
    final activity = profile?.activityLevel ?? 'moderate';

    final calorieTarget = AppUtils.calculateTDEE(
      weightKg: weight,
      heightCm: height,
      age: age,
      gender: gender,
      activityLevel: activity,
    );
    final waterTarget = AppUtils.calculateWaterTarget(weight);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jurnal Hari Ini', style: AppTypography.h3),
            Text(todayStr, style: AppTypography.caption),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.teal),
            tooltip: 'Cetak Laporan PDF',
            onPressed: () => context.push('/reports'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () {
              ref.invalidate(transactionsProvider);
              ref.invalidate(todayFoodLogsProvider);
              ref.invalidate(todayWaterProvider);
              ref.invalidate(userProfileProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(transactionsProvider);
          ref.invalidate(todayFoodLogsProvider);
          ref.invalidate(todayWaterProvider);
          ref.invalidate(userProfileProvider);
        },
        child: SingleChildScrollView(
          child: ResponsiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildGreetingCard(profile?.fullName),
                const SizedBox(height: 16),

                // PDF Export Banner
                SelarasCard(
                  accentColor: AppColors.teal,
                  onTap: () => context.push('/reports'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.description_outlined, color: AppColors.teal, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ekspor Laporan Jurnal Selaras', style: AppTypography.bodyBold),
                              Text('Cetak ringkasan PDF keuangan & gizi terpadu', style: AppTypography.caption),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.inkLight),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                if (context.isMobile) ...[
                  _buildFinanceCard(context, todayIncome, todayExpense),
                  const SizedBox(height: 16),
                  _buildNutritionCard(context, caloriesConsumed, calorieTarget),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildFinanceCard(context, todayIncome, todayExpense)),
                      const SizedBox(width: 16),
                      Expanded(child: _buildNutritionCard(context, caloriesConsumed, calorieTarget)),
                    ],
                  ),
                ],

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(child: _buildWaterCard(context, waterMl, waterTarget)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildVitaminCard(context)),
                  ],
                ),
                const SizedBox(height: 24),

                Text('Pencatatan Cepat', style: AppTypography.h4),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionButton(
                        label: '+ Transaksi',
                        color: AppColors.teal,
                        icon: Icons.add_card_rounded,
                        onTap: () async {
                          await context.push('/finance/add');
                          ref.invalidate(transactionsProvider);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionButton(
                        label: '+ Makanan',
                        color: AppColors.ochre,
                        icon: Icons.restaurant_rounded,
                        onTap: () async {
                          await context.push('/nutrition/add');
                          ref.invalidate(todayFoodLogsProvider);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickActionButton(
                        label: '+ Air',
                        color: AppColors.dustyBlue,
                        icon: Icons.local_drink_rounded,
                        onTap: () async {
                          await context.push('/hydration');
                          ref.invalidate(todayWaterProvider);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreetingCard(String? name) {
    final displayName = (name != null && name.isNotEmpty) ? name : 'Teman';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $displayName! ✨',
                  style: AppTypography.heading(fontSize: 18, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Mari selaraskan finansial & kesehatanmu hari ini.',
                  style: AppTypography.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.wb_sunny_rounded, color: Colors.amber, size: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceCard(BuildContext context, double income, double expense) {
    final netBalance = income - expense;

    return SelarasCard(
      accentColor: AppColors.teal,
      accentLabel: 'KEUANGAN HARI INI',
      onTap: () => context.go('/finance'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pengeluaran', style: AppTypography.caption),
                  const SizedBox(height: 4),
                  Text(
                    AppUtils.formatRupiah(expense),
                    style: AppTypography.ledgerLarge.copyWith(color: AppColors.expense),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Pemasukan', style: AppTypography.caption),
                  const SizedBox(height: 4),
                  Text(
                    AppUtils.formatRupiah(income),
                    style: AppTypography.ledgerMedium.copyWith(color: AppColors.income),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Net Cashflow', style: AppTypography.bodySmall),
              Text(
                AppUtils.formatRupiah(netBalance),
                style: AppTypography.ledgerSmall.copyWith(
                  color: netBalance >= 0 ? AppColors.teal : AppColors.brick,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionCard(BuildContext context, double consumed, double target) {
    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    final remaining = (target - consumed).clamp(0, 9999);

    return SelarasCard(
      accentColor: AppColors.ochre,
      accentLabel: 'NUTRISI & KALORI',
      onTap: () => context.go('/nutrition'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                    AppUtils.formatCalories(consumed),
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
                    AppUtils.formatCalories(remaining.toDouble()),
                    style: AppTypography.ledgerMedium.copyWith(color: AppColors.inkLight),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.ochreLight,
              color: AppColors.ochre,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Target: ${AppUtils.formatCalories(target)}', style: AppTypography.caption),
              Text('${(progress * 100).round()}%', style: AppTypography.bodySmall),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWaterCard(BuildContext context, int consumed, int target) {
    final progress = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;

    return SelarasCard(
      accentColor: AppColors.dustyBlue,
      accentLabel: 'AIR MINUM',
      onTap: () => context.push('/hydration'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.water_drop_rounded, color: AppColors.dustyBlue, size: 28),
          const SizedBox(height: 8),
          Text(
            AppUtils.formatMl(consumed),
            style: AppTypography.ledgerMedium.copyWith(color: AppColors.dustyBlue),
          ),
          Text(
            'Target: ${AppUtils.formatMl(target)}',
            style: AppTypography.caption,
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.dustyBlueLight,
              color: AppColors.dustyBlue,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVitaminCard(BuildContext context) {
    return SelarasCard(
      accentColor: AppColors.dustyBlue,
      accentLabel: 'VITAMIN & REMINDER',
      onTap: () => context.push('/reminders'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.medication_rounded, color: AppColors.dustyBlue, size: 28),
          const SizedBox(height: 8),
          Text(
            '$_vitaminsTaken / $_vitaminTarget diminum',
            style: AppTypography.ledgerSmall.copyWith(color: AppColors.ink),
          ),
          Text(
            'Multivitamin',
            style: AppTypography.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
              const SizedBox(width: 4),
              Text('Jadwal Pagi', style: AppTypography.caption),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
