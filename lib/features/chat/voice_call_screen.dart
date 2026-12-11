import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/realtime_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../core/widgets/san3a_tech_avatar.dart';
import '../../data/repositories/booking_repository.dart';

/// Route: AppRoutes.voiceCall ('/chat/call')
/// Matches CALL.png (Customer) and Frame-22.png (Provider Secure Call).
class VoiceCallScreen extends StatefulWidget {
  const VoiceCallScreen({
    super.key,
    required this.calleeName,
    this.isProviderMode = false,
    this.boId,
  });

  final String calleeName;
  final bool isProviderMode;
  final int? boId;

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen> {
  bool _muted = false;
  bool _speaker = true;
  int _seconds = 165;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initCallSession();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _seconds++);
    });
  }

  Future<void> _initCallSession() async {
    if (widget.boId == null) return;
    try {
      await ApiBookingRepository.instance.requestCallSession(widget.boId!);
      RealtimeService.instance.emitCallInitiate(widget.boId!);
    } catch (_) {
      // Keep UI responsive even if call signaling session fails.
    }
  }

  @override
  void dispose() {
    if (widget.boId != null) {
      RealtimeService.instance.emitCallEnd(widget.boId!);
    }
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String mm = (_seconds ~/ 60).toString().padLeft(2, '0');
    final String ss = (_seconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      backgroundColor:
          widget.isProviderMode ? AppColors.forest : const Color(0xFF0E1726),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            children: <Widget>[
              if (widget.isProviderMode)
                Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldCard,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.lock_rounded,
                            color: Color(0xFFFACC15),
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppL10n.pick('Secure Call', 'مكالمة آمنة'),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 40),
                  ],
                )
              else
                const SizedBox(height: 36),
              const Spacer(),
              if (!widget.isProviderMode) ...<Widget>[
                Text(
                  AppL10n.tr(widget.calleeName),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppL10n.tr('Calling...'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 36),
              ],
              Container(
                width: 174,
                height: 174,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.isProviderMode
                      ? AppColors.emeraldCard
                      : const Color(0xFF1A2436),
                ),
                child: Center(
                  child: widget.isProviderMode
                      ? Container(
                          width: 118,
                          height: 118,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary,
                              width: 2.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            widget.calleeName.isNotEmpty
                                ? widget.calleeName[0].toUpperCase()
                                : 'Y',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      : const San3aTechAvatar(size: 116),
                ),
              ),
              if (widget.isProviderMode) ...<Widget>[
                const SizedBox(height: 24),
                Text(
                  AppL10n.tr(widget.calleeName),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$mm:$ss',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 14),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _WaveBar(14),
                    _WaveBar(24),
                    _WaveBar(34),
                    _WaveBar(24),
                    _WaveBar(14),
                  ],
                ),
              ],
              const Spacer(),
              if (widget.isProviderMode) ...<Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    _CircleAction(
                      icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      active: _muted,
                      onTap: () => setState(() => _muted = !_muted),
                    ),
                    _CircleAction(
                      icon: Icons.dialpad_rounded,
                      active: false,
                      onTap: () {},
                    ),
                    _CircleAction(
                      icon: Icons.volume_up_rounded,
                      active: _speaker,
                      onTap: () => setState(() => _speaker = !_speaker),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.call_end_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ] else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 26,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2436),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: <Widget>[
                      _LabeledCallBtn(
                        icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                        label: AppL10n.tr('Mute'),
                        color: const Color(0xFF334155),
                        onTap: () => setState(() => _muted = !_muted),
                      ),
                      _LabeledCallBtn(
                        icon: Icons.call_end_rounded,
                        label: AppL10n.tr('End Call'),
                        color: const Color(0xFFEF4444),
                        iconColor: Colors.white,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      _LabeledCallBtn(
                        icon: Icons.volume_up_rounded,
                        label: AppL10n.tr('Speaker'),
                        color: const Color(0xFF334155),
                        onTap: () => setState(() => _speaker = !_speaker),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaveBar extends StatelessWidget {
  const _WaveBar(this.height);

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.declineNavy,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: active ? const Color(0xFF052E20) : Colors.white,
          size: 26,
        ),
      ),
    );
  }
}

class _LabeledCallBtn extends StatelessWidget {
  const _LabeledCallBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.iconColor = const Color(0xFF0F172A),
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 26),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
