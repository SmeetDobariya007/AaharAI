import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  int _currentStep = 0; // 0=credentials, 1=body metrics, 2=celebration
  bool _isLoading = false;
  String? _errorMessage;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _obscurePassword = true;

  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _ageController = TextEditingController();
  String _gender = 'male';
  String _activityLevel = 'moderate';
  String _goalType = 'maintenance';

  Map<String, dynamic>? _registrationResult;

  late final AnimationController _blastOffController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _blastingOff = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    _blastOffController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final api = Provider.of<ApiService>(context, listen: false);
      final result = await api.register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        heightCm: double.tryParse(_heightController.text),
        weightKg: double.tryParse(_weightController.text),
        age: int.tryParse(_ageController.text),
        gender: _gender,
        activityLevel: _activityLevel,
        goalType: _goalType,
      );
      setState(() {
        _registrationResult = result;
        _currentStep = 2;
      });
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (_emailController.text.trim().isEmpty ||
          _passwordController.text.isEmpty ||
          _nameController.text.trim().isEmpty) {
        setState(() => _errorMessage = 'Please fill in all fields');
        return;
      }
      if (_passwordController.text.length < 6) {
        setState(() => _errorMessage = 'Password must be at least 6 characters');
        return;
      }
      setState(() {
        _errorMessage = null;
        _currentStep = 1;
      });
    } else if (_currentStep == 1) {
      _register();
    }
  }

  void _blastOff() {
    if (_blastingOff) return;
    setState(() => _blastingOff = true);
    _blastOffController.forward().then((_) {
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_currentStep == 2) {
      return AuthBackground(child: _buildCelebration());
    }
    return AuthBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: back + progress
            Row(
              children: [
                _backButton(onTap: _currentStep == 0
                    ? () => Navigator.pop(context)
                    : () => setState(() => _currentStep = 0)),
                const SizedBox(width: 12),
                Expanded(child: StepProgress(count: 2, current: _currentStep)),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              _currentStep == 0 ? 'Create account' : 'Your body metrics',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textHigh,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _currentStep == 0
                  ? "Let's get you started on your journey"
                  : "We'll calculate your perfect nutrition plan",
              style: const TextStyle(fontSize: 12, color: AppColors.textDim),
            ),
            const SizedBox(height: 26),
            if (_errorMessage != null) AuthErrorBox(message: _errorMessage!),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _currentStep == 0 ? _buildCredentials() : _buildMetrics(),
            ),
            const SizedBox(height: 28),
            AuthCtaButton(
              label: _currentStep == 0 ? 'Continue' : 'Create Account',
              loading: _isLoading,
              onTap: _nextStep,
            ),
          ],
        ),
      ),
    );
  }

  // ===== Step 0 =====
  Widget _buildCredentials() {
    return Column(
      key: const ValueKey('creds'),
      children: [
        AuthField(
          controller: _nameController,
          hint: 'Full name',
          icon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 12),
        AuthField(
          controller: _emailController,
          hint: 'Email address',
          icon: Icons.alternate_email_rounded,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 12),
        AuthField(
          controller: _passwordController,
          hint: 'Password (min 6 chars)',
          icon: Icons.lock_outline_rounded,
          obscure: _obscurePassword,
          suffix: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _obscurePassword ? AppColors.textFaint : AppColors.accentLt,
              size: 18,
            ),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
      ],
    );
  }

  // ===== Step 1 =====
  Widget _buildMetrics() {
    return Column(
      key: const ValueKey('metrics'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _numField(_heightController, 'HEIGHT (CM)')),
            const SizedBox(width: 10),
            Expanded(child: _numField(_weightController, 'WEIGHT (KG)')),
            const SizedBox(width: 10),
            SizedBox(width: 72, child: _numField(_ageController, 'AGE')),
          ],
        ),
        const SizedBox(height: 16),
        _ChipGroup(
          label: 'Gender',
          options: const {'male': 'Male', 'female': 'Female'},
          value: _gender,
          onChanged: (v) => setState(() => _gender = v),
        ),
        const SizedBox(height: 14),
        _ChipGroup(
          label: 'Activity Level',
          options: const {
            'sedentary': 'Sedentary',
            'light': 'Light',
            'moderate': 'Moderate',
            'active': 'Active',
            'very_active': 'Intense',
          },
          value: _activityLevel,
          onChanged: (v) => setState(() => _activityLevel = v),
        ),
        const SizedBox(height: 14),
        _ChipGroup(
          label: 'Goal',
          options: const {
            'fat_loss': 'Fat Loss',
            'maintenance': 'Maintain',
            'lean_bulk': 'Lean Bulk',
            'muscle_gain': 'Muscle',
          },
          value: _goalType,
          onChanged: (v) => setState(() => _goalType = v),
        ),
      ],
    );
  }

  Widget _numField(TextEditingController c, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: AppColors.textFaint,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 5),
        AuthField(
          controller: c,
          hint: '—',
          icon: Icons.straighten_rounded,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  // ===== Step 2: Celebration =====
  Widget _buildCelebration() {
    final goals = _registrationResult?['goals'] as Map<String, dynamic>? ?? {};
    final bmi = goals['bmi']?.toString() ?? '—';
    final calories = goals['daily_calorie_goal']?.toString() ?? '2000';
    final protein = goals['protein_goal_g']?.toString() ?? '—';
    final carbs = goals['carb_goal_g']?.toString() ?? '—';
    final fat = goals['fat_goal_g']?.toString() ?? '—';
    final name = _nameController.text.trim().isEmpty
        ? 'Champion'
        : _nameController.text.trim().split(' ').first;

    return AnimatedBuilder(
      animation: _blastOffController,
      builder: (context, child) {
        final p = _blastOffController.value;
        return Transform.translate(
          offset: Offset(0, -p * 800),
          child: Opacity(
            opacity: (1.0 - p).clamp(0.0, 1.0),
            child: Transform.scale(scale: 1.0 + p * 1.5, child: child),
          ),
        );
      },
      child: Stack(
        children: [
          ..._buildStars(),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.ctaGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withOpacity(0.5),
                          blurRadius: 40,
                          spreadRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.rocket_launch_rounded,
                        color: Colors.white, size: 44),
                  )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scaleXY(begin: 1.0, end: 1.12, duration: 1500.ms),
                  const SizedBox(height: 28),
                  Text(
                    'YOU ARE AWESOME',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textDim,
                      letterSpacing: 2,
                    ),
                  ).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textHigh,
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 400.ms)
                      .scaleXY(begin: 0.6, end: 1.0, curve: Curves.elasticOut),
                  const SizedBox(height: 24),
                  _buildStatsCard(bmi, calories, protein, carbs, fat),
                  const SizedBox(height: 28),
                  AuthCtaButton(
                    label: 'Launch',
                    icon: Icons.rocket_launch_rounded,
                    height: 52,
                    onTap: _blastOff,
                  ).animate().fadeIn(delay: 900.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(
      String bmi, String calories, String protein, String carbs, String fat) {
    Widget macro(IconData icon, String val, String label, Color color) {
      return Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(val,
              style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: AppColors.textFaint, fontSize: 9)),
        ],
      );
    }

    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.13),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'BMI $bmi',
              style: const TextStyle(
                color: AppColors.accentLt,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              macro(Icons.local_fire_department_rounded, calories, 'cal/day', AppColors.cal),
              macro(Icons.fitness_center_rounded, '${protein}g', 'protein', AppColors.protein),
              macro(Icons.grain_rounded, '${carbs}g', 'carbs', AppColors.carbs),
              macro(Icons.water_drop_rounded, '${fat}g', 'fat', AppColors.fat),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2);
  }

  List<Widget> _buildStars() {
    final random = Random(42);
    return List.generate(28, (i) {
      return Positioned(
        left: random.nextDouble() * 400,
        top: random.nextDouble() * 760,
        child: Container(
          width: 1.5 + random.nextDouble() * 2.5,
          height: 1.5 + random.nextDouble() * 2.5,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.streak,
          ),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .fade(
              begin: 0.1,
              end: 0.5,
              duration: (1500 + random.nextInt(1800)).ms,
              delay: (random.nextInt(2000)).ms,
            ),
      );
    });
  }

  Widget _backButton({required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.accent.withOpacity(0.08),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.textHigh, size: 18),
      ),
    );
  }
}

/// Steel-blue selectable chip group (label + wrap of chips).
class _ChipGroup extends StatelessWidget {
  final String label;
  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;

  const _ChipGroup({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 9,
            color: AppColors.textFaint,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.entries.map((e) {
            final selected = value == e.key;
            return GestureDetector(
              onTap: () => onChanged(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: selected
                      ? AppColors.accent.withOpacity(0.13)
                      : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppColors.accent : AppColors.border,
                    width: selected ? 1.4 : 1,
                  ),
                ),
                child: Text(
                  e.value,
                  style: TextStyle(
                    color: selected ? AppColors.accentLt : AppColors.textDim,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
