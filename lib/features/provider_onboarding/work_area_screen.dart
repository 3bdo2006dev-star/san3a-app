import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/repositories/provider_repository.dart';

/// Route: AppRoutes.workArea ('/provider/work-area') — matches Frame-10.png.
class WorkAreaScreen extends StatefulWidget {
  const WorkAreaScreen({
    super.key,
    this.isFromProfile = false,
  });

  final bool isFromProfile;

  @override
  State<WorkAreaScreen> createState() => _WorkAreaScreenState();
}

class _WorkAreaScreenState extends State<WorkAreaScreen> {
  double _radiusKm = 10;
  bool _saving = false;

  Future<void> _confirmArea() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ApiProviderRepository.instance.saveWorkArea(
        city: 'El-Mahmoudeya',
        area: 'Beheira',
        lat: 31.184512,
        lng: 30.521044,
        radiusKm: _radiusKm.roundToDouble(),
      );
      if (!mounted) return;
      if (widget.isFromProfile) {
        Navigator.of(context).pop(_radiusKm.round());
      } else {
        Navigator.of(context).pushNamed(AppRoutes.identityVerification);
      }
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: Column(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 16, 10),
              child: Row(
                children: <Widget>[
                  const San3aBackButton(),
                  Expanded(
                    child: Text(
                      AppL10n.tr('Work Area'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
          ),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                CustomPaint(painter: _WorkAreaMapPainter(_radiusKm)),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.primary,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ),
                PositionedDirectional(
                  top: 20,
                  end: 18,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFF06281D),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.emeraldBorder),
                    ),
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              22,
              14,
              22,
              MediaQuery.paddingOf(context).bottom + 18,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF062C1F),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F4E3D),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppL10n.pick('Center Location', 'الموقع المركزي'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppL10n.tr('El-Mahmoudeya, Beheira'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 18),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    children: <InlineSpan>[
                      TextSpan(
                        text: AppL10n.pick('Coverage Radius: ', 'نطاق التغطية: '),
                      ),
                      TextSpan(
                        text: AppL10n.pick(
                          '${_radiusKm.round()} km',
                          '${_radiusKm.round()} كم',
                        ),
                        style: const TextStyle(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                Slider(
                  value: _radiusKm,
                  min: 3,
                  max: 25,
                  activeColor: AppColors.primary,
                  inactiveColor: const Color(0xFF163A2E),
                  thumbColor: Colors.white,
                  onChanged: (double v) => setState(() => _radiusKm = v),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _confirmArea,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF052E20),
                            ),
                          )
                        : Text(
                            AppL10n.pick('Confirm Area', 'تأكيد النطاق'),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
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

class _WorkAreaMapPainter extends CustomPainter {
  const _WorkAreaMapPainter(this.radiusKm);

  final double radiusKm;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A4B35),
    );
    final Paint road = Paint()
      ..color = const Color(0xFF04261B)
      ..strokeWidth = 7;
    canvas.drawLine(
      Offset(size.width * 0.42, 0),
      Offset(size.width * 0.56, size.height),
      road,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.30),
      Offset(size.width, size.height * 0.16),
      road,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.68),
      Offset(size.width, size.height * 0.54),
      road,
    );

    final double circleR = 70 + radiusKm * 4.5;
    final Offset center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      circleR,
      Paint()..color = AppColors.primary.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      center,
      circleR,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _WorkAreaMapPainter oldDelegate) =>
      oldDelegate.radiusKm != radiusKm;
}
