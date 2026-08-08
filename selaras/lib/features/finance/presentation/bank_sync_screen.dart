import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/services/auto_transaction_service.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/finance_repository.dart';
import '../models/transaction.dart';

class BankSyncScreen extends ConsumerStatefulWidget {
  const BankSyncScreen({super.key});

  @override
  ConsumerState<BankSyncScreen> createState() => _BankSyncScreenState();
}

class _BankSyncScreenState extends ConsumerState<BankSyncScreen> {
  final TextEditingController _notificationTextController = TextEditingController();
  ParsedBankNotification? _parsedResult;
  bool _isSaving = false;
  bool _isAutoSyncEnabled = true;

  final List<Map<String, String>> _connectedBanks = [
    {
      'name': 'BCA Mobile / m-BCA',
      'type': 'Bank Transfer & QRIS',
      'status': 'Terhubung (Active)',
      'color': '0xFF005CAA',
    },
    {
      'name': 'Livin by Mandiri',
      'type': 'Bank Transfer & QRIS',
      'status': 'Terhubung (Active)',
      'color': '0xFF003D79',
    },
    {
      'name': 'BRIMO (Bank BRI)',
      'type': 'Bank Transfer & QRIS',
      'status': 'Siap Sync',
      'color': '0xFF00529C',
    },
    {
      'name': 'GoPay / Gojek',
      'type': 'E-Wallet & GoFood',
      'status': 'Terhubung (Active)',
      'color': '0xFF00AA13',
    },
    {
      'name': 'OVO Wallet',
      'type': 'E-Wallet & Merchant',
      'status': 'Siap Sync',
      'color': '0xFF4C2A86',
    },
    {
      'name': 'ShopeePay',
      'type': 'E-Wallet & QRIS',
      'status': 'Siap Sync',
      'color': '0xFFEE4D2D',
    },
  ];

  @override
  void initState() {
    super.initState();
    // Default test simulation
    _notificationTextController.text =
        'm-BCA: Transfer keluar Rp 75.000 ke Indomaret Fresh. Ref 982181.';
    _parseCurrentText();
  }

  void _parseCurrentText() {
    if (_notificationTextController.text.trim().isNotEmpty) {
      setState(() {
        _parsedResult = AutoTransactionService.parseNotificationText(
          _notificationTextController.text,
        );
      });
    }
  }

  void _loadPreset(ParsedBankNotification preset) {
    setState(() {
      _notificationTextController.text = preset.rawNotificationText;
      _parsedResult = preset;
    });
  }

  Future<void> _saveParsedTransaction() async {
    if (_parsedResult == null) return;
    setState(() => _isSaving = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengguna belum terautentikasi.')),
        );
        return;
      }

      final transaction = Transaction(
        userId: user.id,
        amount: _parsedResult!.amount,
        type: _parsedResult!.type,
        description: '${_parsedResult!.bankName}: ${_parsedResult!.merchantOrSource}',
        transactionDate: DateTime.now(),
      );

