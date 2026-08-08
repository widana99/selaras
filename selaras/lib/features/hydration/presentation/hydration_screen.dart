import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../core/utils/app_utils.dart';
import '../data/hydration_repository.dart';

class HydrationScreen extends ConsumerStatefulWidget {
  const HydrationScreen({super.key});

  @override
  ConsumerState<HydrationScreen> createState() => _HydrationScreenState();
}

class _HydrationScreenState extends ConsumerState<HydrationScreen> {
  final int _waterTarget = 2300;
  bool _isSaving = false;

  final List<int> _quickPresets = [200, 250, 330, 500, 600];

  Future<void> _addWater(int amount) async {
    setState(() => _isSaving = true);
    try {
      final repo = HydrationRepository(Supabase.instance.client);
      await repo.addWaterLog(amount);
      ref.invalidate(todayWaterProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('+$amount ml air minum ditambahkan 💧'),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencatat air minum: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncWater = ref.watch(todayWaterProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Modul Hidrasi Air Minum', style: AppTypography.h3),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () => ref.invalidate(todayWaterProvider),
          ),
        ],
      ),
      body: asyncWater.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (waterConsumed) {
          final progress = (waterConsumed / _waterTarget).clamp(0.0, 1.0);

          return SingleChildScrollView(
            child: ResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                const SizedBox(height: 20),
                // Water Drop Visual Progress
                Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.dustyBlueLight,
                    border: Border.all(color: AppColors.dustyBlue, width: 3),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.water_drop_rounded, size: 54, color: AppColors.dustyBlue),
                      const SizedBox(height: 8),
                      Text(
                        AppUtils.formatMl(waterConsumed),
                        style: AppTypography.ledgerLarge.copyWith(color: AppColors.dustyBlue),
                      ),
                      Text(
                        'dari ${AppUtils.formatMl(_waterTarget)}',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Progress Percentage Text
                Text(
                  '${(progress * 100).round()}% dari Target Harian Terpenuhi',
                  style: AppTypography.h4.copyWith(color: AppColors.dustyBlue),
                ),
                const SizedBox(height: 8),
                Text(
                  'Target dihitung otomatis dari berat badanmu (${AppUtils.calculateWaterTarget(65)} ml)',
                  style: AppTypography.caption,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Quick Add Buttons
                Text('Tambah Cepat (Sekali Minum)', style: AppTypography.bodyBold),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: _quickPresets.map((preset) {
                    return _WaterPresetButton(
                      amountMl: preset,
                      onTap: _isSaving ? () {} : () => _addWater(preset),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
        },
      ),
    );
  }
}

class _WaterPresetButton extends StatelessWidget {
  final int amountMl;
  final VoidCallback onTap;

  const _WaterPresetButton({
    required this.amountMl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(color: AppColors.dustyBlue),
        ),
        child: Column(
          children: [
            const Icon(Icons.local_drink_rounded, color: AppColors.dustyBlue, size: 24),
            const SizedBox(height: 6),
            Text(
              '+$amountMl ml',
              style: AppTypography.ledgerSmall.copyWith(color: AppColors.dustyBlue),
            ),
          ],
        ),
      ),
    );
  }
}
