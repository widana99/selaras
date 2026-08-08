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
  final SupabaseClient? _client;

  RemindersRepository([this._client]);

  Future<List<SupplementItem>> getSupplements() async {
    final client = _client;
    if (client == null) return [];

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await client
          .from('supplements')
          .select()
          .eq('user_id', userId)
          .order('schedule_time', ascending: true);

      return (response as List).map((json) => SupplementItem.fromJson(json)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<BillReminderItem>> getBillReminders() async {
    final client = _client;
    if (client == null) return [];

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await client
          .from('bill_reminders')
          .select()
          .eq('user_id', userId)
          .order('due_date', ascending: true);

      return (response as List).map((json) => BillReminderItem.fromJson(json)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addSupplement({
    required String name,
    required String dosage,
    required String scheduleTime,
  }) async {
    final client = _client;
    if (client == null) return;

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      await client.from('supplements').insert({
        'user_id': userId,
        'name': name,
        'dosage': dosage,
        'schedule_time': scheduleTime,
        'is_taken_today': false,
      });
    } catch (_) {}
  }

  Future<void> addBillReminder({
    required String title,
    required double amount,
    required DateTime dueDate,
  }) async {
    final client = _client;
    if (client == null) return;

    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;

      await client.from('bill_reminders').insert({
        'user_id': userId,
        'title': title,
        'amount': amount,
        'due_date': dueDate.toIso8601String(),
        'is_paid': false,
      });
    } catch (_) {}
  }

  Future<void> toggleSupplementTaken(String id, bool currentState) async {
    final client = _client;
    if (client == null) return;

    try {
      await client
          .from('supplements')
          .update({'is_taken_today': !currentState})
          .eq('id', id);
    } catch (_) {}
  }

  Future<void> toggleBillPaid(String id, bool currentState) async {
    final client = _client;
    if (client == null) return;

    try {
      await client
          .from('bill_reminders')
          .update({'is_paid': !currentState})
          .eq('id', id);
    } catch (_) {}
  }

  Future<void> deleteSupplement(String id) async {
    final client = _client;
    if (client == null) return;

    try {
      await client.from('supplements').delete().eq('id', id);
    } catch (_) {}
  }

  Future<void> deleteBillReminder(String id) async {
    final client = _client;
    if (client == null) return;

    try {
      await client.from('bill_reminders').delete().eq('id', id);
    } catch (_) {}
  }
}

final supplementsProvider = FutureProvider<List<SupplementItem>>((ref) async {
  try {
    final repo = RemindersRepository(Supabase.instance.client);
    return repo.getSupplements();
  } catch (_) {
    return [];
  }
});

final billRemindersProvider = FutureProvider<List<BillReminderItem>>((ref) async {
  try {
    final repo = RemindersRepository(Supabase.instance.client);
    return repo.getBillReminders();
  } catch (_) {
    return [];
  }
});
