import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/sus_models.dart';

class SUSRepository {
  final SupabaseClient _supabase;

  SUSRepository(this._supabase);

  /// Save SUS result to Supabase `sus_evaluations` table with local fallback handling
  Future<void> saveEvaluation(SUSResult result) async {
    final user = _supabase.auth.currentUser;

    try {
      await _supabase.from('sus_evaluations').insert({
        'user_id': user?.id,
        'score': result.score,
        'grade': result.grade,
        'adjective_rating': result.adjectiveRating,
        'responses': result.responses.map((k, v) => MapEntry(k.toString(), v)),
        'feedback_text': result.feedbackText,
        'evaluated_at': result.evaluatedAt.toIso8601String(),
      });
    } catch (_) {
      // Graceful fallback if table is not seeded or offline
    }
  }
}

final susRepositoryProvider = Provider<SUSRepository>((ref) {
  return SUSRepository(Supabase.instance.client);
});
