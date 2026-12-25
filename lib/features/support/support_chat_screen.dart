import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';

/// Route: AppRoutes.supportChat ('/support/chat') — matches Frame-6.png.
class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final List<_SupportMsg> _messages = <_SupportMsg>[
    const _SupportMsg(
      fromUser: false,
      text:
          "Hello Youssef 👋\nI'm San3a Support Assistant. How can I help you today?",
      time: '10:00 AM',
    ),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send(String text) {
    final String msg = text.trim();
    if (msg.isEmpty) return;
    setState(() {
      _messages.add(_SupportMsg(fromUser: true, text: msg, time: '10:02 AM'));
      _messages.add(
        _SupportMsg(
          fromUser: false,
          text: AppL10n.pick(
            'Thanks for reaching out! A support specialist has received your note and will reply shortly.',
            'شكراً لتواصلك معنا! استلم أحد ممثلي الدعم رسالتك وسيرد عليك قريباً.',
          ),
          time: AppL10n.pick('10:02 AM', '10:02 صباحاً'),
        ),
      );
    });
    _ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 16, 12),
                child: Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    const CircleAvatar(
                      radius: 21,
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.support_agent_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            AppL10n.pick('San3a Support', 'دعم SAN3A'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Row(
                            children: <Widget>[
                              const CircleAvatar(
                                radius: 4,
                                backgroundColor: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                AppL10n.pick(
                                  'Online - Typically replies in 2 mins',
                                  'متصل الآن - يرد عادة خلال دقيقتين',
                                ),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 12,
                                ),
                              ),
                            ],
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
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          AppL10n.tr('Today'),
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._messages.map((_SupportMsg m) {
                      return Align(
                        alignment: m.fromUser
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: m.fromUser
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * 0.75,
                              ),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: m.fromUser
                                    ? AppColors.primary
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                AppL10n.tr(m.text),
                                style: TextStyle(
                                  color: m.fromUser
                                      ? Colors.white
                                      : const Color(0xFF0F2A23),
                                  fontSize: 14.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              m.time,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                        ),
                      );
                    }),
                    if (_messages.length == 1)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: <Widget>[
                          _QuickReply(
                            label: AppL10n.pick(
                              'Issue with booking',
                              'مشكلة في الطلب',
                            ),
                            onTap: () => _send(
                              AppL10n.pick(
                                'Issue with booking',
                                'مشكلة في الطلب',
                              ),
                            ),
                          ),
                          _QuickReply(
                            label: AppL10n.pick(
                              'Payment problem',
                              'مشكلة في الدفع',
                            ),
                            onTap: () => _send(
                              AppL10n.pick(
                                'Payment problem',
                                'مشكلة في الدفع',
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Container(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF062C1F)
                    : Colors.white,
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  MediaQuery.paddingOf(context).bottom + 12,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF0B3A2A)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(26),
                          border:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Border.all(color: AppColors.emeraldBorder)
                                  : null,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                onSubmitted: _send,
                                cursorColor: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : const Color(0xFF0F2A23),
                                style: TextStyle(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : const Color(0xFF0F2A23),
                                ),
                                decoration: InputDecoration(
                                  filled: false,
                                  hintText: AppL10n.pick(
                                    'Type your message...',
                                    'اكتب رسالتك...',
                                  ),
                                  hintStyle: TextStyle(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.white54
                                        : const Color(0xFF94A3B8),
                                    fontSize: 14.5,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                ),
                              ),
                            ),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE2E8F0),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Color(0xFF475569),
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => _send(_ctrl.text),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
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

class _QuickReply extends StatelessWidget {
  const _QuickReply({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SupportMsg {
  const _SupportMsg({
    required this.fromUser,
    required this.text,
    required this.time,
  });

  final bool fromUser;
  final String text;
  final String time;
}
