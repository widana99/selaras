import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/app_utils.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../../core/services/open_food_facts_service.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../nutrition/models/food_models.dart';

class BarcodeScanScreen extends ConsumerStatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  ConsumerState<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends ConsumerState<BarcodeScanScreen> {
  final TextEditingController _barcodeController = TextEditingController();
  final MobileScannerController _scannerController = MobileScannerController();

  bool _isLoading = false;
  FoodItem? _scannedFood;
  String _selectedMealType = 'snack';
  bool _isSaving = false;
  bool _showCamera = false;
  bool _hasScanned = false; // prevent duplicate scans
  bool _isTorchOn = false;

  final Map<String, String> _indonesianBarcodePresets = {
    '8998866200018': 'Indomie Goreng Spesial',
    '8991001111162': 'Susu Ultra Milk Cokelat 250ml',
    '8992775211019': 'Teh Botol Sosro 450ml',
    '8992345000123': 'Chitato Keju 68g',
  };

  Future<void> _openCamera() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      setState(() {
        _showCamera = true;
        _hasScanned = false;
        _scannedFood = null;
      });
    } else if (status.isPermanentlyDenied) {
      if (!mounted) return;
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin kamera diperlukan untuk fitur scan barcode.'),
        ),
      );
    }
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    if (_hasScanned) return;
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
      final barcode = barcodes.first.rawValue!;
      setState(() {
        _hasScanned = true;
        _showCamera = false;
        _barcodeController.text = barcode;
      });
      _searchBarcode(barcode);
    }
  }

  Future<void> _searchBarcode(String barcode) async {
    if (barcode.trim().isEmpty) return;
    setState(() {
      _isLoading = true;
      _scannedFood = null;
    });

    final item = await OpenFoodFactsService.fetchByBarcode(barcode.trim());

    if (mounted) {
      setState(() {
        _isLoading = false;
        _scannedFood =
            item ??
            FoodItem(
              id: barcode,
              name:
                  _indonesianBarcodePresets[barcode] ??
                  'Produk Kemasan ($barcode)',
              category: 'Makanan Kemasan',
              caloriesPerServing: 380,
              proteinG: 7.5,
              carbsG: 54.0,
              fatG: 14.0,
              servingSizeDesc: '1 Kemasan',
            );
      });
    }
  }

  Future<void> _saveFoodLog() async {
    if (_scannedFood == null) return;
    setState(() => _isSaving = true);

    try {
      final repo = NutritionRepository(Supabase.instance.client);
      final userId = Supabase.instance.client.auth.currentUser?.id ?? '';
      await repo.addFoodLog(
        FoodLog(
          userId: userId,
          foodName: _scannedFood!.name,
          calories: _scannedFood!.caloriesPer100g,
          proteinG: _scannedFood!.proteinG,
          carbsG: _scannedFood!.carbsG,
          fatG: _scannedFood!.fatG,
          servingQty: 1,
          mealType: _selectedMealType,
          loggedAt: DateTime.now(),
        ),
      );

      ref.invalidate(todayFoodLogsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_scannedFood!.name} berhasil ditambahkan ke diary! 🍱',
          ),
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Scan Barcode Makanan', style: AppTypography.h3),
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.ochreLight,
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                border: Border.all(
                  color: AppColors.ochre.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppColors.ochre,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Arahkan kamera ke barcode produk kemasan, atau masukkan nomor barcode secara manual.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.ochre,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ═══ CAMERA SCANNER SECTION ═══
            if (_showCamera) ...[
              Container(
                height: 280,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  border: Border.all(color: AppColors.ochre, width: 2),
                ),
                clipBehavior: Clip.hardEdge,
                child: Stack(
                  children: [
                    MobileScanner(
                      controller: _scannerController,
                      onDetect: _onBarcodeDetected,
                    ),
                    // Overlay scan box
                    Center(
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.ochre, width: 2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    // Controls (Torch + Switch Camera + Close)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Row(
                        children: [
                          // Torch Toggle
                          GestureDetector(
                            onTap: () {
                              _scannerController.toggleTorch();
                              setState(() => _isTorchOn = !_isTorchOn);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isTorchOn ? Icons.flash_on : Icons.flash_off,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          // Switch Camera
                          GestureDetector(
                            onTap: () => _scannerController.switchCamera(),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.cameraswitch,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          // Close button
                          GestureDetector(
                            onTap: () => setState(() {
                              _showCamera = false;
                              _hasScanned = false;
                            }),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Arahkan barcode ke dalam kotak di atas',
                style: AppTypography.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
            ] else ...[
              // Camera open button with Permission Check
              ElevatedButton.icon(
                onPressed: _openCamera,
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Buka Kamera Scan Barcode'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.ochre,
                  minimumSize: const Size.fromHeight(48),
                  textStyle: AppTypography.buttonSmall,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ═══ MANUAL INPUT SECTION ═══
            const Divider(),
            const SizedBox(height: 12),
            Text('Atau masukkan barcode manual:', style: AppTypography.caption),
            const SizedBox(height: 8),

            SelarasTextField(
              label: 'Nomor Barcode Produk',
              controller: _barcodeController,
              hint: 'Contoh: 8998866200018',
              prefixIcon: Icons.dialpad_rounded,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _isLoading
                  ? null
                  : () => _searchBarcode(_barcodeController.text),
              icon: const Icon(Icons.search_rounded),
              label: const Text('Cari Data Gizi Barcode'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.ochre.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 16),

            // Preset Chips
            Text('Produk Populer Indonesia:', style: AppTypography.caption),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _indonesianBarcodePresets.entries.map((entry) {
                return ChoiceChip(
                  label: Text(entry.value, style: AppTypography.caption),
                  selected: _barcodeController.text == entry.key,
                  onSelected: (val) {
                    _barcodeController.text = entry.key;
                    _searchBarcode(entry.key);
                  },
                  selectedColor: AppColors.ochreLight,
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // ═══ LOADING ═══
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),

            // ═══ SCANNED PRODUCT DETAILS ═══
            if (!_isLoading && _scannedFood != null) ...[
              SelarasCard(
                accentColor: AppColors.ochre,
                accentLabel: 'FAKTA NUTRISI PRODUK',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.success,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _scannedFood!.name,
                            style: AppTypography.h3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Barcode: ${_barcodeController.text}',
                      style: AppTypography.caption,
                    ),
                    Text(
                      'Kategori: ${_scannedFood!.category}',
                      style: AppTypography.caption,
                    ),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kalori', style: AppTypography.caption),
                            const SizedBox(height: 4),
                            Text(
                              AppUtils.formatCalories(
                                _scannedFood!.caloriesPer100g,
                              ),
                              style: AppTypography.ledgerLarge.copyWith(
                                color: AppColors.ochre,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Takaran Porsi', style: AppTypography.caption),
                            const SizedBox(height: 4),
                            Text(
                              _scannedFood!.servingSizeDesc,
                              style: AppTypography.bodyBold,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: _MacroBadge(
                            label: 'Protein',
                            value: AppUtils.formatGrams(_scannedFood!.proteinG),
                            color: AppColors.brick,
                          ),
                        ),
                        Expanded(
                          child: _MacroBadge(
                            label: 'Karbo',
                            value: AppUtils.formatGrams(_scannedFood!.carbsG),
                            color: AppColors.ochre,
                          ),
                        ),
                        Expanded(
                          child: _MacroBadge(
                            label: 'Lemak',
                            value: AppUtils.formatGrams(_scannedFood!.fatG),
                            color: AppColors.dustyBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    Text('Pilih Waktu Makan:', style: AppTypography.caption),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'breakfast',
                          label: Text('Sarapan'),
                        ),
                        ButtonSegment(value: 'lunch', label: Text('Siang')),
                        ButtonSegment(value: 'dinner', label: Text('Malam')),
                        ButtonSegment(value: 'snack', label: Text('Cemilan')),
                      ],
                      selected: {_selectedMealType},
                      onSelectionChanged: (set) =>
                          setState(() => _selectedMealType = set.first),
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _isSaving ? null : _saveFoodLog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ochre,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Simpan ke Jurnal Makanan'),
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

class _MacroBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(height: 4),
        Text(value, style: AppTypography.ledgerSmall.copyWith(color: color)),
      ],
    );
  }
}
