import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/food_item.dart';
import '../models/daily_log.dart';
class PendingAnalysis {
  final String id;
  final Uint8List thumbnail;
  String status; // 'analyzing', 'done', 'error'
  Map<String, dynamic>? result;
  int? savedFoodId;
  
  PendingAnalysis({required this.id, required this.thumbnail, this.status = 'analyzing'});
}

class ApiService extends ChangeNotifier {
  // Python backend (FastAPI + Gemini + pgvector)
  // For Android emulator use: 10.0.2.2:8000
  // For physical device with adb reverse: localhost:8000
  static const String baseUrl = 'http://127.0.0.1:8000';

  // Google OAuth: your WEB OAuth client ID from Google Cloud Console.
  // Used as `serverClientId` on Android/iOS so the ID token's audience is
  // predictable for the backend to verify. On web, the client ID comes from
  // the <meta name="google-signin-client_id"> tag in web/index.html instead.
  static const String googleServerClientId =
      '289405452019-opd85k37oqk4s407mrsqqg54n3qmgqif.apps.googleusercontent.com';

  late final Dio _dio;

  List<FoodItem> _foodItems = [];
  List<DailyLogEntry> _dailyLog = [];
  bool _isLoading = false;
  
  // Auth state
  String? _token;
  Map<String, dynamic>? _userProfile;
  bool _isLoggedIn = false;
  
  // Pending food analyses
  final List<PendingAnalysis> _pendingAnalyses = [];

