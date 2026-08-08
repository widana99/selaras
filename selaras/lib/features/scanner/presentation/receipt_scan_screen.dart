import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../core/services/receipt_ocr_service.dart';
import '../../finance/data/finance_repository.dart';
import '../../finance/models/transaction.dart';

class ReceiptScanScreen extends ConsumerStatefulWidget {
  const ReceiptScanScreen({super.key});

  @override
  ConsumerState<ReceiptScanScreen> createState() => _ReceiptScanScreenState();
}

class _ReceiptScanScreenState extends ConsumerState<ReceiptScanScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  bool _isProcessing = false;
  ScannedReceiptData? _scannedResult;
  String? _rawOcrText;
  File? _selectedImage;

  final TextEditingController _merchantController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  String _selectedCategory = 'Kebutuhan Pokok';

  Future<void> _pickAndProcessImage(ImageSource source) async {
    // Check permission if picking from camera
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        if (status.isPermanentlyDenied) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Izin kamera ditolak permanen. Buka pengaturan HP untuk mengaktifkan izin.',
              ),
              action: SnackBarAction(
                label: 'Pengaturan',
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Izin kamera diperlukan untuk mengambil foto struk.',
              ),
            ),
          );
        }
        return;
      }
    }

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (image == null) return;

      setState(() {
        _isProcessing = true;
        _scannedResult = null;
        _rawOcrText = null;
        _selectedImage = File(image.path);
      });

      // ═══ REAL OCR using Google ML Kit (Latin Script) ═══
      final inputImage = InputImage.fromFilePath(image.path);
      final recognizedText = await _textRecognizer.processImage(inputImage);

      final extractedText = recognizedText.text;
      debugPrint('══════ OCR RAW TEXT ══════');
      debugPrint(extractedText);
      debugPrint('═════════════════════════');

      if (extractedText.trim().isEmpty) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Tidak ada teks terdeteksi dari gambar. Coba foto yang lebih terang & jelas.',
              ),
            ),
          );
        }
        return;
      }

      // Feed OCR text to parser
      final result = ReceiptOcrService.parseReceiptText(extractedText);

      if (mounted) {
        setState(() {
          _rawOcrText = extractedText;
          _scannedResult = result;
          _merchantController.text = result.merchantName;
          _amountController.text = result.totalAmount.round().toString();
          _selectedCategory = result.suggestedCategory;
          _isProcessing = false;
        });
      }
    } catch (e) {
      debugPrint('OCR Error: $e');
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error OCR: $e')));
      }
    }
  }

  void _resetScan() {
    setState(() {
      _scannedResult = null;
      _rawOcrText = null;
      _selectedImage = null;
      _merchantController.clear();
      _amountController.clear();
    });
  }

  void _simulateDemoReceipt() {
    setState(() => _isProcessing = true);
    Future.delayed(const Duration(milliseconds: 800), () {
      final sampleRaw = '''
INDOMARET KEMANG INDAH
JL. KEMANG RAYA NO 45
TELP 021-5551234
--------------------------------
Nasi Goreng Instant    Rp 15.000
Air Mineral 600ml      Rp  4.500
Susu UHT Cokelat 250ml Rp  7.500
Chitato Keju 68g       Rp 11.500
--------------------------------
TOTAL                  Rp 38.500
CASH                   Rp 50.000
KEMBALI                Rp 11.500
''';
      final result = ReceiptOcrService.parseReceiptText(sampleRaw);
      setState(() {
        _rawOcrText = sampleRaw;
        _scannedResult = result;
        _merchantController.text = result.merchantName;
        _amountController.text = result.totalAmount.round().toString();
        _selectedCategory = result.suggestedCategory;
        _isProcessing = false;
        _selectedImage = null;
      });
    });
  }

  Future<void> _saveTransaction() async {
    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal yang valid')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id ?? '';

      // Save OCR audit log to receipts_scan_log table
      try {
        await Supabase.instance.client.from('receipts_scan_log').insert({
          'user_id': userId,
          'merchant_name': _merchantController.text,
          'total_amount': amount,
          'raw_ocr_text': _rawOcrText ?? '',
          'items':
              _scannedResult?.items
                  .map((i) => {'name': i.name, 'price': i.price})
                  .toList() ??
              [],
        });
      } catch (logErr) {
        debugPrint('Receipt scan log error: $logErr');
      }

      final repo = FinanceRepository(Supabase.instance.client);
      await repo.addTransaction(
        Transaction(
          userId: userId,
          type: 'expense',
          amount: amount,
          description: 'Scan Struk: ${_merchantController.text}',
          transactionDate: DateTime.now(),
        ),
      );
      ref.invalidate(transactionsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaksi hasil scan struk berhasil disimpan! 🎉'),
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  void dispose() {
    _textRecognizer.close();
    _merchantController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Scan Struk Belanja (OCR)', style: AppTypography.h3),
        actions: [
          if (_scannedResult != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Reset / Scan Struk Lain',
              onPressed: _resetScan,
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Instructions Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.tealLight,
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                border: Border.all(
                  color: AppColors.teal.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.document_scanner_rounded,
                    color: AppColors.teal,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Foto struk belanja dari kamera atau galeri. ML Kit akan membaca teks secara otomatis dan mengekstrak nominal & merchant.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.teal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ═══ IMAGE PICKER BUTTONS ═══
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing
                        ? null
                        : () => _pickAndProcessImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Kamera'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isProcessing
                        ? null
                        : () => _pickAndProcessImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Galeri'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: AppColors.teal,
                      side: const BorderSide(color: AppColors.teal),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Demo Shortcut Button
            TextButton.icon(
              onPressed: _isProcessing ? null : _simulateDemoReceipt,
              icon: const Icon(
                Icons.auto_fix_high_rounded,
                color: AppColors.ochre,
              ),
              label: Text(
                'Gunakan Demo Struk Indomaret',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.ochre,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ═══ PROCESSING INDICATOR ═══
            if (_isProcessing)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Membaca teks struk dengan ML Kit OCR...'),
                    ],
                  ),
                ),
              ),

            // ═══ SELECTED IMAGE PREVIEW ═══
            if (!_isProcessing && _selectedImage != null) ...[
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  border: Border.all(color: AppColors.divider),
                ),
                clipBehavior: Clip.hardEdge,
                child: Image.file(
                  _selectedImage!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ═══ RAW OCR TEXT PREVIEW ═══
            if (!_isProcessing && _rawOcrText != null) ...[
              ExpansionTile(
                initiallyExpanded: false,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  side: const BorderSide(color: AppColors.divider),
                ),
                title: Row(
                  children: [
                    const Icon(
                      Icons.text_snippet_rounded,
                      size: 18,
                      color: AppColors.inkLight,
                    ),
                    const SizedBox(width: 8),
                    Text('Teks Hasil OCR (Raw)', style: AppTypography.bodyBold),
                  ],
                ),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _rawOcrText!,
                      style: AppTypography.bodySmall.copyWith(
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // ═══ OCR RESULT CONFIRMATION CARD ═══
            if (!_isProcessing && _scannedResult != null) ...[
              SelarasCard(
                accentColor: AppColors.teal,
                accentLabel: 'KONFIRMASI HASIL OCR STRUK',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelarasTextField(
                      label: 'Nama Merchant / Toko',
                      controller: _merchantController,
                      prefixIcon: Icons.storefront_rounded,
                    ),
                    const SizedBox(height: 14),

                    SelarasTextField(
                      label: 'Total Nominal Belanja (Rp)',
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.payments_rounded,
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Kategori Transaksi (Otomatis):',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardRadius,
                        ),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.category_rounded,
                            color: AppColors.teal,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _selectedCategory,
                            style: AppTypography.bodyBold.copyWith(
                              color: AppColors.teal,
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.success,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 10),

                    Text(
                      'Daftar Item Terdeteksi:',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 8),
                    ..._scannedResult!.items.map((item) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                style: AppTypography.bodySmall,
                              ),
                            ),
                            Text(
                              AppUtils.formatRupiah(item.price),
                              style: AppTypography.ledgerSmall,
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _resetScan,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Reset'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.inkLight,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isProcessing ? null : _saveTransaction,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.teal,
                              minimumSize: const Size.fromHeight(44),
                            ),
                            child: _isProcessing
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Simpan ke Catatan Transaksi'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
}
