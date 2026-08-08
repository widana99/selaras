import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/data/akg_data.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';

import '../../profile/data/profile_repository.dart';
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

  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _supplementNameController.dispose();
    _supplementDosageController.dispose();
    _billTitleController.dispose();
    _billAmountController.dispose();
    super.dispose();
  }

  Future<void> _showAddSupplementDialog() async {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Jam Minum:', style: AppTypography.caption),
                    subtitle: Text(
                      _selectedTime.format(context),
                      style: AppTypography.h4.copyWith(color: AppColors.dustyBlue),
                    ),
                    trailing: const Icon(Icons.access_time_rounded, color: AppColors.dustyBlue),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _selectedTime,
                      );
                      if (picked != null) {
                        setDialogState(() => _selectedTime = picked);
                      }
                    },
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
                    final formattedTime = _selectedTime.format(context);
                    final nav = Navigator.of(ctx);
                    final messenger = ScaffoldMessenger.of(context);

                    if (name.isNotEmpty) {
                      final repo = RemindersRepository(Supabase.instance.client);
                      final timeStr = '$formattedTime WIB';
                      await repo.addSupplement(
                        name: name,
                        dosage: dosage.isEmpty ? '1 Tablet' : dosage,
                        scheduleTime: timeStr,
                      );

                      // Schedule Local Notification
                      final notificationId = name.hashCode.abs();
                      await NotificationService.instance.scheduleDailyVitaminReminder(
                        id: notificationId,
                        supplementName: name,
                        dosage: dosage.isEmpty ? '1 Tablet' : dosage,
                        time: _selectedTime,
                      );

                      ref.invalidate(supplementsProvider);
                      _supplementNameController.clear();
                      _supplementDosageController.clear();
                      nav.pop();

                      messenger.showSnackBar(
                        SnackBar(content: Text('Jadwal $name berhasil ditambahkan & notifikasi diaktifkan! 🔔')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.dustyBlue),
                  child: const Text('Simpan Jadwal'),
                ),
              ],
            );
          },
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
                final nav = Navigator.of(ctx);
                final messenger = ScaffoldMessenger.of(context);
                if (title.isNotEmpty && amount > 0) {
                  final repo = RemindersRepository(Supabase.instance.client);
                  final dueDate = DateTime.now().add(const Duration(days: 7));

                  await repo.addBillReminder(
                    title: title,
                    amount: amount,
                    dueDate: dueDate,
                  );

                  // Schedule Local Notification
                  final notificationId = title.hashCode.abs();
                  await NotificationService.instance.scheduleBillReminder(
                    id: notificationId,
                    billTitle: title,
                    amount: amount,
                    dueDate: dueDate,
                  );

                  ref.invalidate(billRemindersProvider);
                  _billTitleController.clear();
                  _billAmountController.clear();
                  nav.pop();

                  messenger.showSnackBar(
                    SnackBar(content: Text('Tagihan $title berhasil ditambahkan & pengingat diaktifkan! 💸')),
                  );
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
    final asyncProfile = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Pengingat & Referensi AKG', style: AppTypography.h3),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.ink,
          indicatorColor: AppColors.dustyBlue,
          tabs: const [
            Tab(text: 'Vitamin & Obat'),
            Tab(text: 'Tagihan Rutin'),
            Tab(text: 'AKG Vitamin'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ═══ TAB 1: VITAMIN & SUPLEMEN ═══
          asyncSupplements.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Terjadi kesalahan: $err')),
            data: (supplements) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _showAddSupplementDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah Jadwal Vitamin / Obat'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.dustyBlue,
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (supplements.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: [
                              const Icon(Icons.medication_outlined, size: 48, color: AppColors.inkLighter),
                              const SizedBox(height: 12),
                              Text('Belum ada jadwal vitamin', style: AppTypography.bodyBold),
                              Text('Klik tombol di atas untuk menambah jadwal', style: AppTypography.caption),
                            ],
                          ),
                        ),
                      )
                    else
                      ...supplements.map((sup) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SelarasCard(
                            accentColor: AppColors.dustyBlue,
                            child: Row(
                              children: [
                                Checkbox(
                                  value: sup.isTakenToday,
                                  onChanged: (val) async {
                                    final repo = RemindersRepository(Supabase.instance.client);
                                    await repo.toggleSupplementTaken(sup.id, val ?? false);
                                    ref.invalidate(supplementsProvider);
                                  },
                                  activeColor: AppColors.dustyBlue,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sup.name,
                                        style: AppTypography.bodyBold.copyWith(
                                          decoration: sup.isTakenToday ? TextDecoration.lineThrough : null,
                                        ),
                                      ),
                                      Text('${sup.dosage} • ${sup.scheduleTime}', style: AppTypography.caption),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.brick, size: 20),
                                  onPressed: () async {
                                    final repo = RemindersRepository(Supabase.instance.client);
                                    await repo.deleteSupplement(sup.id);
                                    await NotificationService.instance.cancelNotification(sup.name.hashCode.abs());
                                    ref.invalidate(supplementsProvider);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              );
            },
          ),

          // ═══ TAB 2: TAGIHAN RUTIN ═══
          asyncBills.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Terjadi kesalahan: $err')),
            data: (bills) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _showAddBillDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Tambah Pengingat Tagihan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        minimumSize: const Size.fromHeight(44),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (bills.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: [
                              const Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.inkLighter),
                              const SizedBox(height: 12),
                              Text('Belum ada pengingat tagihan', style: AppTypography.bodyBold),
                              Text('Klik tombol di atas untuk menambah tagihan', style: AppTypography.caption),
                            ],
                          ),
                        ),
                      )
                    else
                      ...bills.map((bill) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: SelarasCard(
                            accentColor: bill.isPaid ? AppColors.success : AppColors.teal,
                            child: Row(
                              children: [
                                Checkbox(
                                  value: bill.isPaid,
                                  onChanged: (val) async {
                                    final repo = RemindersRepository(Supabase.instance.client);
                                    await repo.toggleBillPaid(bill.id, val ?? false);
                                    ref.invalidate(billRemindersProvider);
                                  },
                                  activeColor: AppColors.teal,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        bill.title,
                                        style: AppTypography.bodyBold.copyWith(
                                          decoration: bill.isPaid ? TextDecoration.lineThrough : null,
                                        ),
                                      ),
                                      Text(
                                        'Jatuh tempo: ${DateFormat('d MMMM yyyy', 'id_ID').format(bill.dueDate)}',
                                        style: AppTypography.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  AppUtils.formatRupiah(bill.amount),
                                  style: AppTypography.ledgerSmall.copyWith(color: AppColors.teal),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.brick, size: 20),
                                  onPressed: () async {
                                    final repo = RemindersRepository(Supabase.instance.client);
                                    await repo.deleteBillReminder(bill.id);
                                    await NotificationService.instance.cancelNotification(bill.title.hashCode.abs());
                                    ref.invalidate(billRemindersProvider);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              );
            },
          ),

          // ═══ TAB 3: REFERENSI AKG VITAMIN ═══
          asyncProfile.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Center(child: Text('Gagal memuat profil')),
            data: (profile) {
              final age = profile?.age ?? 25;
              final gender = profile?.gender ?? 'male';
              final akgItems = AKGData.getAKGForUser(age: age, gender: gender);

              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.dustyBlueLight,
                        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                        border: Border.all(color: AppColors.dustyBlue.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.verified_rounded, color: AppColors.dustyBlue, size: 24),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Referensi Angka Kecukupan Gizi (AKG Kemenkes RI) yang disesuaikan untuk usia $age tahun (${gender == 'male' ? 'Laki-laki' : 'Perempuan'}).',
                              style: AppTypography.bodySmall.copyWith(color: AppColors.dustyBlue),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...akgItems.map((akg) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(akg.nutrient, style: AppTypography.bodyBold),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.dustyBlueLight,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${akg.dailyRequirement} ${akg.unit} / hari',
                                    style: AppTypography.ledgerSmall.copyWith(color: AppColors.dustyBlue),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Fungsi: ${akg.healthFunction}', style: AppTypography.bodySmall),
                            const SizedBox(height: 4),
                            Text('Sumber Utama: ${akg.primarySource}', style: AppTypography.caption),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 40),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