  List<FoodItem> get foodItems => _foodItems;
  List<DailyLogEntry> get dailyLog => _dailyLog;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  String? get token => _token;
  Map<String, dynamic>? get userProfile => _userProfile;
  String get userName => _userProfile?['name'] ?? 'User';
  List<PendingAnalysis> get pendingAnalyses => _pendingAnalyses;
  int get dailyCalorieGoal => _userProfile?['daily_calorie_goal'] ?? 2000;
  int get proteinGoal => _userProfile?['protein_goal_g'] ?? 50;
  int get carbGoal => _userProfile?['carb_goal_g'] ?? 250;
  int get fatGoal => _userProfile?['fat_goal_g'] ?? 70;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ));
    _loadToken();
  }

  // ==================== AUTH ====================

  Future<void> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    if (_token != null) {
      _dio.options.headers['Authorization'] = 'Bearer $_token';
      // Verify token is still valid by loading profile
      try {
        final response = await _dio.get('/auth/me');
        _userProfile = response.data as Map<String, dynamic>;
        _isLoggedIn = true;
      } catch (_) {
        // Token expired or invalid — clear it
        _token = null;
        _isLoggedIn = false;
        _dio.options.headers.remove('Authorization');
        await prefs.remove('auth_token');
      }
    }
    notifyListeners();
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    _isLoggedIn = true;
    _dio.options.headers['Authorization'] = 'Bearer $token';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    notifyListeners();
  }

  Future<Map<String, dynamic>?> register({
    required String email,
    required String password,
    required String name,
    double? heightCm,
    double? weightKg,
    int? age,
    String? gender,
    String? activityLevel,
    String? goalType,
  }) async {
    try {
      final response = await _dio.post('/auth/register', data: {
        'email': email,
        'password': password,
        'name': name,
        if (heightCm != null) 'height_cm': heightCm,
        if (weightKg != null) 'weight_kg': weightKg,
        if (age != null) 'age': age,
        if (gender != null) 'gender': gender,
        if (activityLevel != null) 'activity_level': activityLevel,
        if (goalType != null) 'goal_type': goalType,
      });

      final data = response.data as Map<String, dynamic>;
      await _saveToken(data['token']);
      
      // Load full profile after register
      await getProfile();
      
      return data;
    } on DioException catch (e) {
      final message = e.response?.data?['detail'] ?? 'Registration failed';
      throw Exception(message);
    }
  }

  Future<Map<String, dynamic>?> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      final data = response.data as Map<String, dynamic>;
      await _saveToken(data['token']);
      
      // Load full profile after login
      await getProfile();
      
      return data;
    } on DioException catch (e) {
      final message = e.response?.data?['detail'] ?? 'Login failed';
      throw Exception(message);
    }
  }

  /// Sign in with Google: runs the native/web Google flow to get an ID token,
  /// posts it to the backend (`/auth/google`) which verifies it and returns
  /// our own app JWT. Reuses the same token plumbing as email/password login.
  Future<void> loginWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        // serverClientId is for Android/iOS; on web the client ID is read
        // from the index.html meta tag, so leave it null there.
        serverClientId: kIsWeb ? null : googleServerClientId,
      );

      final account = await googleSignIn.signIn();
      if (account == null) return; // user cancelled the picker

      final auth = await account.authentication;
      final idToken = auth.idToken;
      final accessToken = auth.accessToken;
      // On web the plugin returns an access token (idToken is usually null);
      // on Android it returns an ID token. Send whatever we got — the backend
      // handles both.
      if (idToken == null && accessToken == null) {
        throw Exception('Google sign-in did not return a token');
      }

      final response = await _dio.post('/auth/google', data: {
        if (idToken != null) 'id_token': idToken,
        if (accessToken != null) 'access_token': accessToken,
      });
      final data = response.data as Map<String, dynamic>;
      await _saveToken(data['token']);
      await getProfile();
    } on DioException catch (e) {
      final message = e.response?.data?['detail'] ?? 'Google sign-in failed';
      throw Exception(message);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post('/auth/forgot-password', data: {'email': email});
    } on DioException catch (e) {
      final message = e.response?.data?['detail'] ?? 'Request failed';
      throw Exception(message);
    }
  }

  Future<String> verifyOtp(String email, String otp) async {
    try {
      final response = await _dio.post('/auth/verify-otp', data: {'email': email, 'otp': otp});
      return (response.data as Map<String, dynamic>)['reset_token'] as String;
    } on DioException catch (e) {
      final message = e.response?.data?['detail'] ?? 'Invalid OTP';
      throw Exception(message);
    }
  }

  Future<void> resetPassword(String resetToken, String newPassword) async {
    try {
      await _dio.post('/auth/reset-password', data: {
        'reset_token': resetToken,
        'new_password': newPassword,
      });
    } on DioException catch (e) {
      final message = e.response?.data?['detail'] ?? 'Reset failed';
      throw Exception(message);
    }
  }

  Future<Map<String, dynamic>?> getProfile() async {
    try {
      final response = await _dio.get('/auth/me');
      _userProfile = response.data as Map<String, dynamic>;
      notifyListeners();
      return _userProfile;
    } catch (e) {
      debugPrint('Error fetching profile: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateProfile({
    String? name,
    double? heightCm,
    double? weightKg,
    int? age,
    String? gender,
    String? activityLevel,
    String? goalType,
  }) async {
    try {
      final response = await _dio.put('/auth/profile', data: {
        if (name != null) 'name': name,
        if (heightCm != null) 'height_cm': heightCm,
        if (weightKg != null) 'weight_kg': weightKg,
        if (age != null) 'age': age,
        if (gender != null) 'gender': gender,
        if (activityLevel != null) 'activity_level': activityLevel,
        if (goalType != null) 'goal_type': goalType,
      });
      
      // Refresh profile after update
      await getProfile();
      
      return response.data as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      return null;
    }
  }

  Future<void> logout() async {
    _token = null;
    _isLoggedIn = false;
    _userProfile = null;
    _dio.options.headers.remove('Authorization');
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    notifyListeners();
  }

  // ==================== FOOD ITEMS ====================

  Future<List<FoodItem>> fetchFoodItems() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _dio.get('/food-items');
      final data = response.data;
      List items;
      if (data is Map) {
        items = data['items'] as List? ?? [];
      } else {
        items = data as List;
      }
      _foodItems = items.map((json) => FoodItem.fromJson(json)).toList();
      return _foodItems;
    } catch (e) {
      debugPrint('Error fetching food items: $e');
      return [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<FoodItem?> getFoodItem(int id) async {
    try {
      final response = await _dio.get('/food-items/$id');
      return FoodItem.fromJson(response.data);
    } catch (e) {
      debugPrint('Error fetching food item: $e');
      return null;
    }
  }

  // Alias for getFoodItem
  Future<FoodItem?> fetchFoodItem(int id) => getFoodItem(id);

  Future<FoodItem?> createFoodItem(FoodItem item) async {
    try {
      final response = await _dio.post('/food-items', data: item.toJson());
      final newItem = FoodItem.fromJson(response.data);
      _foodItems.insert(0, newItem);
      notifyListeners();
      return newItem;
    } catch (e) {
      debugPrint('Error creating food item: $e');
      return null;
    }
  }

  Future<bool> deleteFoodItem(int id) async {
    try {
      await _dio.delete('/food-items/$id');
      _foodItems.removeWhere((item) => item.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting food item: $e');
      return false;
    }
  }

  // ==================== NUTRITION ====================

  Future<Map<String, dynamic>?> getFoodNutrition(int foodId) async {
    try {
      final response = await _dio.get('/food-items/$foodId/nutrition');
      return response.data;
    } catch (e) {
      debugPrint('Error fetching nutrition: $e');
      return null;
    }
  }

  Future<bool> addNutritionValue({
    required int foodId,
    required int nutrientId,
    required double amount,
    String source = 'manual',
    double confidenceScore = 1.0,
  }) async {
    try {
      await _dio.post('/food-items/$foodId/nutrition', data: {
        'nutrient_id': nutrientId,
        'amount': amount,
        'source': source,
        'confidence_score': confidenceScore,
      });
      return true;
    } catch (e) {
      debugPrint('Error adding nutrition: $e');
      return false;
    }
  }

  // ==================== SEARCH ====================

  Future<List<FoodItem>> searchFood(String query) async {
    try {
      final response = await _dio.get('/search', queryParameters: {'q': query});
      final data = response.data;
      List results;
      if (data is Map) {
        results = data['results'] as List? ?? [];
      } else {
        results = data as List;
      }
      return results.map((json) => FoodItem.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error searching: $e');
      return [];
    }
  }

  // ==================== DAILY LOG ====================

  Future<Map<String, dynamic>?> fetchDailyLogRaw(String date) async {
    try {
      final response = await _dio.get('/daily-log', queryParameters: {'date': date});
      return response.data as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error fetching daily log: $e');
      return null;
    }
  }

  Future<List<DailyLogEntry>> fetchDailyLog(String date) async {
    try {
      final response = await _dio.get('/daily-log', queryParameters: {'date': date});
      final data = response.data as Map<String, dynamic>;
      final meals = data['meals'] as List? ?? [];
      _dailyLog = meals
          .map((json) => DailyLogEntry.fromJson(json))
          .toList();
      notifyListeners();
      return _dailyLog;
    } catch (e) {
      debugPrint('Error fetching daily log: $e');
      return [];
    }
  }

  Future<bool> addToDailyLog({
    required int foodId,
    required String mealType,
    required double servings,
    String? date,
  }) async {
    try {
      await _dio.post('/daily-log', data: {
        'food_id': foodId,
        'meal_type': mealType,
        'servings': servings,
        'date': date ?? DateTime.now().toIso8601String().split('T')[0],
      });
      return true;
    } catch (e) {
      debugPrint('Error adding to daily log: $e');
      return false;
    }
  }

  // Alias for addToDailyLog
  Future<Map<String, dynamic>?> addDailyLog({
    required String date,
    required int foodId,
    required String mealType,
    required double servings,
  }) async {
    final success = await addToDailyLog(
      foodId: foodId,
      mealType: mealType,
      servings: servings,
      date: date,
    );
    return success ? {'success': true} : null;
  }
 
  Future<bool> deleteDailyLogEntry(int logId) async {
    try {
      await _dio.delete('/daily-log/$logId');
      _dailyLog.removeWhere((e) => e.id == logId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting daily log entry: $e');
      return false;
    }
  }

  // ==================== AI ANALYSIS ====================

  Future<Map<String, dynamic>?> analyzeFood(List<int> imageBytes, {String filename = 'food.jpg'}) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          imageBytes,
          filename: filename,
        ),
      });

      final response = await _dio.post(
        '/analyze-food',
        data: formData,
        options: Options(
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      return response.data;
    } catch (e) {
      debugPrint('Error analyzing food: $e');
      return null;
    }
  }

  /// Analyze food in background — adds to pending list, returns immediately
  void analyzeFoodInBackground(Uint8List imageBytes, {String filename = 'food.jpg'}) {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final pending = PendingAnalysis(id: id, thumbnail: imageBytes);
    _pendingAnalyses.insert(0, pending);
    notifyListeners();

    // Run analysis in background
    _runBackgroundAnalysis(pending, imageBytes, filename);
  }

  Future<void> _runBackgroundAnalysis(PendingAnalysis pending, Uint8List imageBytes, String filename) async {
    try {
      final rawResult = await analyzeFood(imageBytes, filename: filename);
      if (rawResult == null) {
        pending.status = 'error';
        notifyListeners();
        return;
      }

      // Extract first item from response
      final items = rawResult['items'] as List? ?? [];
      if (items.isEmpty) {
        pending.status = 'error';
        notifyListeners();
        return;
      }

      final item = items[0] as Map<String, dynamic>;
      final matched = item['matched_food'] as Map<String, dynamic>?;
      final estimatedGrams = item['estimated_weight_grams'] ?? 100;

      // Extract nutrition from the new hybrid response format
      // Backend returns: nutrition.nutrients (calculated values), nutrition.source
      Map<String, dynamic>? nutrition;
      String nutritionSource = 'unknown';
      
      final nutritionResult = item['nutrition'] as Map<String, dynamic>?;
      if (nutritionResult != null) {
        final nutrients = nutritionResult['nutrients'] as Map<String, dynamic>?;
        if (nutrients != null) {
          nutrition = {};
          nutrients.forEach((key, value) {
            if (value is num) {
              nutrition![key] = value;
            }
          });
          nutritionSource = nutritionResult['source'] ?? 'database_calculated';
        }
      }
      
      // Fallback to Gemini estimate if no calculated nutrition
      if (nutrition == null || nutrition.isEmpty) {
        final geminiEstimate = item['gemini_estimate'] as Map<String, dynamic>?;
        if (geminiEstimate != null) {
          nutrition = {};
          geminiEstimate.forEach((key, value) {
            if (value is num) nutrition![key] = value;
          });
          nutritionSource = 'gemini_estimated';
        }
      }

      final foodName = item['name'] ?? matched?['name'] ?? 'Unknown Food';
      
      pending.result = {
        'food_name': foodName,
        'confidence': item['confidence'] ?? 0.85,
        'category': item['category'] ?? 'detected',
        'serving_size': '${estimatedGrams}g',
        'quantity': item['quantity'] ?? '${estimatedGrams}g',
        'nutrition': nutrition,
        'nutrition_source': nutritionSource,
        'estimated_weight_grams': estimatedGrams,
        'matched_food_id': matched?['id'],
        'matched_food_name': matched?['name'],
      };

      // Auto-save food item + add to daily log
      try {
        final foodItem = await createFoodItem(FoodItem(
          name: foodName.toString().toLowerCase().replaceAll(' ', '_').replaceAll(RegExp(r'[^a-z0-9_]'), ''),
          displayName: foodName,
          foodCategory: pending.result!['category'] ?? 'detected',
          source: 'AI',
          servingSize: pending.result!['serving_size'] ?? '1 serving',
        ));

        if (foodItem != null) {
          pending.savedFoodId = foodItem.id;
          
          // Save nutrition values
          if (nutrition != null) {
            final nutrientMap = {
              'calories': 1, 'protein': 2, 'carbohydrates': 3,
              'fat': 4, 'fiber': 5, 'sugar': 6,
            };
            for (final entry in nutrition.entries) {
              final nutrientId = nutrientMap[entry.key.toLowerCase()];
              if (nutrientId != null && entry.value != null) {
                await addNutritionValue(
                  foodId: foodItem.id!,
                  nutrientId: nutrientId,
                  amount: (entry.value as num).toDouble(),
                  source: 'AI',
                );
              }
            }
          }
          
          // Add to today's daily log
          await addToDailyLog(
            foodId: foodItem.id!,
            mealType: _guessMealType(),
            servings: 1.0,
          );
          
          // Refresh daily log so home screen updates calorie counts
          final today = DateTime.now().toIso8601String().split('T')[0];
          await fetchDailyLog(today);
        }
      } catch (e) {
        debugPrint('Error auto-saving food: $e');
      }
      
      pending.status = 'done';
      notifyListeners();
    } catch (e) {
      debugPrint('Error in background analysis: $e');
      pending.status = 'error';
      notifyListeners();
    }
  }

  String _guessMealType() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'breakfast';
    if (hour < 15) return 'lunch';
    if (hour < 18) return 'snacks';
    return 'dinner';
  }

  void removePendingAnalysis(String id) {
    _pendingAnalyses.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // ==================== NUTRIENTS ====================

  Future<List<Map<String, dynamic>>> fetchNutrients() async {
    try {
      final response = await _dio.get('/nutrients');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      debugPrint('Error fetching nutrients: $e');
      return [];
    }
  }
}
