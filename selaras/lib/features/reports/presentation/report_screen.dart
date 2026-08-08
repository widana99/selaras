import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../../../shared/widgets/responsive_layout.dart';
import '../../profile/data/profile_repository.dart';
import '../../finance/data/finance_repository.dart';
import '../../finance/models/transaction.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../nutrition/models/food_models.dart';
import '../../hydration/data/hydration_repository.dart';
import '../../reminders/data/reminders_repository.dart';
import '../../insights/data/insights_service.dart';
import '../services/pdf_report_service.dart';
import 'pdf_preview_screen.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  String _selectedPeriod = 'Bulan Ini (Agustus 2026)';
  bool _includeFinance = true;
  bool _includeNutrition = true;
  bool _includeHydration = true;
  bool _includeSupplements = true;
  bool _includeInsights = true;
  bool _isGenerating = false;

  final List<String> _periods = [
    'Bulan Ini (Agustus 2026)',
    '7 Hari Terakhir',
    '30 Hari Terakhir',
  ];

  Future<void> _generateAndNavigateToPreview() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      final client = Supabase.instance.client;
      final profileRepo = ref.read(profileRepositoryProvider);
      final profile = await profileRepo.getUserProfile();

      // Finance transactions
      final financeRepo = ref.read(financeRepositoryProvider);
      final rawTx = await financeRepo.getTransactions();
      final transactions = _includeFinance ? rawTx : <Transaction>[];

      // Nutrition logs
      final nutritionRepo = ref.read(nutritionRepositoryProvider);
      final rawFood = await nutritionRepo.getTodayFoodLogs();
      final foodLogs = _includeNutrition ? rawFood : <FoodLog>[];

      // Hydration
      final hydrationRepo = ref.read(hydrationRepositoryProvider);
      final totalWaterMl = _includeHydration ? await hydrationRepo.getTodayWaterMl() : 0;

      // Supplements
      List<Map<String, dynamic>> suppsList = [];
      if (_includeSupplements) {
        final suppsRepo = RemindersRepository(client);
        final rawSupps = await suppsRepo.getSupplements();
        suppsList = rawSupps.map((s) => {
          'title': s.name,
          'time': s.scheduleTime,
          'type': 'Supplement (${s.dosage})',
        }).toList();
      }

      // Insights
      CrossInsightData? crossInsight;
      if (_includeInsights) {
        final insightsService = InsightsService(client);
        crossInsight = insightsService.generateCrossInsight(
          transactions: rawTx,
          foodLogs: rawFood,
          calorieTarget: 2000.0,
        );
      }

      final reportData = PdfReportData(
        profile: profile,
        periodName: _selectedPeriod,
        generatedAt: DateTime.now(),
        transactions: transactions,
        categoryBudgets: {},
        categorySpent: {},
        foodLogs: foodLogs,
        totalWaterMl: totalWaterMl.toDouble(),
        waterGoalMl: 2500,
        supplements: suppsList,
        crossInsight: crossInsight,
      );


      final pdfBytes = await PdfReportService.generateReport(reportData);

      if (!mounted) return;
      setState(() {
        _isGenerating = false;
      });

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfPreviewScreen(
            pdfBytes: pdfBytes,
            title: 'Laporan Jurnal Selaras - $_selectedPeriod',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat PDF: $e'),
          backgroundColor: AppColors.brick,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Konfigurasi Laporan PDF', style: AppTypography.h3),
      ),
      body: SingleChildScrollView(
        child: ResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Header Banner
            SelarasCard(
              accentColor: AppColors.teal,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.teal, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ekspor Laporan Jurnal', style: AppTypography.h3),
                          const SizedBox(height: 2),
                          Text(
                            'Cetak ringkasan keuangan & kesehatan terpadu dalam format PDF resmi.',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Period Selector
            Text('Pilih Periode Laporan:', style: AppTypography.h3),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.ink.withValues(alpha: 0.2)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedPeriod,
                  isExpanded: true,
                  items: _periods.map((p) {
                    return DropdownMenuItem(
                      value: p,
                      child: Text(p, style: AppTypography.bodyMedium),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedPeriod = val);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Module Checkboxes
            Text('Modul yang Dimasukkan:', style: AppTypography.h3),
            const SizedBox(height: 8),
            SelarasCard(
              child: Column(
                children: [
                  CheckboxListTile(
                    title: Text('Modul Keuangan (Transaksi & Budget)', style: AppTypography.bodyMedium),
                    activeColor: AppColors.teal,
                    value: _includeFinance,
                    onChanged: (v) => setState(() => _includeFinance = v ?? true),
                  ),
                  const Divider(height: 1),
                  CheckboxListTile(
                    title: Text('Modul Nutrisi (Kalori & Makronutrien)', style: AppTypography.bodyMedium),
                    activeColor: AppColors.ochre,
                    value: _includeNutrition,
                    onChanged: (v) => setState(() => _includeNutrition = v ?? true),
                  ),
                  const Divider(height: 1),
                  CheckboxListTile(
                    title: Text('Modul Hidrasi Air Minum', style: AppTypography.bodyMedium),
                    activeColor: AppColors.dustyBlue,
                    value: _includeHydration,
                    onChanged: (v) => setState(() => _includeHydration = v ?? true),
                  ),
                  const Divider(height: 1),
                  CheckboxListTile(
                    title: Text('Modul Suplemen & Vitamin', style: AppTypography.bodyMedium),
                    activeColor: AppColors.dustyBlue,
                    value: _includeSupplements,
                    onChanged: (v) => setState(() => _includeSupplements = v ?? true),
                  ),
                  const Divider(height: 1),
                  CheckboxListTile(
                    title: Text('Modul Insight Gabungan & Rekomendasi', style: AppTypography.bodyMedium),
                    activeColor: AppColors.teal,
                    value: _includeInsights,
                    onChanged: (v) => setState(() => _includeInsights = v ?? true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Action Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generateAndNavigateToPreview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _isGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.print_rounded, color: Colors.white),
                label: Text(
                  _isGenerating ? 'Memproses PDF...' : 'Buat & Pratinjau Laporan PDF',
                  style: AppTypography.button,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}
