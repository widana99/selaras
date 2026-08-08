import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/food_models.dart';

class NutritionRepository {
  final SupabaseClient? _supabase;

  NutritionRepository([this._supabase]);

  /// Fetch today's food logs for current user
  Future<List<FoodLog>> getTodayFoodLogs() async {
    final client = _supabase;
    if (client == null) return [];

    try {
      final user = client.auth.currentUser;
      if (user == null) return [];

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

      final response = await client
          .from('food_logs')
          .select()
          .eq('user_id', user.id)
          .gte('logged_at', startOfDay)
          .lte('logged_at', endOfDay)
          .order('logged_at', ascending: false)
          .timeout(const Duration(seconds: 4));

      return (response as List)
          .map((json) => FoodLog.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Search food from Supabase food_database
  Future<List<FoodItem>> searchFoodDatabase(String query) async {
    final client = _supabase;
    if (client == null) return [];

    try {
      var builder = client.from('food_database').select();
      if (query.trim().isNotEmpty) {
        builder = builder.ilike('name', '%$query%');
      }

      final response = await builder.limit(30).timeout(const Duration(seconds: 4));
      return (response as List)
          .map((json) => FoodItem.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Add new food log
  Future<FoodLog?> addFoodLog(FoodLog log) async {
    final client = _supabase;
    if (client == null) return null;

    try {
      final user = client.auth.currentUser;
      if (user == null) return null;

      final data = log.toJson();
      data['user_id'] = user.id;

      final response = await client
          .from('food_logs')
          .insert(data)
          .select()
          .single()
          .timeout(const Duration(seconds: 4));

      return FoodLog.fromJson(response);
    } catch (e) {
      return null;
    }
  }
}

// Riverpod Providers
final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  try {
    return NutritionRepository(Supabase.instance.client);
  } catch (_) {
    return NutritionRepository(null);
  }
});

final todayFoodLogsProvider = FutureProvider.autoDispose<List<FoodLog>>((ref) async {
  final repo = ref.watch(nutritionRepositoryProvider);
  return repo.getTodayFoodLogs();
});
