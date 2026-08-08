/// User profile model — data fisik & preferensi
class UserProfile {
  final String id;
  final String? fullName;
  final double? weightKg;
  final double? heightCm;
  final int? age;
  final String? gender; // 'male' or 'female'
  final String? activityLevel; // sedentary, light, moderate, active, very_active
  final double? monthlyIncome;
  final List<String> allergies;
  final List<String> healthConditions;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.id,
    this.fullName,
    this.weightKg,
    this.heightCm,
    this.age,
    this.gender,
    this.activityLevel,
    this.monthlyIncome,
    this.allergies = const [],
    this.healthConditions = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      heightCm: (json['height_cm'] as num?)?.toDouble(),
      age: json['age'] as int?,
      gender: json['gender'] as String?,
      activityLevel: json['activity_level'] as String?,
      monthlyIncome: (json['monthly_income'] as num?)?.toDouble(),
      allergies: json['allergies'] != null
          ? List<String>.from(json['allergies'] as List)
          : const [],
      healthConditions: json['health_conditions'] != null
          ? List<String>.from(json['health_conditions'] as List)
          : const [],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'weight_kg': weightKg,
      'height_cm': heightCm,
      'age': age,
      'gender': gender,
      'activity_level': activityLevel,
      'monthly_income': monthlyIncome,
      'allergies': allergies,
      'health_conditions': healthConditions,
    };
  }

  UserProfile copyWith({
    String? fullName,
    double? weightKg,
    double? heightCm,
    int? age,
    String? gender,
    String? activityLevel,
    double? monthlyIncome,
    List<String>? allergies,
    List<String>? healthConditions,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      activityLevel: activityLevel ?? this.activityLevel,
      monthlyIncome: monthlyIncome ?? this.monthlyIncome,
      allergies: allergies ?? this.allergies,
      healthConditions: healthConditions ?? this.healthConditions,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  bool get isComplete =>
      fullName != null &&
      weightKg != null &&
      heightCm != null &&
      age != null &&
      gender != null &&
      activityLevel != null &&
      monthlyIncome != null;
}
