import 'dart:async';

import 'package:slera/shared/widgets/layout/app_empty_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../providers/chat_provider.dart';
import '../widgets/create_group_sheet.dart';
import '../../domain/entities/chat_message.dart';

bool chatUsesBoundedListForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class ChatPage extends ConsumerWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.watch(authStateProvider).value;
    final width = MediaQuery.sizeOf(context).width;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(width);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.large(
            title: Text(t.chat),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            actions: [
              IconButton(
                icon: const Icon(CupertinoIcons.person_3),
                tooltip: t.chatNewGroup,
                onPressed: () => CreateGroupSheet.show(context),
              ),
              IconButton(
                icon: const Icon(CupertinoIcons.search),
                tooltip: t.chatSearchMessages,
                onPressed: () => _showChatSearch(context),
              ),
              IconButton(
                icon: const Icon(CupertinoIcons.square_pencil),
                tooltip: t.newMessage,
                onPressed: () => _showUserSearch(context, ref),
              ),
            ],
          ),
          roomsAsync.when(
            data: (rooms) => SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                0,
                sidePadding,
                FloatingNavBar.totalHeight(context),
              ),
              sliver: rooms.isEmpty
                  ? SliverFillRemaining(
                      child: AppEmptyState(
                        isFullPage: true,
                        icon: CupertinoIcons.chat_bubble_2,
                        title: t.chatNoMessagesYet,
                        message: t.chatNoMessagesYetMessage,
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final room = rooms[index];
                        final isGroup = room.isGroup;
                        final otherParticipantId = room.participantIds
                            .firstWhere(
                              (id) => id != currentUser?.id,
                              orElse: () => '',
                            );
                        final displayTitle = isGroup
                            ? (room.groupName ?? t.chatGroupChat)
                            : (room.participantNames[otherParticipantId] ??
                                t.unknownUser);
                        final otherAvatarAsync = ref.watch(
                          userProfileProvider(otherParticipantId),
                        );

                        final unreadCount =
                            room.unreadCounts[currentUser?.id] ?? 0;

                        final isPinned = room.pinnedByUsers.contains(currentUser?.id);
                        final isMuted = room.mutedByUsers.contains(currentUser?.id);

                        return _ChatListContentWidth(
                          child: InkWell(
                            onTap: () {
                              context.push(
                                RouteNames.chatRoom,
                                extra: {
                                  'roomId': room.id,
                                  'otherParticipantName': displayTitle,
                                  'otherParticipantId':
                                      isGroup ? null : otherParticipantId,
                                },
                              );
                            },
                            onLongPress: () {
                              _showRoomContextMenu(
                                context,
                                ref,
                                room: room,
                                displayTitle: displayTitle,
                                isPinned: isPinned,
                                isMuted: isMuted,
                              );
                            },
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      if (isGroup)
                                        CircleAvatar(
                                          radius: 28,
                                          backgroundColor: theme.colorScheme.primaryContainer,
                                          child: Icon(
                                            CupertinoIcons.group_solid,
                                            size: 24,
                                            color: theme.colorScheme.onPrimaryContainer,
                                          ),
                                        )
                                      else
                                        otherAvatarAsync.when(
                                          data: (p) => UserAvatar(
                                            url: p?.avatarUrl,
                                            radius: 28,
                                          ),
                                          loading: () => CircleAvatar(
                                            radius: 28,
                                            backgroundColor: theme
                                                .colorScheme
                                                .surfaceContainerHighest,
                                            child: const AppleLoadingIndicator(
                                              size: 16,
                                            ),
                                          ),
                                          error: (_, _) => CircleAvatar(
                                            radius: 28,
                                            backgroundColor: theme
                                                .colorScheme
                                                .surfaceContainerHighest,
                                            child: Text(
                                              displayTitle.isNotEmpty
                                                  ? displayTitle[0]
                                                  : '?',
                                            ),
                                          ),
                                        ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    displayTitle,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: theme.textTheme.titleMedium
                                                        ?.copyWith(
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                  ),
                                                ),
                                                if (isMuted) ...[
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    CupertinoIcons.bell_slash_fill,
                                                    size: 14,
                                                    color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              room.lastMessage ??
                                                  t.chatNoMessagesYet,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                    fontWeight: unreadCount > 0
                                                        ? FontWeight.bold
                                                        : null,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      _RoomMeta(
                                        time: room.lastMessageTime == null
                                            ? null
                                            : _formatTime(room.lastMessageTime!),
                                        unreadCount: unreadCount,
                                        isPinned: isPinned,
                                      ),
                                    ],
                                  ),
                                ),
                                if (index < rooms.length - 1)
                                  Divider(
                                    indent: 72,
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }, childCount: rooms.length),
                    ),
            ),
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

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final date = DateTime(dt.year, dt.month, dt.day);

    if (date == today) {
      return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
    if (date == yesterday) {
      return DateFormat('E').format(dt);
    }

    // Check if it's within the same week
    final diff = now.difference(dt).inDays;
    if (diff < 7) {
      return DateFormat('E').format(dt); // Short day name (e.g. "Wed")
    }

    // Older than a week
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  void _showRoomContextMenu(
    BuildContext context,
    WidgetRef ref, {
    required ChatRoom room,
    required String displayTitle,
    required bool isPinned,
    required bool isMuted,
  }) {
    final t = AppLocalizations.of(context)!;
    final controller = ref.read(chatControllerProvider);

    AppBottomSheet.show<void>(
      context: context,
      title: displayTitle,
      scrollable: false,
      child: Builder(
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                isPinned ? CupertinoIcons.pin_slash : CupertinoIcons.pin,
                color: Theme.of(sheetContext).colorScheme.primary,
              ),
              title: Text(isPinned ? t.chatUnpinChat : t.chatPinToTop),
              onTap: () {
                Navigator.pop(sheetContext);
                controller.togglePinChat(roomId: room.id, isPinned: !isPinned);
              },
            ),
            ListTile(
              leading: Icon(
                isMuted ? CupertinoIcons.bell : CupertinoIcons.bell_slash,
                color: Theme.of(sheetContext).colorScheme.primary,
              ),
              title: Text(isMuted ? t.chatUnmuteNotifications : t.chatMuteNotifications),
              onTap: () {
                Navigator.pop(sheetContext);
                controller.toggleMuteChat(roomId: room.id, isMuted: !isMuted);
              },
            ),
            ListTile(
              leading: Icon(
                CupertinoIcons.check_mark_circled,
                color: Theme.of(sheetContext).colorScheme.primary,
              ),
              title: Text(t.chatMarkAsRead),
              onTap: () {
                Navigator.pop(sheetContext);
                controller.markAsRead(room.id);
              },
            ),
            ListTile(
              leading: Icon(
                CupertinoIcons.trash,
                color: Theme.of(sheetContext).colorScheme.onSurfaceVariant,
              ),
              title: Text(t.chatClearHistory),
              onTap: () {
                Navigator.pop(sheetContext);
                controller.clearChatHistory(roomId: room.id);
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(
                CupertinoIcons.delete,
                color: Colors.redAccent,
              ),
              title: Text(
                t.delete,
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                controller.deleteChatForUser(roomId: room.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUserSearch(BuildContext context, WidgetRef ref) {
    AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.newMessage,
      useNavbarPadding: true,
      child: const UserSearchSheet(),
    );
  }

  void _showChatSearch(BuildContext context) {
    AppBottomSheet.show<void>(
      context: context,
      title: AppLocalizations.of(context)!.chatSearchMessages,
      child: const _ChatSearchSheet(),
    );
  }
}

class _ChatSearchSheet extends ConsumerStatefulWidget {
  const _ChatSearchSheet();

  @override
  ConsumerState<_ChatSearchSheet> createState() => _ChatSearchSheetState();
}

class _ChatSearchSheetState extends ConsumerState<_ChatSearchSheet> {
  final _controller = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final resultsAsync = ref.watch(chatSearchResultsProvider(_query));

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.62,
      child: Column(
        children: [
          AppSearchBar(
            controller: _controller,
            hintText: t.chatSearchMessagesHint,
            onChanged: (value) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 250), () {
                if (mounted) setState(() => _query = value.trim());
              });
            },
            onClear: () {
              setState(() => _query = '');
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: _query.isEmpty
                ? Center(child: Text(t.chatSearchMessagesHint))
                : resultsAsync.when(
                    data: (results) {
                      if (results.isEmpty) {
                        return Center(child: Text(t.chatNoMessagesFound));
                      }

                      return ListView.separated(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        itemCount: results.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final result = results[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              result.otherParticipantName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              result.preview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(_formatTime(result.timestamp)),
                            onTap: () {
                              Navigator.pop(context);
                              context.push(
                                RouteNames.chatRoom,
                                extra: {
                                  'roomId': result.roomId,
                                  'otherParticipantName':
                                      result.otherParticipantName,
                                  'otherParticipantId':
                                      result.otherParticipantId,
                                  'targetMessageId': result.messageId,
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: AppleLoadingIndicator()),
                    error: (e, _) => Center(child: Text(e.toString())),
                  ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (DateTime(dt.year, dt.month, dt.day) ==
        DateTime(now.year, now.month, now.day)) {
      return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return DateFormat('dd/MM').format(dt);
  }
}

class _ChatListContentWidth extends StatelessWidget {
  const _ChatListContentWidth({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (!chatUsesBoundedListForWidth(width)) {
      return child;
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: SleraBreakpoints.contentMaxWidthForWidth(width),
        ),
        child: child,
      ),
    );
  }
}

class _RoomMeta extends StatelessWidget {
  const _RoomMeta({
    required this.time,
    required this.unreadCount,
    this.isPinned = false,
  });

  final String? time;
  final int unreadCount;
  final bool isPinned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasUnread = unreadCount > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (time != null)
          Text(
            time!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: hasUnread
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: hasUnread ? FontWeight.w700 : null,
            ),
          ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPinned) ...[
              Icon(
                CupertinoIcons.pin_fill,
                size: 14,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 4),
            ],
            if (hasUnread)
              Container(
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class UserSearchSheet extends ConsumerStatefulWidget {
  const UserSearchSheet({super.key});

  @override
  ConsumerState<UserSearchSheet> createState() => _UserSearchSheetState();
}

class _UserSearchSheetState extends ConsumerState<UserSearchSheet> {
  final _searchController = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final profilesAsync = ref.watch(userProfilesProvider);
    final currentUser = ref.watch(authStateProvider).value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSearchBar(
          controller: _searchController,
          hintText: t.chatSearchUsersHint,
          onChanged: (value) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 500), () {
              setState(() => _query = value);
            });
          },
          onClear: () {
            setState(() => _query = '');
          },
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.5,
          child: profilesAsync.when(
            data: (profiles) {
              final filtered = profiles.where((p) {
                if (p.id == currentUser?.id) return false;
                final match = '${p.username} ${p.displayName}'
                    .toLowerCase()
                    .contains(_query.toLowerCase());
                return match;
              }).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    _query.isEmpty
                        ? t.chatSearchUsersEmpty
                        : t.chatNoUsersFound,
                  ),
                );
              }

              return ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final profile = filtered[index];
                  return _UserTile(profile: profile);
                },
              );
            },
            loading: () => const Center(child: AppleLoadingIndicator()),
            error: (e, _) => Center(child: Text(e.toString())),
          ),
        ),
      ],
    );
  }
}

class _UserTile extends ConsumerWidget {
  const _UserTile({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: UserAvatar(url: profile.avatarUrl, radius: 20),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              profile.displayName,
              style: const TextStyle(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          UserTierBadge(tier: profile.subscriptionTier, size: 14),
        ],
      ),
      subtitle: Text('@${profile.username}'),
      onTap: () async {
        final controller = ref.read(chatControllerProvider);
        final roomId = await controller.getOrCreateRoom(
          profile.id,
          profile.displayName,
        );
        if (context.mounted) {
          Navigator.pop(context);
          context.push(
            RouteNames.chatRoom,
            extra: {
              'roomId': roomId,
              'otherParticipantName': profile.displayName,
              'otherParticipantId': profile.id,
            },
          );
        }
      },
    );
  }
}
