import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HydrationRepository {
  final SupabaseClient? _supabase;

  HydrationRepository([this._supabase]);

  /// Fetch total water consumed today in ml
  Future<int> getTodayWaterMl() async {
    final client = _supabase;
    if (client == null) return 0;

    try {
      final user = client.auth.currentUser;
      if (user == null) return 0;

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

      final response = await client
          .from('water_logs')
          .select('amount_ml')
          .eq('user_id', user.id)
          .gte('logged_at', startOfDay)
          .lte('logged_at', endOfDay)
          .timeout(const Duration(seconds: 4));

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
    final client = _supabase;
    if (client == null) return;

    try {
      final user = client.auth.currentUser;
      if (user == null) return;

      await client.from('water_logs').insert({
        'user_id': user.id,
        'amount_ml': amountMl,
        'logged_at': DateTime.now().toIso8601String(),
      }).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }
}

// Riverpod Providers
final hydrationRepositoryProvider = Provider<HydrationRepository>((ref) {
  try {
    return HydrationRepository(Supabase.instance.client);
  } catch (_) {
    return HydrationRepository(null);
  }
});

final todayWaterProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(hydrationRepositoryProvider);
  return repo.getTodayWaterMl();
});
