import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/language_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isEditing = false;
  bool _isSaving = false;

  // Edit controllers
  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _ageController;
  String _gender = 'male';
  String _activityLevel = 'moderate';
  String _goalType = 'maintenance';

  @override
  void initState() {
    super.initState();
    _heightController = TextEditingController();
    _weightController = TextEditingController();
    _ageController = TextEditingController();
    _loadProfile();
  }

  void _loadProfile() {
    final api = Provider.of<ApiService>(context, listen: false);
    api.getProfile();
  }

  void _startEditing() {
    final p = Provider.of<ApiService>(context, listen: false).userProfile;
    if (p == null) return;
    _heightController.text = (p['height_cm'] ?? '').toString();
    _weightController.text = (p['weight_kg'] ?? '').toString();
    _ageController.text = (p['age'] ?? '').toString();
    _gender = p['gender'] ?? 'male';
    _activityLevel = p['activity_level'] ?? 'moderate';
    _goalType = p['goal_type'] ?? 'maintenance';
    setState(() => _isEditing = true);
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    final api = Provider.of<ApiService>(context, listen: false);
    await api.updateProfile(
      heightCm: double.tryParse(_heightController.text),
      weightKg: double.tryParse(_weightController.text),
      age: int.tryParse(_ageController.text),
      gender: _gender,
      activityLevel: _activityLevel,
      goalType: _goalType,
    );
    // Reload fresh profile with recalculated goals
    await api.getProfile();
    setState(() {
      _isEditing = false;
      _isSaving = false;
    });
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ApiService>(
      builder: (context, api, _) {
        final lang = context.watch<LanguageProvider>();
        final p = api.userProfile;
        if (p == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50))),
          );
        }
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0D0D0D), Color(0xFF1A1A2E)],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    _buildHeader(p),
                    const SizedBox(height: 24),
                    _buildBMICard(p, lang),
                    const SizedBox(height: 16),
                    _buildMacroGoals(p, lang),
                    const SizedBox(height: 16),
                    if (_isEditing) _buildEditForm(lang),
                    if (!_isEditing) _buildBodyMetrics(p, lang),
                    const SizedBox(height: 24),
                    _buildActions(lang),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(Map<String, dynamic> p) {
    return Row(
      children: [
        // Avatar
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4CAF50).withOpacity(0.3),
                blurRadius: 15,
              ),
            ],
          ),
          child: Center(
            child: Text(
              (p['name'] ?? 'U')[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ).animate().scaleXY(begin: 0.5, end: 1.0, duration: 400.ms, curve: Curves.elasticOut),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p['name'] ?? 'User',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                p['email'] ?? '',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.4),
                ),
              ),
            ],
          ),
        ),
        if (!_isEditing)
          IconButton(
            onPressed: _startEditing,
            icon: const Icon(Icons.edit_rounded, color: Color(0xFF4CAF50), size: 22),
          ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildBMICard(Map<String, dynamic> p, LanguageProvider lang) {
    final bmi = p['bmi'] != null ? double.tryParse(p['bmi'].toString()) : null;
    final bmiClass = p['bmi_classification'] ?? _getBMIClass(bmi, lang);

    Color bmiColor;
    if (bmi == null) {
      bmiColor = Colors.grey;
    } else if (bmi < 18.5) {
      bmiColor = Colors.lightBlue;
    } else if (bmi < 25) {
      bmiColor = const Color(0xFF4CAF50);
    } else if (bmi < 30) {
      bmiColor = Colors.orange;
    } else {
      bmiColor = Colors.redAccent;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            bmiColor.withOpacity(0.15),
            bmiColor.withOpacity(0.05),
          ],
        ),
        border: Border.all(color: bmiColor.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            lang.tr('body_mass_index'),
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withOpacity(0.5),
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          if (bmi != null) ...[
            Text(
              bmi.toStringAsFixed(1),
              style: TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: bmiColor,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: bmiColor.withOpacity(0.2),
              ),
              child: Text(
                bmiClass,
                style: TextStyle(
                  color: bmiColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Icon(Icons.analytics_outlined, color: Colors.white.withOpacity(0.3), size: 40),
            const SizedBox(height: 8),
            Text(
              lang.tr('not_calculated'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.6)),
            ),
            const SizedBox(height: 4),
            Text(
              lang.tr('add_metrics'),
              style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.35)),
            ),
          ],
          const SizedBox(height: 12),
          // BMI scale bar
          _buildBMIScale(bmi),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms, duration: 500.ms).slideY(begin: 0.1);
  }

  Widget _buildBMIScale(double? bmi) {
    return SizedBox(
      height: 20,
      child: Stack(
        children: [
          // Scale gradient
          Container(
            height: 6,
            margin: const EdgeInsets.only(top: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              gradient: const LinearGradient(
                colors: [
                  Colors.lightBlue,
                  Color(0xFF4CAF50),
                  Colors.orange,
                  Colors.redAccent,
                ],
                stops: [0.0, 0.35, 0.65, 1.0],
              ),
            ),
          ),
          // Indicator
          if (bmi != null)
            Positioned(
              left: ((bmi - 15).clamp(0, 25) / 25) *
                  (MediaQuery.of(context).size.width - 100),
              child: Container(
                width: 12,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.5),
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMacroGoals(Map<String, dynamic> p, LanguageProvider lang) {
    final goalLabel = {
      'fat_loss': '🔥 ${lang.tr('goal_fat_loss')}',
      'maintenance': '⚖️ ${lang.tr('goal_maintenance')}',
      'lean_bulk': '📈 ${lang.tr('goal_lean_bulk')}',
      'muscle_gain': '💪 ${lang.tr('goal_muscle_gain')}',
    }[p['goal_type']] ?? '⚖️ ${lang.tr('goal_maintenance')}';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.06),
            Colors.white.withOpacity(0.02),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lang.tr('daily_targets'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFF4CAF50).withOpacity(0.2),
                ),
                child: Text(
                  goalLabel,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Calorie goal big
          Center(
            child: Column(
              children: [
                Text(
                  '${p['daily_calorie_goal'] ?? 2000}',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: Colors.orange,
                  ),
                ),
                Text(
                  lang.tr('calories_per_day'),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Macro row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildMacro(lang.tr('protein'), '${p['protein_goal_g'] ?? 50}g', Colors.redAccent),
              _buildMacro(lang.tr('carbs'), '${p['carb_goal_g'] ?? 250}g', Colors.amber),
              _buildMacro(lang.tr('fat'), '${p['fat_goal_g'] ?? 70}g', Colors.lightBlue),
            ],
          ),
          if (p['tdee'] != null) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                'BMR: ${p['bmr']} · TDEE: ${p['tdee']}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(delay: 300.ms, duration: 500.ms).slideY(begin: 0.1);
  }

  Widget _buildMacro(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.4),
          ),
        ),
      ],
    );
  }

  Widget _buildBodyMetrics(Map<String, dynamic> p, LanguageProvider lang) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.06),
            Colors.white.withOpacity(0.02),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.tr('body_metrics'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 12),
          _buildMetricRow('📏', lang.tr('height'), '${p['height_cm'] ?? '—'} cm'),
          _buildMetricRow('⚖️', lang.tr('weight'), '${p['weight_kg'] ?? '—'} kg'),
          _buildMetricRow('🎂', lang.tr('age'), '${p['age'] ?? '—'}'),
          _buildMetricRow('👤', lang.tr('gender'), (p['gender'] ?? 'male').toString().capitalize()),
          _buildMetricRow('🏃', lang.tr('activity'), _activityLabel(p['activity_level'], lang)),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms, duration: 500.ms).slideY(begin: 0.1);
  }

  Widget _buildMetricRow(String emoji, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditForm(LanguageProvider lang) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF4CAF50).withOpacity(0.08),
            Colors.white.withOpacity(0.03),
          ],
        ),
        border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            lang.tr('edit_body_metrics'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildEditField(_heightController, lang.tr('height_cm'), TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: _buildEditField(_weightController, lang.tr('weight_kg'), TextInputType.number)),
              const SizedBox(width: 12),
              SizedBox(width: 70, child: _buildEditField(_ageController, lang.tr('age'), TextInputType.number)),
            ],
          ),
          const SizedBox(height: 12),
          _buildChipSelector(lang.tr('gender'), {'male': '♂ Male', 'female': '♀ Female'},
              _gender, (v) => setState(() => _gender = v)),
          const SizedBox(height: 10),
          _buildChipSelector(lang.tr('activity'), {
            'sedentary': '🪑', 'light': '🚶', 'moderate': '🏃', 'active': '🏋️', 'very_active': '⚡',
          }, _activityLevel, (v) => setState(() => _activityLevel = v)),
          const SizedBox(height: 10),
          _buildChipSelector('Goal', {
            'fat_loss': '🔥 Cut', 'maintenance': '⚖️ Maintain', 'lean_bulk': '📈 Bulk', 'muscle_gain': '💪 Gain',
          }, _goalType, (v) => setState(() => _goalType = v)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _isEditing = false),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.white.withOpacity(0.2)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(lang.tr('cancel'), style: const TextStyle(color: Colors.white54)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSaving
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(lang.tr('save_recalculate'),
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildEditField(TextEditingController c, String label, TextInputType type) {
    return TextField(
      controller: c,
      keyboardType: type,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  Widget _buildChipSelector(String label, Map<String, String> options, String current, Function(String) onSelect) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4))),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.entries.map((e) {
            final sel = current == e.key;
            return GestureDetector(
              onTap: () => onSelect(e.key),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: sel ? const Color(0xFF4CAF50).withOpacity(0.2) : Colors.white.withOpacity(0.05),
                  border: Border.all(
                    color: sel ? const Color(0xFF4CAF50) : Colors.white.withOpacity(0.08),
                  ),
                ),
                child: Text(e.value,
                    style: TextStyle(fontSize: 12, color: sel ? const Color(0xFF4CAF50) : Colors.white60)),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildActions(LanguageProvider lang) {
    return Column(
      children: [
        // Streak placeholder
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [Colors.white.withOpacity(0.04), Colors.white.withOpacity(0.01)],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🔥', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 10),
              Text(
                '${lang.tr('streak')}: ${Provider.of<ApiService>(context).userProfile?['current_streak'] ?? 0} ${lang.tr('days')}',
                style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Logout
        GestureDetector(
          onTap: () async {
            final api = Provider.of<ApiService>(context, listen: false);
            await api.logout();
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: Colors.red.withOpacity(0.1),
              border: Border.all(color: Colors.red.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                const SizedBox(width: 8),
                Text(lang.tr('log_out'),
                    style: const TextStyle(color: Colors.redAccent, fontSize: 15, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 500.ms, duration: 400.ms);
  }

  String _getBMIClass(double? bmi, LanguageProvider lang) {
    if (bmi == null) return lang.tr('unknown');
    if (bmi < 18.5) return lang.tr('underweight');
    if (bmi < 25) return lang.tr('normal');
    if (bmi < 30) return lang.tr('overweight');
    return lang.tr('obese');
  }

  String _activityLabel(String? level, LanguageProvider lang) {
    return {
      'sedentary': lang.tr('activity_sedentary'),
      'light': lang.tr('activity_light'),
      'moderate': lang.tr('activity_moderate'),
      'active': lang.tr('activity_active'),
      'very_active': lang.tr('activity_very_active'),
    }[level] ?? lang.tr('activity_moderate');
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
