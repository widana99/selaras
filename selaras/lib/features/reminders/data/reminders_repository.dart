import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupplementItem {
  final String id;
  final String userId;
  final String name;
  final String dosage;
  final String scheduleTime;
  final bool isTakenToday;

  SupplementItem({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.scheduleTime,
    required this.isTakenToday,
  });

  factory SupplementItem.fromJson(Map<String, dynamic> json) {
    return SupplementItem(
      id: json['id'],
      userId: json['user_id'],
      name: json['name'],
      dosage: json['dosage'],
      scheduleTime: json['schedule_time'],
      isTakenToday: json['is_taken_today'] ?? false,
    );
  }
}

class BillReminderItem {
  final String id;
  final String userId;
  final String title;
  final double amount;
  final DateTime dueDate;
  final bool isPaid;

  BillReminderItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.amount,
    required this.dueDate,
    required this.isPaid,
  });

  factory BillReminderItem.fromJson(Map<String, dynamic> json) {
    return BillReminderItem(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'],
      amount: (json['amount'] as num).toDouble(),
      dueDate: DateTime.parse(json['due_date']),
      isPaid: json['is_paid'] ?? false,
    );
  }
}

class RemindersRepository {
  final SupabaseClient _client;

  RemindersRepository(this._client);

  Future<List<SupplementItem>> getSupplements() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final response = await _client
        .from('supplements')
        .select()
        .eq('user_id', userId);

    return (response as List).map((json) => SupplementItem.fromJson(json)).toList();
  }

  Future<void> addSupplement({
    required String name,
    required String dosage,
    required String scheduleTime,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    await _client.from('supplements').insert({
      'user_id': userId,
      'name': name,
      'dosage': dosage,
      'schedule_time': scheduleTime,
      'is_taken_today': false,
    });
  }

  Future<void> toggleSupplementTaken(String id, bool currentState) async {
    await _client
        .from('supplements')
        .update({'is_taken_today': !currentState})
        .eq('id', id);
  }

  Future<List<BillReminderItem>> getBillReminders() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];

    final response = await _client
        .from('bill_reminders')
        .select()
        .eq('user_id', userId)
        .order('due_date', ascending: true);

    return (response as List).map((json) => BillReminderItem.fromJson(json)).toList();
  }

  Future<void> addBillReminder({
    required String title,
    required double amount,
    required DateTime dueDate,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;

    await _client.from('bill_reminders').insert({
      'user_id': userId,
      'title': title,
      'amount': amount,
      'due_date': dueDate.toIso8601String(),
      'is_paid': false,
    });
  }

  Future<void> toggleBillPaid(String id, bool currentState) async {
    await _client
        .from('bill_reminders')
        .update({'is_paid': !currentState})
        .eq('id', id);
  }
}

final supplementsProvider = FutureProvider<List<SupplementItem>>((ref) async {
  final repo = RemindersRepository(Supabase.instance.client);
  return repo.getSupplements();
});

final billRemindersProvider = FutureProvider<List<BillReminderItem>>((ref) async {
  final repo = RemindersRepository(Supabase.instance.client);
  return repo.getBillReminders();
});
