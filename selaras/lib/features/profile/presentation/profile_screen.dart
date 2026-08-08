import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';


import '../data/profile_repository.dart';
import '../models/user_profile.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final List<String> _availableAllergies = [
    'Udang / Seafood',
    'Kacang Tanah',
    'Telur',
    'Susu Sapi (Laktosa)',
    'Gandum (Gluten)',
    'Ikan Laut',
    'Kedelai',
  ];

  final List<String> _availableConditions = [
    'Diabetes / Gula Darah',
    'Hipertensi (Darah Tinggi)',
    'Kolesterol Tinggi',
    'Asam Urat',
    'Maag / Asam Lambung (GERD)',
  ];

  Future<void> _logout() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
    if (!mounted) return;
    context.go('/login');
  }

  Future<void> _showEditHealthProfileDialog(UserProfile currentProfile) async {
    List<String> selectedAllergies = List.from(currentProfile.allergies);
    List<String> selectedConditions = List.from(currentProfile.healthConditions);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Edit Profil Kesehatan', style: AppTypography.h3),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Alergi Makanan:', style: AppTypography.caption),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _availableAllergies.map((allergy) {
                        final isSelected = selectedAllergies.contains(allergy);
                        return FilterChip(
                          label: Text(allergy, style: AppTypography.caption),
                          selected: isSelected,
                          onSelected: (val) {
                            setDialogState(() {
                              if (val) {
                                selectedAllergies.add(allergy);
                              } else {
                                selectedAllergies.remove(allergy);
                              }
                            });
                          },
                          selectedColor: AppColors.brick.withValues(alpha: 0.2),
                          checkmarkColor: AppColors.brick,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text('Kondisi Kesehatan Medis:', style: AppTypography.caption),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _availableConditions.map((cond) {
                        final isSelected = selectedConditions.contains(cond);
                        return FilterChip(
                          label: Text(cond, style: AppTypography.caption),
                          selected: isSelected,
                          onSelected: (val) {
                            setDialogState(() {
                              if (val) {
                                selectedConditions.add(cond);
                              } else {
                                selectedConditions.remove(cond);
                              }
                            });
                          },
                          selectedColor: AppColors.ochreLight,
                          checkmarkColor: AppColors.ochre,
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final nav = Navigator.of(ctx);
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final repo = ref.read(profileRepositoryProvider);
                      final updated = currentProfile.copyWith(
                        allergies: selectedAllergies,
                        healthConditions: selectedConditions,
                      );
                      await repo.updateUserProfile(updated);
                      ref.invalidate(userProfileProvider);
                      nav.pop();
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Profil kesehatan berhasil diperbarui! 🩺')),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Gagal menyimpan: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.dustyBlue),
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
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
          final allergies = profile?.allergies ?? [];
          final conditions = profile?.healthConditions ?? [];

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
            child: ResponsiveContainer(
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

                // Section 2: Profil Kesehatan & Alergi Personal
                SelarasCard(
                  accentColor: AppColors.brick,
                  accentLabel: 'PROFIL KESEHATAN PERSONAL & ALERGI',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Alergi & Kondisi Medis', style: AppTypography.bodyBold),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.brick),
                            onPressed: () {
                              if (profile != null) _showEditHealthProfileDialog(profile);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Alergi Makanan:', style: AppTypography.caption),
                      const SizedBox(height: 4),
                      if (allergies.isEmpty)
                        Text('Tidak ada alergi makanan tercatat', style: AppTypography.bodySmall)
                      else
                        Wrap(
                          spacing: 6,
                          children: allergies.map((a) {
                            return Chip(
                              label: Text(a, style: AppTypography.caption.copyWith(color: AppColors.brick)),
                              backgroundColor: AppColors.brick.withValues(alpha: 0.1),
                              side: BorderSide.none,
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 12),
                      Text('Kondisi Kesehatan Medis:', style: AppTypography.caption),
                      const SizedBox(height: 4),
                      if (conditions.isEmpty)
                        Text('Tidak ada kondisi kesehatan khusus', style: AppTypography.bodySmall)
                      else
                        Wrap(
                          spacing: 6,
                          children: conditions.map((c) {
                            return Chip(
                              label: Text(c, style: AppTypography.caption.copyWith(color: AppColors.ochre)),
                              backgroundColor: AppColors.ochreLight,
                              side: BorderSide.none,
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Section 3: Financial Profile & Budget Allocation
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
                Text('Tampilan & Bahasa', style: AppTypography.h4),
                const SizedBox(height: 12),
                Consumer(
                  builder: (context, ref, _) {
                    final themeMode = ref.watch(themeProvider);
                    final isDark = themeMode == ThemeMode.dark;
                    return SwitchListTile(
                      secondary: Icon(
                        isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                        color: isDark ? AppColors.ochre : AppColors.teal,
                      ),
                      title: Text('Mode Gelap (Dark Mode)', style: AppTypography.bodyMedium),
                      subtitle: Text(
                        isDark ? 'Tema arang hangat aktif' : 'Tema kertas terang hangat aktif',
                        style: AppTypography.caption,
                      ),
                      value: isDark,
                      activeThumbColor: AppColors.teal,

                      onChanged: (val) {
                        ref.read(themeProvider.notifier).setThemeMode(
                          val ? ThemeMode.dark : ThemeMode.light,
                        );
                      },
                    );
                  },
                ),
                const Divider(),
                Consumer(
                  builder: (context, ref, _) {
                    final locale = ref.watch(localeProvider);
                    return ListTile(
                      leading: const Icon(Icons.language_rounded, color: AppColors.dustyBlue),
                      title: Text('Bahasa Aplikasi', style: AppTypography.bodyMedium),
                      subtitle: Text(
                        locale.languageCode == 'en' ? 'English' : 'Bahasa Indonesia',
                        style: AppTypography.caption,
                      ),
                      trailing: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'id', label: Text('ID')),
                          ButtonSegment(value: 'en', label: Text('EN')),
                        ],
                        selected: {locale.languageCode},
                        onSelectionChanged: (newSelection) {
                          if (newSelection.isNotEmpty) {
                            ref.read(localeProvider.notifier).setLocale(newSelection.first);
                          }
                        },
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text('Pengaturan & Fitur Lanjutan', style: AppTypography.h4),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.teal),
                  title: Text('Ekspor Laporan Jurnal (PDF)', style: AppTypography.bodyMedium),
                  subtitle: Text('Cetak ringkasan terpadu keuangan & kesehatan', style: AppTypography.caption),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/reports'),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.rate_review_outlined, color: AppColors.dustyBlue),
                  title: Text('Pengujian Usability (SUS Test)', style: AppTypography.bodyMedium),
                  subtitle: Text('Evaluasi kenyamanan aplikasi (Target SUS ≥ 70)', style: AppTypography.caption),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/profile/sus'),
                ),
                const Divider(),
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
