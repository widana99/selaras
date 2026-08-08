import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/transaction.dart';

class FinanceRepository {
  final SupabaseClient? _supabase;

  FinanceRepository([this._supabase]);

  /// Fetch all transactions for current authenticated user
  Future<List<Transaction>> getTransactions() async {
    final client = _supabase;
    if (client == null) return [];

    try {
      final user = client.auth.currentUser;
      if (user == null) return [];

      final response = await client
          .from('transactions')
          .select('*, transaction_categories(*)')
          .eq('user_id', user.id)
          .order('transaction_date', ascending: false)
          .timeout(const Duration(seconds: 4));

      return (response as List)
          .map((json) => Transaction.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Add new transaction to Supabase
  Future<Transaction?> addTransaction(Transaction transaction) async {
    final client = _supabase;
    if (client == null) return null;

    try {
      final user = client.auth.currentUser;
      if (user == null) return null;

      final data = transaction.toJson();
      data['user_id'] = user.id;

      final response = await client
          .from('transactions')
          .insert(data)
          .select('*, transaction_categories(*)')
          .single()
          .timeout(const Duration(seconds: 4));

      return Transaction.fromJson(response);
    } catch (e) {
      return null;
    }
  }
}

// Riverpod Providers
final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  try {
    return FinanceRepository(Supabase.instance.client);
  } catch (_) {
    return FinanceRepository(null);
  }
});

final transactionsProvider = FutureProvider.autoDispose<List<Transaction>>((ref) async {
  final repo = ref.watch(financeRepositoryProvider);
  return repo.getTransactions();
});
