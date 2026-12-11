import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Signature SAN3A deep-emerald background with subtle grid, organic waves,
/// and diagonal emerald accent lines matching the HIRAFY APP design frames.
class San3aBackground extends StatelessWidget {
  const San3aBackground({
    super.key,
    required this.child,
    this.showGrid = true,
    this.showAccentLines = true,
  });

  final Widget child;
  final bool showGrid;
  final bool showAccentLines;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        CustomPaint(
          painter: _San3aBgPainter(
            showGrid: showGrid,
            showAccentLines: showAccentLines,
          ),
        ),
        child,
      ],
    );
  }
}

class _San3aBgPainter extends CustomPainter {
  const _San3aBgPainter({
    required this.showGrid,
    required this.showAccentLines,
  });

  final bool showGrid;
  final bool showAccentLines;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;

    // Base vertical emerald gradient
    final Paint basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          AppColors.emeraldBgTop,
          AppColors.forest,
          AppColors.emeraldBgBottom,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // Subtle organic wave band across the middle
    final Path wavePath = Path()
      ..moveTo(0, size.height * 0.25)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.19,
        size.width * 0.55,
        size.height * 0.27,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.34,
        size.width,
        size.height * 0.24,
      )
      ..lineTo(size.width, size.height * 0.58)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.49,
        size.width * 0.42,
        size.height * 0.56,
      )
      ..quadraticBezierTo(
        size.width * 0.15,
        size.height * 0.62,
        0,
        size.height * 0.53,
      )
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()..color = const Color(0xFF042A1D).withValues(alpha: 0.42),
    );

    // Lower wave highlight
    final Path lowerWave = Path()
      ..moveTo(0, size.height * 0.74)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.66,
        size.width * 0.7,
        size.height * 0.73,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.77,
        size.width,
        size.height * 0.72,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      lowerWave,
      Paint()..color = const Color(0xFF0C523A).withValues(alpha: 0.32),
    );

    // Subtle grid lines
    if (showGrid) {
      final Paint gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.035)
        ..strokeWidth = 1;
      const double step = 88;
      for (double x = step * 0.8; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (double y = step * 0.6; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    // Diagonal emerald accent lines at top & bottom
    if (showAccentLines) {
      final Paint linePaint = Paint()
        ..color = AppColors.emeraldLine.withValues(alpha: 0.55)
        ..strokeWidth = 1.4;
      final Paint linePaintSoft = Paint()
        ..color = AppColors.emeraldLine.withValues(alpha: 0.28)
        ..strokeWidth = 1.0;

      // Top-left to top-right diagonals
      canvas.drawLine(
        Offset(0, size.height * 0.11),
        Offset(size.width * 0.88, 0),
        linePaint,
      );
      canvas.drawLine(
        Offset(0, size.height * 0.14),
        Offset(size.width, size.height * 0.015),
        linePaintSoft,
      );

      // Bottom-left to bottom-right diagonals
      canvas.drawLine(
        Offset(0, size.height * 0.965),
        Offset(size.width, size.height * 0.84),
        linePaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.12, size.height),
        Offset(size.width, size.height * 0.89),
        linePaintSoft,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _San3aBgPainter oldDelegate) =>
      oldDelegate.showGrid != showGrid ||
      oldDelegate.showAccentLines != showAccentLines;
}

/// Minimal white back chevron button matching all HIRAFY APP headers.
class San3aBackButton extends StatelessWidget {
  const San3aBackButton({
    super.key,
    this.onPressed,
    this.color = Colors.white,
  });

  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      icon: Icon(Icons.chevron_left_rounded, color: color, size: 30),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      tooltip: 'Back',
    );
  }
}

/// Circular dark emblem with house + wrench + "SAN3A" + "Home Services"
/// matching Frame 28, Frame 1, and Frame 5.
class San3aLogoCircle extends StatelessWidget {
  const San3aLogoCircle({
    super.key,
    this.size = 200,
    this.showEmeraldRing = false,
    this.dimmed = false,
  });

  final double size;
  final bool showEmeraldRing;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.2, -0.3),
          radius: 0.95,
          colors: <Color>[
            Color(0xFF0A4330),
            Color(0xFF06251B),
            Color(0xFF041A13),
          ],
        ),
        border: showEmeraldRing
            ? Border.all(color: AppColors.primary, width: 2.5)
            : null,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 28,
            offset: const Offset(10, 14),
          ),
        ],
      ),
      child: Opacity(
        opacity: dimmed ? 0.14 : 1.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: size * 0.42,
              height: size * 0.36,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Icon(
                    Icons.home_outlined,
                    size: size * 0.34,
                    color: Colors.white,
                  ),
                  Positioned(
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Color(0xFF052218),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.build_rounded,
                        size: size * 0.17,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: size * 0.03),
            Text(
              'SAN3A',
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.145,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
            SizedBox(height: size * 0.015),
            Text(
              'Home Services',
              style: TextStyle(
                color: Colors.white70,
                fontSize: size * 0.062,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
