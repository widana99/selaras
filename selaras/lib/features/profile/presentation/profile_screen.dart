import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';

import '../data/profile_repository.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _logout() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final asyncProfile = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Profil & Pengaturan', style: AppTypography.h3),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () => ref.invalidate(userProfileProvider),
          ),
        ],
      ),
      body: asyncProfile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Terjadi kesalahan: $err')),
        data: (profile) {
          final fullName = profile?.fullName ?? 'Pengguna Selaras';
          final weight = profile?.weightKg ?? 65.0;
          final height = profile?.heightCm ?? 170.0;
          final age = profile?.age ?? 25;
          final gender = profile?.gender ?? 'male';
          final activity = profile?.activityLevel ?? 'moderate';
          final income = profile?.monthlyIncome ?? 5000000.0;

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

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Header Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.dustyBlueLight,
                        child: Text(
                          fullName.isNotEmpty ? fullName[0] : 'U',
                          style: AppTypography.heading(fontSize: 24, color: AppColors.dustyBlue),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(fullName, style: AppTypography.h3),
                            const SizedBox(height: 2),
                            Text(
                              '${gender == "male" ? "Laki-laki" : "Perempuan"}, $age Tahun',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Section 1: Physical Data & Calorie Recommendations
                SelarasCard(
                  accentColor: AppColors.ochre,
                  accentLabel: 'REKOMENDASI ENERGI & NUTRISI',
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _ProfileMetricItem(
                              label: 'Berat Badan',
                              value: '${weight.round()} kg',
                            ),
                          ),
                          Expanded(
                            child: _ProfileMetricItem(
                              label: 'Tinggi Badan',
                              value: '${height.round()} cm',
                            ),
                          ),
                          Expanded(
                            child: _ProfileMetricItem(
                              label: 'TDEE',
                              value: '${tdee.round()} kcal',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('BMR (Energi Basal Minimal):', style: AppTypography.caption),
                          Text(AppUtils.formatCalories(bmr), style: AppTypography.ledgerSmall),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Section 2: Financial Profile & Budget Allocation
                SelarasCard(
                  accentColor: AppColors.teal,
                  accentLabel: 'ALOKASI BUDGET 50/30/20',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Pemasukan Bulanan', style: AppTypography.caption),
                          Text(
                            AppUtils.formatRupiah(income),
                            style: AppTypography.ledgerMedium.copyWith(color: AppColors.teal),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(),
                      const SizedBox(height: 10),

                      // 50/30/20 breakdown
                      _BudgetItem(
                        label: 'Kebutuhan Pokok (50%)',
                        amount: income * 0.5,
                        color: AppColors.teal,
                      ),
                      const SizedBox(height: 6),
                      _BudgetItem(
                        label: 'Keinginan & Gaya Hidup (30%)',
                        amount: income * 0.3,
                        color: AppColors.ochre,
                      ),
                      const SizedBox(height: 6),
                      _BudgetItem(
                        label: 'Tabungan & Investasi (20%)',
                        amount: income * 0.2,
                        color: AppColors.dustyBlue,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Action Buttons
                Text('Pengaturan Akun', style: AppTypography.h4),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.edit_outlined, color: AppColors.ink),
                  title: Text('Edit Profil Fisik', style: AppTypography.bodyMedium),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/onboarding'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.brick),
                  title: Text('Keluar dari Akun', style: AppTypography.bodyBold.copyWith(color: AppColors.brick)),
                  onTap: _logout,
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProfileMetricItem extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileMetricItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(height: 4),
        Text(value, style: AppTypography.ledgerMedium),
      ],
    );
  }
}

class _BudgetItem extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _BudgetItem({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(label, style: AppTypography.bodySmall),
          ],
        ),
        Text(AppUtils.formatRupiah(amount), style: AppTypography.ledgerSmall),
      ],
    );
  }
}
