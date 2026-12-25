import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/san3a_background.dart';
import '../../core/widgets/san3a_tech_avatar.dart';
import '../../data/models/chat_models.dart';
import '../../state/chat_controller.dart';

/// Inbox tab matching Frame 13.png.
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    ChatController.instance.loadThreads();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ChatController controller = ChatController.instance;
    final String q = _search.text.trim().toLowerCase();

    return Scaffold(
      body: San3aBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Center(
                  child: Text(
                    AppL10n.tr('Inbox'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Color(0xFF0F2A23)),
                  decoration: InputDecoration(
                    hintText: AppL10n.tr('Search messages...'),
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14.5,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (BuildContext context, _) {
                    final List<ChatThread> threads = controller.threads
                        .where((ChatThread t) =>
                            q.isEmpty ||
                            t.technicianName.toLowerCase().contains(q) ||
                            t.lastMessage.toLowerCase().contains(q))
                        .toList();

                    if (controller.isLoading && threads.isEmpty) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    }

                    if (threads.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: controller.loadThreads,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: <Widget>[
                            SizedBox(
                              height: 260,
                              child: Center(
                                child: Text(
                                  AppL10n.pick(
                                    'No conversations yet',
                                    'لا توجد محادثات بعد',
                                  ),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: controller.loadThreads,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
                        itemCount: threads.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (BuildContext context, int i) {
                          final ChatThread thread = threads[i];
                          return GestureDetector(
                            onTap: () {
                              controller.markRead(thread.id);
                              Navigator.of(context).pushNamed(
                                AppRoutes.chatRoom,
                                arguments: thread,
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Row(
                                children: <Widget>[
                                  const San3aTechAvatar(size: 52),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          AppL10n.isAr &&
                                                  thread.technicianName ==
                                                      'Ahmed Hassan'
                                              ? 'أحمد حسن'
                                              : thread.technicianName,
                                          style: const TextStyle(
                                            color: Color(0xFF0F2A23),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          AppL10n.tr(thread.lastMessage),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: <Widget>[
                                      Text(
                                        _formatTime(thread.updatedAt),
                                        style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      if (thread.unreadCount > 0)
                                        Container(
                                          width: 22,
                                          height: 22,
                                          decoration: const BoxDecoration(
                                            color: AppColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '${thread.unreadCount}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final int h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final String m = dt.minute.toString().padLeft(2, '0');
    final String suffix = AppL10n.isAr
        ? (dt.hour >= 12 ? 'مساءً' : 'صباحاً')
        : (dt.hour >= 12 ? 'PM' : 'AM');
    return '$h:$m $suffix';
  }
}
