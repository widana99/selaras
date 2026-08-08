class SUSQuestion {
  final int id;
  final String statement;

  const SUSQuestion({
    required this.id,
    required this.statement,
  });
}

class SUSResult {
  final double score; // 0 - 100
  final String grade; // e.g. "Grade A (Sangat Baik / Excellent)"
  final String adjectiveRating; // e.g. "Best Imaginable" / "Good" / "OK"
  final Map<int, int> responses; // question index (1-10) -> Likert score (1-5)
  final String? feedbackText;
  final DateTime evaluatedAt;

  SUSResult({
    required this.score,
    required this.grade,
    required this.adjectiveRating,
    required this.responses,
    this.feedbackText,
    required this.evaluatedAt,
  });

  /// Calculate SUS Score based on standard Brooke (1996) formula
  static SUSResult calculate({
    required Map<int, int> responses, // 1 to 10 mapped to 1 to 5
    String? feedback,
  }) {
    double totalContribution = 0;

    for (int i = 1; i <= 10; i++) {
      int value = responses[i] ?? 3;
      if (i % 2 != 0) {
        // Odd questions: contribution = score - 1
        totalContribution += (value - 1);
      } else {
        // Even questions: contribution = 5 - score
        totalContribution += (5 - value);
      }
    }

    double finalScore = totalContribution * 2.5;

    String gradeLetter;
    String ratingDesc;

    if (finalScore >= 80.3) {
      gradeLetter = 'Grade A (Sangat Baik / Excellent)';
      ratingDesc = 'Sangat memuaskan dan memenuhi standar kenyamanan pengguna teratas.';
    } else if (finalScore >= 68.0) {
      gradeLetter = 'Grade B (Baik / Good)';
      ratingDesc = 'Memenuhi target keberhasilan PRD Selaras (SUS ≥ 70) dan dapat digunakan dengan nyaman.';
    } else if (finalScore >= 51.0) {
      gradeLetter = 'Grade C (Cukup / OK)';
      ratingDesc = 'Aplikasi cukup dapat digunakan tetapi memerlukan perbaikan pada beberapa alur UX.';
    } else {
      gradeLetter = 'Grade D/F (Perlu Perbaikan / Poor)';
      ratingDesc = 'Di bawah standar kenyamanan pengguna. Perlu revisi UX signifikan.';
    }

    return SUSResult(
      score: finalScore,
      grade: gradeLetter,
      adjectiveRating: ratingDesc,
      responses: responses,
      feedbackText: feedback,
      evaluatedAt: DateTime.now(),
    );
  }
}

const List<SUSQuestion> defaultSUSQuestions = [
  SUSQuestion(
    id: 1,
    statement: 'Saya berpikir akan menggunakan aplikasi Selaras secara rutin.',
  ),
  SUSQuestion(
    id: 2,
    statement: 'Saya merasa aplikasi Selaras terlalu rumit untuk digunakan.',
  ),
  SUSQuestion(
    id: 3,
    statement: 'Saya merasa aplikasi Selaras sangat mudah untuk digunakan.',
  ),
  SUSQuestion(
    id: 4,
    statement: 'Saya merasa membutuhkan bantuan orang lain atau teknisi untuk dapat menggunakan aplikasi ini.',
  ),
  SUSQuestion(
    id: 5,
    statement: 'Saya merasa fitur-fitur dalam aplikasi ini terintegrasi dengan sangat baik.',
  ),
  SUSQuestion(
    id: 6,
    statement: 'Saya merasa ada banyak hal yang tidak konsisten pada aplikasi ini.',
  ),
  SUSQuestion(
    id: 7,
    statement: 'Saya merasa orang lain akan memahami cara menggunakan aplikasi ini dengan sangat cepat.',
  ),
  SUSQuestion(
    id: 8,
    statement: 'Saya merasa aplikasi ini sangat membingungkan saat digunakan.',
  ),
  SUSQuestion(
    id: 9,
    statement: 'Saya merasa sangat percaya diri dan nyaman saat menggunakan aplikasi ini.',
  ),
  SUSQuestion(
    id: 10,
    statement: 'Saya merasa harus mempelajari banyak hal baru sebelum saya bisa menguasai aplikasi ini.',
  ),
];
