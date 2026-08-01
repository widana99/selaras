import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/reminders_repository.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final TextEditingController _supplementNameController = TextEditingController();
  final TextEditingController _supplementDosageController = TextEditingController();
  final TextEditingController _billTitleController = TextEditingController();
  final TextEditingController _billAmountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Future<void> _showAddSupplementDialog() async {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Tambah Jadwal Vitamin', style: AppTypography.h3),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelarasTextField(
                label: 'Nama Vitamin / Suplemen',
                controller: _supplementNameController,
                hint: 'Contoh: Multivitamin, Vitamin C, Omega-3',
              ),
              const SizedBox(height: 12),
              SelarasTextField(
                label: 'Dosis & Aturan',
                controller: _supplementDosageController,
                hint: 'Contoh: 1 Tablet Setelah Makan',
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
                final name = _supplementNameController.text.trim();
                final dosage = _supplementDosageController.text.trim();
                if (name.isNotEmpty) {
                  final repo = RemindersRepository(Supabase.instance.client);
                  await repo.addSupplement(
                    name: name,
                    dosage: dosage.isEmpty ? '1 Tablet' : dosage,
                    scheduleTime: '08:00 WIB',
                  );
                  ref.invalidate(supplementsProvider);
                  _supplementNameController.clear();
                  _supplementDosageController.clear();
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.dustyBlue),
              child: const Text('Simpan Jadwal'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddBillDialog() async {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Tambah Pengingat Tagihan', style: AppTypography.h3),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelarasTextField(
                label: 'Nama Tagihan',
                controller: _billTitleController,
                hint: 'Contoh: Listrik PLN, Internet Indihome, Kos',
              ),
              const SizedBox(height: 12),
              SelarasTextField(
                label: 'Estimasi Nominal (Rp)',
                controller: _billAmountController,
                keyboardType: TextInputType.number,
                hint: 'Contoh: 350000',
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
                final title = _billTitleController.text.trim();
                final amount = double.tryParse(_billAmountController.text) ?? 0;
                if (title.isNotEmpty && amount > 0) {
                  final repo = RemindersRepository(Supabase.instance.client);
                  await repo.addBillReminder(
                    title: title,
                    amount: amount,
                    dueDate: DateTime.now().add(const Duration(days: 7)),
                  );
                  ref.invalidate(billRemindersProvider);
                  _billTitleController.clear();
                  _billAmountController.clear();
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Simpan Tagihan'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncSupplements = ref.watch(supplementsProvider);
    final asyncBills = ref.watch(billRemindersProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Pengingat Vitamin & Tagihan', style: AppTypography.h3),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.ink,
          indicatorColor: AppColors.teal,
          tabs: const [
            Tab(text: '💊 Vitamin & Suplemen'),
            Tab(text: '🧾 Tagihan Rutin'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Vitamin List
          asyncSupplements.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (supplements) {
              return Scaffold(
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: _showAddSupplementDialog,
                  backgroundColor: AppColors.dustyBlue,
                  icon: const Icon(Icons.add_rounded),
                  label: Text('Tambah Vitamin', style: AppTypography.buttonSmall),
                ),
                body: supplements.isEmpty
                    ? Center(
                        child: Text('Belum ada jadwal vitamin tercatat.', style: AppTypography.bodyMedium),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.screenPadding),
                        itemCount: supplements.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, i) {
                          final item = supplements[i];
                          return SelarasCard(
                            accentColor: AppColors.dustyBlue,
                            accentLabel: item.scheduleTime,
                            child: Row(
                              children: [
                                const Icon(Icons.medication_rounded, color: AppColors.dustyBlue, size: 32),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.name, style: AppTypography.h4),
                                      const SizedBox(height: 2),
                                      Text(item.dosage, style: AppTypography.caption),
                                    ],
                                  ),
                                ),
                                Checkbox(
                                  value: item.isTakenToday,
                                  activeColor: AppColors.dustyBlue,
                                  onChanged: (_) async {
                                    final repo = RemindersRepository(Supabase.instance.client);
                                    await repo.toggleSupplementTaken(item.id, item.isTakenToday);
                                    ref.invalidate(supplementsProvider);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              );
            },
          ),

          // Tab 2: Bill Reminders
          asyncBills.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (bills) {
              return Scaffold(
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: _showAddBillDialog,
                  backgroundColor: AppColors.teal,
                  icon: const Icon(Icons.add_rounded),
                  label: Text('Tambah Tagihan', style: AppTypography.buttonSmall),
                ),
                body: bills.isEmpty
                    ? Center(
                        child: Text('Belum ada pengingat tagihan tercatat.', style: AppTypography.bodyMedium),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.screenPadding),
                        itemCount: bills.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (ctx, i) {
                          final bill = bills[i];
                          final dueStr = DateFormat('d MMMM yyyy', 'id_ID').format(bill.dueDate);

                          return SelarasCard(
                            accentColor: bill.isPaid ? AppColors.teal : AppColors.brick,
                            accentLabel: bill.isPaid ? 'LUNAS' : 'JATUH TEMPO: $dueStr',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.receipt_long_rounded,
                                  color: bill.isPaid ? AppColors.teal : AppColors.brick,
                                  size: 32,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(bill.title, style: AppTypography.h4),
                                      const SizedBox(height: 2),
                                      Text(
                                        AppUtils.formatRupiah(bill.amount),
                                        style: AppTypography.ledgerSmall.copyWith(
                                          color: bill.isPaid ? AppColors.teal : AppColors.brick,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: bill.isPaid,
                                  activeThumbColor: AppColors.teal,
                                  onChanged: (_) async {
                                    final repo = RemindersRepository(Supabase.instance.client);
                                    await repo.toggleBillPaid(bill.id, bill.isPaid);
                                    ref.invalidate(billRemindersProvider);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              );
            },
          ),
        ],
      ),
    );
  }
}
