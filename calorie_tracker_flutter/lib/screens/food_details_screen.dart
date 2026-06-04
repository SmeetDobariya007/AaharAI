import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/language_provider.dart';
import '../models/food_item.dart';

class FoodDetailsScreen extends StatefulWidget {
  final int foodId;
  
  const FoodDetailsScreen({super.key, required this.foodId});

  @override
  State<FoodDetailsScreen> createState() => _FoodDetailsScreenState();
}

class _FoodDetailsScreenState extends State<FoodDetailsScreen> {
  FoodItem? _foodItem;
  bool _isLoading = true;
  String? _selectedMeal;
  double _servings = 1.0;
  bool _isLogging = false;

  @override
  void initState() {
    super.initState();
    _loadFoodDetails();
  }

  Future<void> _loadFoodDetails() async {
    setState(() => _isLoading = true);
    try {
      final api = context.read<ApiService>();
      final item = await api.fetchFoodItem(widget.foodId);
      setState(() => _foodItem = item);
    } catch (e) {
      debugPrint('Error loading food details: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logToMeal() async {
    if (_selectedMeal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<LanguageProvider>().tr('select_meal_first')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLogging = true);

    try {
      final api = context.read<ApiService>();
      final today = DateTime.now().toIso8601String().split('T')[0];
      
      final result = await api.addDailyLog(
        date: today,
        foodId: widget.foodId,
        mealType: _selectedMeal!,
        servings: _servings,
      );

      if (result != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Added to ${_selectedMeal!}!'),
              backgroundColor: const Color(0xFF4CAF50),
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        throw Exception('Failed to log food');
      }
    } catch (e) {
      debugPrint('Error logging food: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.read<LanguageProvider>().tr('failed_log_food')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLogging = false);
    }
  }

  Future<void> _deleteFood() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(context.read<LanguageProvider>().tr('delete_food_title'), style: const TextStyle(color: Colors.white)),
        content: Text(
          '${context.read<LanguageProvider>().tr('delete_food_confirm')} "${_foodItem?.displayName}"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.read<LanguageProvider>().tr('cancel'), style: const TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.read<LanguageProvider>().tr('delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final api = context.read<ApiService>();
        await api.deleteFoodItem(widget.foodId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.read<LanguageProvider>().tr('food_deleted')),
              backgroundColor: const Color(0xFF4CAF50),
            ),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        debugPrint('Error deleting food: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.read<LanguageProvider>().tr('failed_delete')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _getCategoryEmoji(String? category) {
    return switch (category?.toLowerCase()) {
      'fruit' || 'fruits' => '🍎',
      'vegetable' || 'vegetables' => '🥬',
      'protein' || 'meat' => '🍖',
      'dairy' => '🧀',
      'grain' || 'grains' => '🌾',
      'beverage' || 'beverages' => '🥤',
      'snack' || 'snacks' => '🍿',
      'dessert' || 'desserts' => '🍰',
      'fast_food' => '🍔',
      'seafood' => '🐟',
      'detected' || 'ai' => '🤖',
      _ => '🍽️',
    };
  }

  String _getNutrientEmoji(String nutrient) {
    return switch (nutrient.toLowerCase()) {
      'calories' => '🔥',
      'protein' => '💪',
      'carbohydrates' || 'carbs' => '🍞',
      'fat' || 'fats' => '🧈',
      'fiber' => '🌾',
      'sugar' => '🍬',
      'sodium' => '🧂',
      'cholesterol' => '❤️',
      _ => '📊',
    };
  }

  Color _getNutrientColor(String nutrient) {
    return switch (nutrient.toLowerCase()) {
      'calories' => Colors.orange,
      'protein' => Colors.blue,
      'carbohydrates' || 'carbs' => Colors.amber,
      'fat' || 'fats' => Colors.purple,
      'fiber' => Colors.green,
      'sugar' => Colors.pink,
      _ => Colors.grey,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
        ),
      );
    }

    if (_foodItem == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Center(
          child: Text(
            context.read<LanguageProvider>().tr('food_not_found'),
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ),
      );
    }

    final lang = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: const Color(0xFF141414),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF4CAF50).withOpacity(0.3),
                      const Color(0xFF0A0A0A),
                    ],
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Text(
                        _getCategoryEmoji(_foodItem!.foodCategory),
                        style: const TextStyle(fontSize: 80),
                      ).animate().scale(duration: 400.ms, curve: Curves.bounceOut),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: _deleteFood,
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    _foodItem!.displayName ?? _foodItem!.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(duration: 400.ms),

                  const SizedBox(height: 10),

                  // Tags
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _foodItem!.foodCategory ?? 'Uncategorized',
                          style: const TextStyle(
                            color: Color(0xFF4CAF50),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (_foodItem!.source != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _foodItem!.source!,
                            style: const TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ).animate().fadeIn(delay: 100.ms),

                  const SizedBox(height: 15),

                  // Serving Size
                  if (_foodItem!.servingSize != null)
                    Text(
                      'Serving: ${_foodItem!.servingSize}',
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 16,
                      ),
                    ).animate().fadeIn(delay: 150.ms),

                  const SizedBox(height: 30),

                  // Nutrition Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141414),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.tr('nutrition_facts'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_foodItem!.nutritionValues != null &&
                            _foodItem!.nutritionValues!.isNotEmpty)
                          ..._foodItem!.nutritionValues!
                              .asMap()
                              .entries
                              .map((entry) => _buildNutritionRow(entry.value, entry.key))
                        else
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                lang.tr('no_nutrition_data'),
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),

                  const SizedBox(height: 25),

                  // Servings Selector
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141414),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.tr('servings'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: _servings > 0.5
                                  ? () => setState(() => _servings -= 0.5)
                                  : null,
                              icon: const Icon(Icons.remove_circle, size: 40),
                              color: _servings > 0.5 ? const Color(0xFF4CAF50) : Colors.grey,
                            ),
                            const SizedBox(width: 20),
                            Text(
                              _servings.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 20),
                            IconButton(
                              onPressed: () => setState(() => _servings += 0.5),
                              icon: const Icon(Icons.add_circle, size: 40),
                              color: const Color(0xFF4CAF50),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),

                  const SizedBox(height: 25),

                  // Meal Selector
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141414),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.tr('add_to_meal'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildMealButton('breakfast', '🌅', lang.tr('breakfast')),
                            _buildMealButton('lunch', '☀️', lang.tr('lunch')),
                            _buildMealButton('dinner', '🌙', lang.tr('dinner')),
                            _buildMealButton('snacks', '🍿', lang.tr('snacks')),
                          ],
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),

                  const SizedBox(height: 30),

                  // Add Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLogging ? null : _logToMeal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 8,
                        shadowColor: const Color(0xFF4CAF50).withOpacity(0.5),
                      ),
                      child: _isLogging
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              lang.tr('log_food'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.2),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionRow(NutritionValue nutrition, int index) {
    final emoji = _getNutrientEmoji(nutrition.nutrientName);
    final color = _getNutrientColor(nutrition.nutrientName);
    final unit = nutrition.nutrientName.toLowerCase() == 'calories' ? 'kcal' : 'g';
    final adjustedValue = nutrition.amount * _servings;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              nutrition.nutrientName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ),
          Text(
            '${adjustedValue.toStringAsFixed(1)} $unit',
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: (200 + index * 50).ms);
  }

  Widget _buildMealButton(String meal, String emoji, String label) {
    final isSelected = _selectedMeal == meal;

    return GestureDetector(
      onTap: () => setState(() => _selectedMeal = meal),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF4CAF50)
              : Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFF4CAF50) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
