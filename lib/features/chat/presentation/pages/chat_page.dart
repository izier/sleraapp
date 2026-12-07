import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../providers/chat_provider.dart';
import '../widgets/create_group_sheet.dart';
import '../widgets/chat_delete_modal.dart';
import '../widgets/chat_mute_modal.dart';
import '../../domain/entities/chat_message.dart';
import 'chat_room_page.dart';

typedef ChatRoomSelectedCallback = void Function({
  required String roomId,
  required String otherParticipantName,
  String? otherParticipantId,
  String? targetMessageId,
});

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
  String? _selectedRoomId;
  String? _selectedOtherParticipantName;
  String? _selectedOtherParticipantId;
  String? _selectedTargetMessageId;

  void _selectRoomInSplitInbox({
    required String roomId,
    required String otherParticipantName,
    String? otherParticipantId,
    String? targetMessageId,
  }) {
    setState(() {
      _selectedRoomId = roomId;
      _selectedOtherParticipantName = otherParticipantName;
      _selectedOtherParticipantId = otherParticipantId;
      _selectedTargetMessageId = targetMessageId;
    });
  }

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
    final currentUserId = ref.read(currentUserIdProvider) ?? '';
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();
    final anyUnpinned = selectedRooms.any(
      (r) => !r.pinnedByUsers.contains(currentUserId),
    );

    await Future.wait(
      selectedRooms.map(
        (room) =>
            controller.togglePinChat(roomId: room.id, isPinned: anyUnpinned),
      ),
    );
    _exitSelectionMode();
  }

  Future<void> _batchMute(List<ChatRoom> allRooms) async {
    final controller = ref.read(chatControllerProvider);
    final currentUserId = ref.read(currentUserIdProvider) ?? '';
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();
    final anyUnmuted = selectedRooms.any((r) => !r.isMutedFor(currentUserId));

    if (!anyUnmuted) {
      await Future.wait(
        selectedRooms.map(
          (room) => controller.toggleMuteChat(roomId: room.id, isMuted: false),
        ),
      );
      _exitSelectionMode();
    } else {
      if (!mounted) return;
      ChatMuteModal.show(
        context,
        onMute: (duration) async {
          await Future.wait(
            selectedRooms.map(
              (room) => controller.toggleMuteChat(
                roomId: room.id,
                isMuted: true,
                duration: duration,
              ),
            ),
          );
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

    await Future.wait(
      selectedRooms.map(
        (room) => anyUnread
            ? controller.markAsRead(room.id)
            : controller.markAsUnread(room.id),
      ),
    );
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
      await Future.wait(
        selectedRooms.map(
          (room) => controller.clearChatHistory(roomId: room.id),
        ),
      );
      if (mounted) {
        SleraToast.info(context, t.clearedHistoryForCount(selectedRooms.length));
        _exitSelectionMode();
      }
    }
  }

  Future<void> _batchDelete(List<ChatRoom> allRooms) async {
    final t = AppLocalizations.of(context)!;
    final selectedRooms = allRooms
        .where((r) => _selectedRoomIds.contains(r.id))
        .toList();

    ChatDeleteModal.show(
      context,
      onDeleteForEveryone: () async {
        try {
          final controller = ref.read(chatControllerProvider);
          await Future.wait(
            selectedRooms.map(
              (room) => controller.deleteChatForBoth(roomId: room.id),
            ),
          );
          if (mounted) {
            SleraToast.info(context, t.chatDeleteForEveryone);
          }
          _exitSelectionMode();
        } catch (e) {
          if (mounted) {
            SleraToast.error(context, t.failedToDeleteChat);
          }
        }
      },
      onDeleteForMe: () async {
        try {
          final controller = ref.read(chatControllerProvider);
          await Future.wait(
            selectedRooms.map(
              (room) => controller.deleteChatForMe(roomId: room.id),
            ),
          );
          if (mounted) {
            SleraToast.info(context, t.chatDeleteForMe);
          }
          _exitSelectionMode();
        } catch (e) {
          if (mounted) {
            SleraToast.error(context, t.failedToDeleteChat);
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final canPop = Navigator.of(context).canPop();
    final authState = ref.watch(authStateProvider);
    if (authState.value == null) {
      if (authState.isLoading) {
        return const Scaffold(body: AppleLoadingView());
      }
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              leading: SleraBackButton(
                onPressed: () {
                  if (canPop) {
                    context.pop();
                  } else {
                    context.go(RouteNames.home);
                  }
                },
              ),
              title: Text(t.chat),
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
            ),
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: canPop
                    ? MediaQuery.paddingOf(context).bottom
                    : FloatingNavBar.totalHeight(context),
              ),
              sliver: AppEmptyState.empty(
                useSliver: true,
                isFullPage: true,
                iconPair: AppIcons.chat,
                title: t.guestChatTitle,
                message: t.guestChatDescription,
                action: SleraButton.filled(
                  label: t.guestSignInAction,
                  onPressed: () => context.push(RouteNames.auth),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUserId = ref.watch(currentUserIdProvider) ?? '';
    final width = MediaQuery.sizeOf(context).width;
    final isMini = SleraBreakpoints.classifyWidth(width).isMini;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(width);
    final allRooms = roomsAsync.value ?? const <ChatRoom>[];
    final isDesktopSplit = width >= 960.0;

    if (isDesktopSplit) {
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leadingWidth: canPop ? SleraBackButton.appBarLeadingWidth : null,
          leading: canPop ? const SleraBackButton() : null,
          title: Text(t.chat),
          backgroundColor: ext.bgColor,
          surfaceTintColor: AppColors.transparent,
          scrolledUnderElevation: 0,
        ),
        body: SafeArea(
          top: false,
          child: AdaptiveContentWidth(
            maxWidth: SleraBreakpoints.workspaceMaxWidth,
            padding: EdgeInsets.fromLTRB(
              sidePadding,
              AppSpacing.md,
              sidePadding,
              AppSpacing.md,
            ),
            child: SleraCard.elevated(
              padding: EdgeInsets.zero,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 340.0,
                    child: _buildDesktopInboxPane(
                      context: context,
                      t: t,
                      ext: ext,
                      roomsAsync: roomsAsync,
                      allRooms: allRooms,
                      currentUserId: currentUserId,
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: ext.dividerColor,
                  ),
                  Expanded(
                    child: _buildDesktopDetailPane(
                      context: context,
                      t: t,
                      ext: ext,
                      allRooms: allRooms,
                      currentUserId: currentUserId,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          if (_isSelectionMode)
            SliverAppBar(
              pinned: true,
              scrolledUnderElevation: 0,
              surfaceTintColor: AppColors.transparent,
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              leading: SleraBackButton(
                appIcon: AppIcons.close,
                onPressed: _exitSelectionMode,
              ),
              title: Text(
                '${_selectedRoomIds.length} selected',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              actionsPadding: EdgeInsetsDirectional.only(
                end: isMini ? AppSpacing.sm : AppSpacing.screenPadding,
              ),
              actions: [
                if (!isMini) ...[
                  SleraIconButton.tonal(
                    appIcon: AppIcons.pin,
                    tooltip: t.pinUnpinAction,
                    onPressed: () => _batchPin(allRooms),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SleraIconButton.tonal(
                    appIcon: AppIcons.bellSlash,
                    tooltip: t.muteAction,
                    onPressed: () => _batchMute(allRooms),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                SleraIconButton.tonal(
                  appIcon: AppIcons.checkCircle,
                  tooltip: t.markReadUnread,
                  onPressed: () => _batchToggleRead(allRooms, currentUserId),
                ),
                SizedBox(width: isMini ? AppSpacing.xs : AppSpacing.sm),
                SleraIconButton.tonal(
                  appIcon: AppIcons.more,
                  tooltip: t.chatOptions,
                  onPressed: () {
                    AppBottomSheet.showActionMenu(
                      context: context,
                      items: [
                        SleraActionSheetItem(
                          title: t.pinUnpinAction,
                          appIcon: AppIcons.pin,
                          onTap: () => _batchPin(allRooms),
                        ),
                        SleraActionSheetItem(
                          title: t.muteAction,
                          appIcon: AppIcons.bellSlash,
                          onTap: () => _batchMute(allRooms),
                        ),
                        SleraActionSheetItem(
                          title: t.markReadUnread,
                          appIcon: AppIcons.checkCircle,
                          onTap: () =>
                              _batchToggleRead(allRooms, currentUserId),
                        ),
                        SleraActionSheetItem(
                          title: t.chatClearHistory,
                          appIcon: AppIcons.undo,
                          iconColor: ext.warningText,
                          showDividerBefore: true,
                          onTap: () => _batchClear(allRooms),
                        ),
                        SleraActionSheetItem(
                          title: t.delete,
                          appIcon: AppIcons.delete,
                          destructive: true,
                          onTap: () => _batchDelete(allRooms),
                        ),
                      ],
                    );
                  },
                ),
              ],
            )
          else
            SliverAppBar.large(
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              leading: SleraBackButton(
                onPressed: () {
                  if (canPop) {
                    context.pop();
                  } else {
                    context.go(RouteNames.home);
                  }
                },
              ),
              title: Text(t.chat),
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              actionsPadding: EdgeInsetsDirectional.only(
                end: isMini ? AppSpacing.sm : AppSpacing.screenPadding,
              ),
              actions: [
                SleraIconButton.tonal(
                  appIcon: AppIcons.people,
                  tooltip: t.chatNewGroup,
                  onPressed: () => CreateGroupSheet.show(context),
                ),
                SizedBox(width: isMini ? AppSpacing.xs : AppSpacing.sm),
                SleraIconButton.tonal(
                  appIcon: AppIcons.search,
                  tooltip: t.chatSearchMessages,
                  onPressed: () => _showChatSearch(context),
                ),
                SizedBox(width: isMini ? AppSpacing.xs : AppSpacing.sm),
                SleraIconButton.tonal(
                  appIcon: AppIcons.edit,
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
                canPop
                    ? MediaQuery.paddingOf(context).bottom + AppSpacing.md
                    : FloatingNavBar.totalHeight(context) + AppSpacing.md,
              ),
              sliver: rooms.isEmpty
                  ? AppEmptyState.initial(
                      useSliver: true,
                      iconPair: AppIcons.chat,
                      title: t.chatNoMessagesYet,
                      message: t.chatNoMessagesYetMessage,
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final room = rooms[index];
                        final isGroup = room.isGroup;
                        final otherParticipantId = room.participantIds
                            .firstWhere(
                              (id) => id != currentUserId,
                              orElse: () => '',
                            );
                        final displayTitle = isGroup
                            ? (room.groupName ?? t.chatGroupChat)
                            : (room.participantNames[otherParticipantId] ??
                                  t.unknownUser);
                        final otherAvatarAsync =
                            (!isGroup && otherParticipantId.isNotEmpty)
                            ? ref.watch(userProfileProvider(otherParticipantId))
                            : const AsyncValue<UserProfile?>.data(null);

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
                          currentUserId,
                        );
                        final isMuted = room.isMutedFor(currentUserId);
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
                                          activeColor: AppColors.primary,
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                      ],
                                      if (isGroup)
                                        UserAvatar(
                                          url: room.groupAvatarUrl,
                                          isGroup: true,
                                          radius: isMini ? 24 : 28,
                                        )
                                      else
                                        otherAvatarAsync.when(
                                          data: (p) => UserAvatar(
                                            url: p?.avatarUrl,
                                            radius: isMini ? 24 : 28,
                                          ),
                                          loading: () => CircleAvatar(
                                            radius: isMini ? 24 : 28,
                                            backgroundColor: ext.surfaceAltColor,
                                            child: const AppleLoadingIndicator(
                                              size: 16,
                                            ),
                                          ),
                                          error: (_, _) => UserAvatar(
                                            url: null,
                                            radius: isMini ? 24 : 28,
                                          ),
                                        ),
                                      SizedBox(
                                        width: isMini
                                            ? AppSpacing.sm
                                            : AppSpacing.md,
                                      ),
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
                                                          color: ext.textPrimary,
                                                        ),
                                                  ),
                                                ),
                                                if (isMuted) ...[
                                                  const SizedBox(width: AppSpacing.xs),
                                                  AppIcon(
                                                    AppIcons.bellSlash,
                                                    selected: true,
                                                    size: AppIconSize.xs,
                                                    color: ext.textTertiary,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: AppSpacing.xs),
                                            Row(
                                              children: [
                                                if (isLastSenderMe) ...[
                                                  AppIcon(
                                                    isLastMessageRead
                                                        ? AppIcons.checkCircle
                                                        : AppIcons.check,
                                                    selected: isLastMessageRead,
                                                    size: 13,
                                                    color: isLastMessageRead
                                                        ? ext.primaryText
                                                        : ext.textTertiary,
                                                  ),
                                                  const SizedBox(width: AppSpacing.xs),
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
                                                                  ? ext.textPrimary
                                                                  : ext.textSecondary,
                                                            ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(
                                        width: isMini
                                            ? AppSpacing.sm
                                            : AppSpacing.md,
                                      ),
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
                                    indent: isMini ? 60 : 72,
                                    color: ext.dividerColor,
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
            error: (e, _) => AppEmptyState.error(
              useSliver: true,
              title: e.toString(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopInboxPane({
    required BuildContext context,
    required AppLocalizations t,
    required AppThemeExtension ext,
    required AsyncValue<List<ChatRoom>> roomsAsync,
    required List<ChatRoom> allRooms,
    required String currentUserId,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: _isSelectionMode
              ? Row(
                  children: [
                    SleraIconButton.ghost(
                      size: SleraIconButtonSize.small,
                      appIcon: AppIcons.close,
                      onPressed: _exitSelectionMode,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        '${_selectedRoomIds.length} selected',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      appIcon: AppIcons.checkCircle,
                      tooltip: t.markReadUnread,
                      onPressed: () =>
                          _batchToggleRead(allRooms, currentUserId),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      appIcon: AppIcons.more,
                      tooltip: t.chatOptions,
                      onPressed: () {
                        AppBottomSheet.showActionMenu(
                          context: context,
                          items: [
                            SleraActionSheetItem(
                              title: t.pinUnpinAction,
                              appIcon: AppIcons.pin,
                              onTap: () => _batchPin(allRooms),
                            ),
                            SleraActionSheetItem(
                              title: t.muteAction,
                              appIcon: AppIcons.bellSlash,
                              onTap: () => _batchMute(allRooms),
                            ),
                            SleraActionSheetItem(
                              title: t.markReadUnread,
                              appIcon: AppIcons.checkCircle,
                              onTap: () =>
                                  _batchToggleRead(allRooms, currentUserId),
                            ),
                            SleraActionSheetItem(
                              title: t.chatClearHistory,
                              appIcon: AppIcons.undo,
                              iconColor: ext.warningText,
                              showDividerBefore: true,
                              onTap: () => _batchClear(allRooms),
                            ),
                            SleraActionSheetItem(
                              title: t.delete,
                              appIcon: AppIcons.delete,
                              destructive: true,
                              onTap: () => _batchDelete(allRooms),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.chat,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title3Emphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      appIcon: AppIcons.people,
                      tooltip: t.chatNewGroup,
                      onPressed: () => CreateGroupSheet.show(context),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      appIcon: AppIcons.search,
                      tooltip: t.chatSearchMessages,
                      onPressed: () =>
                          _showChatSearch(context, isDesktopSplit: true),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    SleraIconButton.tonal(
                      size: SleraIconButtonSize.small,
                      appIcon: AppIcons.edit,
                      tooltip: t.newMessage,
                      onPressed: () =>
                          _showUserSearch(context, ref, isDesktopSplit: true),
                    ),
                  ],
                ),
        ),
        Divider(height: 1, thickness: 0.5, color: ext.borderHairline),
        Expanded(
          child: roomsAsync.when(
            data: (rooms) {
              if (rooms.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: AppEmptyState.initial(
                      iconPair: AppIcons.chat,
                      title: t.chatNoMessagesYet,
                      message: t.chatNoMessagesYetMessage,
                      compact: true,
                    ),
                  ),
                );
              }
              return ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: rooms.length,
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  final isGroup = room.isGroup;
                  final otherParticipantId = room.participantIds.firstWhere(
                    (id) => id != currentUserId,
                    orElse: () => '',
                  );
                  final displayTitle = isGroup
                      ? (room.groupName ?? t.chatGroupChat)
                      : (room.participantNames[otherParticipantId] ??
                            t.unknownUser);
                  final otherAvatarAsync =
                      (!isGroup && otherParticipantId.isNotEmpty)
                      ? ref.watch(userProfileProvider(otherParticipantId))
                      : const AsyncValue<UserProfile?>.data(null);

                  final unreadCount = room.unreadCountFor(currentUserId);
                  final effectiveLastMessage = room.lastMessageFor(
                    currentUserId,
                  );
                  final effectiveLastMessageTime = room.lastMessageTimeFor(
                    currentUserId,
                  );
                  final lastSenderId = room.lastMessageSenderIdFor(
                    currentUserId,
                  );
                  final lastSenderName = room.lastMessageSenderNameFor(
                    currentUserId,
                  );
                  final isLastSenderMe =
                      lastSenderId != null && lastSenderId == currentUserId;
                  final isLastMessageRead = isGroup
                      ? false
                      : (otherParticipantId.isNotEmpty &&
                            (room.unreadCounts[otherParticipantId] ?? 0) == 0);

                  final isPinned = room.pinnedByUsers.contains(currentUserId);
                  final isMuted = room.isMutedFor(currentUserId);
                  final isSelected = _selectedRoomIds.contains(room.id);
                  final isActiveRoom = _selectedRoomId == room.id;

                  return Material(
                    color: isActiveRoom ? ext.tonalBg : AppColors.transparent,
                    child: InkWell(
                      onTap: () {
                        if (_isSelectionMode) {
                          _toggleRoomSelection(room.id);
                        } else {
                          _selectRoomInSplitInbox(
                            roomId: room.id,
                            otherParticipantName: displayTitle,
                            otherParticipantId: isGroup
                                ? null
                                : otherParticipantId,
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
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  if (_isSelectionMode) ...[
                                    Checkbox(
                                      value: isSelected,
                                      onChanged: (_) =>
                                          _toggleRoomSelection(room.id),
                                      shape: const CircleBorder(),
                                      activeColor: AppColors.primary,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                  ],
                                  if (isGroup)
                                    UserAvatar(
                                      url: room.groupAvatarUrl,
                                      isGroup: true,
                                      radius: 24,
                                    )
                                  else
                                    otherAvatarAsync.when(
                                      data: (p) => UserAvatar(
                                        url: p?.avatarUrl,
                                        radius: 24,
                                      ),
                                      loading: () => CircleAvatar(
                                        radius: 24,
                                        backgroundColor: ext.surfaceAltColor,
                                        child: const AppleLoadingIndicator(
                                          size: 16,
                                        ),
                                      ),
                                      error: (_, _) => const UserAvatar(
                                        url: null,
                                        radius: 24,
                                      ),
                                    ),
                                  const SizedBox(width: AppSpacing.sm),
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
                                                style: AppTypography.headline
                                                    .copyWith(
                                                      color: ext.textPrimary,
                                                    ),
                                              ),
                                            ),
                                            if (isMuted) ...[
                                              const SizedBox(
                                                width: AppSpacing.xs,
                                              ),
                                              AppIcon(
                                                AppIcons.bellSlash,
                                                selected: true,
                                                size: AppIconSize.xs,
                                                color: ext.textTertiary,
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Row(
                                          children: [
                                            if (isLastSenderMe) ...[
                                              AppIcon(
                                                isLastMessageRead
                                                    ? AppIcons.checkCircle
                                                    : AppIcons.check,
                                                selected: isLastMessageRead,
                                                size: 13,
                                                color: isLastMessageRead
                                                    ? ext.primaryText
                                                    : ext.textTertiary,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.xs,
                                              ),
                                            ],
                                            Expanded(
                                              child: Text(
                                                _formatRoomLastMessage(
                                                  effectiveLastMessage,
                                                  t,
                                                  isGroup: isGroup,
                                                  lastSenderId: lastSenderId,
                                                  lastSenderName:
                                                      lastSenderName,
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
                                                              ? ext.textPrimary
                                                              : ext
                                                                    .textSecondary,
                                                        ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _RoomMeta(
                                    time: effectiveLastMessageTime == null
                                        ? null
                                        : _formatTime(effectiveLastMessageTime),
                                    unreadCount: unreadCount,
                                    isPinned: isPinned,
                                  ),
                                ],
                              ),
                            ),
                            if (index < rooms.length - 1)
                              Divider(
                                height: 1,
                                indent: 56,
                                color: ext.dividerColor,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: AppleLoadingIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AppEmptyState.error(title: e.toString(), compact: true),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopDetailPane({
    required BuildContext context,
    required AppLocalizations t,
    required AppThemeExtension ext,
    required List<ChatRoom> allRooms,
    required String currentUserId,
  }) {
    ChatRoom? selectedRoom;
    if (_selectedRoomId != null) {
      for (final r in allRooms) {
        if (r.id == _selectedRoomId) {
          selectedRoom = r;
          break;
        }
      }
    }

    if (selectedRoom != null) {
      final isGroup = selectedRoom.isGroup;
      final otherParticipantId = selectedRoom.participantIds.firstWhere(
        (id) => id != currentUserId,
        orElse: () => '',
      );
      final resolvedTitle = isGroup
          ? (selectedRoom.groupName ?? t.chatGroupChat)
          : (_selectedOtherParticipantName ??
                selectedRoom.participantNames[otherParticipantId] ??
                t.unknownUser);
      final resolvedOtherId = isGroup
          ? null
          : (_selectedOtherParticipantId ??
                (otherParticipantId.isNotEmpty ? otherParticipantId : null));

      return ChatRoomPage(
        key: ValueKey('$_selectedRoomId:${_selectedTargetMessageId ?? ''}'),
        roomId: selectedRoom.id,
        otherParticipantName: resolvedTitle,
        otherParticipantId: resolvedOtherId,
        targetMessageId: _selectedTargetMessageId,
        embedded: true,
        onRoomClosed: () {
          if (mounted) {
            setState(() {
              _selectedRoomId = null;
              _selectedTargetMessageId = null;
            });
          }
        },
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSpacing.xxxl,
                height: AppSpacing.xxxl,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ext.tonalBg,
                  border: Border.all(color: ext.tonalBorder, width: 0.5),
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.chat,
                    size: AppIconSize.feature,
                    color: ext.primaryText,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                t.chatSelectConversationTitle,
                textAlign: TextAlign.center,
                style: AppTypography.title3Emphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.chatSelectConversationBody,
                textAlign: TextAlign.center,
                style: AppTypography.subheadline.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SleraButton.tonal(
                icon: const AppIcon(AppIcons.edit, size: AppIconSize.inline),
                label: t.newMessage,
                onPressed: () =>
                    _showUserSearch(context, ref, isDesktopSplit: true),
              ),
            ],
          ),
        ),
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

  static final DateFormat _shortWeekdayFormat = DateFormat('E');
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final date = DateTime(dt.year, dt.month, dt.day);

    if (date == today) {
      return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
    if (date == yesterday) {
      return _shortWeekdayFormat.format(dt);
    }

    // Check if it's within the same week
    final diff = now.difference(dt).inDays;
    if (diff < 7) {
      return _shortWeekdayFormat.format(dt); // Short day name (e.g. "Wed")
    }

    // Older than a week
    return _dateFormat.format(dt);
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
        builder: (sheetContext) {
          final ext = AppThemeExtension.of(sheetContext);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SleraListTile(
                leadingIcon: isPinned ? AppIcons.pinSlash : AppIcons.pin,
                title: isPinned ? t.chatUnpinChat : t.chatPinToTop,
                trailing: isPinned
                    ? SleraBadge(
                        label: t.pinnedLabel,
                        icon: AppIcons.pin,
                        compact: true,
                      )
                    : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  controller.togglePinChat(
                    roomId: room.id,
                    isPinned: !isPinned,
                  );
                },
              ),
              SleraListTile(
                leadingIcon: isMuted ? AppIcons.bell : AppIcons.bellSlash,
                title: isMuted
                    ? t.chatUnmuteNotifications
                    : t.chatMuteNotifications,
                trailing: isMuted
                    ? SleraBadge(
                        label: t.mutedLabel,
                        icon: AppIcons.bellSlash,
                        compact: true,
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
                SleraListTile(
                  leadingIcon: AppIcons.checkCircle,
                  title: t.chatMarkAsRead,
                  trailing: SleraBadge(
                    label: '$unreadCount',
                    tone: SleraBadgeTone.primary,
                    solid: true,
                    compact: true,
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    controller.markAsRead(room.id);
                  },
                )
              else
                SleraListTile(
                  leadingIcon: AppIcons.chat,
                  title: t.markAsUnreadAction,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    controller.markAsUnread(room.id);
                  },
                ),
              SleraListTile(
                leadingIcon: AppIcons.checkCircle,
                title: t.selectAction,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _enterSelectionMode(room.id);
                },
              ),
              ListTile(
                leading: AppIcon(
                  AppIcons.undo,
                  color: ext.warningText,
                ),
                title: Text(
                  t.chatClearHistory,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.warningText,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _confirmClearHistory(context, ref, room);
                },
              ),
              Divider(height: 1, color: ext.dividerColor),
              if (room.isGroup) ...[
                SleraListTile(
                  leadingIcon: AppIcons.logout,
                  title: t.leaveGroupAction,
                  destructive: true,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmLeaveGroup(context, ref, room);
                  },
                ),
                if (isAdmin)
                  SleraListTile(
                    leadingIcon: AppIcons.delete,
                    title: t.deleteGroupAction,
                    destructive: true,
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _confirmDeleteGroup(context, ref, room);
                    },
                  ),
              ] else
                SleraListTile(
                  leadingIcon: AppIcons.delete,
                  title: t.delete,
                  destructive: true,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmDeleteChat(context, ref, room);
                  },
                ),
            ],
          );
        },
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
        SleraToast.info(context, AppLocalizations.of(context)!.leftGroupSuccess);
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
        SleraToast.success(
          context,
          AppLocalizations.of(context)!.groupDeletedSuccess,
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
        SleraToast.info(context, t.chatClearHistory);
      }
    }
  }

  void _confirmDeleteChat(BuildContext context, WidgetRef ref, ChatRoom room) {
    final t = AppLocalizations.of(context)!;

    ChatDeleteModal.show(
      context,
      onDeleteForEveryone: () async {
        try {
          await ref
              .read(chatControllerProvider)
              .deleteChatForBoth(roomId: room.id);
          if (context.mounted) {
            SleraToast.info(context, t.chatDeleteForEveryone);
          }
        } catch (e) {
          if (context.mounted) {
            SleraToast.error(context, t.failedToDeleteChat);
          }
        }
      },
      onDeleteForMe: () async {
        try {
          await ref
              .read(chatControllerProvider)
              .deleteChatForMe(roomId: room.id);
          if (context.mounted) {
            SleraToast.info(context, t.chatDeleteForMe);
          }
        } catch (e) {
          if (context.mounted) {
            SleraToast.error(context, t.failedToDeleteChat);
          }
        }
      },
    );
  }

  void _showUserSearch(
    BuildContext context,
    WidgetRef ref, {
    bool isDesktopSplit = false,
  }) {
    AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.newMessage,
      useNavbarPadding: true,
      child: UserSearchSheet(
        onRoomSelected: isDesktopSplit ? _selectRoomInSplitInbox : null,
      ),
    );
  }

  void _showChatSearch(BuildContext context, {bool isDesktopSplit = false}) {
    AppBottomSheet.show<void>(
      context: context,
      title: AppLocalizations.of(context)!.chatSearchMessages,
      child: _ChatSearchSheet(
        onRoomSelected: isDesktopSplit ? _selectRoomInSplitInbox : null,
      ),
    );
  }
}

class _ChatSearchSheet extends ConsumerStatefulWidget {
  const _ChatSearchSheet({this.onRoomSelected});

  final ChatRoomSelectedCallback? onRoomSelected;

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
    final ext = AppThemeExtension.of(context);
    final resultsAsync = ref.watch(chatSearchResultsProvider(_query));

    final screenHeight = MediaQuery.sizeOf(context).height;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final sheetListHeight = math.max(
      160.0,
      math.min(screenHeight * 0.62, screenHeight - viewInsetBottom - 160),
    );

    return SizedBox(
      height: sheetListHeight,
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
                ? AppEmptyState.initial(
                    iconPair: AppIcons.search,
                    title: t.chatSearchMessagesHint,
                    compact: true,
                  )
                : resultsAsync.when(
                    data: (results) {
                      if (results.isEmpty) {
                        return AppEmptyState.searchEmpty(
                          query: _query,
                          title: t.chatNoMessagesFound,
                          compact: true,
                        );
                      }

                      return ListView.separated(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        itemCount: results.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: ext.dividerColor),
                        itemBuilder: (context, index) {
                          final result = results[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              result.otherParticipantName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.subheadlineEmphasized
                                  .copyWith(color: ext.textPrimary),
                            ),
                            subtitle: Text(
                              result.preview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.footnote.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                            trailing: Text(
                              _formatTime(result.timestamp),
                              style: AppTypography.caption1
                                  .copyWith(color: ext.textTertiary)
                                  .tabularFigures(),
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              if (widget.onRoomSelected != null) {
                                widget.onRoomSelected!(
                                  roomId: result.roomId,
                                  otherParticipantName:
                                      result.otherParticipantName,
                                  otherParticipantId: result.otherParticipantId,
                                  targetMessageId: result.messageId,
                                );
                              } else {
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
                              }
                            },
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: AppleLoadingIndicator()),
                    error: (e, _) => AppEmptyState.error(
                      title: e.toString(),
                      compact: true,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  static final DateFormat _dayMonthFormat = DateFormat('dd/MM');

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (DateTime(dt.year, dt.month, dt.day) ==
        DateTime(now.year, now.month, now.day)) {
      return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return _dayMonthFormat.format(dt);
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
          maxWidth: math.min(
            760.0,
            SleraBreakpoints.contentMaxWidthForWidth(width),
          ),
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
    final ext = AppThemeExtension.of(context);
    final isMini = SleraBreakpoints.of(context).isMini;
    final hasUnread = unreadCount > 0;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isMini ? 84 : 104),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (time != null)
            Text(
              time!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (hasUnread
                          ? AppTypography.caption1Emphasized
                          : AppTypography.caption1)
                      .copyWith(
                        color: hasUnread ? ext.textPrimary : ext.textSecondary,
                      )
                      .tabularFigures(),
            ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPinned) ...[
              AppIcon(
                AppIcons.pin,
                selected: true,
                size: AppIconSize.xs,
                color: ext.primaryText,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            if (hasUnread)
              Container(
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.pillRadius,
                ),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption2Emphasized
                      .copyWith(color: AppColors.textOnPrimary)
                      .tabularFigures(),
                ),
              ),
          ],
        ),
        ],
      ),
    );
  }
}

class UserSearchSheet extends ConsumerStatefulWidget {
  const UserSearchSheet({super.key, this.onRoomSelected});

  final ChatRoomSelectedCallback? onRoomSelected;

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
    final currentUserId = ref.watch(currentUserIdProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSearchBar(
          controller: _searchController,
          hintText: t.chatSearchUsersHint,
          onChanged: (value) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 500), () {
              if (mounted) setState(() => _query = value);
            });
          },
          onClear: () {
            setState(() => _query = '');
          },
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: math.max(
            140.0,
            math.min(
              MediaQuery.sizeOf(context).height * 0.5,
              MediaQuery.sizeOf(context).height -
                  MediaQuery.viewInsetsOf(context).bottom -
                  180,
            ),
          ),
          child: profilesAsync.when(
            data: (profiles) {
              final filtered = profiles.where((p) {
                if (p.id == currentUserId) return false;
                final match = '${p.username} ${p.displayName}'
                    .toLowerCase()
                    .contains(_query.toLowerCase());
                return match;
              }).toList();

              if (filtered.isEmpty) {
                return _query.isEmpty
                    ? AppEmptyState.empty(
                        iconPair: AppIcons.people,
                        title: t.chatSearchUsersEmpty,
                        compact: true,
                      )
                    : AppEmptyState.searchEmpty(
                        query: _query,
                        title: t.chatNoUsersFound,
                        compact: true,
                      );
              }

              return ListView.builder(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final profile = filtered[index];
                  return _UserTile(
                    profile: profile,
                    onRoomSelected: widget.onRoomSelected,
                  );
                },
              );
            },
            loading: () => const Center(child: AppleLoadingIndicator()),
            error: (e, _) => AppEmptyState.error(
              title: e.toString(),
              compact: true,
            ),
          ),
        ),
      ],
    );
  }
}

class _UserTile extends ConsumerWidget {
  const _UserTile({required this.profile, this.onRoomSelected});
  final UserProfile profile;
  final ChatRoomSelectedCallback? onRoomSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    return ListTile(
      leading: UserAvatar(url: profile.avatarUrl, radius: 20),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              profile.displayName,
              style: AppTypography.headline.copyWith(
                color: ext.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          UserTierBadge(tier: profile.subscriptionTier, size: 14),
        ],
      ),
      subtitle: Text(
        '@${profile.username}',
        style: AppTypography.subheadline.copyWith(
          color: ext.textSecondary,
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
          if (onRoomSelected != null) {
            onRoomSelected!(
              roomId: roomId,
              otherParticipantName: profile.displayName,
              otherParticipantId: profile.id,
            );
          } else {
            context.push(
              RouteNames.chatRoom,
              extra: {
                'roomId': roomId,
                'otherParticipantName': profile.displayName,
                'otherParticipantId': profile.id,
              },
            );
          }
        }
      },
    );
  }
}
