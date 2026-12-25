import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Visual theme for each of the 6 service categories, shared by
/// CategoryTechniciansScreen (Group 2) and TechnicianDetailsScreen (Group 3).
class CategoryVisualTheme {
  const CategoryVisualTheme({
    required this.id,
    required this.pluralTitle,
    required this.singularTitle,
    required this.bodyColor,
    required this.headerColor,
    required this.accentColor,
  });

  final String id;
  final String pluralTitle;
  final String singularTitle;
  final Color bodyColor;
  final Color headerColor;
  final Color accentColor;

  static CategoryVisualTheme fromCategoryId(String categoryId) {
    switch (categoryId.toLowerCase()) {
      case 'plumbing':
      case 'plumber':
        return const CategoryVisualTheme(
          id: 'plumbing',
          pluralTitle: 'Plumbers',
          singularTitle: 'Plumber',
          bodyColor: Color(0xFFCEEEFA),
          headerColor: Color(0xFFE7F7FD),
          accentColor: Color(0xFF9EDBF3),
        );
      case 'electrical':
      case 'electrician':
        return const CategoryVisualTheme(
          id: 'electrical',
          pluralTitle: 'Electricians',
          singularTitle: 'Electrician',
          bodyColor: Color(0xFFF7ECAE),
          headerColor: Color(0xFFFCF5CC),
          accentColor: Color(0xFFF3D44E),
        );
      case 'carpentry':
      case 'carpenter':
        return const CategoryVisualTheme(
          id: 'carpentry',
          pluralTitle: 'Carpenters',
          singularTitle: 'Carpenter',
          bodyColor: Color(0xFFF7E3BC),
          headerColor: Color(0xFFFDF2DC),
          accentColor: Color(0xFFECD0A1),
        );
      case 'painting':
      case 'painter':
        return const CategoryVisualTheme(
          id: 'painting',
          pluralTitle: 'Painters',
          singularTitle: 'Painter',
          bodyColor: Color(0xFFF5C78E),
          headerColor: Color(0xFFFCEBD3),
          accentColor: Color(0xFF7B9E87),
        );
      case 'ac':
      case 'ac_repair':
        return const CategoryVisualTheme(
          id: 'ac_repair',
          pluralTitle: 'AC Repair',
          singularTitle: 'AC Repair',
          bodyColor: Color(0xFFE3E9EE),
          headerColor: Color(0xFFF1F5F8),
          accentColor: Color(0xFFD1DCE4),
        );
      case 'cleaning':
      case 'cleaner':
      default:
        return const CategoryVisualTheme(
          id: 'cleaning',
          pluralTitle: 'Cleaners',
          singularTitle: 'Cleaner',
          bodyColor: Color(0xFFDCF7E9),
          headerColor: Color(0xFFEDFCF4),
          accentColor: Color(0xFF9FE6C3),
        );
    }
  }
}

/// Decorative header matching the 6 category list & profile PNGs.
class CategoryThemedHeader extends StatelessWidget {
  const CategoryThemedHeader({
    super.key,
    required this.theme,
    required this.title,
  });

  final CategoryVisualTheme theme;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 102,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(painter: _HeaderArtPainter(theme)),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderArtPainter extends CustomPainter {
  const _HeaderArtPainter(this.theme);

  final CategoryVisualTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.headerColor);

    switch (theme.id) {
      case 'plumbing':
        canvas.drawCircle(
          Offset(size.width * 0.14, size.height * 0.52),
          22,
          Paint()
            ..color = theme.accentColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
        canvas.drawCircle(
          Offset(size.width * 0.87, size.height * 0.70),
          10,
          Paint()..color = theme.accentColor,
        );
      case 'electrical':
        final Paint bolt = Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        canvas.drawPath(
          Path()
            ..moveTo(0, size.height * 0.8)
            ..lineTo(size.width * 0.14, size.height * 0.28)
            ..lineTo(size.width * 0.26, size.height * 0.56)
            ..lineTo(size.width * 0.36, 0),
          bolt,
        );
        canvas.drawPath(
          Path()
            ..moveTo(size.width * 0.65, size.height)
            ..lineTo(size.width * 0.77, size.height * 0.45)
            ..lineTo(size.width * 0.87, size.height * 0.76)
            ..lineTo(size.width, size.height * 0.25),
          bolt,
        );
      case 'carpentry':
        final Paint ring = Paint()
          ..color = theme.accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4;
        for (int i = 0; i < 3; i++) {
          canvas.drawArc(
            Rect.fromCenter(
              center: Offset(size.width * 0.5, -size.height * 0.4),
              width: size.width * (1.2 + i * 0.28),
              height: size.height * (1.7 + i * 0.42),
            ),
            0.2,
            2.7,
            false,
            ring,
          );
        }
      case 'painting':
        final Paint drip = Paint()
          ..color = theme.accentColor.withValues(alpha: 0.75);
        canvas.drawCircle(
            Offset(size.width * 0.21, size.height * 0.25), 16, drip);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * 0.19, size.height * 0.25, 11, 56),
            const Radius.circular(6),
          ),
          drip,
        );
        canvas.drawCircle(
            Offset(size.width * 0.82, size.height * 0.72), 30, drip);
      case 'ac_repair':
        final Paint wave = Paint()
          ..color = theme.accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5;
        for (int i = 0; i < 3; i++) {
          final double y = size.height * (0.28 + i * 0.26);
          canvas.drawPath(
            Path()
              ..moveTo(0, y)
              ..quadraticBezierTo(
                  size.width * 0.25, y - 14, size.width * 0.5, y)
              ..quadraticBezierTo(size.width * 0.75, y + 14, size.width, y),
            wave,
          );
        }
      case 'cleaning':
      default:
        final Paint bubble = Paint()
          ..color = theme.accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5;
        canvas.drawCircle(
            Offset(size.width * 0.13, size.height * 0.45), 14, bubble);
        canvas.drawCircle(
            Offset(size.width * 0.85, size.height * 0.35), 20, bubble);
        canvas.drawCircle(
            Offset(size.width * 0.20, size.height * 0.76), 8, bubble);
    }
  }

  @override
  bool shouldRepaint(covariant _HeaderArtPainter oldDelegate) =>
      oldDelegate.theme.id != theme.id;
}
