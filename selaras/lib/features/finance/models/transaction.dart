/// Kategori transaksi
class TransactionCategory {
  final String id;
  final String name;
  final String? icon;
  final String? color;
  final String type; // 'income' or 'expense'
  final bool isDefault;

  const TransactionCategory({
    required this.id,
    required this.name,
    this.icon,
    this.color,
    required this.type,
    this.isDefault = false,
  });

  factory TransactionCategory.fromJson(Map<String, dynamic> json) {
    return TransactionCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      icon: json['icon'] as String?,
      color: json['color'] as String?,
      type: json['type'] as String,
      isDefault: json['is_default'] as bool? ?? false,
    );
  }
}

/// Model transaksi keuangan
class Transaction {
  final String? id;
  final String userId;
  final String? categoryId;
  final double amount;
  final String type; // 'income' or 'expense'
  final String? description;
  final DateTime transactionDate;
  final DateTime? createdAt;

  // Joined
  final TransactionCategory? category;

  const Transaction({
    this.id,
    required this.userId,
    this.categoryId,
    required this.amount,
    required this.type,
    this.description,
    required this.transactionDate,
    this.createdAt,
    this.category,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      categoryId: json['category_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] as String,
      description: json['description'] as String?,
      transactionDate: DateTime.parse(json['transaction_date'] as String),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      category: json['transaction_categories'] != null
          ? TransactionCategory.fromJson(
              json['transaction_categories'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'category_id': categoryId,
      'amount': amount,
      'type': type,
      'description': description,
      'transaction_date': transactionDate.toIso8601String().split('T')[0],
    };
  }
}
