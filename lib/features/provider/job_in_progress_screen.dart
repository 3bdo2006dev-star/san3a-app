import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../data/models/chat_models.dart';
import '../../data/repositories/provider_repository.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.jobInProgress ('/provider/in-progress') — matches Frame-25.png.
class JobInProgressScreen extends StatefulWidget {
  const JobInProgressScreen({super.key, this.jobData});

  final Map<String, dynamic>? jobData;

  @override
  State<JobInProgressScreen> createState() => _JobInProgressScreenState();
}

class _JobInProgressScreenState extends State<JobInProgressScreen> {
  int _elapsedSec = 0;
  bool _paused = false;
  String? _proofPhotoPath;
  int _extraPartsCost = 0;
  bool _completing = false;
  Timer? _timer;

  int? get _boId => (widget.jobData?['bo_id'] as num?)?.toInt();

  String get _clientName {
    final String f = (widget.jobData?['u_f_name'] as String? ?? '').trim();
    final String rawL = (widget.jobData?['u_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String full = '$f $l'.trim();
    return full.isNotEmpty ? full : 'Youssef Mahmoud';
  }

  String get _serviceName =>
      (widget.jobData?['se_name'] as String?) ?? 'Electrical Repair';

  Future<void> _pickProofPhoto() async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null && mounted) {
      setState(() => _proofPhotoPath = file.path);
    }
  }

  Future<void> _finishJob() async {
    if (_completing) return;
    if (_boId != null) {
      if (_proofPhotoPath == null) {
        showMessage(
          context,
          AppL10n.pick(
            'Proof of work photo is required to complete the job.',
            'صورة إثبات العمل مطلوبة لإنهاء الطلب.',
          ),
          isError: true,
        );
        return;
      }
      setState(() => _completing = true);
      try {
        final Map<String, dynamic> res =
            await ApiProviderRepository.instance.completeBooking(
          _boId!,
          proofPhotoPath: _proofPhotoPath!,
          extraAmount: _extraPartsCost.toDouble(),
          paymentMethod: 'cash',
        );
        if (!mounted) return;
        final Map<String, dynamic> invoice = res['invoice'] is Map
            ? Map<String, dynamic>.from(res['invoice'] as Map)
            : <String, dynamic>{};
        Navigator.of(context).pushReplacementNamed(
          AppRoutes.invoiceSummary,
          arguments: <String, Object?>{
            'boId': _boId,
            'client': _clientName,
            'service': _serviceName,
            'basePrice': '${invoice['base_price'] ?? 250} EGP',
            'extraPrice': '${invoice['extra_amount'] ?? _extraPartsCost} EGP',
            'price': '${invoice['total_amount'] ?? (250 + _extraPartsCost)} EGP',
            'showBackToHome': true,
          },
        );
      } catch (e) {
        if (!mounted) return;
        showMessage(context, e.toString(), isError: true);
      } finally {
        if (mounted) setState(() => _completing = false);
      }
      return;
    }

    Navigator.of(context).pushReplacementNamed(
      AppRoutes.invoiceSummary,
      arguments: <String, Object?>{
        'client': _clientName,
        'service': _serviceName,
        'price': '${250 + _extraPartsCost} EGP',
        'showBackToHome': true,
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_paused && mounted) {
        setState(() => _elapsedSec++);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String hh = (_elapsedSec ~/ 3600).toString().padLeft(2, '0');
    final String mm = ((_elapsedSec % 3600) ~/ 60).toString().padLeft(2, '0');
    final String ss = (_elapsedSec % 60).toString().padLeft(2, '0');

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const SizedBox(width: 40),
                    Expanded(
                      child: Text(
                        AppL10n.tr('Job In Progress'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 40,
                      child: Center(
                        child: CircleAvatar(
                          radius: 6,
                          backgroundColor: Color(0xFF3B82F6),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06291D),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.primary, width: 1.5),
                  ),
                  child: Stack(
                    children: <Widget>[
                      Align(
                        alignment: Alignment.topLeft,
                        child: GestureDetector(
                          onTap: () => setState(() => _paused = !_paused),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.declineNavy,
                            child: Icon(
                              _paused
                                  ? Icons.play_arrow_rounded
                                  : Icons.pause_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Column(
                          children: <Widget>[
                            const SizedBox(height: 8),
                            Text.rich(
                              TextSpan(
                                children: <InlineSpan>[
                                  TextSpan(
                                    text: '$hh:$mm',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 44,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ':$ss',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              AppL10n.pick('Time Elapsed', 'الوقت المنقضي'),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldCard,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFF073123),
                        child: Text(
                          'Y',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppL10n.pick('Youssef Mahmoud', 'يوسف محمود'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.declineNavy,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            final ChatThread t =
                                ChatController.instance.openOrCreateThread(
                              technicianId: 'c_youssef',
                              technicianName: 'Youssef Mahmoud',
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
                            color: Colors.white,
                            size: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.declineNavy,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(context).pushNamed(
                            AppRoutes.voiceCall,
                            arguments: <String, Object?>{
                              'name': 'Youssef Mahmoud',
                              'isProvider': true,
                            },
                          ),
                          icon: const Icon(
                            Icons.phone_rounded,
                            color: AppColors.primary,
                            size: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Text(
                      AppL10n.pick('Proof of Work', 'إثبات إنجاز العمل'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF451A1A),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        AppL10n.pick('Required', 'مطلوب'),
                        style: const TextStyle(
                          color: Color(0xFFFCA5A5),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _pickProofPhoto,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: const Color(0xFF0D4E38),
                          child: Icon(
                            _proofPhotoPath != null
                                ? Icons.check_rounded
                                : Icons.camera_alt_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _proofPhotoPath != null
                              ? AppL10n.pick(
                                  'Finished job photo attached',
                                  'تم إرفاق صورة العمل المكتمل',
                                )
                              : AppL10n.pick(
                                  'Take a photo of the finished job',
                                  'التقط صورة للعمل المكتمل',
                                ),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppL10n.pick(
                            'This protects you and reassures the client.',
                            'هذا يحميك ويطمئن العميل.',
                          ),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: AppL10n.pick(
                          'Additional Costs / Parts ',
                          'تكاليف إضافية / قطع غيار ',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextSpan(
                        text: AppL10n.pick('(Optional)', '(اختياري)'),
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => setState(
                    () => _extraPartsCost = _extraPartsCost == 0 ? 50 : 0,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldCard,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.add_rounded, color: AppColors.primary),
                        const SizedBox(width: 10),
                        Text(
                          _extraPartsCost == 0
                              ? AppL10n.pick(
                                  'Add spare parts & receipts',
                                  'إضافة قطع غيار وإيصالات',
                                )
                              : AppL10n.pick(
                                  'Spare parts added (+$_extraPartsCost EGP)',
                                  'تمت إضافة قطع غيار (+$_extraPartsCost ج.م)',
                                ),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF06291D),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        AppL10n.pick('Base Price:', 'السعر الأساسي:'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        AppL10n.egpAmount(250 + _extraPartsCost),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _completing ? null : _finishJob,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: const Color(0xFF052E20),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _completing
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Color(0xFF052E20),
                            ),
                          )
                        : Text(
                            AppL10n.pick(
                              'Finish Job & Create Invoice',
                              'إنهاء العمل وإنشاء الفاتورة',
                            ),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
