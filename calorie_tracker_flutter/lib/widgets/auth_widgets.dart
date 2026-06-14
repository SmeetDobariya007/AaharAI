import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Full-screen gradient background used by all auth screens.
class AuthBackground extends StatelessWidget {
  final Widget child;
  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.authBackground),
        child: SafeArea(child: child),
      ),
    );
  }
}

/// Frosted glass card (`rgba(13,18,32,0.9)` + steel-blue hairline border).
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(22, 24, 22, 24),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.9),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0x1F506EC8)),
      ),
      child: child,
    );
  }
}

/// Themed text field with a left icon and optional suffix.
class AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? suffix;
  final int? maxLength;
  final TextAlign textAlign;
  final double letterSpacing;

  const AuthField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.suffix,
    this.maxLength,
    this.textAlign = TextAlign.start,
    this.letterSpacing = 0,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      maxLength: maxLength,
      textAlign: textAlign,
      style: TextStyle(
        color: AppColors.textHigh,
        fontSize: 14,
        letterSpacing: letterSpacing,
      ),
      cursorColor: AppColors.accent,
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textFaint, fontSize: 14),
        prefixIcon: Icon(icon, color: AppColors.accentLt, size: 18),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0x12426AB3), // rgba(60,90,180,0.07)
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0x24506EC8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
      ),
    );
  }
}

/// Primary gradient CTA button with a loading state.
class AuthCtaButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final IconData? icon;
  final double height;

  const AuthCtaButton({
    super.key,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.icon,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: loading ? null : AppColors.ctaGradient,
          color: loading ? const Color(0x334F7DC4) : null,
          boxShadow: loading ? null : AppColors.ctaGlow(),
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.4,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Inline error pill matching the handoff (`⚠ message`).
class AuthErrorBox extends StatelessWidget {
  final String message;
  const AuthErrorBox({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x33C88282)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Multi-segment step progress indicator (active segment is wider).
class StepProgress extends StatelessWidget {
  final int count;
  final int current;
  const StepProgress({super.key, required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final reached = i <= current;
        return Expanded(
          flex: i == current ? 2 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: reached ? AppColors.accent : const Color(0x26506EC8),
            ),
          ),
        );
      }),
    );
  }
}

// ============================================================
// Themed "Continue with Google" button + steel-blue Google "G"
// ============================================================

/// A "Continue with Google" button styled for the cold steel-blue theme,
/// using a [GoogleGLogo] painted in the accent palette (not the brand colours).
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool loading;
  final double height;
  const GoogleSignInButton({
    super.key,
    required this.onTap,
    this.loading = false,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: const Color(0x12426AB3),
          border: Border.all(color: const Color(0x33506EC8)),
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: AppColors.accentLt,
                    strokeWidth: 2.4,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: GoogleGLogo(),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Continue with Google',
                      style: TextStyle(
                        color: AppColors.textHigh.withOpacity(0.92),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The Google "G" mark, drawn in the steel-blue theme accent instead of the
/// brand red/yellow/green/blue — so it sits naturally in the dark UI.
class GoogleGLogo extends StatelessWidget {
  final Color color;
  const GoogleGLogo({super.key, this.color = AppColors.accentLt});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GoogleGPainter(color));
  }
}

class _GoogleGPainter extends CustomPainter {
  final Color color;
  _GoogleGPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.18;
    final r = (size.shortestSide - stroke) / 2;
    final c = Offset(size.width / 2, size.height / 2);

    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    // C-shaped ring with the opening on the right (gap ~ ±22°).
    const gap = 22 * math.pi / 180;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(rect, gap, 2 * math.pi - 2 * gap, false, ring);

    // Horizontal cross-bar from the centre out to the right edge.
    final bar = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c, Offset(c.dx + r, c.dy), bar);
  }

  @override
  bool shouldRepaint(_GoogleGPainter old) => old.color != color;
}

// ============================================================
// Animated login orb (CustomPainter approximation of the Three.js orb)
// ============================================================

/// Stylised animated orb for the login hero — a faceted, glowing steel-blue
/// sphere with counter-rotating wireframes and orbiting particles.
/// Approximates the handoff's Three.js `ThreeOrb` per the Flutter notes.
class AuthOrb extends StatefulWidget {
  final double size;
  const AuthOrb({super.key, this.size = 150});

  @override
  State<AuthOrb> createState() => _AuthOrbState();
}

class _AuthOrbState extends State<AuthOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _OrbPainter(_c.value)),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  final double t; // 0..1
  _OrbPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final R = size.shortestSide / 2;
    final spin = t * 2 * math.pi;

    // Outer glow
    canvas.drawCircle(
      c,
      R,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.accent.withOpacity(0.45),
            AppColors.accent.withOpacity(0.0),
          ],
          stops: const [0.45, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: R)),
    );

    // Core sphere with a soft top-left highlight
    final coreR = R * 0.46;
    canvas.drawCircle(
      c,
      coreR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: [
            AppColors.accentLt.withOpacity(0.55),
            AppColors.accentDk.withOpacity(0.30),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: coreR)),
    );

    // Faceted wireframe (two counter-rotating polygons)
    _polygon(canvas, c, R * 0.60, 6, spin, AppColors.accentLt.withOpacity(0.55), spokes: true);
    _polygon(canvas, c, R * 0.42, 5, -spin * 1.3, const Color(0xFFBFD4F5).withOpacity(0.45));

    // Tilted orbital rings
    for (var i = 0; i < 3; i++) {
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.accentLt.withOpacity(0.18);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(spin * 0.5 + i * math.pi / 3);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: R * 1.7,
        height: R * 0.7,
      );
      canvas.drawOval(rect, ringPaint);
      canvas.restore();
    }

    // Orbiting particles
    final dot = Paint()..color = AppColors.accentLt.withOpacity(0.9);
    for (var i = 0; i < 6; i++) {
      final a = spin * (1 + i * 0.12) + i * (2 * math.pi / 6);
      final rad = R * (0.8 + 0.12 * math.sin(spin + i));
      final p = Offset(c.dx + rad * math.cos(a), c.dy + rad * 0.5 * math.sin(a));
      canvas.drawCircle(p, 1.6, dot);
    }
  }

  void _polygon(Canvas canvas, Offset c, double r, int sides, double rot,
      Color color,
      {bool spokes = false}) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = color
      ..strokeJoin = StrokeJoin.round;
    final pts = <Offset>[];
    for (var i = 0; i < sides; i++) {
      final a = rot + i * (2 * math.pi / sides);
      pts.add(Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a)));
    }
    final path = Path()..addPolygon(pts, true);
    canvas.drawPath(path, paint);
    if (spokes) {
      for (final p in pts) {
        canvas.drawLine(c, p, paint..color = color.withOpacity(0.25));
      }
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.t != t;
}
