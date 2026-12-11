import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/network/realtime_service.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/san3a_background.dart';
import '../../core/widgets/san3a_tech_avatar.dart';
import '../../data/models/chat_models.dart';
import '../../state/chat_controller.dart';

/// Route: AppRoutes.chatRoom ('/chat/room')
/// Matches CHAT.png (Customer) and Frame-21.png (Provider).
class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.thread,
    this.isProviderMode = false,
  });

  final ChatThread thread;
  final bool isProviderMode;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _text = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.thread.convId != null) {
      RealtimeService.instance.joinConversation(widget.thread.convId!);
      ChatController.instance.loadMessages(widget.thread).then((_) => _scrollToBottom());
    } else {
      ChatController.instance.markRead(widget.thread.id);
    }
  }

  @override
  void dispose() {
    if (widget.thread.convId != null) {
      RealtimeService.instance.leaveConversation(widget.thread.convId!);
    }
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final String msg = _text.text.trim();
    if (msg.isEmpty) return;
    _text.clear();
    try {
      await ChatController.instance.sendMessageRemote(widget.thread, msg);
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      showMessage(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ChatController controller = ChatController.instance;

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 16, 10),
                child: Row(
                  children: <Widget>[
                    const San3aBackButton(),
                    San3aTechAvatar(
                      size: 42,
                      initial: widget.isProviderMode
                          ? widget.thread.technicianName[0]
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            AppL10n.tr(widget.thread.technicianName),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: <Widget>[
                              const CircleAvatar(
                                radius: 4,
                                backgroundColor: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                AppL10n.tr('Online'),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.voiceCall,
                        arguments: <String, Object?>{
                          'name': widget.thread.technicianName,
                          'isProvider': widget.isProviderMode,
                          if (widget.thread.boId != null)
                            'boId': widget.thread.boId,
                        },
                      ),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: widget.isProviderMode
                              ? AppColors.emeraldCard
                              : AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.phone_rounded,
                          color: widget.isProviderMode
                              ? AppColors.primary
                              : const Color(0xFF052E20),
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (BuildContext context, _) {
                    final ChatThread liveThread = controller.threads.firstWhere(
                      (ChatThread t) => t.id == widget.thread.id,
                      orElse: () => widget.thread,
                    );
                    final List<ChatMessage> messages = liveThread.messages;
                    return ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                      itemCount: messages.length + 1,
                      itemBuilder: (BuildContext context, int i) {
                        if (i == 0) {
                          return Center(
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: widget.isProviderMode
                                    ? AppColors.emeraldCard
                                    : const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                widget.isProviderMode
                                    ? AppL10n.pick(
                                        'Today, 10:30 AM',
                                        'اليوم، 10:30 صباحاً',
                                      )
                                    : AppL10n.tr('Today'),
                                style: TextStyle(
                                  color: widget.isProviderMode
                                      ? Colors.white70
                                      : const Color(0xFF475569),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }
                        final ChatMessage m = messages[i - 1];
                        return _Bubble(
                          message: m,
                          isProviderMode: widget.isProviderMode,
                        );
                      },
                    );
                  },
                ),
              ),
              // Bottom input bar
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  MediaQuery.paddingOf(context).bottom + 12,
                ),
                decoration: BoxDecoration(
                  color: widget.isProviderMode
                      ? const Color(0xFF062C1F)
                      : Colors.white,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: widget.isProviderMode
                              ? const Color(0xFF0B3A2A)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(26),
                          border: widget.isProviderMode
                              ? Border.all(color: AppColors.emeraldBorder)
                              : null,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: _text,
                                onSubmitted: (_) => _send(),
                                style: TextStyle(
                                  color: widget.isProviderMode
                                      ? Colors.white
                                      : const Color(0xFF0F2A23),
                                ),
                                decoration: InputDecoration(
                                  hintText: AppL10n.tr('Type a message...'),
                                  hintStyle: TextStyle(
                                    color: widget.isProviderMode
                                        ? Colors.white54
                                        : const Color(0xFF94A3B8),
                                    fontSize: 14.5,
                                  ),
                                  border: InputBorder.none,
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
                      onTap: _send,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: widget.isProviderMode
                              ? const Color(0xFF052E20)
                              : Colors.white,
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

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.isProviderMode,
  });

  final ChatMessage message;
  final bool isProviderMode;

  @override
  Widget build(BuildContext context) {
    final bool fromUser = message.senderIsMe;
    final Color bg = fromUser
        ? AppColors.primary
        : (isProviderMode ? AppColors.declineNavy : Colors.white);
    final Color fg = fromUser
        ? (isProviderMode ? const Color(0xFF052E20) : Colors.white)
        : (isProviderMode ? Colors.white : const Color(0xFF0F2A23));

    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.74,
        ),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment:
              fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              message.text,
              style: TextStyle(color: fg, fontSize: 14.5, height: 1.35),
            ),
            const SizedBox(height: 6),
            Text(
              '${message.sentAt.hour % 12 == 0 ? 12 : message.sentAt.hour % 12}:${message.sentAt.minute.toString().padLeft(2, '0')} ${message.sentAt.hour >= 12 ? 'PM' : 'AM'}',
              style: TextStyle(
                color: fg.withValues(alpha: 0.72),
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
