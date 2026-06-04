import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/language_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  // Step tracking
  int _currentStep = 0; // 0=credentials, 1=body metrics, 2=celebration
  bool _isLoading = false;
  String? _errorMessage;

  // Step 1: Credentials
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _obscurePassword = true;

  // Step 2: Body metrics
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _ageController = TextEditingController();
  String _gender = 'male';
  String _activityLevel = 'moderate';
  String _goalType = 'maintenance';

  // Step 3: Results
  Map<String, dynamic>? _registrationResult;

  // Blast-off animation
  late AnimationController _blastOffController;
  bool _blastingOff = false;

  @override
  void initState() {
    super.initState();
    _blastOffController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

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
        _currentStep = 2; // Go to celebration
      });
    } catch (e) {
      setState(() =>
          _errorMessage = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _nextStep() {
    final lang = context.read<LanguageProvider>();
    if (_currentStep == 0) {
      if (_emailController.text.trim().isEmpty ||
          _passwordController.text.isEmpty ||
          _nameController.text.trim().isEmpty) {
        setState(() => _errorMessage = lang.tr('fill_all_fields'));
        return;
      }
      if (_passwordController.text.length < 6) {
        setState(() => _errorMessage = lang.tr('password_min_6'));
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
      // Navigate to main app — auth gate will handle it
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0D0D0D),
              Color(0xFF1A1A2E),
              Color(0xFF16213E),
            ],
          ),
        ),
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.3, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  )),
                  child: child,
                ),
              );
            },
            child: _currentStep == 0
                ? _buildStep1()
                : _currentStep == 1
                    ? _buildStep2()
                    : _buildCelebration(),
          ),
        ),
      ),
    );
  }

  // ===== STEP 1: Credentials =====
  Widget _buildStep1() {
    final lang = context.watch<LanguageProvider>();
    return SingleChildScrollView(
      key: const ValueKey('step1'),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Back button
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white54),
            ),
          ),
          const SizedBox(height: 10),

          // Step indicator
          _buildStepIndicator(0),
          const SizedBox(height: 30),

          // Title
          Text(
            lang.tr('create_account'),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Text(
            lang.tr('lets_get_started'),
            style: TextStyle(
              fontSize: 15,
              color: Colors.white.withOpacity(0.5),
            ),
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 36),

          // Error
          if (_errorMessage != null) _buildError(),

          // Fields
          _buildInputField(
            controller: _nameController,
            label: lang.tr('full_name'),
            icon: Icons.person_outline,
          ).animate().fadeIn(delay: 150.ms).slideX(begin: 0.1),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _emailController,
            label: lang.tr('email'),
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ).animate().fadeIn(delay: 250.ms).slideX(begin: 0.1),
          const SizedBox(height: 16),
          _buildInputField(
            controller: _passwordController,
            label: lang.tr('password'),
            icon: Icons.lock_outline,
            obscure: _obscurePassword,
            suffix: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: Colors.white38,
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ).animate().fadeIn(delay: 350.ms).slideX(begin: 0.1),
          const SizedBox(height: 36),

          _buildNextButton(lang.tr('continue_btn'), Icons.arrow_forward_rounded),
        ],
      ),
    );
  }

  // ===== STEP 2: Body Metrics =====
  Widget _buildStep2() {
    final lang = context.watch<LanguageProvider>();
    return SingleChildScrollView(
      key: const ValueKey('step2'),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Back button
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => setState(() => _currentStep = 0),
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white54),
            ),
          ),
          const SizedBox(height: 10),

          _buildStepIndicator(1),
          const SizedBox(height: 30),

          Text(
            lang.tr('measure_yourself'),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Text(
            lang.tr('nutrition_plan_subtitle'),
            style: TextStyle(
              fontSize: 15,
              color: Colors.white.withOpacity(0.5),
            ),
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 28),

          if (_errorMessage != null) _buildError(),

          // Height / Weight / Age
          Row(
            children: [
              Expanded(
                child: _buildInputField(
                  controller: _heightController,
                  label: lang.tr('height_cm'),
                  icon: Icons.height,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInputField(
                  controller: _weightController,
                  label: lang.tr('weight_kg'),
                  icon: Icons.monitor_weight_outlined,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ).animate().fadeIn(delay: 150.ms),
          const SizedBox(height: 14),
          _buildInputField(
            controller: _ageController,
            label: lang.tr('age'),
            icon: Icons.cake_outlined,
            keyboardType: TextInputType.number,
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 20),

          // Gender
          _buildSelectorRow(
            lang.tr('gender'),
            Icons.wc,
            {'male': lang.tr('male'), 'female': lang.tr('female')},
            _gender,
            (v) => setState(() => _gender = v),
          ).animate().fadeIn(delay: 250.ms),
          const SizedBox(height: 16),

          // Activity Level
          _buildSelectorRow(
            lang.tr('activity'),
            Icons.directions_run,
            {
              'sedentary': lang.tr('sedentary'),
              'light': lang.tr('light'),
              'moderate': lang.tr('moderate'),
              'active': lang.tr('active'),
              'very_active': lang.tr('intense'),
            },
            _activityLevel,
            (v) => setState(() => _activityLevel = v),
          ).animate().fadeIn(delay: 350.ms),
          const SizedBox(height: 16),

          // Goal Type
          _buildSelectorRow(
            lang.tr('goal'),
            Icons.flag_rounded,
            {
              'fat_loss': lang.tr('fat_loss'),
              'maintenance': lang.tr('maintain'),
              'lean_bulk': lang.tr('lean_bulk'),
              'muscle_gain': lang.tr('muscle'),
            },
            _goalType,
            (v) => setState(() => _goalType = v),
          ).animate().fadeIn(delay: 450.ms),
          const SizedBox(height: 32),

          _buildNextButton(lang.tr('create_account'), Icons.rocket_launch_rounded),
        ],
      ),
    );
  }

  // ===== STEP 3: Celebration + Blast Off =====
  Widget _buildCelebration() {
    final lang = context.watch<LanguageProvider>();
    final goals = _registrationResult?['goals'] as Map<String, dynamic>? ?? {};
    final bmi = goals['bmi']?.toString() ?? '?';
    final calories = goals['daily_calorie_goal']?.toString() ?? '2000';
    final protein = goals['protein_goal_g']?.toString() ?? '?';
    final carbs = goals['carb_goal_g']?.toString() ?? '?';
    final fat = goals['fat_goal_g']?.toString() ?? '?';
    final name = _nameController.text.trim().split(' ').first;

    return AnimatedBuilder(
      animation: _blastOffController,
      builder: (context, child) {
        final blastProgress = _blastOffController.value;
        return Transform.scale(
          scale: 1.0 + blastProgress * 2.0,
          child: Opacity(
            opacity: (1.0 - blastProgress).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, -blastProgress * 800),
              child: child,
            ),
          ),
        );
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _blastOff,
        child: SizedBox(
          key: const ValueKey('celebration'),
          width: double.infinity,
          height: MediaQuery.of(context).size.height,
          child: Stack(
            children: [
              // Particle/star background
              ..._buildStars(),

              // Main content
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Rocket icon
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF4CAF50), Color(0xFF00C853)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF4CAF50).withOpacity(0.6),
                            blurRadius: 40,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.rocket_launch_rounded,
                        color: Colors.white,
                        size: 50,
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scaleXY(begin: 1.0, end: 1.15, duration: 1500.ms)
                        .then()
                        .shimmer(
                            duration: 1200.ms, color: Colors.white38),
                    const SizedBox(height: 36),

                    // Motivational quote
                    Text(
                      lang.tr('you_are_awesome'),
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white.withOpacity(0.6),
                        fontWeight: FontWeight.w400,
                        letterSpacing: 2,
                      ),
                    ).animate().fadeIn(delay: 300.ms, duration: 600.ms),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    )
                        .animate()
                        .fadeIn(delay: 600.ms, duration: 800.ms)
                        .scaleXY(begin: 0.5, end: 1.0, curve: Curves.elasticOut),
                    const SizedBox(height: 32),

                    // BMI + Stats row
                    _buildStatsRow(bmi, calories, protein, carbs, fat),
                    const SizedBox(height: 40),

                    // "Ready to Jump in!"
                    Text(
                      lang.tr('ready_to_jump'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        foreground: Paint()
                          ..shader = const LinearGradient(
                            colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
                          ).createShader(const Rect.fromLTWH(0, 0, 200, 30)),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .fadeIn(delay: 1200.ms, duration: 600.ms)
                        .then()
                        .scaleXY(begin: 1.0, end: 1.05, duration: 800.ms),
                    const SizedBox(height: 16),

                    // Tap hint
                    Text(
                      lang.tr('tap_to_launch'),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withOpacity(0.3),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .fadeIn(delay: 1800.ms)
                        .then()
                        .fade(begin: 1.0, end: 0.4, duration: 1000.ms),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow(
      String bmi, String calories, String protein, String carbs, String fat) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.08),
            Colors.white.withOpacity(0.03),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          // BMI badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
              ),
            ),
            child: Text(
              'BMI: $bmi',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          )
              .animate()
              .fadeIn(delay: 800.ms, duration: 500.ms)
              .scaleXY(begin: 0.5, end: 1.0, curve: Curves.elasticOut),
          const SizedBox(height: 16),
          // Macro row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatItem('🔥', '$calories cal', Colors.orange),
              _buildStatItem('🥩', '${protein}g', Colors.redAccent),
              _buildStatItem('🍞', '${carbs}g', Colors.amber),
              _buildStatItem('🧈', '${fat}g', Colors.blue),
            ],
          )
              .animate()
              .fadeIn(delay: 1000.ms, duration: 600.ms)
              .slideY(begin: 0.3),
        ],
      ),
    ).animate().fadeIn(delay: 700.ms, duration: 600.ms);
  }

  Widget _buildStatItem(String emoji, String value, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildStars() {
    final random = Random(42);
    return List.generate(30, (i) {
      return Positioned(
        left: random.nextDouble() * 400,
        top: random.nextDouble() * 800,
        child: Container(
          width: 2 + random.nextDouble() * 3,
          height: 2 + random.nextDouble() * 3,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.1 + random.nextDouble() * 0.3),
          ),
        )
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .fade(
              begin: 0.2,
              end: 0.8,
              duration: (1000 + random.nextInt(2000)).ms,
              delay: (random.nextInt(2000)).ms,
            )
            .scaleXY(begin: 0.5, end: 1.5, duration: (1500 + random.nextInt(1500)).ms),
      );
    });
  }

  // ===== Shared Widgets =====

  Widget _buildStepIndicator(int step) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(2, (i) {
        final isActive = i <= step;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 32 : 12,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: isActive
                ? const Color(0xFF4CAF50)
                : Colors.white.withOpacity(0.15),
          ),
        );
      }),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
          ),
        ],
      ),
    ).animate().shake(hz: 3, duration: 400.ms);
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFF4CAF50), size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF4CAF50), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildSelectorRow(
    String label,
    IconData icon,
    Map<String, String> options,
    String current,
    Function(String) onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFF4CAF50), size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.entries.map((e) {
            final isSelected = current == e.key;
            return GestureDetector(
              onTap: () => onSelect(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: isSelected
                      ? const Color(0xFF4CAF50).withOpacity(0.2)
                      : Colors.white.withOpacity(0.05),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF4CAF50)
                        : Colors.white.withOpacity(0.08),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  e.value,
                  style: TextStyle(
                    color: isSelected ? const Color(0xFF4CAF50) : Colors.white70,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildNextButton(String label, IconData icon) {
    return GestureDetector(
      onTap: _isLoading ? null : _nextStep,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: _isLoading
              ? LinearGradient(
                  colors: [
                    Colors.grey.withOpacity(0.3),
                    Colors.grey.withOpacity(0.2),
                  ],
                )
              : const LinearGradient(
                  colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                ),
          boxShadow: _isLoading
              ? []
              : [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    ).animate().fadeIn(delay: 500.ms, duration: 400.ms);
  }
}
