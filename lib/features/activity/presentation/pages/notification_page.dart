import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/user_notification.dart';
import '../../domain/services/notification_navigation_target.dart';
import '../providers/notification_provider.dart';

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
            leading: const SleraBackButton(),
            title: Text(t.notifications),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            actions: [
              SleraIconButton.ghost(
                onPressed: () =>
                    ref.read(notificationControllerProvider).markAllAsRead(),
                appIcon: AppIcons.check,
                tooltip: t.markAllNotificationsRead,
              ),
              SleraIconButton.ghost(
                onPressed: () => _showClearAllDialog(context, ref),
                appIcon: AppIcons.delete,
                tooltip: t.clearAll,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
          notificationsAsync.when(
            data: (notifications) {
              if (notifications.isEmpty) {
                return AppEmptyState.empty(
                  iconPair: AppIcons.bell,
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
                              child: SleraSectionHeader(
                                title: section,
                                dense: true,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.sm,
                                  horizontal: AppSpacing.xs,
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

  Future<void> _showClearAllDialog(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.clearAllNotificationsTitle,
      message: t.clearAllNotificationsBody,
      confirmText: t.clearAll,
      isDestructive: true,
    );

    if (confirmed == true) {
      ref.read(notificationControllerProvider).clearAll();
    }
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
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: AppIcon(AppIcons.delete, color: theme.colorScheme.onError),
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
            style: AppTypography.subheadline.copyWith(
              fontWeight: notification.isRead
                  ? FontWeight.w500
                  : FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.body,
                style: AppTypography.caption1.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                _formatTime(notification.timestamp),
                style: AppTypography.caption2.copyWith(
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
              SleraIconButton.ghost(
                appIcon: AppIcons.delete,
                iconColor: theme.colorScheme.error,
                size: SleraIconButtonSize.small,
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

    final (AppIconPair iconPair, Color color) = switch (type) {
      NotificationType.pantry => (AppIcons.pantry, theme.colorScheme.primary),
      NotificationType.cooking => (AppIcons.cook, AppColors.secondary),
      NotificationType.chat => (AppIcons.chat, theme.colorScheme.secondary),
      NotificationType.alert => (AppIcons.warning, theme.colorScheme.error),
      _ => (AppIcons.info, theme.colorScheme.outline),
    };

    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.1),
      child: AppIcon(iconPair, color: color, size: AppIconSize.control),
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
