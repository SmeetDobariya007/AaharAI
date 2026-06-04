import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/language_provider.dart';
import '../models/daily_log.dart';

class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({super.key});

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

class _DailyLogScreenState extends State<DailyLogScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDailyLog());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadDailyLog() async {
    setState(() => _isLoading = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final api = context.read<ApiService>();
    await api.fetchDailyLog(dateStr);
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  List<DailyLogEntry> get _logEntries => context.read<ApiService>().dailyLog;
  double get totalCalories => _logEntries.fold(0.0, (sum, e) => sum + (e.calories ?? 0) * e.servings);
  double get totalProtein => _logEntries.fold(0.0, (sum, e) => sum + (e.protein ?? 0) * e.servings);
  double get totalCarbs => _logEntries.fold(0.0, (sum, e) => sum + (e.carbs ?? 0) * e.servings);
  double get totalFat => _logEntries.fold(0.0, (sum, e) => sum + (e.fat ?? 0) * e.servings);

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDailyLog,
          color: const Color(0xFF4CAF50),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(lang),
                const SizedBox(height: 12),
                _buildWeekSelector(),
                const SizedBox(height: 20),
                _buildDashboardCards(lang),
                const SizedBox(height: 8),
                _buildPageIndicator(),
                const SizedBox(height: 24),
                _buildRecentlyAddedFoods(lang),
                const SizedBox(height: 100), // Bottom spacing for nav
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================
  // HEADER: Logo + Streak
  // ============================
  Widget _buildHeader(LanguageProvider lang) {
    final api = context.watch<ApiService>();
    final streak = api.userProfile?['current_streak'] ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          const Text('🍎', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 8),
          Text(
            lang.tr('aahar_ai'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Text('🔥', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 4),
                Text(
                  '$streak',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  // ============================
  // WEEK DAY SELECTOR
  // ============================
  Widget _buildWeekSelector() {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1)); // Monday

    return SizedBox(
      height: 70,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(7, (i) {
            final day = weekStart.add(Duration(days: i));
            final isSelected = day.day == _selectedDate.day &&
                day.month == _selectedDate.month &&
                day.year == _selectedDate.year;
            final isToday = day.day == now.day && day.month == now.month;
            final dayName = DateFormat('E').format(day).substring(0, 3);

            return GestureDetector(
              onTap: () {
                setState(() => _selectedDate = day);
                _loadDailyLog();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 44,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: isSelected ? const Color(0xFF4CAF50) : Colors.transparent,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF4CAF50)
                        : isToday
                            ? Colors.white.withOpacity(0.2)
                            : Colors.transparent,
                    width: isToday && !isSelected ? 1.5 : 0,
                    style: isToday && !isSelected ? BorderStyle.solid : BorderStyle.none,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dayName,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white.withOpacity(0.45),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
                        fontSize: 16,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    ).animate().fadeIn(delay: 100.ms, duration: 300.ms);
  }

  // ============================
  // SWIPEABLE DASHBOARD CARDS
  // ============================
  Widget _buildDashboardCards(LanguageProvider lang) {
    return SizedBox(
      height: 290,
      child: PageView(
        controller: _pageController,
        onPageChanged: (i) => setState(() => _currentPage = i),
        children: [
          _buildCaloriesMacroPage(lang),
          _buildHealthScorePage(lang),
        ],
      ),
    );
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(2, (i) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: _currentPage == i ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            color: _currentPage == i ? Colors.white : Colors.white.withOpacity(0.2),
          ),
        );
      }),
    );
  }

  // ---- Page 1: Calories + Macros ----
  Widget _buildCaloriesMacroPage(LanguageProvider lang) {
    final api = context.watch<ApiService>();
    final profile = api.userProfile;
    final calGoal = (profile?['daily_calorie_goal'] ?? 2000).toDouble();
    final protGoal = (profile?['protein_goal_g'] ?? 50).toDouble();
    final carbGoal = (profile?['carb_goal_g'] ?? 250).toDouble();
    final fatGoal = (profile?['fat_goal_g'] ?? 70).toDouble();

    final calLeft = (calGoal - totalCalories).clamp(0, calGoal);
    final protLeft = (protGoal - totalProtein).clamp(0, protGoal);
    final carbLeft = (carbGoal - totalCarbs).clamp(0, carbGoal);
    final fatLeft = (fatGoal - totalFat).clamp(0, fatGoal);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Calorie card (top)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: const Color(0xFF1A1A2E),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${calLeft.toInt()}',
                        style: const TextStyle(
                          fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            lang.tr('calories_left'),
                            style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.5)),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: const Color(0xFF4CAF50).withOpacity(0.15),
                            ),
                            child: Text(
                              '+${totalCalories.toInt()}',
                              style: const TextStyle(
                                color: Color(0xFF4CAF50), fontSize: 12, fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Ring chart
                SizedBox(
                  width: 60,
                  height: 60,
                  child: CustomPaint(
                    painter: _RingPainter(
                      progress: (totalCalories / calGoal).clamp(0.0, 1.0),
                      color: const Color(0xFF4CAF50),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.local_fire_department_rounded,
                        color: Colors.white.withOpacity(0.4),
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: 150.ms, duration: 400.ms),

          const SizedBox(height: 10),

          // Macro cards row (bottom)
          Row(
            children: [
              _buildMacroCard('${protLeft.toInt()}g', lang.tr('protein_left'), '🥩',
                  totalProtein / protGoal, Colors.redAccent),
              const SizedBox(width: 10),
              _buildMacroCard('${carbLeft.toInt()}g', lang.tr('carbs_left'), '🌾',
                  totalCarbs / carbGoal, Colors.amber),
              const SizedBox(width: 10),
              _buildMacroCard('${fatLeft.toInt()}g', lang.tr('fats_left'), '🫒',
                  totalFat / fatGoal, Colors.lightBlue),
            ],
          ).animate().fadeIn(delay: 250.ms, duration: 400.ms),
        ],
      ),
    );
  }

  Widget _buildMacroCard(String value, String label, String emoji, double progress, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: const Color(0xFF1A1A2E),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.4))),
            const SizedBox(height: 10),
            Center(
              child: SizedBox(
                width: 48,
                height: 48,
                child: CustomPaint(
                  painter: _RingPainter(progress: progress.clamp(0.0, 1.0), color: color),
                  child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Page 2: Health Score ----
  Widget _buildHealthScorePage(LanguageProvider lang) {
    final api = context.watch<ApiService>();
    final profile = api.userProfile;
    final calGoal = (profile?['daily_calorie_goal'] ?? 2000).toDouble();
    final protGoal = (profile?['protein_goal_g'] ?? 50).toDouble();

    // Simple health score calculation
    int score = 0;
    if (totalCalories > 0) score += 2;
    if (totalCalories <= calGoal * 1.1) score += 2;
    if (totalProtein >= protGoal * 0.5) score += 2;
    if (totalCarbs > 0) score += 1;
    if (totalFat > 0) score += 1;
    if (_logEntries.length >= 2) score += 1;
    if (_logEntries.length >= 3) score += 1;
    score = score.clamp(0, 10);

    String insight;
    if (totalCalories == 0) {
      insight = lang.tr('insight_start');
    } else if (score >= 8) {
      insight = lang.tr('insight_great');
    } else if (score >= 5) {
      insight = lang.tr('insight_good');
    } else {
      insight = lang.tr('insight_low');
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFF1A1A2E),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(lang.tr('health_score'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                Text('$score/10', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 14),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: score / 10,
                minHeight: 6,
                backgroundColor: Colors.white.withOpacity(0.08),
                valueColor: AlwaysStoppedAnimation(
                  score >= 7 ? const Color(0xFF4CAF50) : score >= 4 ? Colors.amber : Colors.redAccent,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              insight,
              style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.55), height: 1.5),
            ),
          ],
        ),
      ).animate().fadeIn(delay: 150.ms, duration: 400.ms),
    );
  }

  // ============================
  // RECENTLY ADDED FOODS
  // ============================
  Widget _buildRecentlyAddedFoods(LanguageProvider lang) {
    final api = context.watch<ApiService>();
    final pending = api.pendingAnalyses;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.tr('recently_added'),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.85)),
          ),
          const SizedBox(height: 14),

          // Pending analyses
          ...pending.map((p) => _buildPendingCard(p, lang)),

          // Logged entries for today
          if (_logEntries.isNotEmpty)
            ..._logEntries.map((entry) => _buildLoggedFoodCard(entry))
          else if (pending.isEmpty)
            _buildEmptyState(lang),
        ],
      ),
    ).animate().fadeIn(delay: 350.ms, duration: 400.ms);
  }

  Widget _buildPendingCard(PendingAnalysis p, LanguageProvider lang) {
    final isAnalyzing = p.status == 'analyzing';
    final isDone = p.status == 'done';
    final isError = p.status == 'error';
    final calories = isDone ? (p.result?['nutrition']?['calories'] ?? p.result?['nutrition']?['Calories']) : null;

    final card = Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF1A1A2E),
        border: Border.all(
          color: isDone
              ? const Color(0xFF4CAF50).withOpacity(0.3)
              : isError
                  ? Colors.redAccent.withOpacity(0.3)
                  : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Row(
        children: [
          // Photo thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              p.thumbnail,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withOpacity(0.05),
                ),
                child: const Icon(Icons.fastfood_rounded, color: Colors.white24, size: 24),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDone
                      ? (p.result?['food_name'] ?? 'Food')
                      : isError
                          ? lang.tr('analysis_failed')
                          : lang.tr('analyzing'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isError ? Colors.redAccent : Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                if (isAnalyzing)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: const LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: Color(0xFF2A2A3E),
                      valueColor: AlwaysStoppedAnimation(Color(0xFF4CAF50)),
                    ),
                  )
                else if (isDone)
                  Row(
                    children: [
                      Text(
                        p.result?['serving_size'] ?? '1 serving',
                        style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4)),
                      ),
                      if (calories != null) ...[
                        Text(' • ', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.3))),
                        Text(
                          '${(calories as num).toInt()} kcal',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  )
                else if (isError)
                  Text(lang.tr('tap_to_retry'), style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.3))),
              ],
            ),
          ),
          if (isDone)
            const Icon(Icons.check_circle_rounded, color: Color(0xFF4CAF50), size: 22),
          if (isError)
            IconButton(
              onPressed: () => context.read<ApiService>().removePendingAnalysis(p.id),
              icon: const Icon(Icons.close, color: Colors.white38, size: 18),
            ),
        ],
      ),
    );

    // Swipe left to delete (only for completed items)
    if (isDone || isError) {
      return Dismissible(
        key: Key('pending_${p.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.redAccent.withOpacity(0.2),
          ),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 26),
        ),
        onDismissed: (_) => context.read<ApiService>().removePendingAnalysis(p.id),
        child: card,
      ).animate().fadeIn(duration: 300.ms).slideX(begin: 0.05);
    }

    return card.animate().fadeIn(duration: 300.ms).slideX(begin: 0.05);
  }

  Widget _buildLoggedFoodCard(DailyLogEntry entry) {
    final kcal = ((entry.calories ?? 0) * entry.servings).toInt();

    final card = Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF1A1A2E),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          // Meal emoji
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: Colors.white.withOpacity(0.05),
            ),
            child: Center(child: Text(entry.mealEmoji, style: const TextStyle(fontSize: 24))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Text(
                      '${entry.mealType[0].toUpperCase()}${entry.mealType.substring(1)} • ${entry.servings}x',
                      style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4)),
                    ),
                    Text(' • ', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.3))),
                    Text(
                      '$kcal kcal',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Delete button
          IconButton(
            onPressed: () => _deleteLogEntry(entry),
            icon: Icon(Icons.delete_outline_rounded, color: Colors.white.withOpacity(0.25), size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
        ],
      ),
    );

    // Swipe left to delete
    return Dismissible(
      key: Key('log_${entry.id ?? entry.foodId}_${entry.date}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.redAccent.withOpacity(0.2),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 26),
      ),
      onDismissed: (_) => _deleteLogEntry(entry),
      child: card,
    );
  }

  Future<void> _deleteLogEntry(DailyLogEntry entry) async {
    if (entry.id == null) return;
    try {
      final api = context.read<ApiService>();
      await api.deleteDailyLogEntry(entry.id!);
      _loadDailyLog();
    } catch (e) {
      debugPrint('Error deleting log entry: $e');
    }
  }

  Widget _buildEmptyState(LanguageProvider lang) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFF1A1A2E),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          Icon(Icons.restaurant_outlined, color: Colors.white.withOpacity(0.15), size: 48),
          const SizedBox(height: 12),
          Text(
            lang.tr('add_first_meal'),
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 14),
          ),
        ],
      ),
    );
  }

  String _formatNutritionSummary(Map<String, dynamic> nutrition) {
    final cal = nutrition['calories'] ?? nutrition['Calories'];
    final prot = nutrition['protein'] ?? nutrition['Protein'];
    final carb = nutrition['carbohydrates'] ?? nutrition['Carbohydrates'];
    final fat = nutrition['fat'] ?? nutrition['Fat'];
    
    final parts = <String>[];
    if (cal != null) parts.add('${(cal as num).toInt()} cal');
    if (prot != null) parts.add('${(prot as num).toInt()}g protein');
    if (carb != null) parts.add('${(carb as num).toInt()}g carbs');
    if (fat != null) parts.add('${(fat as num).toInt()}g fat');
    return parts.join(' • ');
  }
}

// ============================
// Ring Chart Painter
// ============================
class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;

    // Background ring
    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = Colors.white.withOpacity(0.08);
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final fgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}
