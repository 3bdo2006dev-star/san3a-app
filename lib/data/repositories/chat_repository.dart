import '../../core/network/api_client.dart';
import '../mock/mock_chat_data.dart';
import '../models/chat_models.dart';

abstract interface class ChatRepository {
  List<ChatThread> getThreads();
  ChatThread openOrCreateThread({
    required String technicianId,
    required String technicianName,
    required String profession,
    String bookingId = 'New Inquiry',
  });
  void sendMessage(String threadId, String text);
  void markRead(String threadId);
}

class ApiChatRepository implements ChatRepository {
  ApiChatRepository._();

  static final ApiChatRepository instance = ApiChatRepository._();

  final ApiClient _api = ApiClient.instance;
  final List<ChatThread> _threads = <ChatThread>[];

  Future<List<ChatThread>> fetchThreads({String? search}) async {
    final res = await _api.get(
      '/conversations',
      queryParameters: <String, dynamic>{
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'limit': 50,
      },
    );
    final List<Map<String, dynamic>> rows = ApiClient.extractList(res);
    final List<ChatThread> fetched =
        rows.map((Map<String, dynamic> r) => ChatThread.fromJson(r)).toList();
    // Preserve loaded messages for threads we already have in memory
    for (int i = 0; i < fetched.length; i++) {
      final ChatThread item = fetched[i];
      final int existingIdx = _threads.indexWhere((ChatThread t) => t.id == item.id);
      if (existingIdx != -1 && _threads[existingIdx].messages.isNotEmpty) {
        fetched[i] = item.copyWith(messages: _threads[existingIdx].messages);
      }
    }
    _threads
      ..clear()
      ..addAll(fetched);
    return List<ChatThread>.unmodifiable(_threads);
  }

