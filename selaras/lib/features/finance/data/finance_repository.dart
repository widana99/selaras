import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/transaction.dart';

class FinanceRepository {
  final SupabaseClient _supabase;

  FinanceRepository(this._supabase);

  /// Fetch all transactions for current authenticated user
  Future<List<Transaction>> getTransactions() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await _supabase
          .from('transactions')
          .select('*, transaction_categories(*)')
          .eq('user_id', user.id)
          .order('transaction_date', ascending: false);

      return (response as List)
          .map((json) => Transaction.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Add new transaction to Supabase
  Future<Transaction?> addTransaction(Transaction transaction) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final data = transaction.toJson();
      data['user_id'] = user.id;

      final response = await _supabase
          .from('transactions')
          .insert(data)
          .select('*, transaction_categories(*)')
          .single();

      return Transaction.fromJson(response);
    } catch (e) {
      rethrow;
    }
  }
}

// Riverpod Providers
final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return FinanceRepository(Supabase.instance.client);
});

final transactionsProvider = FutureProvider.autoDispose<List<Transaction>>((ref) async {
  final repo = ref.watch(financeRepositoryProvider);
  return repo.getTransactions();
});
