class FoodItem {
  final int? id;
  final String name;
  final String? displayName;
  final String? barcode;
  final String? foodCategory;
  final String? source;
  final String? externalId;
  final String? servingSize;
  final DateTime? createdAt;
  final DateTime? lastUpdated;
  final List<NutritionValue>? nutritionValues;

  FoodItem({
    this.id,
    required this.name,
    this.displayName,
    this.barcode,
    this.foodCategory,
    this.source,
    this.externalId,
    this.servingSize,
    this.createdAt,
    this.lastUpdated,
    this.nutritionValues,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'],
      name: json['name'] ?? '',
      displayName: json['display_name'],
      barcode: json['barcode'],
      foodCategory: json['food_category'],
      source: json['source'],
      externalId: json['external_id'],
      servingSize: json['serving_size'],
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : null,
      lastUpdated: json['last_updated'] != null 
          ? DateTime.parse(json['last_updated']) 
          : null,
      nutritionValues: json['nutrition'] != null
          ? (json['nutrition'] as List).map((n) => NutritionValue.fromJson(n)).toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'display_name': displayName,
      'barcode': barcode,
      'food_category': foodCategory,
      'source': source,
      'external_id': externalId,
      'serving_size': servingSize,
    };
  }

  String get title => displayName ?? name;
}

class NutritionValue {
  final int id;
  final String nutrient;
  final String unit;
  final double amount;
  final String? source;
  final double? confidenceScore;

  // Alias for nutrient
  String get nutrientName => nutrient;

  NutritionValue({
    required this.id,
    required this.nutrient,
    required this.unit,
    required this.amount,
    this.source,
    this.confidenceScore,
  });

  factory NutritionValue.fromJson(Map<String, dynamic> json) {
    return NutritionValue(
      id: json['id'],
      nutrient: json['nutrient'] ?? '',
      unit: json['unit'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      source: json['source'],
      confidenceScore: json['confidence_score']?.toDouble(),
    );
  }
}