      final repo = ref.read(financeRepositoryProvider);
      await repo.addTransaction(transaction);
      ref.invalidate(transactionsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Transaksi ${_parsedResult!.bankName} (${AppUtils.formatRupiah(_parsedResult!.amount)}) otomatis dicatat!',
          ),
          backgroundColor: AppColors.teal,
          duration: const Duration(seconds: 2),
        ),
      );

      context.pop(transaction);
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
    return Scaffold(
      appBar: AppBar(
        title: Text('Auto-Sync Bank & E-Wallet', style: AppTypography.h3),
        actions: [
          Switch(
            value: _isAutoSyncEnabled,
            activeThumbColor: AppColors.teal,
            onChanged: (val) {
              setState(() => _isAutoSyncEnabled = val);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    val
                        ? '🟢 Auto-Sync Notifikasi Bank Diaktifkan'
                        : '🔴 Auto-Sync Notifikasi Nonaktif',
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Hub Banner
            SelarasCard(
              accentColor: AppColors.teal,
              accentLabel: 'AKUN BANK & E-WALLET TERKONEKSI',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.sync_alt_rounded,
                          color: AppColors.teal,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Otomatisasi Input Transaksi Keuangan',
                              style: AppTypography.bodyBold,
                            ),
                            Text(
                              'Setiap ada transaksi masuk/keluar di m-Banking atau E-Wallet, Selaras akan mendeteksi dan mencatatnya otomatis.',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            Text('Daftar Bank & E-Wallet Tersetel:', style: AppTypography.bodyBold),
            const SizedBox(height: 10),

            // Grid of Connected Accounts
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _connectedBanks.length,
              itemBuilder: (context, index) {
                final bank = _connectedBanks[index];
                final isConnected = bank['status']!.contains('Terhubung');

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    border: Border.all(
                      color: isConnected
                          ? AppColors.teal.withValues(alpha: 0.4)
                          : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(int.parse(bank['color']!)).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Color(int.parse(bank['color']!)),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              bank['name']!,
                              style: AppTypography.caption.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              bank['status']!,
                              style: AppTypography.caption.copyWith(
                                fontSize: 10,
                                color: isConnected ? AppColors.teal : AppColors.inkLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 24),
            Text('Simulasi & Uji Parser Notifikasi Transaksi:', style: AppTypography.bodyBold),
            const SizedBox(height: 8),

            // Quick Preset Simulation Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AutoTransactionService.getPresetSimulations().map((preset) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: Icon(
                        preset.type == 'income'
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        size: 14,
                        color: preset.type == 'income' ? AppColors.teal : AppColors.brick,
                      ),
                      label: Text(
                        '${preset.bankName} (${AppUtils.formatRupiah(preset.amount)})',
                        style: AppTypography.caption,
                      ),
                      onPressed: () => _loadPreset(preset),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // Input / Paste Box
            TextField(
              controller: _notificationTextController,
              maxLines: 3,
              style: AppTypography.bodySmall,
              decoration: InputDecoration(
                hintText:
                    'Tempelkan (Paste) pesan SMS / Notifikasi dari BCA, Mandiri, BRI, GoPay, OVO di sini...',
                filled: true,
                fillColor: AppColors.cardBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
              ),
              onChanged: (_) => _parseCurrentText(),
            ),

            const SizedBox(height: 20),

            // Parsed Result Live Card
            if (_parsedResult != null) ...[
              SelarasCard(
                accentColor: _parsedResult!.type == 'income' ? AppColors.teal : AppColors.brick,
                accentLabel: 'HASIL DETEKSI NOTIFIKASI OTOMATIS',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.teal.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.verified_user_rounded,
                                color: AppColors.teal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _parsedResult!.bankName,
                                  style: AppTypography.bodyBold,
                                ),
                                Text(
                                  'Akurasi Parser: ${(_parsedResult!.confidenceScore * 100).round()}%',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _parsedResult!.type == 'income'
                                ? AppColors.teal.withValues(alpha: 0.15)
                                : AppColors.brick.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _parsedResult!.type == 'income' ? 'PEMASUKAN' : 'PENGELUARAN',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.bold,
                              color: _parsedResult!.type == 'income'
                                  ? AppColors.teal
                                  : AppColors.brick,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Amount Display
                    Text(
                      AppUtils.formatRupiah(_parsedResult!.amount),
                      style: AppTypography.h2.copyWith(
                        color: _parsedResult!.type == 'income'
                            ? AppColors.teal
                            : AppColors.brick,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Details Breakdown
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Merchant / Sumber:', style: AppTypography.caption),
                              Text(_parsedResult!.merchantOrSource, style: AppTypography.bodyBold),
                            ],
                          ),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Kategori Otomatis:', style: AppTypography.caption),
                              Text(_parsedResult!.suggestedCategory, style: AppTypography.bodyBold),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Confirm Save Button
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveParsedTransaction,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_rounded),
                      label: Text(
                        _isSaving
                            ? 'Menyimpan...'
                            : 'Konfirmasi & Auto-Input ke Catatan Keuangan',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Privacy & Security Disclosure Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dustyBlueLight,
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                border: Border.all(color: AppColors.dustyBlue.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.security_rounded, color: AppColors.dustyBlue, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jaminan Keamanan & Privasi Data 100%:',
                          style: AppTypography.bodyBold.copyWith(color: AppColors.dustyBlue),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Selaras tidak pernah meminta atau menyimpan PIN, Password, maupun kredensial M-Banking Anda. Pemrosesan parser notifikasi dilakukan secara aman di perangkat lokal pengguna.',
                          style: AppTypography.bodySmall.copyWith(color: AppColors.ink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
