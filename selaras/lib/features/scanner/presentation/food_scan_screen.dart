import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/services/food_vision_service.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../nutrition/models/food_models.dart';

class FoodScanScreen extends ConsumerStatefulWidget {
  const FoodScanScreen({super.key});

  @override
  ConsumerState<FoodScanScreen> createState() => _FoodScanScreenState();
}

class _FoodScanScreenState extends ConsumerState<FoodScanScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  bool _isAnalyzing = false;
  ScannedFoodAnalysis? _analysisResult;
  String _selectedMealType = 'lunch';
  bool _isSaving = false;

  final Map<String, String> _mealTypeLabels = {
    'breakfast': 'Sarapan',
    'lunch': 'Makan Siang',
    'dinner': 'Makan Malam',
    'snack': 'Camilan',
  };

  Future<void> _pickImage(ImageSource source) async {
    if (source == ImageSource.camera) {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        if (status.isPermanentlyDenied) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Izin kamera ditolak permanen. Aktifkan di Pengaturan HP.',
              ),
              action: SnackBarAction(
                label: 'Pengaturan',
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Membutuhkan izin kamera untuk mengambil foto.')),
          );
        }
        return;
      }
    }

    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (photo != null) {
        final file = File(photo.path);
        setState(() {
          _selectedImage = file;
          _isAnalyzing = true;
          _analysisResult = null;
        });

        // Simulasi analisis mendalam AI (1.5 detik agar terasa realistis)
        await Future.delayed(const Duration(milliseconds: 1400));
        final result = await FoodVisionService.analyzeFoodImage(file);

        if (!mounted) return;
        setState(() {
          _analysisResult = result;
          _isAnalyzing = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  void _selectPresetSample(ScannedFoodAnalysis preset) {
    setState(() {
      _selectedImage = null;
      _analysisResult = preset;
      _isAnalyzing = false;
    });
  }

  Future<void> _saveToNutritionJournal() async {
    if (_analysisResult == null) return;
    setState(() => _isSaving = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengguna belum terautentikasi.')),
        );
        return;
      }

      final log = FoodLog(
        userId: user.id,
        foodName: _analysisResult!.foodName,
        calories: _analysisResult!.calories,
        proteinG: _analysisResult!.proteinG,
        carbsG: _analysisResult!.carbsG,
        fatG: _analysisResult!.fatG,
        servingQty: 1,
        mealType: _selectedMealType,
        loggedAt: DateTime.now(),
      );

      final repo = ref.read(nutritionRepositoryProvider);
      await repo.addFoodLog(log);
      ref.invalidate(todayFoodLogsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ "${_analysisResult!.foodName}" berhasil dicatat ke Jurnal Nutrisi!',
          ),
          backgroundColor: AppColors.teal,
          duration: const Duration(seconds: 2),
        ),
      );

      context.pop(log);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan catatan: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Scan Kalori & Nutrisi Makanan', style: AppTypography.h3),
        actions: [
          if (_analysisResult != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Reset Camera',
              onPressed: () {
                setState(() {
                  _selectedImage = null;
                  _analysisResult = null;
                });
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Camera & Action Card
              if (_selectedImage == null && _analysisResult == null && !_isAnalyzing) ...[
                SelarasCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: AppColors.ochre.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_enhance_rounded,
                          color: AppColors.ochre,
                          size: 42,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Pindai Makananmu dengan Kamera AI',
                        style: AppTypography.h4,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Ambil foto piring atau makananmu. AI akan mendeteksi kalori, protein, karbohidrat, serta komposisi bahannya secara otomatis.',
                        style: AppTypography.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _pickImage(ImageSource.camera),
                              icon: const Icon(Icons.photo_camera_rounded),
                              label: const Text('Buka Kamera'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.ochre,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickImage(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_rounded),
                              label: const Text('Dari Galeri'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.ink,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                Text('Atau Pilih Contoh Makanan untuk Demo Scan:', style: AppTypography.bodyBold),
                const SizedBox(height: 12),

                // Preset Samples List
                ...FoodVisionService.getPresetSamples().map((sample) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                      side: const BorderSide(color: AppColors.divider),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.ochre.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.fastfood_rounded, color: AppColors.ochre),
                      ),
                      title: Text(sample.foodName, style: AppTypography.bodyBold),
                      subtitle: Text(
                        '🔥 ${sample.calories.round()} kcal • ${sample.servingSizeDesc}',
                        style: AppTypography.caption,
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => _selectPresetSample(sample),
                    ),
                  );
                }),
              ],

              // Analyzing State
              if (_isAnalyzing) ...[
                const SizedBox(height: 40),
                Center(
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_selectedImage != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.file(
                                _selectedImage!,
                                width: 220,
                                height: 220,
                                fit: BoxFit.cover,
                              ),
                            )
                          else
                            Container(
                              width: 220,
                              height: 220,
                              decoration: BoxDecoration(
                                color: AppColors.ochre.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(Icons.restaurant_rounded, size: 64, color: AppColors.ochre),
                            ),
                          Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: Colors.black.withValues(alpha: 0.35),
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(color: AppColors.ochre),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Menganalisis Kandungan & Kalori Makanan...',
                        style: AppTypography.h4,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Mendeteksi jenis hidangan, estimasi porsi, dan komposisi gizi',
                        style: AppTypography.caption,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],

              // Result State
              if (_analysisResult != null && !_isAnalyzing) ...[
                // Image preview if available
                if (_selectedImage != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    child: Image.file(
                      _selectedImage!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Header Card
                SelarasCard(
                  accentColor: AppColors.ochre,
                  accentLabel: 'HASIL ANALISIS AI VISION',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_analysisResult!.foodName, style: AppTypography.h3),
                                const SizedBox(height: 4),
                                Text(
                                  '${_analysisResult!.category} • ${_analysisResult!.servingSizeDesc}',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.ochre.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.check_circle_rounded, color: AppColors.ochre, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  '${(_analysisResult!.confidenceScore * 100).round()}% Akurat',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.ochre,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Big Calorie Banner — Responsive & Overflow-Safe
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.ochre.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.ochre.withValues(alpha: 0.3)),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('🔥', style: TextStyle(fontSize: 28)),
                                const SizedBox(width: 12),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_analysisResult!.calories.round()} kcal',
                                      style: AppTypography.h2.copyWith(color: AppColors.ochre),
                                    ),
                                    Text('Total Energi per Porsi', style: AppTypography.caption),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.divider),
                              ),
                              child: Text(
                                _analysisResult!.healthGrade,
                                style: AppTypography.bodySmall.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // Macronutrients Breakdown Grid
              Text('Rincian Makronutrisi & Gizi', style: AppTypography.bodyBold),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: _MacroNutrientCard(
                      label: 'Protein',
                      value: '${_analysisResult!.proteinG} g',
                      color: AppColors.teal,
                      percentage: (_analysisResult!.proteinG / 50.0).clamp(0.0, 1.0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroNutrientCard(
                      label: 'Karbohidrat',
                      value: '${_analysisResult!.carbsG} g',
                      color: AppColors.ochre,
                      percentage: (_analysisResult!.carbsG / 250.0).clamp(0.0, 1.0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroNutrientCard(
                      label: 'Lemak',
                      value: '${_analysisResult!.fatG} g',
                      color: AppColors.brick,
                      percentage: (_analysisResult!.fatG / 70.0).clamp(0.0, 1.0),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Micro Nutrients Details
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MicroStatItem(label: 'Serat', value: '${_analysisResult!.fiberG} g'),
                    const SizedBox(height: 24, child: VerticalDivider()),
                    _MicroStatItem(label: 'Gula', value: '${_analysisResult!.sugarG} g'),
                    const SizedBox(height: 24, child: VerticalDivider()),
                    _MicroStatItem(label: 'Natrium', value: '${_analysisResult!.sodiumMg.round()} mg'),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Ingredients & Composition
              SelarasCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bahan & Terdeteksi Dalam Makanan:', style: AppTypography.bodyBold),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _analysisResult!.ingredients.map((ing) {
                        return Chip(
                          backgroundColor: AppColors.dustyBlueLight,
                          avatar: const Icon(Icons.check_rounded, size: 14, color: AppColors.dustyBlue),
                          label: Text(ing, style: AppTypography.caption.copyWith(color: AppColors.ink)),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // AI Recommendation Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.dustyBlueLight,
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                  border: Border.all(color: AppColors.dustyBlue.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_rounded, color: AppColors.dustyBlue, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Rekomendasi AI Selaras:', style: AppTypography.bodyBold.copyWith(color: AppColors.dustyBlue)),
                          const SizedBox(height: 4),
                          Text(
                            _analysisResult!.insightRecommendation,
                            style: AppTypography.bodySmall.copyWith(color: AppColors.ink),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Save Section: Meal Type Selector
              Text('Pilih Waktu Makan:', style: AppTypography.bodyBold),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _mealTypeLabels.entries.map((entry) {
                  final isSelected = _selectedMealType == entry.key;
                  return ChoiceChip(
                    label: Text(entry.value),
                    selected: isSelected,
                    selectedColor: AppColors.ochre,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.ink,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedMealType = entry.key);
                    },
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),

              // Primary Save Button
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveToNutritionJournal,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.bookmark_add_rounded),
                label: Text(_isSaving ? 'Menyimpan...' : 'Simpan ke Jurnal Nutrisi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.ochre,
                  minimumSize: const Size.fromHeight(50),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ],
        ),
      ),
    ),
  );
}
}

class _MacroNutrientCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final double percentage;

  const _MacroNutrientCard({
    required this.label,
    required this.value,
    required this.color,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 4),
          Text(value, style: AppTypography.bodyBold.copyWith(color: color)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _MicroStatItem extends StatelessWidget {
  final String label;
  final String value;

  const _MicroStatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(height: 2),
        Text(value, style: AppTypography.bodyBold),
      ],
    );
  }
}
