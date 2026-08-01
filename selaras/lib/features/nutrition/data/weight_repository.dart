import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WeightLog {
  final String? id;
  final String userId;
  final double weightKg;
  final DateTime loggedAt;

  WeightLog({
    this.id,
    required this.userId,
    required this.weightKg,
    required this.loggedAt,
  });

  factory WeightLog.fromJson(Map<String, dynamic> json) {
    return WeightLog(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      weightKg: (json['weight_kg'] as num).toDouble(),
      loggedAt: DateTime.parse(json['logged_at'] as String),
    );
  }
}

class WeightRepository {
  final SupabaseClient _supabase;

  WeightRepository(this._supabase);

  Future<List<WeightLog>> getWeightLogs() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await _supabase
          .from('weight_logs')
          .select()
          .eq('user_id', user.id)
          .order('logged_at', ascending: true);

      return (response as List)
          .map((json) => WeightLog.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> addWeightLog(double weightKg) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    await _supabase.from('weight_logs').insert({
      'user_id': user.id,
      'weight_kg': weightKg,
      'logged_at': DateTime.now().toIso8601String(),
    });
  }
}

final weightRepositoryProvider = Provider<WeightRepository>((ref) {
  return WeightRepository(Supabase.instance.client);
});

final weightLogsProvider = FutureProvider.autoDispose<List<WeightLog>>((ref) async {
  final repo = ref.watch(weightRepositoryProvider);
  return repo.getWeightLogs();
});
