/// Model item makanan dari database
class FoodItem {
  final String? id;
  final String name;
  final double caloriesPerServing;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String? servingSize;
  final double? servingWeightG;
  final String source;
  final String? category;
  final String servingSizeDesc;

  const FoodItem({
    this.id,
    required this.name,
    required this.caloriesPerServing,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.servingSize,
    this.servingWeightG,
    this.source = 'manual',
    this.category,
    this.servingSizeDesc = '1 porsi',
  });

  /// Alias for caloriesPerServing — used by barcode scan screen
  double get caloriesPer100g => caloriesPerServing;

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'] as String?,
      name: json['name'] as String,
      caloriesPerServing: (json['calories_per_serving'] as num).toDouble(),
      proteinG: (json['protein_g'] as num).toDouble(),
      carbsG: (json['carbs_g'] as num).toDouble(),
      fatG: (json['fat_g'] as num).toDouble(),
      servingSize: json['serving_size'] as String?,
      servingWeightG: (json['serving_weight_g'] as num?)?.toDouble(),
      source: json['source'] as String? ?? 'manual',
      category: json['category'] as String?,
      servingSizeDesc: json['serving_size_desc'] as String? ?? '1 porsi',
    );
  }
}

/// Model log makanan harian
class FoodLog {
  final String? id;
  final String userId;
  final String foodName;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double servingQty;
  final String mealType; // breakfast, lunch, dinner, snack
  final DateTime loggedAt;

  const FoodLog({
    this.id,
    required this.userId,
    required this.foodName,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.servingQty = 1,
    required this.mealType,
    required this.loggedAt,
  });

  factory FoodLog.fromJson(Map<String, dynamic> json) {
    return FoodLog(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      foodName: json['food_name'] as String,
      calories: (json['calories'] as num).toDouble(),
      proteinG: (json['protein_g'] as num).toDouble(),
      carbsG: (json['carbs_g'] as num).toDouble(),
      fatG: (json['fat_g'] as num).toDouble(),
      servingQty: (json['serving_qty'] as num?)?.toDouble() ?? 1,
      mealType: json['meal_type'] as String,
      loggedAt: DateTime.parse(json['logged_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'food_name': foodName,
      'calories': calories,
      'protein_g': proteinG,
      'carbs_g': carbsG,
      'fat_g': fatG,
      'serving_qty': servingQty,
      'meal_type': mealType,
      'logged_at': loggedAt.toIso8601String(),
    };
  }

  /// Label meal type bahasa Indonesia
  String get mealTypeLabel {
    switch (mealType) {
      case 'breakfast':
        return 'Sarapan';
      case 'lunch':
        return 'Makan Siang';
      case 'dinner':
        return 'Makan Malam';
      case 'snack':
        return 'Cemilan';
      default:
        return mealType;
    }
  }
}

/// Model log air minum
class WaterLog {
  final String? id;
  final String userId;
  final int amountMl;
  final DateTime loggedAt;

  const WaterLog({
    this.id,
    required this.userId,
    required this.amountMl,
    required this.loggedAt,
  });

  factory WaterLog.fromJson(Map<String, dynamic> json) {
    return WaterLog(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      amountMl: json['amount_ml'] as int,
      loggedAt: DateTime.parse(json['logged_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'amount_ml': amountMl,
      'logged_at': loggedAt.toIso8601String(),
    };
  }
}
