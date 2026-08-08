import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SavingsGoal {
  final String id;
  final String userId;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final DateTime? targetDate;
  final DateTime createdAt;

  SavingsGoal({
    required this.id,
    required this.userId,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    this.targetDate,
    required this.createdAt,
  });

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'],
      targetAmount: (json['target_amount'] as num).toDouble(),
      currentAmount: (json['current_amount'] as num?)?.toDouble() ?? 0.0,
      targetDate: json['target_date'] != null ? DateTime.parse(json['target_date']) : null,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  double get progressPercentage =>
      targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
}

class SavingsRepository {
  final SupabaseClient? _client;

  SavingsRepository([this._client]);

  Future<List<SavingsGoal>> getSavingsGoals() async {
    final client = _client;
    if (client == null) return [];

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await client
          .from('savings_goals')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List).map((json) => SavingsGoal.fromJson(json)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addSavingsGoal({
    required String title,
    required double targetAmount,
    required DateTime? targetDate,
  }) async {
    final client = _client;
    if (client == null) return;

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      await client.from('savings_goals').insert({
        'user_id': userId,
        'title': title,
        'target_amount': targetAmount,
        'current_amount': 0.0,
        'target_date': targetDate?.toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> addDeposit({
    required String goalId,
    required double depositAmount,
    required double newTotalAmount,
  }) async {
    final client = _client;
    if (client == null) return;

    try {
      await client
          .from('savings_goals')
          .update({'current_amount': newTotalAmount})
          .eq('id', goalId);
    } catch (_) {}
  }
}

final savingsGoalsProvider = FutureProvider<List<SavingsGoal>>((ref) async {
  try {
    final repo = SavingsRepository(Supabase.instance.client);
    return repo.getSavingsGoals();
  } catch (_) {
    return [];
  }
});
