import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/feedback_helper.dart';
import '../../core/widgets/state_view.dart';
import '../../core/widgets/ux_states.dart';
import '../../data/models/app_notification.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../state/notifications_controller.dart';
import 'widgets/notification_tile.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.repository});

  final NotificationsRepository repository;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsController _controller =
      NotificationsController(widget.repository);

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(AppNotification notification) {
    if (notification.isRead) return;
    _controller.setRead(notification.id, isRead: true);
    showMessage(
      context,
      'Marked as read',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => _controller.setRead(notification.id, isRead: false),
      ),
    );
  }

  Future<void> _markAllAsRead() async {
    final int changed = await _controller.markAllAsRead();
    if (!mounted || changed == 0) return;
    showMessage(
      context,
      changed == 1
          ? '1 notification marked as read'
          : '$changed notifications marked as read',
    );
  }

  Future<void> _confirmClearAll() async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Clear all notifications?',
      message: 'Every notification will be removed from the list.',
      confirmLabel: 'Clear all',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _controller.clearAll();
    if (!mounted) return;
    showMessage(context, 'All notifications cleared');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, _) {
        final bool ready = _controller.status == NotificationsStatus.ready;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Mark all as read',
                onPressed: ready && _controller.unreadCount > 0
                    ? _markAllAsRead
                    : null,
                icon: const Icon(Icons.done_all),
              ),
              IconButton(
                tooltip: 'Clear all',
                onPressed: ready && _controller.hasNotifications
                    ? _confirmClearAll
                    : null,
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
                child: AnimatedSwitcher(
                  duration: AppDurations.normal,
                  child: _buildBody(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    switch (_controller.status) {
      case NotificationsStatus.loading:
        return const AppLoadingWidget(
          key: ValueKey<String>('loading'),
          message: 'Loading notifications...',
        );
      case NotificationsStatus.error:
        return StateView(
          key: const ValueKey<String>('error'),
          icon: Icons.cloud_off,
          title: 'Something went wrong',
          message: 'We could not load your notifications.',
          actionLabel: 'Try again',
          onAction: _controller.load,
        );
      case NotificationsStatus.ready:
        return _buildList();
    }
  }

  Widget _buildList() {
    if (!_controller.hasNotifications) {
      return const StateView(
        key: ValueKey<String>('empty'),
        icon: Icons.notifications_none,
        title: 'No notifications yet',
        message: 'Updates about your requests and bookings will show up here.',
      );
    }

    final List<AppNotification> items = _controller.visible;
    final bool unreadOnly = _controller.filter == NotificationsFilter.unread;

    return Column(
      key: const ValueKey<String>('list'),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              ChoiceChip(
                label: const Text('All'),
                selected: !unreadOnly,
                onSelected: (_) =>
                    _controller.setFilter(NotificationsFilter.all),
              ),
              ChoiceChip(
                label: Text('Unread (${_controller.unreadCount})'),
                selected: unreadOnly,
                onSelected: (_) =>
                    _controller.setFilter(NotificationsFilter.unread),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const StateView(
                  icon: Icons.mark_email_read_outlined,
                  title: 'You are all caught up',
                  message: 'There are no unread notifications.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: items.length,
                  itemBuilder: (BuildContext context, int index) {
                    final AppNotification item = items[index];
                    return Padding(
                      key: ValueKey<String>(item.id),
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: NotificationTile(
                        notification: item,
                        onTap: () => _open(item),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
