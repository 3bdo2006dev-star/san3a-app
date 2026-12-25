import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';

/// Route: AppRoutes.onboarding ('/onboarding') — matches Frame 2, Frame 3, Frame 4.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  static const List<_OnboardingSlideData> _slides = <_OnboardingSlideData>[
    _OnboardingSlideData(
      title: 'Welcome to SAN3A',
      subtitle:
          'The best professionals at your service\nFast, safe, and reliable',
      illustration: _IllustrationType.craftsman,
    ),
    _OnboardingSlideData(
      title: 'Top Quality Service',
      subtitle:
          'All our craftsmen are highly rated\nand verified for your safety',
      illustration: _IllustrationType.shield,
    ),
    _OnboardingSlideData(
      title: 'Easy Booking',
      subtitle:
          'Request a service in just a few taps\nand get it done right away',
      illustration: _IllustrationType.booking,
    ),
  ];

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goNextFlow() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.roleSelection);
  }

  void _next() {
    if (_isLast) {
      _goNextFlow();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: <Widget>[
                const Spacer(flex: 2),
                Expanded(
                  flex: 11,
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slides.length,
                    onPageChanged: (int value) =>
                        setState(() => _index = value),
                    itemBuilder: (BuildContext context, int i) {
                      final _OnboardingSlideData item = _slides[i];
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          _OnboardingIllustration(type: item.illustration),
                          const SizedBox(height: 36),
                          Text(
                            AppL10n.tr(item.title),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              letterSpacing: AppL10n.isAr ? null : -0.3,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            AppL10n.tr(item.subtitle),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 15,
                              height: 1.45,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                // Indicator dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(_slides.length, (int i) {
                    final bool active = i == _index;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      height: 7,
                      width: active ? 24 : 7,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.primary
                            : Colors.white.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    );
                  }),
                ),
                const Spacer(flex: 2),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _next,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      AppL10n.tr(_isLast ? 'Get Started' : 'Next'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: _isLast
                      ? null
                      : TextButton(
                          onPressed: _goNextFlow,
                          child: Text(
                            AppL10n.tr('Skip'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _IllustrationType { craftsman, shield, booking }

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.title,
    required this.subtitle,
    required this.illustration,
  });

  final String title;
  final String subtitle;
  final _IllustrationType illustration;
}

class _OnboardingIllustration extends StatelessWidget {
  const _OnboardingIllustration({required this.type});

  final _IllustrationType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      height: 248,
      decoration: const BoxDecoration(
        color: AppColors.creamCircle,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _IllustrationPainter(type),
      ),
    );
  }
}

class _IllustrationPainter extends CustomPainter {
  const _IllustrationPainter(this.type);

  final _IllustrationType type;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Subtle inner cream ring
    canvas.drawCircle(
      Offset(w / 2, h / 2),
      w * 0.42,
      Paint()..color = const Color(0xFFFCEFD9).withValues(alpha: 0.7),
    );

    switch (type) {
      case _IllustrationType.craftsman:
        _paintCraftsman(canvas, w, h);
      case _IllustrationType.shield:
        _paintShield(canvas, w, h);
      case _IllustrationType.booking:
        _paintBooking(canvas, w, h);
    }
  }

  void _paintCraftsman(Canvas canvas, double w, double h) {
    final Offset c = Offset(w / 2, h / 2);

    // Shoulders (dark navy)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(c.dx, h * 0.86), width: w * 0.62, height: h * 0.34),
        const Radius.circular(42),
      ),
      Paint()..color = const Color(0xFF1D2939),
    );

    // Green overalls
    final Paint green = Paint()..color = AppColors.primary;
    canvas.drawRect(
      Rect.fromLTWH(w * 0.31, h * 0.68, w * 0.38, h * 0.32),
      green,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.33, h * 0.58, w * 0.06, h * 0.14),
      green,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.61, h * 0.58, w * 0.06, h * 0.14),
      green,
    );
    // Pocket
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.43, h * 0.75, w * 0.14, h * 0.12),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF0A4934),
    );

    // Neck & face
    canvas.drawRect(
      Rect.fromCenter(
          center: Offset(c.dx, h * 0.52), width: w * 0.11, height: h * 0.12),
      Paint()..color = const Color(0xFFFCD6AE),
    );
    canvas.drawCircle(
      Offset(c.dx, h * 0.39),
      w * 0.16,
      Paint()..color = const Color(0xFFFFDFBA),
    );
    // Ears
    canvas.drawCircle(
      Offset(w * 0.32, h * 0.40),
      w * 0.036,
      Paint()..color = const Color(0xFFFCD6AE),
    );
    canvas.drawCircle(
      Offset(w * 0.68, h * 0.40),
      w * 0.036,
      Paint()..color = const Color(0xFFFCD6AE),
    );

    // Eyes & eyebrows & mustache
    final Paint dark = Paint()..color = const Color(0xFF1D2939);
    canvas.drawCircle(Offset(w * 0.43, h * 0.38), 4.5, dark);
    canvas.drawCircle(Offset(w * 0.57, h * 0.38), 4.5, dark);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(c.dx, h * 0.455), width: w * 0.14, height: 11),
        const Radius.circular(6),
      ),
      dark,
    );

    // Yellow hard hat
    final Paint hat = Paint()..color = const Color(0xFFF7C917);
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(c.dx, h * 0.28), width: w * 0.36, height: h * 0.28),
      3.14,
      3.14,
      true,
      hat,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(c.dx, h * 0.275), width: w * 0.44, height: 14),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFFE5B308),
    );
    // Hat badge
    canvas.drawCircle(Offset(c.dx, h * 0.19), 9, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(c.dx, h * 0.19), 5, Paint()..color = AppColors.primary);

    // Left arm holding wrench
    final Paint armPaint = Paint()
      ..color = const Color(0xFF1D2939)
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(w * 0.30, h * 0.72), Offset(w * 0.21, h * 0.56), armPaint);
    canvas.drawLine(
      Offset(w * 0.21, h * 0.56),
      Offset(w * 0.16, h * 0.43),
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(w * 0.15, h * 0.41), 13,
        Paint()..color = const Color(0xFFCBD5E1));
    canvas.drawCircle(
        Offset(w * 0.15, h * 0.41), 6, Paint()..color = AppColors.creamCircle);
  }

  void _paintShield(Canvas canvas, double w, double h) {
    final Offset c = Offset(w / 2, h / 2);

    // Green ribbons at bottom
    final Paint ribbon = Paint()..color = AppColors.primary;
    final Path leftRibbon = Path()
      ..moveTo(w * 0.37, h * 0.72)
      ..lineTo(w * 0.26, h * 0.96)
      ..lineTo(w * 0.36, h * 0.90)
      ..lineTo(w * 0.42, h * 0.98)
      ..lineTo(w * 0.47, h * 0.74)
      ..close();
    final Path rightRibbon = Path()
      ..moveTo(w * 0.63, h * 0.72)
      ..lineTo(w * 0.74, h * 0.96)
      ..lineTo(w * 0.64, h * 0.90)
      ..lineTo(w * 0.58, h * 0.98)
      ..lineTo(w * 0.53, h * 0.74)
      ..close();
    canvas.drawPath(leftRibbon, ribbon);
    canvas.drawPath(rightRibbon, ribbon);

    // Dark navy shield
    final Path shield = Path()
      ..moveTo(c.dx, h * 0.15)
      ..lineTo(w * 0.75, h * 0.25)
      ..lineTo(w * 0.74, h * 0.56)
      ..quadraticBezierTo(w * 0.72, h * 0.75, c.dx, h * 0.85)
      ..quadraticBezierTo(w * 0.28, h * 0.75, w * 0.26, h * 0.56)
      ..lineTo(w * 0.25, h * 0.25)
      ..close();
    canvas.drawPath(shield, Paint()..color = const Color(0xFF1F2D3D));

    // Emerald checkmark
    final Paint checkPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Path check = Path()
      ..moveTo(w * 0.38, h * 0.49)
      ..lineTo(w * 0.47, h * 0.58)
      ..lineTo(w * 0.63, h * 0.38);
    canvas.drawPath(check, checkPaint);

    // Gold stars
    _drawStar(canvas, Offset(w * 0.21, h * 0.41), 13, const Color(0xFFFACC15));
    _drawStar(canvas, Offset(w * 0.21, h * 0.62), 8, const Color(0xFFFACC15));
    _drawStar(canvas, Offset(w * 0.72, h * 0.22), 11, const Color(0xFFFACC15));
    _drawStar(canvas, Offset(w * 0.78, h * 0.64), 19, const Color(0xFFFACC15));
  }

  void _paintBooking(Canvas canvas, double w, double h) {
    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(-0.07);

    // Phone body
    final Rect phone =
        Rect.fromCenter(center: Offset.zero, width: w * 0.48, height: h * 0.72);
    canvas.drawRRect(
      RRect.fromRectAndRadius(phone, const Radius.circular(18)),
      Paint()..color = const Color(0xFF1F2D3D),
    );
    // Screen
    canvas.drawRRect(
      RRect.fromRectAndRadius(phone.deflate(10), const Radius.circular(12)),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    // Input bars
    final Paint bar = Paint()..color = const Color(0xFFE2E8F0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w * 0.16, -h * 0.20, w * 0.32, 18),
        const Radius.circular(6),
      ),
      bar,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w * 0.16, -h * 0.08, w * 0.32, 18),
        const Radius.circular(6),
      ),
      bar,
    );
    // Book button
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w * 0.16, h * 0.06, w * 0.32, 30),
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.primary,
    );
    final TextPainter tp = TextPainter(
      text: const TextSpan(
        text: 'Book',
        style: TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, h * 0.06 + (30 - tp.height) / 2));
    canvas.restore();

    // Tapping hand silhouette
    canvas.save();
    canvas.translate(w * 0.65, h * 0.78);
    canvas.rotate(0.22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 34, height: 82),
        const Radius.circular(16),
      ),
      Paint()..color = AppColors.forest,
    );
    canvas.restore();

    // Lightning accent
    _drawStar(canvas, Offset(w * 0.20, h * 0.28), 11, const Color(0xFFFACC15));
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final Path path = Path();
    for (int i = 0; i < 10; i++) {
      final double r = i.isEven ? radius : radius * 0.45;
      final double angle = (i * 36 - 90) * 3.1415926 / 180;
      final Offset p = Offset(
        center.dx + r * (angle == 0 ? 1 : (i == 0 ? 0 : _cos(angle))),
        center.dy + r * _sin(angle),
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  double _cos(double rad) {
    // Taylor-free exact dart:math not needed if imported, let's use simple trig
    return _cosApprox(rad);
  }

  double _sin(double rad) => _cosApprox(rad - 1.5707963);

  double _cosApprox(double x) {
    // Wrap to [-pi, pi]
    const double pi = 3.141592653589793;
    while (x > pi) {
      x -= 2 * pi;
    }
    while (x < -pi) {
      x += 2 * pi;
    }
    final double x2 = x * x;
    return 1 - x2 / 2 + (x2 * x2) / 24 - (x2 * x2 * x2) / 720;
  }

  @override
  bool shouldRepaint(covariant _IllustrationPainter oldDelegate) =>
      oldDelegate.type != type;
}
