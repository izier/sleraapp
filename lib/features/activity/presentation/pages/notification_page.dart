import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/user_notification.dart';
import '../../domain/services/notification_navigation_target.dart';
import '../providers/notification_provider.dart';

import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';

class NotificationPage extends ConsumerWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final notificationsAsync = ref.watch(notificationsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(width);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.medium(
            title: Text(t.notifications),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            actions: [
              IconButton(
                onPressed: () =>
                    ref.read(notificationControllerProvider).markAllAsRead(),
                icon: const Icon(CupertinoIcons.checkmark_circle, size: 22),
                tooltip: t.markAllNotificationsRead,
              ),
              IconButton(
                onPressed: () => _showClearAllDialog(context, ref),
                icon: const Icon(CupertinoIcons.trash, size: 22),
                tooltip: t.clearAll,
              ),
            ],
          ),
          notificationsAsync.when(
            data: (notifications) {
              if (notifications.isEmpty) {
                return AppEmptyState(
                  icon: CupertinoIcons.bell_slash,
                  title: t.noNotificationsYet,
                  message: t.noNotificationsYetMessage,
                  useSliver: true,
                );
              }

              final grouped = _groupNotifications(notifications, t);
              final sections = [
                t.today,
                t.yesterday,
                t.lastWeek,
                t.longTimeAgo,
              ];

              return SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  AppSpacing.md,
                  sidePadding,
                  AppSpacing.md,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      // Flatten the sections into a list of widgets
                      final List<Widget> items = [];
                      for (final section in sections) {
                        if (grouped.containsKey(section)) {
                          items.add(
                            _NotificationContentWidth(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.sm,
                                  horizontal: AppSpacing.xs,
                                ),
                                child: Text(
                                  section,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          );
                          for (final notification in grouped[section]!) {
                            items.add(
                              _NotificationContentWidth(
                                child: _NotificationTile(
                                  notification: notification,
                                ),
                              ),
                            );
                          }
                          items.add(const SizedBox(height: AppSpacing.md));
                        }
                      }

                      if (index >= items.length) return null;
                      return items[index];
                    },
                    childCount: 100, // Large enough to cover all notifications
                  ),
                ),
              );
            },
            loading: () => const SliverFillRemaining(
              child: Center(child: AppleLoadingIndicator()),
            ),
            error: (e, _) =>
                SliverFillRemaining(child: Center(child: Text(e.toString()))),
          ),
        ],
      ),
    );
  }

  Map<String, List<UserNotification>> _groupNotifications(
    List<UserNotification> notifications,
    AppLocalizations t,
  ) {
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
    final t = AppLocalizations.of(context)!;
    final errorColor = Theme.of(context).colorScheme.error;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.clearAllNotificationsTitle),
        content: Text(t.clearAllNotificationsBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () {
              ref.read(notificationControllerProvider).clearAll();
              Navigator.pop(context);
            },
            child: Text(t.clearAll, style: TextStyle(color: errorColor)),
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
    final userId = notification.metadata['userId'] as String?;
    final profileAsync = userId != null
        ? ref.watch(userProfileProvider(userId))
        : const AsyncValue.data(null);

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        color: theme.colorScheme.error,
        child: const Icon(CupertinoIcons.trash, color: Colors.white),
      ),
      onDismissed: (_) => ref
          .read(notificationControllerProvider)
          .deleteNotification(notification.id),
      child: Card(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        elevation: 0,
        color: notification.isRead
            ? theme.cardColor
            : theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: notification.isRead
                ? theme.colorScheme.outlineVariant
                : theme.colorScheme.primary.withValues(alpha: 0.2),
          ),
        ),
        child: ListTile(
          onTap: () {
            ref
                .read(notificationControllerProvider)
                .markAsRead(notification.id);
            _handleNotificationNavigation(context, notification);
          },
          leading: _buildIcon(
            notification.type,
            theme,
            notification.metadata,
            profileAsync.value?.avatarUrl,
          ),
          title: Text(
            notification.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: notification.isRead
                  ? FontWeight.normal
                  : FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(notification.body, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                _formatTime(notification.timestamp),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!notification.isRead) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                icon: Icon(
                  CupertinoIcons.trash,
                  color: theme.colorScheme.error,
                  size: 20,
                ),
                onPressed: () {
                  ref
                      .read(notificationControllerProvider)
                      .deleteNotification(notification.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleNotificationNavigation(
    BuildContext context,
    UserNotification notification,
  ) {
    final target = notificationNavigationTarget(
      type: notification.type,
      metadata: notification.metadata,
    );
    if (target == null) return;

    if (target.replace) {
      context.go(target.location, extra: target.extra);
    } else {
      context.push(target.location, extra: target.extra);
    }
  }

  Widget _buildIcon(
    NotificationType type,
    ThemeData theme,
    Map<String, dynamic>? metadata,
    String? currentAvatarUrl,
  ) {
    final avatarUrl = currentAvatarUrl ?? metadata?['avatarUrl'] as String?;
    if (avatarUrl != null) {
      return UserAvatar(url: avatarUrl, radius: 20);
    }

    IconData iconData;
    Color color;

    switch (type) {
      case NotificationType.pantry:
        iconData = CupertinoIcons.archivebox;
        color = theme.colorScheme.primary;
        break;
      case NotificationType.cooking:
        iconData = CupertinoIcons.flame;
        color = AppColors.secondary;
        break;
      case NotificationType.chat:
        iconData = CupertinoIcons.chat_bubble;
        color = theme.colorScheme.secondary;
        break;
      case NotificationType.alert:
        iconData = CupertinoIcons.exclamationmark_triangle;
        color = theme.colorScheme.error;
        break;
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

class _NotificationContentWidth extends StatelessWidget {
  const _NotificationContentWidth({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final maxWidth = SleraBreakpoints.contentMaxWidthForWidth(width);
    if (maxWidth.isInfinite) return child;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
