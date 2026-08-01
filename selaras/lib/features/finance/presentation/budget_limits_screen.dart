import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/budget_repository.dart';
import '../data/finance_repository.dart';

class BudgetLimitsScreen extends ConsumerStatefulWidget {
  const BudgetLimitsScreen({super.key});

  @override
  ConsumerState<BudgetLimitsScreen> createState() => _BudgetLimitsScreenState();
}

class _BudgetLimitsScreenState extends ConsumerState<BudgetLimitsScreen> {
  final List<String> _categories = [
    'Kebutuhan Pokok',
    'Makanan & Minuman',
    'Transportasi',
    'Hiburan',
    'Tagihan & Utilitas',
  ];

  Future<void> _showSetBudgetDialog(String category, double currentLimit) async {
    final limitController = TextEditingController(
      text: currentLimit > 0 ? currentLimit.round().toString() : '',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Batas Anggaran: $category', style: AppTypography.h4),
          content: SelarasTextField(
            label: 'Batas Anggaran Bulanan (Rp)',
            controller: limitController,
            keyboardType: TextInputType.number,
            hint: 'Contoh: 1500000',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final limit = double.tryParse(limitController.text) ?? 0;
                if (limit > 0) {
                  final repo = BudgetRepository(Supabase.instance.client);
                  await repo.setBudget(category: category, monthlyLimit: limit);
                  ref.invalidate(categoryBudgetsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Simpan Limit'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncBudgets = ref.watch(categoryBudgetsProvider);
    final asyncTransactions = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Batas Anggaran per Kategori', style: AppTypography.h3),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () {
              ref.invalidate(categoryBudgetsProvider);
              ref.invalidate(transactionsProvider);
            },
          ),
        ],
      ),
      body: asyncBudgets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Terjadi kesalahan: $err')),
        data: (budgets) {
          final transactions = asyncTransactions.value ?? [];

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (ctx, i) {
              final cat = _categories[i];
              final budgetObj = budgets.firstWhere(
                (b) => b.category == cat,
                orElse: () => CategoryBudget(id: '', userId: '', category: cat, monthlyLimit: 0),
              );

              final spent = transactions
                  .where((t) => t.type == 'expense' && t.category?.name == cat)
                  .fold(0.0, (sum, t) => sum + t.amount);

              final limit = budgetObj.monthlyLimit;
              final isSet = limit > 0;
              final progress = isSet ? (spent / limit).clamp(0.0, 1.0) : 0.0;
              final isOver = isSet && spent > limit;
              final isNear = isSet && spent >= limit * 0.8 && !isOver;

              final Color accentColor = isOver
                  ? AppColors.brick
                  : isNear
                      ? AppColors.ochre
                      : AppColors.teal;

              return SelarasCard(
                accentColor: accentColor,
                accentLabel: cat.toUpperCase(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(cat, style: AppTypography.h3),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, color: AppColors.inkLight),
                          onPressed: () => _showSetBudgetDialog(cat, limit),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Terpakai Bulan Ini', style: AppTypography.caption),
                            const SizedBox(height: 2),
                            Text(
                              AppUtils.formatRupiah(spent),
                              style: AppTypography.ledgerMedium.copyWith(color: accentColor),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Limit Anggaran', style: AppTypography.caption),
                            const SizedBox(height: 2),
                            Text(
                              isSet ? AppUtils.formatRupiah(limit) : 'Belum diatur',
                              style: AppTypography.ledgerSmall.copyWith(
                                color: isSet ? AppColors.ink : AppColors.inkLight,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (isSet) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: accentColor.withValues(alpha: 0.15),
                          color: accentColor,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 8),

                      if (isOver)
                        Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: AppColors.brick, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Peringatan: Pengeluaran melampaui limit!',
                              style: AppTypography.caption.copyWith(color: AppColors.brick, fontWeight: FontWeight.bold),
                            ),
                          ],
                        )
                      else if (isNear)
                        Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, color: AppColors.ochre, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Mendekati limit anggaran (>80%)',
                              style: AppTypography.caption.copyWith(color: AppColors.ochre),
                            ),
                          ],
                        ),
                    ] else
                      OutlinedButton(
                        onPressed: () => _showSetBudgetDialog(cat, limit),
                        child: const Text('Atur Limit Anggaran'),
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
