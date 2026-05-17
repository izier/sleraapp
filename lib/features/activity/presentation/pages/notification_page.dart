import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../domain/entities/user_notification.dart';
import '../providers/notification_provider.dart';

class NotificationPage extends ConsumerWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final notificationsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.notifications),
        actions: [
          TextButton(
            onPressed: () => ref.read(notificationControllerProvider).markAllAsRead(),
            child: const Text('Mark all as read'),
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.trash),
            onPressed: () => _showClearAllDialog(context, ref),
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.bell_slash, size: 64, color: theme.colorScheme.outline),
                  const SizedBox(height: AppSpacing.md),
                  Text('No notifications yet', style: theme.textTheme.titleMedium),
                ],
              ),
            );
          }

          final grouped = _groupNotifications(notifications, t);
          final sections = [t.today, t.yesterday, t.lastWeek, t.longTimeAgo];

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              for (final section in sections)
                if (grouped.containsKey(section)) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
                    child: Text(
                      section,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final notification in grouped[section]!)
                    _NotificationTile(notification: notification),
                  const SizedBox(height: AppSpacing.md),
                ],
            ],
          );
        },
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
      ),
    );
  }

  Map<String, List<UserNotification>> _groupNotifications(List<UserNotification> notifications, AppLocalizations t) {
    final Map<String, List<UserNotification>> grouped = {};
    for (final n in notifications) {
      final label = _getDateLabel(n.timestamp, t);
      grouped.putIfAbsent(label, () => []).add(n);
    }
    return grouped;
  }

  String _getDateLabel(DateTime date, AppLocalizations t) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final lastWeek = today.subtract(const Duration(days: 7));

    final compareDate = DateTime(date.year, date.month, date.day);

    if (compareDate == today) return t.today;
    if (compareDate == yesterday) return t.yesterday;
    if (compareDate.isAfter(lastWeek)) return t.lastWeek;
    return t.longTimeAgo;
  }

  void _showClearAllDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all notifications?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(notificationControllerProvider).clearAll();
              Navigator.pop(context);
            },
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification});
  final UserNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        color: theme.colorScheme.error,
        child: const Icon(CupertinoIcons.trash, color: Colors.white),
      ),
      onDismissed: (_) => ref.read(notificationControllerProvider).deleteNotification(notification.id),
      child: Card(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        elevation: 0,
        color: notification.isRead ? theme.cardColor : theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: notification.isRead ? theme.colorScheme.outlineVariant : theme.colorScheme.primary.withValues(alpha: 0.2),
          ),
        ),
        child: ListTile(
          onTap: () {
            ref.read(notificationControllerProvider).markAsRead(notification.id);
            // Handle navigation based on type/metadata if needed
          },
          leading: _buildIcon(notification.type, theme),
          title: Text(
            notification.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(notification.body, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                _formatTime(notification.timestamp),
                style: theme.textTheme.labelSmall?.copyWith(fontSize: 10, color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          trailing: !notification.isRead
              ? Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildIcon(NotificationType type, ThemeData theme) {
    IconData iconData;
    Color color;

    switch (type) {
      case NotificationType.pantry:
        iconData = CupertinoIcons.archivebox;
        color = theme.colorScheme.primary;
        break;
      case NotificationType.cooking:
        iconData = CupertinoIcons.flame;
        color = Colors.orange;
        break;
      case NotificationType.chat:
        iconData = CupertinoIcons.chat_bubble;
        color = theme.colorScheme.secondary;
        break;
      case NotificationType.alert:
        iconData = CupertinoIcons.exclamationmark_triangle;
        color = theme.colorScheme.error;
        break;
      case NotificationType.system:
      default:
        iconData = CupertinoIcons.info_circle;
        color = theme.colorScheme.outline;
    }

    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.1),
      child: Icon(iconData, color: color, size: 20),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
