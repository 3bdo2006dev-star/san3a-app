class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderIsMe,
    required this.text,
    required this.sentAt,
    this.mesId,
    this.messageType = 'text',
    this.mediaUrl,
    this.readAt,
  });

  final String id;
  final bool senderIsMe;
  final String text;
  final DateTime sentAt;
  final int? mesId;
  final String messageType;
  final String? mediaUrl;
  final DateTime? readAt;

  factory ChatMessage.fromJson(
    Map<String, dynamic> json, {
    required int currentUserId,
  }) {
    final int? mesId = (json['mes_id'] as num?)?.toInt();
    final int? senderId = (json['u_id'] as num?)?.toInt();
    return ChatMessage(
      id: (mesId ?? json['client_temp_id'] ?? '').toString(),
      mesId: mesId,
      senderIsMe: senderId != null && senderId == currentUserId,
      text: (json['mes_message'] as String?) ?? '',
      messageType: (json['mes_message_type'] as String?) ?? 'text',
      mediaUrl: json['mes_media_url'] as String?,
      sentAt: DateTime.tryParse((json['mes_created_at'] ?? '').toString()) ??
          DateTime.now(),
      readAt: json['mes_read_at'] != null
          ? DateTime.tryParse(json['mes_read_at'].toString())
          : null,
    );
  }
}

class ChatThread {
  const ChatThread({
    required this.id,
    required this.technicianId,
    required this.technicianName,
    required this.profession,
    required this.bookingId,
    required this.unreadCount,
    required this.messages,
    this.convId,
    this.boId,
    this.peerUserId,
    this.peerImage,
    this.serverLastMessage,
    this.serverLastMessageAt,
  });

  final String id;
  final String technicianId;
  final String technicianName;
  final String profession;
  final String bookingId;
  final int unreadCount;
  final List<ChatMessage> messages;
  final int? convId;
  final int? boId;
  final int? peerUserId;
  final String? peerImage;
  final String? serverLastMessage;
  final DateTime? serverLastMessageAt;

  String get lastMessage {
    String raw = '';
    if (messages.isNotEmpty) {
      raw = messages.last.text;
    } else if (serverLastMessage != null && serverLastMessage!.isNotEmpty) {
      raw = serverLastMessage!;
    }
    if (raw.startsWith('[SAN3A_LOC]|')) {
      final List<String> parts = raw.split('|');
      final String addr = parts.length >= 4 ? parts.sublist(3).join('|') : '';
      return addr.isNotEmpty ? '📍 $addr' : '📍 Shared Location';
    }
    if (raw.isNotEmpty) return raw;
    return 'Start a conversation';
  }

  DateTime get updatedAt {
    if (messages.isNotEmpty) return messages.last.sentAt;
    return serverLastMessageAt ?? DateTime.now();
  }

  String get initials => technicianName
      .trim()
      .split(RegExp(r'\s+'))
      .where((String p) => p.isNotEmpty)
      .take(2)
      .map((String p) => p[0].toUpperCase())
      .join();

  factory ChatThread.fromJson(Map<String, dynamic> json) {
    final int? convId = (json['conv_id'] as num?)?.toInt();
    final int? boId = (json['bo_id'] as num?)?.toInt();
    final int? peerUid = (json['peer_u_id'] as num?)?.toInt();
    final String f = (json['peer_f_name'] as String? ?? '').trim();
    final String rawL = (json['peer_l_name'] as String? ?? '').trim();
    final String l = rawL == '-' ? '' : rawL;
    final String peerName = '$f $l'.trim();

    return ChatThread(
      id: (convId ?? '').toString(),
      convId: convId,
      boId: boId,
      peerUserId: peerUid,
      peerImage: json['peer_image'] as String?,
      technicianId: (peerUid ?? convId ?? '').toString(),
      technicianName: peerName.isNotEmpty ? peerName : 'Conversation #$convId',
      profession: boId != null ? 'Booking #$boId' : 'SAN3A Chat',
      bookingId: boId != null ? 'SN-$boId' : 'Inquiry',
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      messages: const <ChatMessage>[],
      serverLastMessage: json['last_message'] as String?,
      serverLastMessageAt: json['last_message_at'] != null
          ? DateTime.tryParse(json['last_message_at'].toString())
          : null,
    );
  }

  ChatThread copyWith({
    int? unreadCount,
    List<ChatMessage>? messages,
    String? serverLastMessage,
    DateTime? serverLastMessageAt,
  }) {
    return ChatThread(
      id: id,
      technicianId: technicianId,
      technicianName: technicianName,
      profession: profession,
      bookingId: bookingId,
      unreadCount: unreadCount ?? this.unreadCount,
      messages: messages ?? this.messages,
      convId: convId,
      boId: boId,
      peerUserId: peerUserId,
      peerImage: peerImage,
      serverLastMessage: serverLastMessage ?? this.serverLastMessage,
      serverLastMessageAt: serverLastMessageAt ?? this.serverLastMessageAt,
    );
  }
}
