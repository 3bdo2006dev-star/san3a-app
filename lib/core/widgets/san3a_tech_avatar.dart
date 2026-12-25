import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Dark circular avatar with emerald person outline matching HIRAFY APP cards.
class San3aTechAvatar extends StatelessWidget {
  const San3aTechAvatar({
    super.key,
    this.size = 54,
    this.initial,
  });

  final double size;
  final String? initial;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF171D1A),
        shape: BoxShape.circle,
      ),
      child: initial != null && initial!.isNotEmpty
          ? Center(
              child: Text(
                initial!.toUpperCase(),
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: size * 0.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          : CustomPaint(
              painter: _AvatarOutlinePainter(),
            ),
    );
  }
}

class _AvatarOutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final double cx = size.width / 2;
    canvas.drawCircle(
      Offset(cx, size.height * 0.37),
      size.width * 0.16,
      paint,
    );

    final Rect arcRect = Rect.fromCenter(
      center: Offset(cx, size.height * 0.85),
      width: size.width * 0.56,
      height: size.height * 0.48,
    );
    canvas.drawArc(arcRect, 3.4, 2.62, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
