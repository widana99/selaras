import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../data/finance_repository.dart';
import '../models/transaction.dart';

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  @override
  Widget build(BuildContext context) {
    final asyncTransactions = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Modul Keuangan', style: AppTypography.h3),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () => ref.invalidate(transactionsProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await context.push<Transaction>('/finance/add');
          if (result != null) {
            ref.invalidate(transactionsProvider);
          }
        },
        backgroundColor: AppColors.teal,
        tooltip: 'Tambah Transaksi',
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
      body: asyncTransactions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Terjadi kesalahan: $err', textAlign: TextAlign.center),
          ),
        ),
        data: (transactions) {
          final totalIncome = transactions
              .where((t) => t.type == 'income')
              .fold(0.0, (sum, t) => sum + t.amount);
          final totalExpense = transactions
              .where((t) => t.type == 'expense')
              .fold(0.0, (sum, t) => sum + t.amount);
          final balance = totalIncome - totalExpense;

          // Anomaly Detection: find transactions > 2x average expense
          final expenseTransactions = transactions.where((t) => t.type == 'expense').toList();
          final double avgExpense = expenseTransactions.isNotEmpty
              ? totalExpense / expenseTransactions.length
              : 0;
          final anomalousTx = expenseTransactions.where((t) => t.amount > (avgExpense * 2.2) && t.amount > 100000).toList();

          return SingleChildScrollView(
            child: ResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Monthly Summary Card
                  SelarasCard(
                    accentColor: AppColors.teal,
                    accentLabel: 'RINGKASAN KEUANGAN SAYA',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Saldo Bersih', style: AppTypography.caption),
                        const SizedBox(height: 4),
                        Text(
                          AppUtils.formatRupiah(balance),
                          style: AppTypography.ledgerLarge.copyWith(
                            color: balance >= 0 ? AppColors.teal : AppColors.brick,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.tealLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.arrow_downward_rounded,
                                            color: AppColors.income, size: 16),
                                        const SizedBox(width: 4),
                                        Text('Pemasukan', style: AppTypography.caption),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppUtils.formatRupiah(totalIncome),
                                      style: AppTypography.ledgerSmall.copyWith(
                                          color: AppColors.income),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.brickLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.arrow_upward_rounded,
                                            color: AppColors.expense, size: 16),
                                        const SizedBox(width: 4),
                                        Text('Pengeluaran', style: AppTypography.caption),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppUtils.formatRupiah(totalExpense),
                                      style: AppTypography.ledgerSmall.copyWith(
                                          color: AppColors.expense),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Auto-Sync Bank & E-Wallet Banner Button — Overflow Safe
                  ElevatedButton.icon(
                    onPressed: () => context.push('/finance/sync'),
                    icon: const Icon(Icons.sync_alt_rounded, size: 20),
                    label: const Text(
                      '⚡ Auto-Sync Notifikasi Bank & E-Wallet (BCA, Mandiri, GoPay, OVO)',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Action Buttons Row — Fitted & Overflow Safe
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => context.push('/scanner/receipt'),
                          icon: const Icon(Icons.document_scanner_rounded, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Scan Struk'),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.teal,
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/finance/savings'),
                          icon: const Icon(Icons.savings_rounded, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Tabungan'),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.teal,
                            side: const BorderSide(color: AppColors.teal),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/finance/budgets'),
                          icon: const Icon(Icons.pie_chart_outline_rounded, size: 18),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Budget'),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.teal,
                            side: const BorderSide(color: AppColors.teal),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 20),

                // Anomaly Detection Warning Banner
                if (anomalousTx.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.brickLight,
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      border: Border.all(color: AppColors.brick.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: AppColors.brick, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Deteksi Lonjakan Pengeluaran',
                                style: AppTypography.bodyBold.copyWith(color: AppColors.brick),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${anomalousTx.first.description ?? "Transaksi"} (${AppUtils.formatRupiah(anomalousTx.first.amount)}) jauh di atas rata-rata pengeluaranmu (${AppUtils.formatRupiah(avgExpense)}).',
                                style: AppTypography.caption.copyWith(color: AppColors.ink),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Cashflow Chart Section (fl_chart)
                SelarasCard(
                  accentColor: AppColors.teal,
                  accentLabel: 'GRAFIK CASHFLOW BULANAN',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Perbandingan Pemasukan vs Pengeluaran', style: AppTypography.caption),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 160,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: (totalIncome > totalExpense ? totalIncome : totalExpense) * 1.2 + 100000,
                            barTouchData: BarTouchData(enabled: false),
                            titlesData: FlTitlesData(
                              show: true,
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (val, meta) {
                                    switch (val.toInt()) {
                                      case 0:
                                        return Text('Pemasukan', style: AppTypography.caption);
                                      case 1:
                                        return Text('Pengeluaran', style: AppTypography.caption);
                                      default:
                                        return const Text('');
                                    }
                                  },
                                ),
                              ),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              BarChartGroupData(
                                x: 0,
                                barRods: [
                                  BarChartRodData(
                                    toY: totalIncome,
                                    color: AppColors.teal,
                                    width: 32,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ],
                              ),
                              BarChartGroupData(
                                x: 1,
                                barRods: [
                                  BarChartRodData(
                                    toY: totalExpense,
                                    color: AppColors.brick,
                                    width: 32,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Transactions Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Riwayat Transaksi', style: AppTypography.h4),
                    Text('${transactions.length} Entri',
                        style: AppTypography.caption),
                  ],
                ),
                const SizedBox(height: 12),

                // Transaction List
                if (transactions.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'Belum Ada Transaksi',
                    subtitle: 'Tekan + Transaksi untuk mencatatkan pemasukan/pengeluaran pertamamu.',
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: transactions.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = transactions[index];
                      final isIncome = item.type == 'income';

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isIncome
                                    ? AppColors.tealLight
                                    : AppColors.brickLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                isIncome
                                    ? Icons.add_circle_outline_rounded
                                    : Icons.remove_circle_outline_rounded,
                                color: isIncome
                                    ? AppColors.teal
                                    : AppColors.brick,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.description ?? 'Transaksi',
                                    style: AppTypography.bodyBold,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.category?.name ?? "Umum"} • ${AppUtils.formatDateShort(item.transactionDate)}',
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${isIncome ? "+" : "-"}${AppUtils.formatRupiah(item.amount)}',
                              style: AppTypography.ledgerMedium.copyWith(
                                color: isIncome ? AppColors.income : AppColors.expense,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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
