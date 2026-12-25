import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';

/// Crisp resolution-independent vector emblem for SAN3A (house + wrench).
class San3aLogoEmblem extends StatelessWidget {
  const San3aLogoEmblem({
    super.key,
    this.size = 48,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _San3aEmblemPainter(),
    );
  }
}

class _San3aEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint housePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // House roof + walls
    final Path house = Path()
      ..moveTo(w * 0.14, h * 0.46)
      ..lineTo(w * 0.50, h * 0.16)
      ..lineTo(w * 0.86, h * 0.46);
    canvas.drawPath(house, housePaint);

    final Path walls = Path()
      ..moveTo(w * 0.24, h * 0.43)
      ..lineTo(w * 0.24, h * 0.82)
      ..lineTo(w * 0.76, h * 0.82)
      ..lineTo(w * 0.76, h * 0.43);
    canvas.drawPath(walls, housePaint);

    // Subtle dark backing circle for integrated wrench contrast
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.62),
      w * 0.21,
      Paint()..color = const Color(0xFF06251B),
    );

    // Integrated emerald wrench
    canvas.save();
    canvas.translate(w * 0.50, h * 0.62);
    canvas.rotate(-math.pi / 4);

    final Paint wrenchPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.095
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(0, -h * 0.12),
      Offset(0, h * 0.14),
      wrenchPaint,
    );
    canvas.drawCircle(
      Offset(0, -h * 0.13),
      w * 0.085,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.055,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Reusable vector SAN3A logo badge (used in Headers, Auth, and Hero transitions).
class San3aLogo extends StatelessWidget {
  const San3aLogo({
    super.key,
    this.size = AppSizes.logoSm,
    this.circular = false,
    this.showText = false,
  });

  final double size;
  final bool circular;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final Widget badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0A3626),
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circular ? null : BorderRadius.circular(size * 0.26),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.65),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: San3aLogoEmblem(size: size * 0.64),
    );

    if (!showText) return badge;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        badge,
        SizedBox(height: size * 0.08),
        Text(
          'SAN3A',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.24,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          'Home Services',
          style: TextStyle(
            color: Colors.white70,
            fontSize: size * 0.11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// SAN3A brand mark wrapped in a [Hero] so it animates smoothly from Splash to Auth.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = AppSizes.logoSm});

  static const String heroTag = 'san3a-logo';

  final double size;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: heroTag,
      child: San3aLogo(size: size),
    );
  }
}
