import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/chat_models.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.activeJob ('/provider/active-job') — matches Frame-18.png.
class ActiveJobScreen extends StatefulWidget {
  const ActiveJobScreen({super.key, this.jobData});

  final Map<String, dynamic>? jobData;

  @override
  State<ActiveJobScreen> createState() => _ActiveJobScreenState();
}

class _ActiveJobScreenState extends State<ActiveJobScreen> {
  bool _startingNav = false;

  int? get _boId => (widget.jobData?['bo_id'] as num?)?.toInt();

  String get _clientName {
    final String f = (widget.jobData?['u_f_name'] as String? ?? '').trim();
    final String rawL = (widget.jobData?['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String full = '$f $l'.trim();
    return full.isNotEmpty ? full : 'Youssef Mahmoud';
  }

  Future<void> _openChat(BuildContext context) async {
    if (_boId != null) {
      try {
        final ChatThread thread = await ChatController.instance.openBookingThread(
          boId: _boId!,
          peerName: _clientName,
          profession: (widget.jobData?['se_name'] as String?) ?? 'Client',
        );
        if (!context.mounted) return;
        Navigator.of(context).pushNamed(
          AppRoutes.chatRoom,
          arguments: <String, Object?>{'thread': thread, 'isProvider': true},
        );
        return;
      } catch (e) {
        if (context.mounted) showMessage(context, e.toString(), isError: true);
        return;
      }
    }
    final ChatThread thread = ChatController.instance.openOrCreateThread(
      technicianId: 'c_youssef',
      technicianName: _clientName,
      profession: 'Client',
    );
    Navigator.of(context).pushNamed(
      AppRoutes.chatRoom,
      arguments: <String, Object?>{'thread': thread, 'isProvider': true},
    );
  }

  void _openCall(BuildContext context) {
    Navigator.of(context).pushNamed(
      AppRoutes.voiceCall,
      arguments: <String, Object?>{
        'name': _clientName,
        'isProvider': true,
        if (_boId != null) 'boId': _boId,
      },
    );
  }

  Future<void> _startNavigation() async {
    if (_startingNav) return;
    if (_boId != null) {
      setState(() => _startingNav = true);
      try {
        await ApiProviderRepository.instance
            .updateBookingStatus(_boId!, status: 'en_route');
      } catch (_) {
        // Proceed if already en_route.
      } finally {
        if (mounted) setState(() => _startingNav = false);
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushNamed(
      AppRoutes.providerNavigation,
      arguments: widget.jobData,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String clientName = _clientName;
    final String initial =
        clientName.isNotEmpty ? clientName[0].toUpperCase() : 'C';
    final String area = (widget.jobData?['ad_address_line'] as String?) ??
        (widget.jobData?['ad_area'] as String?) ??
        'El-Mahmoudeya, Beheira';
    final String desc = (widget.jobData?['seq_description'] as String?) ??
        (widget.jobData?['se_name'] as String?) ??
        'Service visit';
    final String status =
        (widget.jobData?['bo_status'] as String?) ?? 'Accepted';
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 16, 10),
                child: Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Active Job'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A4934),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const CircleAvatar(
                            radius: 4,
                            backgroundColor: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: const Color(0xFF073123),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                clientName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                AppL10n.pick(
                                  '★ 4.8 (Client Rating)',
                                  '★ 4.8 (تقييم العميل)',
                                ),
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF06291D),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.primary),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  AppL10n.pick('Agreed Price', 'السعر المتفق عليه'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  AppL10n.egpAmount(250),
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.emeraldCard,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: AppColors.emeraldBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  AppL10n.pick('Payment Method', 'طريقة الدفع'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  AppL10n.pick('Cash', 'نقداً'),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      AppL10n.tr('Problem Description'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '"$desc"',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: ElevatedButton.icon(
                              onPressed: () => _openChat(context),
                              icon: const Icon(
                                Icons.chat_bubble_rounded,
                                size: 18,
                              ),
                              label: Text(AppL10n.pick('Open Chat', 'فتح المحادثة')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.declineNavy,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () => _openCall(context),
                              icon: const Icon(
                                Icons.phone_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                AppL10n.pick('Call Youssef', 'اتصال بيوسف'),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side:
                                    const BorderSide(color: AppColors.primary),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      AppL10n.pick('Client Location', 'موقع العميل'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF06291D),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.emeraldBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            height: 104,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _ClientMapPreviewPainter(),
                              child: const Center(
                                child: Icon(
                                  Icons.location_on_rounded,
                                  color: Color(0xFFEF4444),
                                  size: 38,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  area,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppL10n.pick(
                                    'Approx. 10 mins drive (2.5 km)',
                                    'حوالي 10 دقائق بالسيارة (2.5 كم)',
                                  ),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.68),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                color: const Color(0xFF06281D),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _startingNav ? null : _startNavigation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      AppL10n.pick('Start Navigation', 'بدء الملاحة'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClientMapPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A4330),
    );
    final Paint route = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 4;
    canvas.drawLine(
      Offset(0, size.height * 0.6),
      Offset(size.width * 0.4, size.height * 0.25),
      route,
    );
    canvas.drawLine(
      Offset(size.width * 0.4, size.height * 0.25),
      Offset(size.width * 0.65, size.height * 0.8),
      route,
    );
    canvas.drawLine(
      Offset(size.width * 0.65, size.height * 0.8),
      Offset(size.width, 0),
      route,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
