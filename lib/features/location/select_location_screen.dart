import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';

/// Route: AppRoutes.selectLocation ('/location/select') — matches Frame-4.png.
class SelectLocationScreen extends StatefulWidget {
  const SelectLocationScreen({
    super.key,
    this.initialLocation = 'El-Mahmoudeya, Beheira',
  });

  final String initialLocation;

  @override
  State<SelectLocationScreen> createState() => _SelectLocationScreenState();
}

class _SelectLocationScreenState extends State<SelectLocationScreen> {
  final TextEditingController _search = TextEditingController();
  Offset _pinNorm = const Offset(0.49, 0.44);
  late String _selectedName = widget.initialLocation;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _updateLocationFromSearch(String q) {
    if (q.trim().isEmpty) return;
    setState(() => _selectedName = q.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: Column(
        children: <Widget>[
          // White top header with search bar
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 6,
              16,
              14,
            ),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        AppL10n.isAr
                            ? Icons.chevron_right_rounded
                            : Icons.chevron_left_rounded,
                        color: const Color(0xFF0F2A23),
                        size: 30,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Select Location'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF0F2A23),
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _search,
                  onSubmitted: _updateLocationFromSearch,
                  style: const TextStyle(color: Color(0xFF0F2A23)),
                  decoration: InputDecoration(
                    hintText: AppL10n.pick(
                      'Search for area, street name...',
                      'ابحث عن المنطقة أو اسم الشارع...',
                    ),
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14.5,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    suffixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF94A3B8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Stylized vector map area
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                return GestureDetector(
                  onTapDown: (TapDownDetails d) {
                    setState(() {
                      _pinNorm = Offset(
                        (d.localPosition.dx / box.maxWidth).clamp(0.1, 0.9),
                        (d.localPosition.dy / box.maxHeight).clamp(0.1, 0.85),
                      );
                      _selectedName = 'Itay Al Barud, Station St';
                    });
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      CustomPaint(painter: _VectorMapPainter()),
                      Positioned(
                        left: box.maxWidth * _pinNorm.dx - 24,
                        top: box.maxHeight * _pinNorm.dy - 48,
                        child: Column(
                          children: <Widget>[
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: AppColors.primary,
                                size: 42,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PositionedDirectional(
                        end: 18,
                        bottom: 24,
                        child: FloatingActionButton.small(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F2A23),
                          onPressed: () {
                            setState(() {
                              _pinNorm = const Offset(0.49, 0.44);
                              _selectedName = 'El-Mahmoudeya, Beheira';
                            });
                          },
                          child: const Icon(Icons.my_location_rounded),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // White bottom sheet
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppL10n.pick('Selected Location', 'الموقع المحدد'),
                  style: const TextStyle(
                    color: Color(0xFF0F2A23),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedName == widget.initialLocation
                      ? AppL10n.pick(
                          'Drag the pin to set your exact location...',
                          'اسحب الدبوس لتحديد موقعك بدقة...',
                        )
                      : AppL10n.tr(_selectedName),
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(_selectedName),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      AppL10n.tr('Confirm Location'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VectorMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF073E2B),
    );

    // Subtle park block
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.56,
          size.height * 0.25,
          size.width * 0.31,
          size.height * 0.34,
        ),
        const Radius.circular(18),
      ),
      Paint()..color = const Color(0xFF7CA792).withValues(alpha: 0.72),
    );

    final Paint road = Paint()
      ..color = Colors.white
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.41, 0),
      Offset(size.width * 0.48, size.height),
      road,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.27),
      Offset(size.width, size.height * 0.19),
      road,
    );
    canvas.drawLine(
      Offset(size.width * 0.44, size.height * 0.50),
      Offset(size.width, size.height * 0.62),
      road..strokeWidth = 5,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.94),
      Offset(size.width, size.height * 0.77),
      road..strokeWidth = 6,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
