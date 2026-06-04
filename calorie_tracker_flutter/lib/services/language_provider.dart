import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const _key = 'app_language';
  String _language = 'en'; // 'en' or 'gu'

  String get language => _language;
  bool get isGujarati => _language == 'gu';

  LanguageProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _language = prefs.getString(_key) ?? 'en';
    notifyListeners();
  }

  Future<void> toggle() async {
    _language = _language == 'en' ? 'gu' : 'en';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _language);
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    if (_language == lang) return;
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, _language);
    notifyListeners();
  }

  String tr(String key) {
    final map = _language == 'gu' ? _gu : _en;
    return map[key] ?? _en[key] ?? key;
  }

  // ======== English ========
  static const Map<String, String> _en = {
    // Login
    'app_name': 'AaharAI',
    'app_subtitle': 'AI-Powered Nutrition Tracker',
    'welcome_back': 'Welcome Back',
    'sign_in_subtitle': 'Sign in to continue tracking',
    'email': 'Email',
    'password': 'Password',
    'forgot_password': 'Forgot Password?',
    'sign_in': 'Sign In',
    'no_account': "Don't have an account? ",
    'create_account': 'Create Account',
    'fill_all_fields': 'Please fill in all fields',

    // Register Step 1
    'lets_get_started': "Let's get you started on your journey",
    'full_name': 'Full Name',
    'continue_btn': 'Continue',
    'password_min_6': 'Password must be at least 6 characters',

    // Register Step 2
    'measure_yourself': 'Measure yourself',
    'nutrition_plan_subtitle': "We'll calculate your perfect nutrition plan",
    'height_cm': 'Height (cm)',
    'weight_kg': 'Weight (kg)',
    'age': 'Age',
    'gender': 'Gender',
    'male': '♂ Male',
    'female': '♀ Female',
    'activity': 'Activity',
    'sedentary': '🪑 Sedentary',
    'light': '🚶 Light',
    'moderate': '🏃 Moderate',
    'active': '🏋️ Active',
    'intense': '⚡ Intense',
    'goal': 'Goal',
    'fat_loss': '🔥 Fat Loss',
    'maintain': '⚖️ Maintain',
    'lean_bulk': '📈 Lean Bulk',
    'muscle': '💪 Muscle',

    // Register Step 3 (Celebration)
    'you_are_awesome': 'You are Awesome',
    'ready_to_jump': 'Ready to Jump in!',
    'tap_to_launch': 'Tap anywhere to launch 🚀',

    // Forgot Password
    'reset_password': 'Reset Password',
    'enter_otp': 'Enter OTP',
    'new_password': 'New Password',
    'send_to_email': "We'll send a code to your email",
    'check_inbox': 'Check your inbox for the 6-digit code',
    'choose_new_password': 'Choose a new secure password',
    'enter_email': 'Please enter your email',
    'email_address': 'Email address',
    'send_otp': 'Send OTP',
    'six_digit_code': '6-digit code',
    'enter_6_digit': 'Enter the 6-digit code',
    'resend_code': 'Resend code',
    'verify_code': 'Verify Code',
    'new_password_label': 'New password',
    'confirm_password': 'Confirm password',
    'fill_both_fields': 'Please fill in both fields',
    'passwords_no_match': 'Passwords do not match',
    'update_password': 'Update Password',
    'password_updated': 'Password updated! Please sign in.',

    // Daily Log (Home)
    'aahar_ai': 'Aahar AI',
    'calories_left': 'Calories left',
    'protein_left': 'Protein left',
    'carbs_left': 'Carbs left',
    'fats_left': 'Fats left',
    'health_score': 'Health score',
    'recently_added': 'Recently added foods',
    'add_first_meal': 'Tap + to add your first meal of the day',
    'analyzing': 'Analyzing...',
    'analysis_failed': 'Analysis failed',
    'tap_to_retry': 'Tap to retry',
    'insight_start': 'Start logging your meals to see your health score improve!',
    'insight_great': "Great job! You're hitting your nutrition targets. Keep it up! 💪",
    'insight_good': 'Good progress! Try to balance protein and carbs more evenly.',
    'insight_low': "Carbs and fat are on track. You're low in calories and protein, which can slow weight loss and impact muscle retention.",

    // Bottom Nav
    'home': 'Home',
    'progress': 'Progress',
    'foods': 'Foods',
    'profile': 'Profile',

    // Progress placeholder
    'progress_subtitle': 'Charts & trends coming soon',

    // Food List
    'food_database': '🍽️ Food Database',
    'search_foods': 'Search foods...',
    'scan_food_ai': 'Scan Food with AI',
    'no_foods_found': 'No foods found for',
    'no_foods_db': 'No foods in database',
    'try_scanning': 'Try scanning a food or adding manually',

    // Food Details
    'food_not_found': 'Food not found',
    'nutrition_facts': '📊 Nutrition Facts',
    'no_nutrition_data': 'No nutrition data available',
    'servings': '🍴 Servings',
    'add_to_meal': '⏰ Add to Meal',
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'dinner': 'Dinner',
    'snacks': 'Snacks',
    'log_food': '✅ Log Food',
    'select_meal_first': 'Please select a meal first',
    'added_to': 'Added to',
    'failed_log_food': 'Failed to log food',
    'delete_food_title': 'Delete Food?',
    'delete_food_confirm': 'Are you sure you want to delete',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'food_deleted': 'Food deleted',
    'failed_delete': 'Failed to delete food',

    // Add Food
    'add_new_food': '➕ Add New Food',
    'basic_info': '📝 Basic Information',
    'food_name': 'Food Name',
    'food_name_hint': 'e.g., Grilled Chicken Breast',
    'serving_size': 'Serving Size',
    'serving_size_hint': 'e.g., 100g, 1 cup, 1 piece',
    'category': '📁 Category',
    'per_serving': 'Per serving (optional)',
    'calories': 'Calories',
    'protein': 'Protein',
    'carbs': 'Carbs',
    'fat': 'Fat',
    'fiber': 'Fiber',
    'sugar': 'Sugar',
    'add_food': '✅ Add Food',
    'failed_add_food': 'Failed to add food',
    'field_required': 'This field is required',
    'cat_fruit': 'Fruit',
    'cat_vegetable': 'Vegetable',
    'cat_protein': 'Protein',
    'cat_dairy': 'Dairy',
    'cat_grains': 'Grains',
    'cat_beverage': 'Beverage',
    'cat_snack': 'Snack',
    'cat_dessert': 'Dessert',
    'cat_fast_food': 'Fast Food',
    'cat_seafood': 'Seafood',
    'cat_other': 'Other',

    // Camera
    'opening_camera': 'Opening camera...',
    'no_photo': 'No photo captured',
    'camera_btn': '📷 Camera',
    'gallery_btn': '🖼️ Gallery',
    'preview': 'Preview',
    'retake': 'Retake',
    'scan': 'Scan',
    'pick_gallery': 'Pick from gallery',
    'failed_camera': 'Failed to open camera',

    // Profile
    'body_mass_index': 'Body Mass Index',
    'not_calculated': 'Not calculated yet',
    'add_metrics': 'Tap ✏️ to add your age & metrics',
    'daily_targets': 'Daily Targets',
    'calories_per_day': 'calories / day',
    'body_metrics': 'Body Metrics',
    'height': 'Height',
    'weight': 'Weight',
    'edit_body_metrics': 'Edit Body Metrics',
    'save_recalculate': 'Save & Recalculate',
    'streak': 'Streak',
    'days': 'days',
    'log_out': 'Log Out',
    'underweight': 'Underweight',
    'normal': 'Normal',
    'overweight': 'Overweight',
    'obese': 'Obese',
    'unknown': 'Unknown',
    'activity_sedentary': 'Sedentary',
    'activity_light': 'Light',
    'activity_moderate': 'Moderate',
    'activity_active': 'Active',
    'activity_very_active': 'Very Active',
    'goal_fat_loss': '🔥 Fat Loss',
    'goal_maintenance': '⚖️ Maintenance',
    'goal_lean_bulk': '📈 Lean Bulk',
    'goal_muscle_gain': '💪 Muscle Gain',

    // Language
    'language': 'Language',
    'english': 'EN',
    'gujarati': 'ગુ',
  };

  // ======== Gujarati ========
  static const Map<String, String> _gu = {
    // Login
    'app_name': 'આહારAI',
    'app_subtitle': 'AI-સંચાલિત પોષણ ટ્રેકર',
    'welcome_back': 'પાછા આવો છો',
    'sign_in_subtitle': 'ટ્રેકિંગ ચાલુ રાખવા સાઇન ઇન કરો',
    'email': 'ઇમેઇલ',
    'password': 'પાસવર્ડ',
    'forgot_password': 'પાસવર્ડ ભૂલી ગયા?',
    'sign_in': 'સાઇન ઇન',
    'no_account': 'ખાતું નથી? ',
    'create_account': 'ખાતું બનાવો',
    'fill_all_fields': 'કૃપા કરીને બધા ફીલ્ડ ભરો',

    // Register Step 1
    'lets_get_started': 'ચાલો તમારી યાત્રા શરૂ કરીએ',
    'full_name': 'પૂરું નામ',
    'continue_btn': 'આગળ વધો',
    'password_min_6': 'પાસવર્ડ ઓછામાં ઓછો 6 અક્ષરનો હોવો જોઈએ',

    // Register Step 2
    'measure_yourself': 'તમારું માપ લો',
    'nutrition_plan_subtitle': 'અમે તમારી સંપૂર્ણ પોષણ યોજના બનાવીશું',
    'height_cm': 'ઊંચાઈ (cm)',
    'weight_kg': 'વજન (kg)',
    'age': 'ઉંમર',
    'gender': 'લિંગ',
    'male': '♂ પુરુષ',
    'female': '♀ સ્ત્રી',
    'activity': 'પ્રવૃત્તિ',
    'sedentary': '🪑 બેઠાડુ',
    'light': '🚶 હળવી',
    'moderate': '🏃 મધ્યમ',
    'active': '🏋️ સક્રિય',
    'intense': '⚡ તીવ્ર',
    'goal': 'લક્ષ્ય',
    'fat_loss': '🔥 ચરબી ઘટાડો',
    'maintain': '⚖️ જાળવણી',
    'lean_bulk': '📈 લીન બલ્ક',
    'muscle': '💪 સ્નાયુ',

    // Register Step 3 (Celebration)
    'you_are_awesome': 'તમે અદ્ભુત છો',
    'ready_to_jump': 'શરૂ કરવા તૈયાર!',
    'tap_to_launch': 'લોન્ચ કરવા ક્યાંય ટેપ કરો 🚀',

    // Forgot Password
    'reset_password': 'પાસવર્ડ રીસેટ',
    'enter_otp': 'OTP દાખલ કરો',
    'new_password': 'નવો પાસવર્ડ',
    'send_to_email': 'અમે તમારા ઇમેઇલ પર કોડ મોકલીશું',
    'check_inbox': '6-અંકનો કોડ માટે ઇનબોક્સ તપાસો',
    'choose_new_password': 'નવો સુરક્ષિત પાસવર્ડ પસંદ કરો',
    'enter_email': 'કૃપા કરીને ઇમેઇલ દાખલ કરો',
    'email_address': 'ઇમેઇલ સરનામું',
    'send_otp': 'OTP મોકલો',
    'six_digit_code': '6-અંકનો કોડ',
    'enter_6_digit': '6-અંકનો કોડ દાખલ કરો',
    'resend_code': 'ફરીથી કોડ મોકલો',
    'verify_code': 'કોડ ચકાસો',
    'new_password_label': 'નવો પાસવર્ડ',
    'confirm_password': 'પાસવર્ડ ખાતરી',
    'fill_both_fields': 'કૃપા કરીને બંને ફીલ્ડ ભરો',
    'passwords_no_match': 'પાસવર્ડ મેચ થતા નથી',
    'update_password': 'પાસવર્ડ અપડેટ',
    'password_updated': 'પાસવર્ડ અપડેટ થયો! સાઇન ઇન કરો.',

    // Daily Log (Home)
    'aahar_ai': 'આહાર AI',
    'calories_left': 'બાકી કેલરી',
    'protein_left': 'બાકી પ્રોટીન',
    'carbs_left': 'બાકી કાર્બ્સ',
    'fats_left': 'બાકી ફેટ',
    'health_score': 'આરોગ્ય સ્કોર',
    'recently_added': 'તાજેતરમાં ઉમેરેલા ખોરાક',
    'add_first_meal': 'દિવસનું પ્રથમ ભોજન ઉમેરવા + દબાવો',
    'analyzing': 'વિશ્લેષણ થઈ રહ્યું છે...',
    'analysis_failed': 'વિશ્લેષણ નિષ્ફળ',
    'tap_to_retry': 'ફરી પ્રયાસ કરવા ટેપ કરો',
    'insight_start': 'તમારો આરોગ્ય સ્કોર સુધારવા ભોજન લોગ કરવાનું શરૂ કરો!',
    'insight_great': 'શાબાશ! તમે પોષણ લક્ષ્ય પૂરા કરી રહ્યા છો. ચાલુ રાખો! 💪',
    'insight_good': 'સારી પ્રગતિ! પ્રોટીન અને કાર્બ્સ સંતુલિત કરવાનો પ્રયાસ કરો.',
    'insight_low': 'કાર્બ્સ અને ફેટ યોગ્ય છે. કેલરી અને પ્રોટીન ઓછા છે, જે વજન ઘટાડો ધીમો કરી શકે છે.',

    // Bottom Nav
    'home': 'હોમ',
    'progress': 'પ્રગતિ',
    'foods': 'ખોરાક',
    'profile': 'પ્રોફાઇલ',

    // Progress placeholder
    'progress_subtitle': 'ચાર્ટ અને ટ્રેન્ડ ટૂંક સમયમાં',

    // Food List
    'food_database': '🍽️ ખોરાક ડેટાબેઝ',
    'search_foods': 'ખોરાક શોધો...',
    'scan_food_ai': 'AI થી ખોરાક સ્કેન કરો',
    'no_foods_found': 'માટે કોઈ ખોરાક મળ્યો નથી',
    'no_foods_db': 'ડેટાબેઝમાં કોઈ ખોરાક નથી',
    'try_scanning': 'ખોરાક સ્કેન કરો અથવા મેન્યુઅલી ઉમેરો',

    // Food Details
    'food_not_found': 'ખોરાક મળ્યો નથી',
    'nutrition_facts': '📊 પોષણ માહિતી',
    'no_nutrition_data': 'પોષણ ડેટા ઉપલબ્ધ નથી',
    'servings': '🍴 સર્વિંગ',
    'add_to_meal': '⏰ ભોજનમાં ઉમેરો',
    'breakfast': 'નાસ્તો',
    'lunch': 'બપોરનું ભોજન',
    'dinner': 'રાતનું ભોજન',
    'snacks': 'નાસ્તા',
    'log_food': '✅ ખોરાક લોગ કરો',
    'select_meal_first': 'કૃપા કરીને પહેલા ભોજન પસંદ કરો',
    'added_to': 'માં ઉમેર્યું',
    'failed_log_food': 'ખોરાક લોગ કરવામાં નિષ્ફળ',
    'delete_food_title': 'ખોરાક કાઢી નાખો?',
    'delete_food_confirm': 'શું તમે ખરેખર કાઢી નાખવા માંગો છો',
    'cancel': 'રદ કરો',
    'delete': 'કાઢી નાખો',
    'food_deleted': 'ખોરાક કાઢી નાખ્યો',
    'failed_delete': 'ખોરાક કાઢી નાખવામાં નિષ્ફળ',

    // Add Food
    'add_new_food': '➕ નવો ખોરાક ઉમેરો',
    'basic_info': '📝 મૂળભૂત માહિતી',
    'food_name': 'ખોરાકનું નામ',
    'food_name_hint': 'દા.ત., ગ્રિલ્ડ ચિકન બ્રેસ્ટ',
    'serving_size': 'સર્વિંગ સાઈઝ',
    'serving_size_hint': 'દા.ત., 100g, 1 કપ, 1 નંગ',
    'category': '📁 શ્રેણી',
    'per_serving': 'પ્રતિ સર્વિંગ (વૈકલ્પિક)',
    'calories': 'કેલરી',
    'protein': 'પ્રોટીન',
    'carbs': 'કાર્બ્સ',
    'fat': 'ફેટ',
    'fiber': 'ફાઇબર',
    'sugar': 'ખાંડ',
    'add_food': '✅ ખોરાક ઉમેરો',
    'failed_add_food': 'ખોરાક ઉમેરવામાં નિષ્ફળ',
    'field_required': 'આ ફીલ્ડ ફરજિયાત છે',
    'cat_fruit': 'ફળ',
    'cat_vegetable': 'શાકભાજી',
    'cat_protein': 'પ્રોટીન',
    'cat_dairy': 'ડેરી',
    'cat_grains': 'અનાજ',
    'cat_beverage': 'પીણું',
    'cat_snack': 'નાસ્તો',
    'cat_dessert': 'મીઠાઈ',
    'cat_fast_food': 'ફાસ્ટ ફૂડ',
    'cat_seafood': 'સીફૂડ',
    'cat_other': 'અન્ય',

    // Camera
    'opening_camera': 'કેમેરા ખુલી રહ્યો છે...',
    'no_photo': 'કોઈ ફોટો લેવાયો નથી',
    'camera_btn': '📷 કેમેરા',
    'gallery_btn': '🖼️ ગેલેરી',
    'preview': 'પ્રીવ્યૂ',
    'retake': 'ફરી લો',
    'scan': 'સ્કેન',
    'pick_gallery': 'ગેલેરીમાંથી પસંદ કરો',
    'failed_camera': 'કેમેરા ખોલવામાં નિષ્ફળ',

    // Profile
    'body_mass_index': 'બોડી માસ ઇન્ડેક્સ',
    'not_calculated': 'હજુ ગણતરી થઈ નથી',
    'add_metrics': 'ઉંમર અને માપ ઉમેરવા ✏️ દબાવો',
    'daily_targets': 'દૈનિક લક્ષ્ય',
    'calories_per_day': 'કેલરી / દિવસ',
    'body_metrics': 'શારીરિક માપ',
    'height': 'ઊંચાઈ',
    'weight': 'વજન',
    'edit_body_metrics': 'શારીરિક માપ સંપાદિત કરો',
    'save_recalculate': 'સાચવો અને ફરી ગણો',
    'streak': 'સ્ટ્રીક',
    'days': 'દિવસ',
    'log_out': 'લોગ આઉટ',
    'underweight': 'ઓછું વજન',
    'normal': 'સામાન્ય',
    'overweight': 'વધુ વજન',
    'obese': 'મેદસ્વી',
    'unknown': 'અજ્ઞાત',
    'activity_sedentary': 'બેઠાડુ',
    'activity_light': 'હળવી',
    'activity_moderate': 'મધ્યમ',
    'activity_active': 'સક્રિય',
    'activity_very_active': 'ખૂબ સક્રિય',
    'goal_fat_loss': '🔥 ચરબી ઘટાડો',
    'goal_maintenance': '⚖️ જાળવણી',
    'goal_lean_bulk': '📈 લીન બલ્ક',
    'goal_muscle_gain': '💪 સ્નાયુ વૃદ્ધિ',

    // Language
    'language': 'ભાષા',
    'english': 'EN',
    'gujarati': 'ગુ',
  };
}
