class DailyLogEntry {
  final int? id;
  final int foodId;
  final String foodName;
  final String? displayName;
  final String mealType;
  final double servings;
  final String date;
  final double? calories;
  final double? protein;
  final double? carbs;
  final double? fat;
  final DateTime? createdAt;

  DailyLogEntry({
    this.id,
    required this.foodId,
    required this.foodName,
    this.displayName,
    required this.mealType,
    required this.servings,
    required this.date,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
    this.createdAt,
  });

  factory DailyLogEntry.fromJson(Map<String, dynamic> json) {
    // Parse nutrition array from backend
    double? calories;
    double? protein;
    double? carbs;
    double? fat;
    
    final nutrition = json['nutrition'];
    if (nutrition is List) {
      for (final n in nutrition) {
        final nutrient = n['nutrient']?.toString().toLowerCase() ?? '';
        final amount = (n['amount'] as num?)?.toDouble() ?? 0;
        if (nutrient == 'calories') {
          calories = amount;
        } else if (nutrient == 'protein') protein = amount;
        else if (nutrient == 'carbohydrates') carbs = amount;
        else if (nutrient == 'fat') fat = amount;
      }
    }
    
    return DailyLogEntry(
      id: json['id'],
      foodId: json['food_item_id'] ?? json['food_id'] ?? 0,
      foodName: json['display_name'] ?? json['food_name'] ?? json['name'] ?? '',
      displayName: json['display_name'],
      mealType: json['meal_type'] ?? 'snacks',
      servings: (json['portion_multiplier'] ?? json['servings'] ?? 1).toDouble(),
      date: json['log_date'] ?? json['date'] ?? DateTime.now().toIso8601String().split('T')[0],
      calories: calories ?? json['calories']?.toDouble(),
      protein: protein ?? json['protein']?.toDouble(),
      carbs: carbs ?? json['carbs']?.toDouble() ?? json['carbohydrates']?.toDouble(),
      fat: fat ?? json['fat']?.toDouble(),
      createdAt: json['logged_at'] != null 
          ? DateTime.parse(json['logged_at']) 
          : json['created_at'] != null 
              ? DateTime.parse(json['created_at']) 
              : null,
    );
  }

  String get title => displayName ?? foodName;
  
  String get mealEmoji {
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        return '🌅';
      case 'lunch':
        return '☀️';
      case 'dinner':
        return '🌙';
      case 'snacks':
        return '🍿';
      default:
        return '🍽️';
    }
  }
}
