import 'package:flutter/foundation.dart';

import '../core/network/realtime_service.dart';
import '../data/models/chat_models.dart';
import '../data/repositories/chat_repository.dart';
import 'account_controller.dart';

class ChatController extends ChangeNotifier {
  ChatController._() {
    RealtimeService.instance.addMessageNewListener(_onMessageNew);
    RealtimeService.instance.addMessageReadListener(_onMessageRead);
  }

  static final ChatController instance = ChatController._();

  final ApiChatRepository _repository = ApiChatRepository.instance;
  bool _isLoading = false;

  bool get isLoading => _isLoading;
  List<ChatThread> get threads => _repository.getThreads();

  int get totalUnread =>
      threads.fold<int>(0, (int sum, ChatThread t) => sum + t.unreadCount);

  void _onMessageNew(Map<String, dynamic> payload) {
    final int? convId = (payload['conv_id'] as num?)?.toInt();
    final int myId = AccountController.instance.currentUserId ?? -1;
    if (convId == null) return;
    final ChatMessage msg =
        ChatMessage.fromJson(payload, currentUserId: myId);
    _repository.appendIncomingMessage(convId, msg);
    notifyListeners();
  }

  void _onMessageRead(Map<String, dynamic> payload) {
    final int? convId = (payload['conv_id'] as num?)?.toInt();
    if (convId != null) {
      _repository.markRead(convId.toString());
      notifyListeners();
    }
  }

  Future<void> loadThreads({String? search}) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _repository.fetchThreads(search: search);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ChatThread> openBookingThread({
    required int boId,
    String? peerName,
    String? profession,
  }) async {
    final ChatThread thread = await _repository.createOrGetBookingConversation(
      boId: boId,
      peerName: peerName,
      profession: profession,
    );
    notifyListeners();
    return thread;
  }

  Future<List<ChatMessage>> loadMessages(ChatThread thread) async {
    if (thread.convId == null) return thread.messages;
    final int myId = AccountController.instance.currentUserId ?? -1;
    final List<ChatMessage> msgs = await _repository.fetchMessages(
      thread.convId!,
      currentUserId: myId,
    );
    if (msgs.isNotEmpty && msgs.last.mesId != null) {
      await _repository.markReadApi(thread.convId!, msgs.last.mesId!);
    }
    notifyListeners();
    return msgs;
  }

  Future<void> sendMessageRemote(ChatThread thread, String text) async {
    if (text.trim().isEmpty) return;
    if (thread.convId != null) {
      final int myId = AccountController.instance.currentUserId ?? -1;
      await _repository.sendMessageApi(
        thread.convId!,
        text,
        currentUserId: myId,
      );
      notifyListeners();
      return;
    }
    _repository.sendMessage(thread.id, text);
    notifyListeners();
  }

  Future<void> markReadRemote(ChatThread thread) async {
    _repository.markRead(thread.id);
    notifyListeners();
    if (thread.convId != null &&
        thread.messages.isNotEmpty &&
        thread.messages.last.mesId != null) {
      try {
        await _repository.markReadApi(
          thread.convId!,
          thread.messages.last.mesId!,
        );
      } catch (_) {
        // Non-blocking read receipt.
      }
    }
  }

  ChatThread openOrCreateThread({
    required String technicianId,
    required String technicianName,
    required String profession,
    String bookingId = 'New Inquiry',
  }) {
    final ChatThread thread = _repository.openOrCreateThread(
      technicianId: technicianId,
      technicianName: technicianName,
      profession: profession,
      bookingId: bookingId,
    );
    notifyListeners();
    return thread;
  }

  void sendMessage(String threadId, String text) {
    if (text.trim().isEmpty) return;
    _repository.sendMessage(threadId, text);
    notifyListeners();
  }

  void markRead(String threadId) {
    _repository.markRead(threadId);
    notifyListeners();
  }
}