  Future<ChatThread> createOrGetBookingConversation({
    required int boId,
    String? peerName,
    String? profession,
  }) async {
    final res = await _api.post(
      '/conversations',
      data: <String, dynamic>{'bo_id': boId},
    );
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    final int convId = (data['conv_id'] as num).toInt();
    final String f = (data['peer_f_name'] as String? ?? '').trim();
    final String rawL = (data['peer_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String apiPeerName = '$f $l'.trim();
    final String resolvedName = (peerName != null && peerName.trim().isNotEmpty)
        ? peerName.trim()
        : (apiPeerName.isNotEmpty ? apiPeerName : 'SAN3A Chat');

    final int idx = _threads.indexWhere((ChatThread t) => t.convId == convId);
    if (idx != -1) {
      final ChatThread existing = _threads[idx];
      if ((existing.technicianName.startsWith('Booking #') ||
              existing.technicianName.startsWith('Conversation #')) &&
          resolvedName != 'SAN3A Chat') {
        final ChatThread updated = ChatThread(
          id: existing.id,
          convId: existing.convId,
          boId: existing.boId,
          peerUserId: existing.peerUserId,
          peerImage: existing.peerImage,
          technicianId: existing.technicianId,
          technicianName: resolvedName,
          profession: profession ?? existing.profession,
          bookingId: existing.bookingId,
          unreadCount: existing.unreadCount,
          messages: existing.messages,
          serverLastMessage: existing.serverLastMessage,
          serverLastMessageAt: existing.serverLastMessageAt,
        );
        _threads[idx] = updated;
        return updated;
      }
      return existing;
    }

    final ChatThread created = ChatThread(
      id: convId.toString(),
      convId: convId,
      boId: boId,
      technicianId: convId.toString(),
      technicianName: resolvedName,
      profession: profession ?? 'Booking #$boId',
      bookingId: 'SN-$boId',
      unreadCount: 0,
      messages: const <ChatMessage>[],
    );
    _threads.insert(0, created);
    return created;
  }

  Future<List<ChatMessage>> fetchMessages(
    int convId, {
    required int currentUserId,
    int afterMesId = 0,
  }) async {
    final res = await _api.get(
      '/conversations/$convId/messages',
      queryParameters: <String, dynamic>{
        'limit': 50,
        if (afterMesId > 0) 'after_mes_id': afterMesId,
      },
    );
    final List<Map<String, dynamic>> rows = ApiClient.extractList(res);
    // Backend returns newest first (ORDER BY mes_created_at DESC); reverse for chat view
    final List<ChatMessage> msgs = rows
        .map(
          (Map<String, dynamic> r) =>
              ChatMessage.fromJson(r, currentUserId: currentUserId),
        )
        .toList()
        .reversed
        .toList();

    final int idx = _threads.indexWhere((ChatThread t) => t.convId == convId);
    if (idx != -1) {
      _threads[idx] = _threads[idx].copyWith(messages: msgs);
    }
    return msgs;
  }

  Future<ChatMessage> sendMessageApi(
    int convId,
    String text, {
    required int currentUserId,
    String messageType = 'text',
    String? mediaUrl,
  }) async {
    final String tempId = 'tmp_${DateTime.now().microsecondsSinceEpoch}';
    final res = await _api.post(
      '/conversations/$convId/messages',
      data: <String, dynamic>{
        'mes_message': text.trim(),
        'mes_message_type': messageType,
        if (mediaUrl != null) 'mes_media_url': mediaUrl,
        'client_temp_id': tempId,
      },
    );
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    final ChatMessage sent =
        ChatMessage.fromJson(data, currentUserId: currentUserId);
    appendIncomingMessage(convId, sent, clearUnread: true);
    return sent;
  }

  Future<void> markReadApi(int convId, int upToMesId) async {
    await _api.patch(
      '/conversations/$convId/read',
      data: <String, dynamic>{'up_to_mes_id': upToMesId},
    );
    markRead(convId.toString());
  }

  void appendIncomingMessage(
    int convId,
    ChatMessage message, {
    bool clearUnread = false,
  }) {
    final int idx = _threads.indexWhere((ChatThread t) => t.convId == convId);
    if (idx == -1) return;
    final ChatThread current = _threads[idx];
    final bool exists = current.messages.any(
      (ChatMessage m) =>
          (m.mesId != null && m.mesId == message.mesId) || m.id == message.id,
    );
    if (exists) return;
    final List<ChatMessage> updated = List<ChatMessage>.of(current.messages)
      ..add(message);
    _threads[idx] = current.copyWith(
      messages: updated,
      unreadCount: clearUnread ? 0 : current.unreadCount + (message.senderIsMe ? 0 : 1),
      serverLastMessage: message.text,
      serverLastMessageAt: message.sentAt,
    );
  }

  @override
  List<ChatThread> getThreads() => List<ChatThread>.unmodifiable(_threads);

  @override
  ChatThread openOrCreateThread({
    required String technicianId,
    required String technicianName,
    required String profession,
    String bookingId = 'New Inquiry',
  }) {
    for (final ChatThread t in _threads) {
      if (t.technicianId == technicianId ||
          t.technicianName.toLowerCase() == technicianName.toLowerCase() ||
          (bookingId != 'New Inquiry' && t.bookingId == bookingId)) {
        return t;
      }
    }
    final ChatThread local = ChatThread(
      id: 'pending_$technicianId',
      technicianId: technicianId,
      technicianName: technicianName,
      profession: profession,
      bookingId: bookingId,
      unreadCount: 0,
      messages: const <ChatMessage>[],
    );
    _threads.insert(0, local);
    return local;
  }

  @override
  void sendMessage(String threadId, String text) {
    final int idx = _threads.indexWhere((ChatThread t) => t.id == threadId);
    if (idx == -1) return;
    final ChatThread current = _threads[idx];
    final DateTime now = DateTime.now();
    final List<ChatMessage> updated = List<ChatMessage>.of(current.messages)
      ..add(
        ChatMessage(
          id: 'm_${now.microsecondsSinceEpoch}',
          senderIsMe: true,
          text: text.trim(),
          sentAt: now,
        ),
      );
    _threads[idx] = current.copyWith(messages: updated, unreadCount: 0);
  }

  @override
  void markRead(String threadId) {
    final int idx = _threads.indexWhere((ChatThread t) => t.id == threadId);
    if (idx == -1) return;
    _threads[idx] = _threads[idx].copyWith(unreadCount: 0);
  }
}

class MockChatRepository implements ChatRepository {
  MockChatRepository._();

  static final MockChatRepository instance = MockChatRepository._();

  final List<ChatThread> _threads = MockChatData.build(DateTime.now());

  @override
  List<ChatThread> getThreads() => List<ChatThread>.unmodifiable(_threads);

  @override
  ChatThread openOrCreateThread({
    required String technicianId,
    required String technicianName,
    required String profession,
    String bookingId = 'New Inquiry',
  }) {
    for (final ChatThread t in _threads) {
      if (t.technicianId == technicianId) return t;
    }
    final ChatThread created = ChatThread(
      id: 'c${_threads.length + 1}',
      technicianId: technicianId,
      technicianName: technicianName,
      profession: profession,
      bookingId: bookingId,
      unreadCount: 0,
      messages: <ChatMessage>[
        ChatMessage(
          id: 'm_${DateTime.now().millisecondsSinceEpoch}',
          senderIsMe: false,
          text:
              'Hello! I am $technicianName ($profession). How can I help you today?',
          sentAt: DateTime.now(),
        ),
      ],
    );
    _threads.insert(0, created);
    return created;
  }

  @override
  void sendMessage(String threadId, String text) {
    final int idx = _threads.indexWhere((ChatThread t) => t.id == threadId);
    if (idx == -1) return;
    final ChatThread current = _threads[idx];
    final DateTime now = DateTime.now();
    final List<ChatMessage> updated = List<ChatMessage>.of(current.messages)
      ..add(
        ChatMessage(
          id: 'm_${now.microsecondsSinceEpoch}',
          senderIsMe: true,
          text: text.trim(),
          sentAt: now,
        ),
      )
      ..add(
        ChatMessage(
          id: 'm_reply_${now.microsecondsSinceEpoch}',
          senderIsMe: false,
          text: 'Got it! I will confirm the details with you shortly.',
          sentAt: now.add(const Duration(seconds: 1)),
        ),
      );
    _threads[idx] = current.copyWith(messages: updated, unreadCount: 0);
  }

  @override
  void markRead(String threadId) {
    final int idx = _threads.indexWhere((ChatThread t) => t.id == threadId);
    if (idx == -1) return;
    _threads[idx] = _threads[idx].copyWith(unreadCount: 0);
  }
}
