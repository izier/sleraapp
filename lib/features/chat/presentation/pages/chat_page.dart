import 'dart:async';

import 'package:slera/shared/widgets/layout/app_empty_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../providers/chat_provider.dart';
import '../widgets/create_group_sheet.dart';
import '../widgets/chat_delete_modal.dart';
import '../widgets/chat_mute_modal.dart';
import '../../domain/entities/chat_message.dart';

bool chatUsesBoundedListForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  bool _isSelectionMode = false;
  final Set<String> _selectedRoomIds = <String>{};

  void _enterSelectionMode(String initialRoomId) {
    setState(() {
      _isSelectionMode = true;
      _selectedRoomIds.clear();
      _selectedRoomIds.add(initialRoomId);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedRoomIds.clear();
    });
  }

  void _toggleRoomSelection(String roomId) {
    setState(() {
      if (_selectedRoomIds.contains(roomId)) {
        _selectedRoomIds.remove(roomId);
        if (_selectedRoomIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedRoomIds.add(roomId);
      }
    });
  }

  Future<void> _batchPin(List<ChatRoom> allRooms) async {
    final controller = ref.read(chatControllerProvider);
    final currentUser = ref.read(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();
    final anyUnpinned = selectedRooms.any(
      (r) => !r.pinnedByUsers.contains(currentUserId),
    );

    for (final room in selectedRooms) {
      await controller.togglePinChat(roomId: room.id, isPinned: anyUnpinned);
    }
    _exitSelectionMode();
  }

  Future<void> _batchMute(List<ChatRoom> allRooms) async {
    final controller = ref.read(chatControllerProvider);
    final currentUser = ref.read(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();
    final anyUnmuted = selectedRooms.any((r) => !r.isMutedFor(currentUserId));

    if (!anyUnmuted) {
      for (final room in selectedRooms) {
        await controller.toggleMuteChat(roomId: room.id, isMuted: false);
      }
      _exitSelectionMode();
    } else {
      if (!mounted) return;
      ChatMuteModal.show(
        context,
        onMute: (duration) async {
          for (final room in selectedRooms) {
            await controller.toggleMuteChat(
              roomId: room.id,
              isMuted: true,
              duration: duration,
            );
          }
          _exitSelectionMode();
        },
      );
    }
  }

  Future<void> _batchToggleRead(
    List<ChatRoom> allRooms,
    String currentUserId,
  ) async {
    final controller = ref.read(chatControllerProvider);
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();
    final anyUnread = selectedRooms.any(
      (r) => r.unreadCountFor(currentUserId) > 0,
    );

    for (final room in selectedRooms) {
      if (anyUnread) {
        await controller.markAsRead(room.id);
      } else {
        await controller.markAsUnread(room.id);
      }
    }
    _exitSelectionMode();
  }

  Future<void> _batchClear(List<ChatRoom> allRooms) async {
    final t = AppLocalizations.of(context)!;
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();

    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.chatClearHistory,
      message: selectedRooms.length > 1
          ? 'Are you sure you want to clear chat history for ${selectedRooms.length} chats?'
          : t.chatClearHistoryConfirm,
      confirmText: t.chatClearHistory,
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      final controller = ref.read(chatControllerProvider);
      for (final room in selectedRooms) {
        await controller.clearChatHistory(roomId: room.id);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.clearedHistoryForCount(selectedRooms.length)),
          ),
        );
        _exitSelectionMode();
      }
    }
  }

  Future<void> _batchDelete(List<ChatRoom> allRooms) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();

    ChatDeleteModal.show(
      context,
      onDeleteForEveryone: () async {
        try {
          final controller = ref.read(chatControllerProvider);
          for (final room in selectedRooms) {
            await controller.deleteChatForBoth(roomId: room.id);
          }
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(t.chatDeleteForEveryone)),
            );
          }
          _exitSelectionMode();
        } catch (e) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(t.failedToDeleteChat)),
            );
          }
        }
      },
      onDeleteForMe: () async {
        try {
          final controller = ref.read(chatControllerProvider);
          for (final room in selectedRooms) {
            await controller.deleteChatForMe(roomId: room.id);
          }
          if (mounted) {
            messenger.showSnackBar(SnackBar(content: Text(t.chatDeleteForMe)));
          }
          _exitSelectionMode();
        } catch (e) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(t.failedToDeleteChat)),
            );
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.watch(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';
    final width = MediaQuery.sizeOf(context).width;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(width);
    final allRooms = roomsAsync.value ?? const <ChatRoom>[];

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          if (_isSelectionMode)
            SliverAppBar(
              pinned: true,
              leading: IconButton(
                icon: const Icon(CupertinoIcons.xmark),
                onPressed: _exitSelectionMode,
              ),
              title: Text(
                '${_selectedRoomIds.length} selected',
                style: AppTypography.headline.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(CupertinoIcons.pin),
                  tooltip: t.pinUnpinAction,
                  onPressed: () => _batchPin(allRooms),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.bell_slash),
                  tooltip: t.muteAction,
                  onPressed: () => _batchMute(allRooms),
                ),
                IconButton(
                  icon: const Icon(CupertinoIcons.checkmark_circle),
                  tooltip: t.markReadUnread,
                  onPressed: () => _batchToggleRead(allRooms, currentUserId),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(CupertinoIcons.ellipsis_vertical),
                  onSelected: (action) {
                    switch (action) {
                      case 'pin':
                        _batchPin(allRooms);
                        break;
                      case 'mute':
                        _batchMute(allRooms);
                        break;
                      case 'read':
                        _batchToggleRead(allRooms, currentUserId);
                        break;
                      case 'clear':
                        _batchClear(allRooms);
                        break;
                      case 'delete':
                        _batchDelete(allRooms);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'pin',
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.pin,
                            color: theme.colorScheme.onSurface,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            t.pinUnpinAction,
                            style: AppTypography.subheadline.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'mute',
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.bell_slash,
                            color: theme.colorScheme.onSurface,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            t.muteAction,
                            style: AppTypography.subheadline.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'read',
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_circle,
                            color: theme.colorScheme.onSurface,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            t.markReadUnread,
                            style: AppTypography.subheadline.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'clear',
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.clear_thick,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            t.chatClearHistory,
                            style: AppTypography.subheadline.copyWith(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.delete,
                            color: AppColors.error,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            t.delete,
                            style: AppTypography.subheadline.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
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

                        final unreadCount = room.unreadCountFor(currentUserId);
                        final effectiveLastMessage = room.lastMessageFor(
                          currentUserId,
                        );
                        final effectiveLastMessageTime = room
                            .lastMessageTimeFor(currentUserId);
                        final lastSenderId = room.lastMessageSenderIdFor(
                          currentUserId,
                        );
                        final lastSenderName = room.lastMessageSenderNameFor(
                          currentUserId,
                        );
                        final isLastSenderMe =
                            lastSenderId != null &&
                            lastSenderId == currentUserId;
                        final isLastMessageRead = isGroup
                            ? false
                            : (otherParticipantId.isNotEmpty &&
                                  (room.unreadCounts[otherParticipantId] ??
                                          0) ==
                                      0);

                        final isPinned = room.pinnedByUsers.contains(
                          currentUser?.id,
                        );
                        final isMuted = room.isMutedFor(currentUser?.id ?? '');
                        final isSelected = _selectedRoomIds.contains(room.id);

                        return _ChatListContentWidth(
                          child: InkWell(
                            onTap: () {
                              if (_isSelectionMode) {
                                _toggleRoomSelection(room.id);
                              } else {
                                context.push(
                                  RouteNames.chatRoom,
                                  extra: {
                                    'roomId': room.id,
                                    'otherParticipantName': displayTitle,
                                    'otherParticipantId': isGroup
                                        ? null
                                        : otherParticipantId,
                                  },
                                );
                              }
                            },
                            onLongPress: () {
                              if (_isSelectionMode) {
                                _toggleRoomSelection(room.id);
                              } else {
                                _showRoomContextMenu(
                                  context,
                                  ref,
                                  room: room,
                                  displayTitle: displayTitle,
                                  isPinned: isPinned,
                                  isMuted: isMuted,
                                  unreadCount: unreadCount,
                                );
                              }
                            },
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      if (_isSelectionMode) ...[
                                        Checkbox(
                                          value: isSelected,
                                          onChanged: (_) =>
                                              _toggleRoomSelection(room.id),
                                          shape: const CircleBorder(),
                                          activeColor:
                                              theme.colorScheme.primary,
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                      ],
                                      if (isGroup)
                                        CircleAvatar(
                                          radius: 28,
                                          backgroundColor: theme
                                              .colorScheme
                                              .surfaceContainerHighest,
                                          child: Icon(
                                            CupertinoIcons.group_solid,
                                            size: 24,
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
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
                                              style: AppTypography
                                                  .title3Emphasized
                                                  .copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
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
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppTypography
                                                        .headline
                                                        .copyWith(
                                                          color: theme
                                                              .colorScheme
                                                              .onSurface,
                                                        ),
                                                  ),
                                                ),
                                                if (isMuted) ...[
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    CupertinoIcons
                                                        .bell_slash_fill,
                                                    size: 14,
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant
                                                        .withValues(alpha: 0.6),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                if (isLastSenderMe) ...[
                                                  Icon(
                                                    isLastMessageRead
                                                        ? CupertinoIcons.check_mark_circled_solid
                                                        : CupertinoIcons.check_mark,
                                                    size: 13,
                                                    color: isLastMessageRead
                                                        ? (theme.brightness == Brightness.dark
                                                            ? AppColors.primaryLight
                                                            : theme.colorScheme.primary)
                                                        : theme.colorScheme.onSurfaceVariant
                                                            .withValues(alpha: 0.7),
                                                  ),
                                                  const SizedBox(width: 4),
                                                ],
                                                Expanded(
                                                  child: Text(
                                                    _formatRoomLastMessage(
                                                      effectiveLastMessage,
                                                      t,
                                                      isGroup: isGroup,
                                                      lastSenderId: lastSenderId,
                                                      lastSenderName: lastSenderName,
                                                      currentUserId: currentUserId,
                                                      participantNames:
                                                          room.participantNames,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style:
                                                        (unreadCount > 0
                                                                ? AppTypography
                                                                      .subheadlineEmphasized
                                                                : AppTypography
                                                                      .subheadline)
                                                            .copyWith(
                                                              color: unreadCount > 0
                                                                  ? theme
                                                                        .colorScheme
                                                                        .onSurface
                                                                  : theme
                                                                        .colorScheme
                                                                        .onSurfaceVariant,
                                                            ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      _RoomMeta(
                                        time: effectiveLastMessageTime == null
                                            ? null
                                            : _formatTime(
                                                effectiveLastMessageTime,
                                              ),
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

  String _formatRoomLastMessage(
    String? raw,
    AppLocalizations t, {
    bool isGroup = false,
    String? lastSenderId,
    String? lastSenderName,
    String? currentUserId,
    Map<String, String>? participantNames,
  }) {
    if (raw == null || raw.trim().isEmpty) return t.chatNoMessagesYet;
    final trimmed = raw.trim();
    String formatted;
    switch (trimmed.toLowerCase()) {
      case 'photo':
        formatted = '📷 Photo';
        break;
      case 'photos':
      case 'medias':
        formatted = '🖼️ Medias';
        break;
      case 'video':
        formatted = '🎥 Video';
        break;
      case 'voice message':
      case 'voice note':
        formatted = '🎤 Voice note';
        break;
      case 'view once':
        formatted = '🔒 View Once';
        break;
      case 'timed message':
        formatted = '⏱️ Timed message';
        break;
      default:
        formatted = trimmed;
        break;
    }

    if (isGroup) {
      String? senderLabel;
      if (lastSenderId != null && lastSenderId == currentUserId) {
        senderLabel = t.you;
      } else if (lastSenderName != null && lastSenderName.trim().isNotEmpty) {
        senderLabel = lastSenderName.trim();
      } else if (lastSenderId != null &&
          participantNames != null &&
          participantNames.containsKey(lastSenderId)) {
        senderLabel = participantNames[lastSenderId];
      }

      if (senderLabel != null && senderLabel.isNotEmpty) {
        if (!formatted.startsWith('$senderLabel: ') &&
            !formatted.startsWith(senderLabel)) {
          return '$senderLabel: $formatted';
        }
      }
    }

    return formatted;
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
    required int unreadCount,
  }) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = ref.read(chatControllerProvider);

    final currentUser = ref.read(authStateProvider).value;
    final isOwner = room.createdBy == currentUser?.id;
    final isAdmin =
        isOwner || room.adminUserIds.contains(currentUser?.id ?? '');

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
                color: theme.colorScheme.onSurface,
              ),
              title: Text(
                isPinned ? t.chatUnpinChat : t.chatPinToTop,
                style: AppTypography.subheadline.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              trailing: isPinned
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.pin_fill,
                            size: 12,
                            color: theme.colorScheme.onSurface,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            t.pinnedLabel,
                            style: AppTypography.caption2.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
              onTap: () {
                Navigator.pop(sheetContext);
                controller.togglePinChat(roomId: room.id, isPinned: !isPinned);
              },
            ),
            ListTile(
              leading: Icon(
                isMuted ? CupertinoIcons.bell : CupertinoIcons.bell_slash,
                color: theme.colorScheme.onSurface,
              ),
              title: Text(
                isMuted ? t.chatUnmuteNotifications : t.chatMuteNotifications,
                style: AppTypography.subheadline.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              trailing: isMuted
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.bell_slash_fill,
                            size: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            t.mutedLabel,
                            style: AppTypography.caption2.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : null,
              onTap: () {
                Navigator.pop(sheetContext);
                if (isMuted) {
                  controller.toggleMuteChat(roomId: room.id, isMuted: false);
                } else {
                  ChatMuteModal.show(
                    context,
                    onMute: (duration) {
                      controller.toggleMuteChat(
                        roomId: room.id,
                        isMuted: true,
                        duration: duration,
                      );
                    },
                  );
                }
              },
            ),
            if (unreadCount > 0)
              ListTile(
                leading: Icon(
                  CupertinoIcons.check_mark_circled,
                  color: theme.colorScheme.onSurface,
                ),
                title: Text(
                  t.chatMarkAsRead,
                  style: AppTypography.subheadline.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$unreadCount',
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textOnPrimary,
                    ),
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  controller.markAsRead(room.id);
                },
              )
            else
              ListTile(
                leading: Icon(
                  CupertinoIcons.chat_bubble_2,
                  color: theme.colorScheme.onSurface,
                ),
                title: Text(
                  t.markAsUnreadAction,
                  style: AppTypography.subheadline.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  controller.markAsUnread(room.id);
                },
              ),
            ListTile(
              leading: Icon(
                CupertinoIcons.checkmark_circle,
                color: theme.colorScheme.onSurface,
              ),
              title: Text(
                t.selectAction,
                style: AppTypography.subheadline.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _enterSelectionMode(room.id);
              },
            ),
            ListTile(
              leading: const Icon(
                CupertinoIcons.clear_thick,
                color: AppColors.warning,
              ),
              title: Text(
                t.chatClearHistory,
                style: AppTypography.subheadline.copyWith(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _confirmClearHistory(context, ref, room);
              },
            ),
            const Divider(height: 1),
            if (room.isGroup) ...[
              ListTile(
                leading: const Icon(
                  CupertinoIcons.square_arrow_right,
                  color: AppColors.error,
                ),
                title: Text(
                  t.leaveGroupAction,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _confirmLeaveGroup(context, ref, room);
                },
              ),
              if (isAdmin)
                ListTile(
                  leading: const Icon(
                    CupertinoIcons.trash,
                    color: AppColors.error,
                  ),
                  title: Text(
                    t.deleteGroupAction,
                    style: AppTypography.subheadline.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmDeleteGroup(context, ref, room);
                  },
                ),
            ] else
              ListTile(
                leading: const Icon(
                  CupertinoIcons.delete,
                  color: AppColors.error,
                ),
                title: Text(
                  t.delete,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _confirmDeleteChat(context, ref, room);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLeaveGroup(
    BuildContext context,
    WidgetRef ref,
    ChatRoom room,
  ) async {
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: 'Leave Group',
      message:
          'Are you sure you want to leave this group? You will no longer receive new messages.',
      confirmText: 'Leave',
      isDestructive: true,
    );
    if (confirm == true && context.mounted) {
      await ref.read(chatControllerProvider).leaveGroup(roomId: room.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.leftGroupSuccess),
          ),
        );
      }
    }
  }

  Future<void> _confirmDeleteGroup(
    BuildContext context,
    WidgetRef ref,
    ChatRoom room,
  ) async {
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: 'Delete Group',
      message:
          'Are you sure you want to delete this group? All messages and media will be removed for everyone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (confirm == true && context.mounted) {
      await ref.read(chatControllerProvider).deleteGroup(roomId: room.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.groupDeletedSuccess),
          ),
        );
      }
    }
  }

  Future<void> _confirmClearHistory(
    BuildContext context,
    WidgetRef ref,
    ChatRoom room,
  ) async {
    final t = AppLocalizations.of(context)!;
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.chatClearHistory,
      message: t.chatClearHistoryConfirm,
      confirmText: t.chatClearHistory,
      isDestructive: true,
    );
    if (confirm == true && context.mounted) {
      await ref.read(chatControllerProvider).clearChatHistory(roomId: room.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.chatClearHistory)));
      }
    }
  }

  void _confirmDeleteChat(BuildContext context, WidgetRef ref, ChatRoom room) {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    ChatDeleteModal.show(
      context,
      onDeleteForEveryone: () async {
        try {
          await ref
              .read(chatControllerProvider)
              .deleteChatForBoth(roomId: room.id);
          if (context.mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(t.chatDeleteForEveryone)),
            );
          }
        } catch (e) {
          if (context.mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(t.failedToDeleteChat)),
            );
          }
        }
      },
      onDeleteForMe: () async {
        try {
          await ref
              .read(chatControllerProvider)
              .deleteChatForMe(roomId: room.id);
          if (context.mounted) {
            messenger.showSnackBar(SnackBar(content: Text(t.chatDeleteForMe)));
          }
        } catch (e) {
          if (context.mounted) {
            messenger.showSnackBar(
              SnackBar(content: Text(t.failedToDeleteChat)),
            );
          }
        }
      },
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
      height: MediaQuery.sizeOf(context).height * 0.62,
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
            style:
                (hasUnread
                        ? AppTypography.caption1Emphasized
                        : AppTypography.caption1)
                    .copyWith(
                      color: hasUnread
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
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
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: theme.colorScheme.onPrimary,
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
          height: MediaQuery.sizeOf(context).height * 0.5,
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
              style: AppTypography.headline.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          UserTierBadge(tier: profile.subscriptionTier, size: 14),
        ],
      ),
      subtitle: Text(
        '@${profile.username}',
        style: AppTypography.subheadline.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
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
