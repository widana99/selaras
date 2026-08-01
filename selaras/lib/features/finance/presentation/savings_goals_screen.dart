import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/savings_repository.dart';

class SavingsGoalsScreen extends ConsumerStatefulWidget {
  const SavingsGoalsScreen({super.key});

  @override
  ConsumerState<SavingsGoalsScreen> createState() => _SavingsGoalsScreenState();
}

class _SavingsGoalsScreenState extends ConsumerState<SavingsGoalsScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _targetController = TextEditingController();

  Future<void> _showAddGoalDialog() async {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Tambah Target Tabungan', style: AppTypography.h3),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelarasTextField(
                label: 'Nama Target Tabungan',
                controller: _titleController,
                hint: 'Contoh: Dana Darurat, HP Baru, Liburan',
              ),
              const SizedBox(height: 12),
              SelarasTextField(
                label: 'Target Nominal (Rp)',
                controller: _targetController,
                keyboardType: TextInputType.number,
                hint: 'Contoh: 5000000',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = _titleController.text.trim();
                final target = double.tryParse(_targetController.text) ?? 0;
                if (title.isNotEmpty && target > 0) {
                  final repo = SavingsRepository(Supabase.instance.client);
                  await repo.addSavingsGoal(
                    title: title,
                    targetAmount: target,
                    targetDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  ref.invalidate(savingsGoalsProvider);
                  _titleController.clear();
                  _targetController.clear();
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDepositDialog(SavingsGoal goal) async {
    final depositController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Setor Tabungan: ${goal.title}', style: AppTypography.h4),
          content: SelarasTextField(
            label: 'Nominal Setoran (Rp)',
            controller: depositController,
            keyboardType: TextInputType.number,
            hint: 'Contoh: 100000',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(depositController.text) ?? 0;
                if (amount > 0) {
                  final newTotal = goal.currentAmount + amount;
                  final repo = SavingsRepository(Supabase.instance.client);
                  await repo.addDeposit(
                    goalId: goal.id,
                    depositAmount: amount,
                    newTotalAmount: newTotal,
                  );
                  ref.invalidate(savingsGoalsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Setor Sekarang'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncGoals = ref.watch(savingsGoalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Manajemen Target Tabungan', style: AppTypography.h3),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () => ref.invalidate(savingsGoalsProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddGoalDialog,
        backgroundColor: AppColors.teal,
        icon: const Icon(Icons.add_rounded),
        label: Text('Tambah Target', style: AppTypography.buttonSmall),
      ),
      body: asyncGoals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Terjadi kesalahan: $err')),
        data: (goals) {
          if (goals.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.savings_rounded, size: 64, color: AppColors.teal),
                    const SizedBox(height: 16),
                    Text('Belum ada Target Tabungan', style: AppTypography.h3),
                    const SizedBox(height: 8),
                    Text(
                      'Buat target tabungan seperti Dana Darurat atau Liburan untuk memotivasi menyisihkan uang.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _showAddGoalDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Buat Target Baru'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            itemCount: goals.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (ctx, i) {
              final goal = goals[i];
              final percent = (goal.progressPercentage * 100).round();

              return SelarasCard(
                accentColor: AppColors.teal,
                accentLabel: 'TARGET TABUNGAN',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(goal.title, style: AppTypography.h3),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.tealLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$percent% Terkumpul',
                            style: AppTypography.caption.copyWith(color: AppColors.teal, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Terkumpul', style: AppTypography.caption),
                            const SizedBox(height: 2),
                            Text(
                              AppUtils.formatRupiah(goal.currentAmount),
                              style: AppTypography.ledgerMedium.copyWith(color: AppColors.teal),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Target Total', style: AppTypography.caption),
                            const SizedBox(height: 2),
                            Text(
                              AppUtils.formatRupiah(goal.targetAmount),
                              style: AppTypography.ledgerSmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: goal.progressPercentage,
                        backgroundColor: AppColors.tealLight,
                        color: AppColors.teal,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () => _showDepositDialog(goal),
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        label: const Text('+ Setor Tabungan'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.teal,
                          side: const BorderSide(color: AppColors.teal),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
