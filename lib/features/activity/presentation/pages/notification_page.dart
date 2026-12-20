import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../../shared/widgets/list_items/slera_swipe_card.dart';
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
    final ext = AppThemeExtension.of(context);
    final notificationsAsync = ref.watch(notificationsProvider);
    final hasNotifications =
        notificationsAsync.asData?.value.isNotEmpty ?? false;
    final width = MediaQuery.sizeOf(context).width;
    final isMini = SleraBreakpoints.classifyWidth(width).isMini;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(width);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SleraSliverAppBar(
            leading: const SleraBackButton(),
            title: t.notifications,
            sidePadding: isMini ? AppSpacing.sm : sidePadding,
            actionGap: isMini ? AppSpacing.xs : AppSpacing.sm,
            actions: [
              SleraIconButton.tonal(
                onPressed: hasNotifications
                    ? () async {
                        try {
                          await ref
                              .read(notificationControllerProvider)
                              .markAllAsRead();
                        } catch (_) {
                          if (context.mounted) {
                            SleraToast.error(context, t.errorSomethingWentWrong);
                          }
                        }
                      }
                    : null,
                appIcon: AppIcons.check,
                tooltip: t.markAllNotificationsRead,
              ),
              SleraIconButton.tonal(
                onPressed: hasNotifications
                    ? () => _showClearAllDialog(context, ref)
                    : null,
                appIcon: AppIcons.delete,
                iconColor: ext.errorText,
                tooltip: t.clearAll,
              ),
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

              final items = <Widget>[];
              for (final section in sections) {
                final groupItems = grouped[section];
                if (groupItems != null && groupItems.isNotEmpty) {
                  items.add(
                    AdaptiveContentWidth(
                      maxWidth: 720,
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
                  for (final notification in groupItems) {
                    items.add(
                      AdaptiveContentWidth(
                        maxWidth: 720,
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _NotificationTile(notification: notification),
                      ),
                    );
                  }
                  items.add(const SizedBox(height: AppSpacing.sm));
                }
              }

              return SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  AppSpacing.md,
                  sidePadding,
                  AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (_, index) => items[index],
                ),
              );
            },
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: AppleLoadingIndicator()),
            ),
            error: (e, _) => AppEmptyState.error(
              useSliver: true,
              title: t.errorSomethingWentWrong,
              message: e.toString(),
              action: SleraButton.outlined(
                label: t.tryAgain,
                onPressed: () => ref.invalidate(notificationsProvider),
              ),
            ),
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
      try {
        await ref.read(notificationControllerProvider).clearAll();
      } catch (_) {
        if (context.mounted) {
          SleraToast.error(context, t.errorSomethingWentWrong);
        }
      }
    }
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification});
  final UserNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final userId = notification.metadata['userId'] as String?;
    final profileAsync = userId != null
        ? ref.watch(userProfileProvider(userId))
        : const AsyncValue.data(null);

    return SleraSwipeCard(
      dismissKey: Key(notification.id),
      borderRadius: AppRadius.lg,
      endToStartAction: const SleraSwipeAction(
        backgroundColor: AppColors.error,
        icon: AppIcons.delete,
        foregroundColor: AppColors.textOnPrimary,
      ),
      onDismissed: (_) => _deleteNotification(context, ref, t),
      child: SleraCard(
        variant: notification.isRead
            ? SleraCardVariant.elevated
            : SleraCardVariant.tonal,
        borderRadius: AppRadius.lg,
        padding: EdgeInsets.zero,
        child: ListTile(
          onTap: () {
            unawaited(
              ref
                  .read(notificationControllerProvider)
                  .markAsRead(notification.id)
                  .catchError((_) {}),
            );
            _handleNotificationNavigation(context, notification);
          },
          leading: _buildIcon(
            notification.type,
            ext,
            notification.metadata,
            profileAsync.value?.avatarUrl,
          ),
          title: Text(
            notification.title,
            style:
                (notification.isRead
                        ? AppTypography.subheadline
                        : AppTypography.subheadlineEmphasized)
                    .copyWith(color: ext.textPrimary),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.body,
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                _formatTime(notification.timestamp),
                style: AppTypography.caption2.copyWith(
                  color: ext.textTertiary,
                ),
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!notification.isRead) ...[
                Container(
                  width: AppSpacing.sm,
                  height: AppSpacing.sm,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              SleraIconButton.ghost(
                appIcon: AppIcons.delete,
                iconColor: ext.errorText,
                size: SleraIconButtonSize.small,
                onPressed: () => _deleteNotification(context, ref, t),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteNotification(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) async {
    try {
      await ref
          .read(notificationControllerProvider)
          .deleteNotification(notification.id);
    } catch (_) {
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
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
    AppThemeExtension ext,
    Map<String, dynamic>? metadata,
    String? currentAvatarUrl,
  ) {
    final avatarUrl = currentAvatarUrl ?? metadata?['avatarUrl'] as String?;
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      return UserAvatar(url: avatarUrl, radius: 20);
    }

    final (AppIconPair iconPair, Color fg, Color bg) = switch (type) {
      NotificationType.pantry => (AppIcons.pantry, ext.primaryText, ext.tonalBg),
      NotificationType.cooking => (
        AppIcons.cook,
        ext.warningText,
        ext.warningBg,
      ),
      NotificationType.chat => (AppIcons.chat, ext.aiText, ext.aiBg),
      NotificationType.alert => (AppIcons.warning, ext.errorText, ext.errorBg),
      _ => (AppIcons.info, ext.infoText, ext.infoBg),
    };

    return CircleAvatar(
      backgroundColor: bg,
      child: AppIcon(iconPair, color: fg, size: AppIconSize.control),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
