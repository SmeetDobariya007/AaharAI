import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/language_provider.dart';

enum _Step { email, otp, newPassword }

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  _Step _step = _Step.email;

  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;
  String? _resetToken;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _errorMessage = context.read<LanguageProvider>().tr('enter_email'));
      return;
    }
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      await context.read<ApiService>().forgotPassword(email);
      setState(() => _step = _Step.otp);
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      setState(() => _errorMessage = context.read<LanguageProvider>().tr('enter_6_digit'));
      return;
    }
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final token = await context.read<ApiService>().verifyOtp(
        _emailController.text.trim(), otp,
      );
      _resetToken = token;
      setState(() => _step = _Step.newPassword);
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    if (password.isEmpty || confirm.isEmpty) {
      setState(() => _errorMessage = context.read<LanguageProvider>().tr('fill_both_fields'));
      return;
    }
    if (password != confirm) {
      setState(() => _errorMessage = context.read<LanguageProvider>().tr('passwords_no_match'));
      return;
    }
    if (password.length < 6) {
      setState(() => _errorMessage = context.read<LanguageProvider>().tr('password_min_6'));
      return;
    }
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      await context.read<ApiService>().resetPassword(_resetToken!, password);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.read<LanguageProvider>().tr('password_updated')),
            backgroundColor: const Color(0xFF4CAF50),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LanguageProvider>();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D0D0D), Color(0xFF1A1A2E), Color(0xFF16213E)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.1, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: _buildStepCard(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final lang = context.read<LanguageProvider>();
    final titles = [lang.tr('reset_password'), lang.tr('enter_otp'), lang.tr('new_password')];
    final subtitles = [
      lang.tr('send_to_email'),
      lang.tr('check_inbox'),
      lang.tr('choose_new_password'),
    ];
    final index = _Step.values.indexOf(_step);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70),
            onPressed: () {
              if (_step == _Step.otp) {
                setState(() { _step = _Step.email; _errorMessage = null; });
              } else if (_step == _Step.newPassword) {
                setState(() { _step = _Step.otp; _errorMessage = null; });
              } else {
                Navigator.of(context).pop();
              }
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[index],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitles[index],
                  style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 13),
                ),
              ],
            ),
          ),
          // Step indicator
          Row(
            children: List.generate(3, (i) => Container(
              margin: const EdgeInsets.only(left: 4),
              width: i == index ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: i == index
                    ? const Color(0xFF4CAF50)
                    : Colors.white.withOpacity(0.2),
              ),
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard() {
    return Container(
      key: ValueKey(_step),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.08),
            Colors.white.withOpacity(0.03),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorMessage != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 20),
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
            ).animate().shake(hz: 3, duration: 400.ms),
          if (_step == _Step.email) ..._buildEmailStep(),
          if (_step == _Step.otp) ..._buildOtpStep(),
          if (_step == _Step.newPassword) ..._buildNewPasswordStep(),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1);
  }

  List<Widget> _buildEmailStep() {
    final lang = context.read<LanguageProvider>();
    return [
      _buildTextField(
        controller: _emailController,
        label: lang.tr('email_address'),
        icon: Icons.email_outlined,
        keyboardType: TextInputType.emailAddress,
      ),
      const SizedBox(height: 28),
      _buildActionButton(label: lang.tr('send_otp'), onTap: _requestOtp),
    ];
  }

  List<Widget> _buildOtpStep() {
    final lang = context.read<LanguageProvider>();
    return [
      Text(
        'Sent to ${_emailController.text.trim()}',
        style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 20),
      _buildTextField(
        controller: _otpController,
        label: lang.tr('six_digit_code'),
        icon: Icons.pin_outlined,
        keyboardType: TextInputType.number,
        maxLength: 6,
      ),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: _isLoading ? null : _requestOtp,
        child: Text(
          lang.tr('resend_code'),
          style: TextStyle(color: const Color(0xFF4CAF50).withOpacity(0.8), fontSize: 13),
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 24),
      _buildActionButton(label: lang.tr('verify_code'), onTap: _verifyOtp),
    ];
  }

  List<Widget> _buildNewPasswordStep() {
    final lang = context.read<LanguageProvider>();
    return [
      _buildTextField(
        controller: _passwordController,
        label: lang.tr('new_password_label'),
        icon: Icons.lock_outline,
        obscure: _obscurePassword,
        suffix: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off : Icons.visibility,
            color: Colors.white38,
            size: 20,
          ),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        ),
      ),
      const SizedBox(height: 16),
      _buildTextField(
        controller: _confirmController,
        label: lang.tr('confirm_password'),
        icon: Icons.lock_outline,
        obscure: _obscureConfirm,
        suffix: IconButton(
          icon: Icon(
            _obscureConfirm ? Icons.visibility_off : Icons.visibility,
            color: Colors.white38,
            size: 20,
          ),
          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
        ),
      ),
      const SizedBox(height: 28),
      _buildActionButton(label: lang.tr('update_password'), onTap: _resetPassword),
    ];
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
    int? maxLength,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      maxLength: maxLength,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildActionButton({required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: _isLoading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: _isLoading
              ? LinearGradient(
                  colors: [Colors.grey.withOpacity(0.3), Colors.grey.withOpacity(0.2)])
              : const LinearGradient(
                  colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)]),
          boxShadow: _isLoading
              ? []
              : [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withOpacity(0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
        ),
      ),
    );
  }
}
