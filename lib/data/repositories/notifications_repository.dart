import '../../core/network/api_client.dart';
import '../mock/mock_notifications.dart';
import '../models/app_notification.dart';

abstract interface class NotificationsRepository {
  Future<List<AppNotification>> fetchNotifications();
  Future<void> setRead(String id, {required bool isRead});
  Future<void> markAllAsRead();
  Future<void> clearAll();
}

class ApiNotificationsRepository implements NotificationsRepository {
  ApiNotificationsRepository._();

  static final ApiNotificationsRepository instance =
      ApiNotificationsRepository._();

  final ApiClient _api = ApiClient.instance;

  @override
  Future<List<AppNotification>> fetchNotifications() async {
    final res = await _api.get(
      '/notifications',
      queryParameters: <String, dynamic>{'limit': 50},
    );
    final Map<String, dynamic> data = ApiClient.extractMap(res);
    final List<dynamic> list =
        data['notifications'] as List<dynamic>? ?? <dynamic>[];
    return list
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (Map<dynamic, dynamic> n) =>
              AppNotification.fromJson(Map<String, dynamic>.from(n)),
        )
        .toList();
  }

  @override
  Future<void> setRead(String id, {required bool isRead}) async {
    if (!isRead) return;
    final int? notId = int.tryParse(id);
    if (notId == null) return;
    await _api.patch('/notifications/$notId/read');
  }

  @override
  Future<void> markAllAsRead() async {
    await _api.patch('/notifications/read-all');
  }

  @override
  Future<void> clearAll() async {
    await _api.patch('/notifications/read-all');
  }
}

class MockNotificationsRepository implements NotificationsRepository {
  MockNotificationsRepository({
    this.delay = const Duration(milliseconds: 400),
    DateTime? now,
  }) : _items = MockNotifications.build(now ?? DateTime.now());

  final Duration delay;
  List<AppNotification> _items;

  @override
  Future<List<AppNotification>> fetchNotifications() =>
      Future<List<AppNotification>>.delayed(
        delay,
        () => List<AppNotification>.of(_items),
      );

  @override
  Future<void> setRead(String id, {required bool isRead}) async {
    _items = <AppNotification>[
      for (final AppNotification item in _items)
        if (item.id == id) item.copyWith(isRead: isRead) else item,
    ];
  }

  @override
  Future<void> markAllAsRead() async {
    _items = <AppNotification>[
      for (final AppNotification item in _items) item.copyWith(isRead: true),
    ];
  }

  @override
  Future<void> clearAll() async {
    _items = <AppNotification>[];
  }
}
