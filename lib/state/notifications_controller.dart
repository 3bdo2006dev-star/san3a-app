import 'package:flutter/foundation.dart';

import '../data/models/app_notification.dart';
import '../data/repositories/notifications_repository.dart';

enum NotificationsStatus { loading, ready, error }

enum NotificationsFilter { all, unread }

class NotificationsController extends ChangeNotifier {
  NotificationsController(this._repository);

  final NotificationsRepository _repository;

  NotificationsStatus _status = NotificationsStatus.loading;
  List<AppNotification> _items = const <AppNotification>[];
  NotificationsFilter _filter = NotificationsFilter.all;
  bool _disposed = false;

  NotificationsStatus get status => _status;
  NotificationsFilter get filter => _filter;
  bool get hasNotifications => _items.isNotEmpty;
  int get unreadCount =>
      _items.where((AppNotification item) => !item.isRead).length;

  List<AppNotification> get visible {
    final List<AppNotification> result = <AppNotification>[
      for (final AppNotification item in _items)
        if (_filter == NotificationsFilter.all || !item.isRead) item,
    ];
    result.sort(
      (AppNotification a, AppNotification b) => b.createdAt.compareTo(a.createdAt),
    );
    return result;
  }

  Future<void> load() async {
    _status = NotificationsStatus.loading;
    _notify();
    try {
      _items = await _repository.fetchNotifications();
      _status = NotificationsStatus.ready;
    } on Exception {
      _status = NotificationsStatus.error;
    }
    _notify();
  }

  void setFilter(NotificationsFilter value) {
    if (_filter == value) return;
    _filter = value;
    _notify();
  }

  Future<void> setRead(String id, {required bool isRead}) async {
    _items = <AppNotification>[
      for (final AppNotification item in _items)
        if (item.id == id) item.copyWith(isRead: isRead) else item,
    ];
    _notify();
    await _repository.setRead(id, isRead: isRead);
  }

  Future<int> markAllAsRead() async {
    final int changed = unreadCount;
    if (changed == 0) return 0;
    _items = <AppNotification>[
      for (final AppNotification item in _items) item.copyWith(isRead: true),
    ];
    _notify();
    await _repository.markAllAsRead();
    return changed;
  }

  Future<void> clearAll() async {
    _items = const <AppNotification>[];
    _notify();
    await _repository.clearAll();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
