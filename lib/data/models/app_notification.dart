/// Category of an in-app notification mirroring `notification.not_type`.
enum NotificationType {
  request,
  offer,
  booking,
  inspection,
  payment,
  promotion,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.notId,
    this.data,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final int? notId;
  final Map<String, dynamic>? data;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final int? notId = (json['not_id'] as num?)?.toInt();
    final String rawType = (json['not_type'] as String? ?? 'booking').toLowerCase();
    return AppNotification(
      id: (notId ?? '').toString(),
      notId: notId,
      type: _parseType(rawType),
      title: (json['not_title'] as String?) ?? 'Notification',
      body: (json['not_body'] as String?) ?? '',
      isRead: (json['not_is_read'] as bool?) ?? false,
      createdAt: DateTime.tryParse((json['not_created_at'] ?? '').toString()) ??
          DateTime.now(),
      data: json['not_data'] is Map
          ? Map<String, dynamic>.from(json['not_data'] as Map)
          : null,
    );
  }

  static NotificationType _parseType(String raw) {
    if (raw.contains('request')) return NotificationType.request;
    if (raw.contains('offer')) return NotificationType.offer;
    if (raw.contains('inspect')) return NotificationType.inspection;
    if (raw.contains('pay')) return NotificationType.payment;
    if (raw.contains('promo')) return NotificationType.promotion;
    return NotificationType.booking;
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      notId: notId,
      data: data,
    );
  }
}
