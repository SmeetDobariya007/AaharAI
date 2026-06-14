import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_widgets.dart';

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
  bool _done = false;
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
      setState(() => _errorMessage = 'Please enter your email');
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
      setState(() => _errorMessage = 'Enter the 6-digit code');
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
      setState(() => _errorMessage = 'Please fill in both fields');
      return;
    }
    if (password != confirm) {
      setState(() => _errorMessage = 'Passwords do not match');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorMessage = 'Password must be at least 6 characters');
      return;
    }
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      await context.read<ApiService>().resetPassword(_resetToken!, password);
      if (mounted) {
        setState(() => _done = true);
        Future.delayed(const Duration(milliseconds: 1400), () {
          if (mounted) Navigator.of(context).pop();
        });
      }
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int get _stepIndex => _Step.values.indexOf(_step);

  @override
  Widget build(BuildContext context) {
    if (_done) return AuthBackground(child: _buildSuccess());
    return AuthBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            const SizedBox(height: 28),
            GlassCard(
              radius: 22,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Column(
                  key: ValueKey(_step),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMessage != null) AuthErrorBox(message: _errorMessage!),
                    ..._buildStepBody(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    const titles = ['Reset Password', 'Enter Code', 'New Password'];
    final subs = [
      'Enter your email to receive a reset code',
      'Code sent to ${_emailController.text.trim()}',
      'Choose a strong new password',
    ];
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            if (_step == _Step.email) {
              Navigator.of(context).pop();
            } else {
              setState(() {
                _step = _Step.values[_stepIndex - 1];
                _errorMessage = null;
              });
            }
          },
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
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titles[_stepIndex],
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textHigh,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subs[_stepIndex],
                style: const TextStyle(fontSize: 11, color: AppColors.textDim),
              ),
            ],
          ),
        ),
        Row(
          children: List.generate(3, (i) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.only(left: 4),
              width: i == _stepIndex ? 20 : 6,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: i <= _stepIndex ? AppColors.accent : const Color(0x26506EC8),
              ),
            );
          }),
        ),
      ],
    );
  }

  List<Widget> _buildStepBody() {
    switch (_step) {
      case _Step.email:
        return [
          AuthField(
            controller: _emailController,
            hint: 'your@email.com',
            icon: Icons.alternate_email_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 20),
          AuthCtaButton(label: 'Send Code', loading: _isLoading, onTap: _requestOtp),
        ];
      case _Step.otp:
        return [
          AuthField(
            controller: _otpController,
            hint: '000000',
            icon: Icons.pin_outlined,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            letterSpacing: 6,
          ),
          const SizedBox(height: 8),
          Center(
            child: GestureDetector(
              onTap: _isLoading ? null : _requestOtp,
              child: const Text(
                'Resend code',
                style: TextStyle(color: AppColors.accentLt, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 18),
          AuthCtaButton(label: 'Verify Code', loading: _isLoading, onTap: _verifyOtp),
        ];
      case _Step.newPassword:
        return [
          AuthField(
            controller: _passwordController,
            hint: 'New password',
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
          const SizedBox(height: 12),
          AuthField(
            controller: _confirmController,
            hint: 'Confirm password',
            icon: Icons.lock_outline_rounded,
            obscure: _obscureConfirm,
            suffix: IconButton(
              icon: Icon(
                _obscureConfirm
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _obscureConfirm ? AppColors.textFaint : AppColors.accentLt,
                size: 18,
              ),
              onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
            ),
          ),
          const SizedBox(height: 20),
          AuthCtaButton(label: 'Update Password', loading: _isLoading, onTap: _resetPassword),
        ];
    }
  }

  Widget _buildSuccess() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent.withOpacity(0.13),
              border: Border.all(color: AppColors.accent.withOpacity(0.27)),
            ),
            child: const Icon(Icons.check_rounded, color: AppColors.accent, size: 28),
          ).animate().scaleXY(begin: 0.5, end: 1.0, curve: Curves.elasticOut),
          const SizedBox(height: 16),
          const Text(
            'Password updated!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textHigh,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Redirecting to sign in…',
            style: TextStyle(fontSize: 13, color: AppColors.textDim),
          ),
        ],
      ),
    );
  }
}
