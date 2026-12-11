import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/chat_models.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.jobArrived ('/provider/arrived') — matches Frame-24.png.
class JobArrivedScreen extends StatefulWidget {
  const JobArrivedScreen({super.key, this.jobData});

  final Map<String, dynamic>? jobData;

  @override
  State<JobArrivedScreen> createState() => _JobArrivedScreenState();
}

class _JobArrivedScreenState extends State<JobArrivedScreen> {
  bool _starting = false;

  int? get _boId => (widget.jobData?['bo_id'] as num?)?.toInt();

  String get _clientName {
    final String f = (widget.jobData?['u_f_name'] as String? ?? '').trim();
    final String rawL = (widget.jobData?['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String full = '$f $l'.trim();
    return full.isNotEmpty ? full : 'Youssef Mahmoud';
  }

  Future<void> _startJob() async {
    if (_starting) return;
    if (_boId != null) {
      setState(() => _starting = true);
      try {
        await ApiProviderRepository.instance
            .updateBookingStatus(_boId!, status: 'in_progress');
      } catch (e) {
        if (mounted) showMessage(context, e.toString(), isError: true);
      } finally {
        if (mounted) setState(() => _starting = false);
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      AppRoutes.jobInProgress,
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
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    Expanded(
                      child: Text(
                        AppL10n.pick('Job Status', 'حالة الطلب'),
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
                const Spacer(),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Color(0xFF052E20),
                        size: 36,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  AppL10n.pick('You have arrived!', 'لقد وصلت!'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppL10n.pick(
                    "We've notified Youssef that you are outside.",
                    'تم إشعار يوسف بوصولك بالخارج.',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.emeraldBorder),
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 21,
                            backgroundColor: const Color(0xFF073123),
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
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
                              Text(
                                area,
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  if (_boId != null) {
                                    final ChatThread t = await ChatController
                                        .instance
                                        .openBookingThread(
                                      boId: _boId!,
                                      peerName: clientName,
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
                                  final ChatThread t = ChatController.instance
                                      .openOrCreateThread(
                                    technicianId: 'c_youssef',
                                    technicianName: clientName,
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
                                  Icons.chat_bubble_rounded,
                                  size: 17,
                                ),
                                label: Text(AppL10n.pick('Message', 'رسالة')),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.declineNavy,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: () => Navigator.of(context).pushNamed(
                                  AppRoutes.voiceCall,
                                  arguments: <String, Object?>{
                                    'name': clientName,
                                    'isProvider': true,
                                    if (_boId != null) 'boId': _boId,
                                  },
                                ),
                                icon: const Icon(Icons.phone_rounded, size: 17),
                                label: Text(AppL10n.tr('Call')),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.declineNavy,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06291D),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.emeraldBorder),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.engineering_rounded,
                        color: Color(0xFFFACC15),
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              AppL10n.pick('Safety First', 'السلامة أولاً'),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppL10n.pick(
                                'Please ensure the workspace is safe before starting.',
                                'يرجى التأكد من أمان مكان العمل قبل البدء.',
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _starting ? null : _startJob,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      AppL10n.tr('Start Job'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
