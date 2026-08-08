import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CategoryBudget {
  final String id;
  final String userId;
  final String category;
  final double monthlyLimit;

  CategoryBudget({
    required this.id,
    required this.userId,
    required this.category,
    required this.monthlyLimit,
  });

  factory CategoryBudget.fromJson(Map<String, dynamic> json) {
    return CategoryBudget(
      id: json['id'],
      userId: json['user_id'],
      category: json['category'],
      monthlyLimit: (json['monthly_limit'] as num).toDouble(),
    );
  }
}

class BudgetRepository {
  final SupabaseClient? _client;

  BudgetRepository([this._client]);

  Future<List<CategoryBudget>> getBudgets() async {
    final client = _client;
    if (client == null) return [];

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await client
          .from('budgets')
          .select()
          .eq('user_id', userId);

      return (response as List).map((json) => CategoryBudget.fromJson(json)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> setBudget({
    required String category,
    required double monthlyLimit,
  }) async {
    final client = _client;
    if (client == null) return;

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      await client.from('budgets').upsert({
        'user_id': userId,
        'category': category,
        'monthly_limit': monthlyLimit,
      }, onConflict: 'user_id, category');
    } catch (_) {}
  }
}

final categoryBudgetsProvider = FutureProvider<List<CategoryBudget>>((ref) async {
  try {
    final repo = BudgetRepository(Supabase.instance.client);
    return repo.getBudgets();
  } catch (_) {
    return [];
  }
});
