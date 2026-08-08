import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/sus_repository.dart';
import '../models/sus_models.dart';

class SUSEvaluationScreen extends ConsumerStatefulWidget {
  const SUSEvaluationScreen({super.key});

  @override
  ConsumerState<SUSEvaluationScreen> createState() => _SUSEvaluationScreenState();
}

class _SUSEvaluationScreenState extends ConsumerState<SUSEvaluationScreen> {
  final Map<int, int> _answers = {
    1: 3,
    2: 3,
    3: 3,
    4: 3,
    5: 3,
    6: 3,
    7: 3,
    8: 3,
    9: 3,
    10: 3,
  };

  final TextEditingController _feedbackController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  void _submitEvaluation() async {
    setState(() {
      _isSubmitting = true;
    });

    final result = SUSResult.calculate(
      responses: _answers,
      feedback: _feedbackController.text.trim(),
    );

    try {
      final repo = ref.read(susRepositoryProvider);
      await repo.saveEvaluation(result);
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final isPassed = result.score >= 70.0;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(
                isPassed ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                color: isPassed ? AppColors.teal : AppColors.ochre,
              ),
              const SizedBox(width: 8),
              const Text('Hasil Skor SUS'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isPassed ? AppColors.teal.withValues(alpha: 0.1) : AppColors.ochreLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isPassed ? AppColors.teal : AppColors.ochre,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${result.score.toStringAsFixed(1)} / 100',
                      style: AppTypography.h1.copyWith(
                        color: isPassed ? AppColors.teal : AppColors.ochre,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.grade,
                      style: AppTypography.bodyBold,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(result.adjectiveRating, style: AppTypography.bodyMedium),
              const SizedBox(height: 8),
              Text(
                isPassed
                    ? '✨ Selamat! Skor ini telah melampaui Target Keberhasilan PRD Selaras (SUS ≥ 70).'
                    : '💡 Terima kasih atas masukan Anda. Evaluasi ini membantu pengembangan Selaras selanjutnya.',
                style: AppTypography.caption,
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.teal,
              ),
              child: const Text('Selesai'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pengujian Usability (SUS)', style: AppTypography.h3),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Intro Card
            SelarasCard(
              accentColor: AppColors.dustyBlue,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.rate_review_rounded, color: AppColors.dustyBlue),
                        const SizedBox(width: 8),
                        Text('System Usability Scale', style: AppTypography.h3),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Berikan penilaian Anda terhadap kemudahan penggunaan aplikasi Selaras (Skala 1 = Sangat Tidak Setuju, 5 = Sangat Setuju). Target keberhasilan produk adalah skor ≥ 70.',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Questions List
            ...defaultSUSQuestions.map((q) {
              final currentVal = _answers[q.id] ?? 3;
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.ink.withValues(alpha: 0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${q.id}. ${q.statement}',
                      style: AppTypography.bodyBold,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(5, (index) {
                        final val = index + 1;
                        final isSelected = currentVal == val;
                        return ChoiceChip(
                          label: Text('$val', style: TextStyle(
                            color: isSelected ? Colors.white : AppColors.ink,
                            fontWeight: FontWeight.bold,
                          )),
                          selected: isSelected,
                          selectedColor: AppColors.teal,
                          backgroundColor: AppColors.paper,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _answers[q.id] = val;
                              });
                            }
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Sangat Tidak Setuju (1)', style: AppTypography.caption),
                        Text('Sangat Setuju (5)', style: AppTypography.caption),
                      ],
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 12),
            Text('Saran & Masukan Tambahan (Opsional):', style: AppTypography.h3),
            const SizedBox(height: 8),
            TextField(
              controller: _feedbackController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Tuliskan kesan atau saran perbaikan Anda...',
                fillColor: AppColors.paper,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.ink.withValues(alpha: 0.2)),
                ),
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitEvaluation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text('Kirim & Hitung Skor SUS', style: AppTypography.button),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
