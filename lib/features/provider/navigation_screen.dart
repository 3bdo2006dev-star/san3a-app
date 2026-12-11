import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/chat_models.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.providerNavigation ('/provider/navigation') — matches Frame-23.png.
class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key, this.jobData});

  final Map<String, dynamic>? jobData;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  bool _updating = false;

  int? get _boId => (widget.jobData?['bo_id'] as num?)?.toInt();

  String get _clientName {
    final String f = (widget.jobData?['u_f_name'] as String? ?? '').trim();
    final String rawL = (widget.jobData?['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String full = '$f $l'.trim();
    return full.isNotEmpty ? full : 'Youssef Mahmoud';
  }

  Future<void> _markArrived() async {
    if (_updating) return;
    if (_boId != null) {
      setState(() => _updating = true);
      try {
        await ApiProviderRepository.instance
            .updateBookingStatus(_boId!, status: 'arrived');
      } catch (e) {
        if (mounted) showMessage(context, e.toString(), isError: true);
      } finally {
        if (mounted) setState(() => _updating = false);
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.jobArrived,
      arguments: widget.jobData,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          CustomPaint(painter: _LiveNavMapPainter()),
          // Top turn-by-turn banner
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Row(
                  children: <Widget>[
                    Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF062C1F),
                        shape: BoxShape.circle,
                      ),
                      child: const San3aBackButton(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF093A2A),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Icons.turn_right_rounded,
                              color: AppColors.primary,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    AppL10n.pick(
                                      'Turn right in 200m',
                                      'اتجه يميناً بعد 200 متر',
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    AppL10n.pick(
                                      'El-Mahmoudeya Main Road',
                                      'طريق المحمودية الرئيسي',
                                    ),
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.72),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Bottom ETA sheet
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                MediaQuery.paddingOf(context).bottom + 18,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFF062C1F),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text.rich(
                              TextSpan(
                                children: <InlineSpan>[
                                  TextSpan(
                                    text: AppL10n.pick('10 min ', '10 دقائق '),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(
                                    text: AppL10n.pick('2.5 km', '2.5 كم'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              AppL10n.pick(
                                'Arrival at 10:45 AM',
                                'الوصول الساعة 10:45 صباحاً',
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          onPressed: () async {
                            if (_boId != null) {
                              final ChatThread t = await ChatController.instance
                                  .openBookingThread(
                                boId: _boId!,
                                peerName: _clientName,
                                profession: 'Client',
                              );
                              if (!context.mounted) return;
                              Navigator.of(context).pushNamed(
                                AppRoutes.chatRoom,
                                arguments: <String, Object?>{
                                  'thread': t,
                                  'isProvider': true,
                                },
                              );
                              return;
                            }
                            final ChatThread t =
                                ChatController.instance.openOrCreateThread(
                              technicianId: 'c_youssef',
                              technicianName: _clientName,
                              profession: 'Client',
                            );
                            Navigator.of(context).pushNamed(
                              AppRoutes.chatRoom,
                              arguments: <String, Object?>{
                                'thread': t,
                                'isProvider': true,
                              },
                            );
                          },
                          icon: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: Color(0xFF062C1F),
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.voiceCall,
                            arguments: <String, Object?>{
                              'name': _clientName,
                              'isProvider': true,
                              if (_boId != null) 'boId': _boId,
                            },
                          ),
                          icon: const Icon(
                            Icons.phone_rounded,
                            color: Color(0xFF062C1F),
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(fontSize: 14),
                      children: <InlineSpan>[
                        TextSpan(
                          text: AppL10n.pick('Heading to: ', 'متجه إلى: '),
                          style: const TextStyle(color: Colors.white70),
                        ),
                        TextSpan(
                          text: _clientName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _updating ? null : _markArrived,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: const Color(0xFF052E20),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        AppL10n.pick('Arrived at Location', 'تم الوصول للموقع'),
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveNavMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF08422F),
    );
    final Paint road = Paint()
      ..color = const Color(0xFF04261B)
      ..strokeWidth = 7;
    canvas.drawLine(
      Offset(size.width * 0.25, 0),
      Offset(size.width * 0.45, size.height),
      road,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.34),
      Offset(size.width, size.height * 0.20),
      road,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.45),
      road,
    );

    // Blue navigation route
    final Path path = Path()
      ..moveTo(size.width * 0.30, size.height * 0.61)
      ..lineTo(size.width * 0.40, size.height * 0.56)
      ..lineTo(size.width * 0.76, size.height * 0.24);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF3B82F6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // Destination pin
    canvas.drawCircle(
      Offset(size.width * 0.76, size.height * 0.22),
      16,
      Paint()..color = const Color(0xFFEF4444),
    );
    canvas.drawCircle(
      Offset(size.width * 0.76, size.height * 0.22),
      6,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
