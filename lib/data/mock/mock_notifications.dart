import '../models/app_notification.dart';

abstract final class MockNotifications {
  static List<AppNotification> build(DateTime now) {
    return <AppNotification>[
      AppNotification(
        id: 'n1',
        type: NotificationType.booking,
        title: 'Technician on the way',
        body: 'Mahmoud Hassan is heading to you for the kitchen sink repair.',
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
      AppNotification(
        id: 'n2',
        type: NotificationType.offer,
        title: 'New offer received',
        body: 'Karim Adel offered to fix your socket for 180 EGP.',
        createdAt: now.subtract(const Duration(minutes: 38)),
      ),
      AppNotification(
        id: 'n3',
        type: NotificationType.inspection,
        title: 'Inspection report ready',
        body: 'Review findings for booking #SN-1024 and approve final price.',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      AppNotification(
        id: 'n4',
        type: NotificationType.request,
        title: 'Request received',
        body: 'Your AC repair request was sent to nearby technicians.',
        createdAt: now.subtract(const Duration(hours: 7)),
        isRead: true,
      ),
      AppNotification(
        id: 'n5',
        type: NotificationType.payment,
        title: 'Payment confirmed',
        body: 'We received 250 EGP for your painting job. Thank you!',
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        isRead: true,
      ),
      AppNotification(
        id: 'n6',
        type: NotificationType.promotion,
        title: '20% off AC service',
        body: 'Book before the end of the week to get the discount.',
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
      ),
    ];
  }
}
