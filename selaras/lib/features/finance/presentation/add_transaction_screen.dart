import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../data/finance_repository.dart';
import '../models/transaction.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _type = 'expense';
  DateTime _selectedDate = DateTime.now();
  String _selectedCategory = 'Makanan';

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Makanan', 'icon': Icons.restaurant_rounded, 'type': 'expense'},
    {'name': 'Transportasi', 'icon': Icons.directions_car_rounded, 'type': 'expense'},
    {'name': 'Belanja', 'icon': Icons.shopping_bag_rounded, 'type': 'expense'},
    {'name': 'Hiburan', 'icon': Icons.sports_esports_rounded, 'type': 'expense'},
    {'name': 'Tagihan', 'icon': Icons.receipt_rounded, 'type': 'expense'},
    {'name': 'Kesehatan', 'icon': Icons.medical_services_rounded, 'type': 'expense'},
    {'name': 'Gaji', 'icon': Icons.payments_rounded, 'type': 'income'},
    {'name': 'Bonus', 'icon': Icons.card_giftcard_rounded, 'type': 'income'},
    {'name': 'Lainnya', 'icon': Icons.more_horiz_rounded, 'type': 'both'},
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  bool _isSaving = false;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final amount = double.tryParse(_amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;

    final newTransaction = Transaction(
      userId: '',
      amount: amount,
      type: _type,
      description: _descriptionController.text.trim().isEmpty
          ? _selectedCategory
          : _descriptionController.text.trim(),
      transactionDate: _selectedDate,
    );

    try {
      final repo = FinanceRepository(Supabase.instance.client);
      final saved = await repo.addTransaction(newTransaction);
      if (!mounted) return;
      context.pop(saved ?? newTransaction);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan transaksi: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredCategories = _categories
        .where((c) => c['type'] == _type || c['type'] == 'both')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Tambah Transaksi', style: AppTypography.h3),
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          maxWidth: 600,
          child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Type Selector (Pengeluaran vs Pemasukan)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _type = 'expense'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _type == 'expense'
                                ? AppColors.brick
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.inputRadius - 1),
                          ),
                          child: Center(
                            child: Text(
                              'Pengeluaran',
                              style: AppTypography.bodyBold.copyWith(
                                color: _type == 'expense'
                                    ? Colors.white
                                    : AppColors.inkLight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _type = 'income'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _type == 'income'
                                ? AppColors.teal
                                : Colors.transparent,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.inputRadius - 1),
                          ),
                          child: Center(
                            child: Text(
                              'Pemasukan',
                              style: AppTypography.bodyBold.copyWith(
                                color: _type == 'income'
                                    ? Colors.white
                                    : AppColors.inkLight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Nominal Input
              SelarasTextField(
                controller: _amountController,
                label: 'Nominal Transaksi',
                hint: '0',
                prefixText: 'Rp ',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Nominal wajib diisi';
                  if (double.tryParse(v) == null || double.parse(v) <= 0) {
                    return 'Nominal harus lebih dari 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Description Input
              SelarasTextField(
                controller: _descriptionController,
                label: 'Catatan / Deskripsi',
                hint: 'misal: Makan Siang Nasi Ayam',
                prefixIcon: Icons.edit_note_rounded,
              ),
              const SizedBox(height: 20),

              // Category Selector
              Text('Kategori', style: AppTypography.bodyBold),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: filteredCategories.map((cat) {
                  final isSelected = _selectedCategory == cat['name'];

                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat['name'] as String),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.teal : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? AppColors.teal : AppColors.divider,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            cat['icon'] as IconData,
                            size: 16,
                            color: isSelected ? Colors.white : AppColors.inkLight,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            cat['name'] as String,
                            style: AppTypography.bodySmall.copyWith(
                              color: isSelected ? Colors.white : AppColors.ink,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Date Picker Field
              Text('Tanggal', style: AppTypography.bodyBold),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _selectedDate = picked);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.inputPaddingV),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppSpacing.inputRadius),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 20, color: AppColors.inkLight),
                      const SizedBox(width: 12),
                      Text(
                        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate),
                        style: AppTypography.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Save Button
              ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _type == 'expense' ? AppColors.brick : AppColors.teal,
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Simpan Transaksi'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}
