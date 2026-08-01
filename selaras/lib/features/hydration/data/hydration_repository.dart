import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HydrationRepository {
  final SupabaseClient _supabase;

  HydrationRepository(this._supabase);

  /// Fetch total water consumed today in ml
  Future<int> getTodayWaterMl() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return 0;

    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

      final response = await _supabase
          .from('water_logs')
          .select('amount_ml')
          .eq('user_id', user.id)
          .gte('logged_at', startOfDay)
          .lte('logged_at', endOfDay);

      int total = 0;
      for (final item in (response as List)) {
        total += (item['amount_ml'] as int? ?? 0);
      }
      return total;
    } catch (e) {
      return 0;
    }
  }

  /// Log water intake
  Future<void> addWaterLog(int amountMl) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      await _supabase.from('water_logs').insert({
        'user_id': user.id,
        'amount_ml': amountMl,
        'logged_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      rethrow;
    }
  }
}

// Riverpod Providers
final hydrationRepositoryProvider = Provider<HydrationRepository>((ref) {
  return HydrationRepository(Supabase.instance.client);
});

final todayWaterProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(hydrationRepositoryProvider);
  return repo.getTodayWaterMl();
});
