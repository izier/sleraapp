import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/config/feature_flags.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/menus/slera_menu_item.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/modals/slera_text_input_dialog.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../utils/call_permission_helper.dart';
import '../providers/chat_provider.dart';
import '../providers/call_overlay_provider.dart';
import '../widgets/add_group_members_sheet.dart';
import '../widgets/chat_mute_modal.dart';
import '../widgets/media_gallery_viewer.dart';
import '../widgets/voice_note_bubble.dart';
import 'profile_picture_viewer_page.dart';

final RegExp _groupInfoUrlRegex = RegExp(r'https?://[^\s]+');

class GroupInfoPage extends ConsumerStatefulWidget {
  const GroupInfoPage({
    super.key,
    required this.roomId,
    required this.groupName,
  });

  final String roomId;
  final String groupName;

  @override
  ConsumerState<GroupInfoPage> createState() => _GroupInfoPageState();
}

class _GroupInfoPageState extends ConsumerState<GroupInfoPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _imagePicker = ImagePicker();
  String _memberSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar(ChatRoom currentRoom) async {
    final source = await AppBottomSheet.showImageSourcePicker(
      context,
      onRemove: currentRoom.groupAvatarUrl != null ? _removeAvatar : null,
    );

    if (source != null) {
      try {
        final picked = await _imagePicker.pickImage(
          source: source,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 85,
        );
        if (picked != null && mounted) {
          await ref
              .read(chatControllerProvider)
              .updateGroupInfo(
                roomId: widget.roomId,
                avatarFilePath: picked.path,
              );
        }
      } catch (e) {
        if (mounted) {
          final t = AppLocalizations.of(context)!;
          SleraToast.error(context, t.failedToUpdateGroupImage(e.toString()));
        }
      }
    }
  }

  Future<void> _removeAvatar() async {
    try {
      await ref
          .read(chatControllerProvider)
          .updateGroupInfo(roomId: widget.roomId, removeAvatar: true);
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        SleraToast.error(context, t.failedToRemoveGroupImage(e.toString()));
      }
    }
  }

  Future<void> _editGroupName(ChatRoom currentRoom) async {
    final t = AppLocalizations.of(context)!;
    final newName = await showSleraTextInputDialog(
      context,
      title: t.editGroupName,
      hintText: t.groupNameLabel,
      cancelLabel: t.cancel,
      confirmLabel: t.save,
      initialValue: currentRoom.groupName ?? '',
      textCapitalization: TextCapitalization.words,
    );

    if (newName != null &&
        newName.isNotEmpty &&
        newName != currentRoom.groupName &&
        mounted) {
      await ref
          .read(chatControllerProvider)
          .updateGroupInfo(roomId: widget.roomId, name: newName);
    }
  }

  Future<void> _editGroupDescription(ChatRoom currentRoom) async {
    final t = AppLocalizations.of(context)!;
    final newDesc = await showSleraTextInputDialog(
      context,
      title: t.editGroupDescription,
      hintText: t.addGroupDescriptionHint,
      cancelLabel: t.cancel,
      confirmLabel: t.save,
      initialValue: currentRoom.groupDescription ?? '',
      textCapitalization: TextCapitalization.sentences,
      validator: (_) => null,
    );

    if (newDesc != null && mounted) {
      await ref
          .read(chatControllerProvider)
          .updateGroupInfo(roomId: widget.roomId, description: newDesc);
    }
  }

  void _startGroupCall(CallType type, ChatRoom room) async {
    final t = AppLocalizations.of(context)!;
    if (ref.read(callOverlayProvider).hasActiveCall) {
      SleraToast.warning(context, t.callAlreadyActive);
      return;
    }

    final hasPermission = await CallPermissionHelper.requestCallPermissions(
      context: context,
      isVideo: type == CallType.video,
    );
    if (!hasPermission || !mounted) return;

    try {
      final callId = await ref
          .read(chatControllerProvider)
          .initiateGroupCall(roomId: widget.roomId, type: type);

      ref
          .read(callOverlayProvider.notifier)
          .initCall(
            callId: callId,
            roomId: widget.roomId,
            isCaller: true,
            receiverName: room.groupName ?? widget.groupName,
            receiverAvatarUrl: room.groupAvatarUrl,
            isVideo: type == CallType.video,
            isGroupCall: true,
          );

      if (mounted) {
        context.push(
          RouteNames.callScreen,
          extra: {
            'callId': callId,
            'roomId': widget.roomId,
            'isCaller': true,
            'receiverName': room.groupName ?? widget.groupName,
            'receiverAvatarUrl': room.groupAvatarUrl,
            'isVideo': type == CallType.video,
            'isGroupCall': true,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        SleraToast.error(context, t.failedToStartCall(e.toString()));
      }
    }
  }

  void _showMuteDialog(ChatRoom room) {
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.read(authStateProvider).value;
    final isMuted = room.isMutedFor(currentUser?.id ?? '');

    if (isMuted) {
      ref
          .read(chatControllerProvider)
          .toggleMuteChat(roomId: widget.roomId, isMuted: false);
      SleraToast.info(context, t.notificationsUnmuted);
      return;
    }

    ChatMuteModal.show(
      context,
      onMute: (duration) {
        ref
            .read(chatControllerProvider)
            .toggleMuteChat(
              roomId: widget.roomId,
              isMuted: true,
              duration: duration,
            );
        SleraToast.info(context, t.notificationsMuted);
      },
    );
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.chatClearHistory,
      message: t.chatClearHistoryConfirm,
      confirmText: t.chatClearHistory,
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      await ref
          .read(chatControllerProvider)
          .clearChatHistory(roomId: widget.roomId);
      if (context.mounted) {
        SleraToast.info(context, t.chatClearHistory);
      }
    }
  }

  Future<void> _confirmLeaveGroup(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.leaveGroupAction,
      message:
          'Are you sure you want to leave this group chat? You will no longer receive new messages.',
      confirmText: t.leaveGroupAction,
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      await ref.read(chatControllerProvider).leaveGroup(roomId: widget.roomId);
      if (context.mounted) {
        GoRouter.of(context).pop(); // Pop info page
        GoRouter.of(context).pop(); // Pop room page back to chat list
      }
    }
  }

  Future<void> _confirmDeleteGroup(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.deleteGroupAction,
      message:
          'Are you sure you want to disband and delete this group? All messages and media will be permanently deleted for all members. This cannot be undone.',
      confirmText: t.deleteGroupAction,
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      await ref.read(chatControllerProvider).deleteGroup(roomId: widget.roomId);
      if (context.mounted) {
        GoRouter.of(context).pop(); // Pop info page
        GoRouter.of(context).pop(); // Pop room page back to chat list
        SleraToast.success(context, t.groupDeletedSuccess);
      }
    }
  }

  void _showMemberOptions({
    required BuildContext context,
    required String targetUserId,
    required String targetUserName,
    required String? targetAvatarUrl,
    required bool isTargetAdmin,
    required bool isCurrentUserAdmin,
    required String currentUserId,
  }) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    AppBottomSheet.show<void>(
      context: context,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    UserAvatar(url: targetAvatarUrl, radius: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        targetUserName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: ext.dividerColor),

              // View Profile
              SleraListTile(
                leadingIcon: AppIcons.personCircle,
                title: t.viewProfileAction,
                onTap: () {
                  Navigator.pop(context);
                  context.push(
                    RouteNames.profile,
                    extra: {'userId': targetUserId},
                  );
                },
              ),

              // Direct Message
              if (targetUserId != currentUserId)
                SleraListTile(
                  leadingIcon: AppIcons.chat,
                  title: t.messageUserAction(targetUserName),
                  onTap: () async {
                    Navigator.pop(context);
                    final dmRoomId = await ref
                        .read(chatControllerProvider)
                        .getOrCreateRoom(targetUserId, targetUserName);
                    if (context.mounted) {
                      context.push(
                        RouteNames.chatRoom,
                        extra: {
                          'roomId': dmRoomId,
                          'otherParticipantName': targetUserName,
                          'otherParticipantId': targetUserId,
                        },
                      );
                    }
                  },
                ),

              // Admin Privileges
              if (isCurrentUserAdmin && targetUserId != currentUserId) ...[
                ListTile(
                  leading: AppIcon(
                    isTargetAdmin ? AppIcons.personRemove : AppIcons.personAdd,
                    color: ext.infoText,
                  ),
                  title: Text(
                    isTargetAdmin ? 'Dismiss as Admin' : 'Make Group Admin',
                    style: AppTypography.body.copyWith(color: ext.infoText),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await ref
                        .read(chatControllerProvider)
                        .toggleGroupAdmin(
                          roomId: widget.roomId,
                          userId: targetUserId,
                          userName: targetUserName,
                          makeAdmin: !isTargetAdmin,
                        );
                  },
                ),
                SleraListTile(
                  leadingIcon: AppIcons.personRemove,
                  title: t.removeFromGroupAction,
                  destructive: true,
                  onTap: () async {
                    Navigator.pop(context);
                    final confirm = await AdaptiveDialog.showConfirmation(
                      context: context,
                      title: t.removeMemberAction,
                      message: 'Remove $targetUserName from the group?',
                      confirmText: t.remove,
                      isDestructive: true,
                    );

                    if (confirm == true && mounted) {
                      await ref
                          .read(chatControllerProvider)
                          .removeGroupParticipant(
                            roomId: widget.roomId,
                            userId: targetUserId,
                            userName: targetUserName,
                          );
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final currentUserId = ref.watch(currentUserIdProvider) ?? '';

    final roomStreamAsync = ref.watch(
      singleChatRoomStreamProvider(widget.roomId),
    );
    final room =
        roomStreamAsync.value ??
        ChatRoom(
          id: widget.roomId,
          participantIds: const [],
          participantNames: const {},
          groupName: widget.groupName,
          isGroup: true,
        );

    final isCurrentUserAdmin = room.adminUserIds.contains(currentUserId);
    final isMuted = room.isMutedFor(currentUserId);
    final isSharingRestricted = room.isSharingRestricted;

    final messages = ref.watch(chatMessagesProvider(widget.roomId)).value ?? [];

    // Filter shared media
    final List<ChatMediaItem> mediaItems = [];
    final List<ChatMessage> docs = [];
    final List<ChatMessage> links = [];
    final List<ChatMessage> audioMessages = [];
    final List<ChatMessage> recipeMessages = [];
    final List<ChatMessage> miscMessages = [];

    for (final m in messages) {
      if (m.mediaUrls.isNotEmpty) {
        for (var i = 0; i < m.mediaUrls.length; i++) {
          final u = m.mediaUrls[i];
          final isVid = i < m.mediaTypes.length
              ? m.mediaTypes[i] == 'video'
              : (m.type == 'video');
          mediaItems.add(
            ChatMediaItem(
              url: u,
              isVideo: isVid,
              caption: m.text.isNotEmpty ? m.text : null,
              senderName: room.participantNames[m.senderId],
              timestamp: m.timestamp,
              messageId: m.id,
              isMe: m.senderId == currentUserId,
              isPinned: m.isPinned,
            ),
          );
        }
      } else if (m.imageUrl != null && m.imageUrl!.isNotEmpty) {
        mediaItems.add(
          ChatMediaItem(
            url: m.imageUrl!,
            isVideo: false,
            caption: m.text.isNotEmpty ? m.text : null,
            senderName: room.participantNames[m.senderId],
            timestamp: m.timestamp,
            messageId: m.id,
            isMe: m.senderId == currentUserId,
            isPinned: m.isPinned,
          ),
        );
      } else if (m.videoUrl != null && m.videoUrl!.isNotEmpty) {
        mediaItems.add(
          ChatMediaItem(
            url: m.videoUrl!,
            isVideo: true,
            caption: m.text.isNotEmpty ? m.text : null,
            senderName: room.participantNames[m.senderId],
            timestamp: m.timestamp,
            messageId: m.id,
            isMe: m.senderId == currentUserId,
            isPinned: m.isPinned,
          ),
        );
      }

      if (m.type == 'voice' || m.audioUrl != null) {
        audioMessages.add(m);
      }

      if (m.text.contains('http://') || m.text.contains('https://')) {
        links.add(m);
      }

      if (m.type == 'document' ||
          m.type == 'file' ||
          m.text.toLowerCase().endsWith('.pdf') ||
          m.text.toLowerCase().endsWith('.docx')) {
        docs.add(m);
      }

      if ((m.recipeId != null && m.recipeId!.isNotEmpty) ||
          (m.videoPostId != null && m.videoPostId!.isNotEmpty)) {
        recipeMessages.add(m);
      }

      if (m.pollQuestion != null ||
          m.shoppingListItems.isNotEmpty ||
          m.checklistItems.isNotEmpty ||
          m.pantryItemName != null ||
          m.cookingSessionId != null) {
        miscMessages.add(m);
      }
    }

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        surfaceTintColor: AppColors.transparent,
        leadingWidth: SleraBackButton.appBarLeadingWidth,
        leading: const SleraBackButton(),
        title: Text(t.groupInfoTitle),
        actions: [
          SleraHeaderPopupButton<String>(
            appIcon: AppIcons.ellipsisVertical,
            tooltip: t.chatOptions,
            onSelected: (val) async {
              switch (val) {
                case 'search':
                  context.pop();
                  break;
                case 'mute':
                  _showMuteDialog(room);
                  break;
                case 'sharing':
                  await ref
                      .read(chatControllerProvider)
                      .toggleSharingRestriction(
                        roomId: widget.roomId,
                        isSharingRestricted: !isSharingRestricted,
                      );
                  break;
                case 'clear':
                  _confirmClearHistory(context);
                  break;
                case 'leave':
                  _confirmLeaveGroup(context);
                  break;
                case 'delete':
                  _confirmDeleteGroup(context);
                  break;
              }
            },
            itemBuilder: (context) => [
              SleraPopupMenuItem(
                value: 'search',
                appIcon: AppIcons.search,
                text: t.chatSearchInChat,
              ),
              SleraPopupMenuItem(
                value: 'mute',
                appIcon: isMuted ? AppIcons.bell : AppIcons.bellSlash,
                text: isMuted
                    ? t.chatUnmuteNotifications
                    : t.chatMuteNotifications,
              ),
              SleraPopupMenuItem(
                value: 'sharing',
                appIcon: isSharingRestricted ? AppIcons.share : AppIcons.block,
                text: isSharingRestricted
                    ? 'Enable sharing'
                    : 'Disable sharing',
              ),
              const PopupMenuDivider(),
              SleraPopupMenuItem(
                value: 'clear',
                appIcon: AppIcons.undo,
                text: t.chatClearHistory,
                color: ext.warningText,
              ),
              SleraPopupMenuItem(
                value: 'leave',
                appIcon: AppIcons.logout,
                text: t.leaveGroupAction,
                isDestructive: true,
              ),
              if (isCurrentUserAdmin)
                SleraPopupMenuItem(
                  value: 'delete',
                  appIcon: AppIcons.delete,
                  text: t.deleteGroupAction,
                  isDestructive: true,
                ),
            ],
          ),
        ],
      ),
      body: ListView(
        children: [
          const SizedBox(height: AppSpacing.md),

          // Group Header Avatar & Info
          Center(
            child: Column(
              children: [
                Stack(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (room.groupAvatarUrl != null &&
                            room.groupAvatarUrl!.isNotEmpty) {
                          ProfilePictureViewerPage.show(
                            context,
                            imageUrl: room.groupAvatarUrl!,
                            title: room.groupName ?? widget.groupName,
                            heroTag: 'group_avatar_${room.id}',
                          );
                        }
                      },
                      child: Hero(
                        tag: 'group_avatar_${room.id}',
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ext.surfaceAltColor,
                            border: Border.all(
                              color: ext.tonalBorder,
                              width: 2.5,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child:
                              room.groupAvatarUrl != null &&
                                  room.groupAvatarUrl!.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: room.groupAvatarUrl!,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 320,
                                  placeholder: (context, url) =>
                                      const AppleLoadingIndicator(size: 24),
                                  errorWidget: (context, url, error) => AppIcon(
                                    AppIcons.people,
                                    selected: true,
                                    size: 48,
                                    color: ext.textTertiary,
                                  ),
                                )
                              : AppIcon(
                                  AppIcons.people,
                                  selected: true,
                                  size: 48,
                                  color: ext.textTertiary,
                                ),
                        ),
                      ),
                    ),
                    if (isCurrentUserAdmin)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () => _pickAvatar(room),
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: ext.bgColor,
                                width: 2.5,
                              ),
                            ),
                            child: const AppIcon(
                              AppIcons.camera,
                              selected: true,
                              size: AppIconSize.inline,
                              color: AppColors.textOnPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // Name Row
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      room.groupName ?? widget.groupName,
                      style: AppTypography.title2Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    if (isCurrentUserAdmin) ...[
                      const SizedBox(width: AppSpacing.xs),
                      GestureDetector(
                        onTap: () => _editGroupName(room),
                        child: AppIcon(
                          AppIcons.edit,
                          size: AppIconSize.inline,
                          color: ext.primaryText,
                        ),
                      ),
                    ],
                  ],
                ),

                // Subtitle
                Text(
                  '${t.groupLabel} · ${t.chatMembersCount(room.participantIds.length)}',
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),

                // Description
                if (room.groupDescription != null &&
                    room.groupDescription!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            room.groupDescription!,
                            textAlign: TextAlign.center,
                            style: AppTypography.subheadline.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ),
                        if (isCurrentUserAdmin) ...[
                          const SizedBox(width: AppSpacing.xs),
                          GestureDetector(
                            onTap: () => _editGroupDescription(room),
                            child: AppIcon(
                              AppIcons.edit,
                              size: AppIconSize.xs,
                              color: ext.primaryText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else if (isCurrentUserAdmin) ...[
                  const SizedBox(height: AppSpacing.xs),
                  SleraButton.ghost(
                    size: SleraButtonSize.small,
                    onPressed: () => _editGroupDescription(room),
                    icon: const AppIcon(AppIcons.add, size: AppIconSize.xs),
                    label: t.addGroupDescriptionHint,
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Quick Action Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (FeatureFlags.enableChatCalls) ...[
                _buildQuickActionButton(
                  icon: AppIcons.phone,
                  label: t.chatAudioCall,
                  onTap: () => _startGroupCall(CallType.audio, room),
                ),
                _buildQuickActionButton(
                  icon: AppIcons.videocam,
                  label: t.chatVideoCall,
                  onTap: () => _startGroupCall(CallType.video, room),
                ),
              ],
              _buildQuickActionButton(
                icon: AppIcons.personAdd,
                label: t.add,
                onTap: () => AddGroupMembersSheet.show(context, room),
              ),
              _buildQuickActionButton(
                icon: isMuted ? AppIcons.bellSlash : AppIcons.bell,
                label: isMuted ? 'Muted' : 'Mute',
                isActive: isMuted,
                onTap: () => _showMuteDialog(room),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),
          // Shared Media & Content Tabs
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.xs,
            ),
            child: SleraTabBar<int>.controller(
              tabController: _tabController,
              isScrollable: false,
              collapseInactive: true,
              items: [
                SleraTabItem(
                  value: 0,
                  label: t.tabMedia,
                  iconPair: AppIcons.gallery,
                ),
                SleraTabItem(
                  value: 1,
                  label: t.tabDocs,
                  iconPair: AppIcons.docText,
                ),
                SleraTabItem(
                  value: 2,
                  label: t.tabLinks,
                  iconPair: AppIcons.link,
                ),
                SleraTabItem(
                  value: 3,
                  label: t.tabAudio,
                  iconPair: AppIcons.mic,
                ),
                SleraTabItem(
                  value: 4,
                  label: t.tabRecipes,
                  iconPair: AppIcons.recipes,
                ),
                SleraTabItem(
                  value: 5,
                  label: t.tabMisc,
                  iconPair: AppIcons.grid,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          SizedBox(
            height: 240,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Media Grid
                mediaItems.isEmpty
                    ? AppEmptyState.empty(
                        iconPair: AppIcons.gallery,
                        title: t.chatNoSharedMedia,
                        compact: true,
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 4,
                              mainAxisSpacing: 4,
                            ),
                        itemCount: mediaItems.length,
                        itemBuilder: (context, idx) {
                          final item = mediaItems[idx];
                          return GestureDetector(
                            onTap: () {
                              MediaGalleryViewer.show(
                                context,
                                mediaItems: mediaItems,
                                initialIndex: idx,
                              );
                            },
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CachedNetworkImage(
                                  imageUrl: item.url,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 320,
                                  placeholder: (context, url) => Container(
                                    color: ext.surfaceAltColor,
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: ext.surfaceAltColor,
                                    child: AppIcon(
                                      AppIcons.gallery,
                                      color: ext.textTertiary,
                                    ),
                                  ),
                                ),
                                if (item.isVideo)
                                  Center(
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: AppColors.overlayMid,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const AppIcon(
                                        AppIcons.play,
                                        selected: true,
                                        color: AppColors.textOnDark,
                                        size: AppIconSize.inline,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),

                // Docs
                docs.isEmpty
                    ? AppEmptyState.empty(
                        iconPair: AppIcons.docText,
                        title: t.noSharedDocuments,
                        compact: true,
                      )
                    : ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: ext.dividerColor),
                        itemBuilder: (context, idx) {
                          final m = docs[idx];
                          return SleraListTile(
                            leadingIcon: AppIcons.docText,
                            leadingTone: ext.primaryText,
                            title: m.text,
                          );
                        },
                      ),

                // Links
                links.isEmpty
                    ? AppEmptyState.empty(
                        iconPair: AppIcons.link,
                        title: t.chatNoSharedLinks,
                        compact: true,
                      )
                    : ListView.separated(
                        itemCount: links.length,
                        separatorBuilder: (context, index) =>
                            Divider(height: 1, color: ext.dividerColor),
                        itemBuilder: (context, idx) {
                          final m = links[idx];
                          return SleraListTile(
                            leadingIcon: AppIcons.link,
                            leadingTone: ext.primaryText,
                            title: m.text,
                            showChevron: true,
                            onTap: () {
                              final match = _groupInfoUrlRegex.firstMatch(
                                m.text,
                              );
                              if (match != null) {
                                launchUrl(Uri.parse(match.group(0)!));
                              }
                            },
                          );
                        },
                      ),

                // Audio
                audioMessages.isEmpty
                    ? AppEmptyState.empty(
                        iconPair: AppIcons.mic,
                        title: t.noVoiceNotes,
                        compact: true,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        itemCount: audioMessages.length,
                        itemBuilder: (context, idx) => VoiceNoteBubble(
                          message: audioMessages[idx],
                          isCurrentUser:
                              audioMessages[idx].senderId == currentUserId,
                        ),
                      ),

                // Recipes & Bites
                recipeMessages.isEmpty
                    ? AppEmptyState.empty(
                        iconPair: AppIcons.recipes,
                        title: t.noRecipesFound,
                        compact: true,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        itemCount: recipeMessages.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, idx) {
                          final m = recipeMessages[idx];
                          final isRecipe =
                              m.recipeId != null && m.recipeId!.isNotEmpty;
                          return SleraListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: ext.surfaceAltColor,
                                borderRadius: AppRadius.xsRadius,
                              ),
                              child: AppIcon(
                                isRecipe ? AppIcons.recipes : AppIcons.video,
                                color: ext.primaryText,
                                size: AppIconSize.control,
                              ),
                            ),
                            title: m.recipeTitle ?? m.videoPostTitle ?? m.text,
                            subtitle: isRecipe ? t.recipes : t.bites,
                            showChevron: true,
                            onTap: () {
                              if (isRecipe && m.recipeId != null) {
                                context.push(
                                  RouteNames.recipeDetailPath(m.recipeId!),
                                );
                              } else if (m.videoPostId != null) {
                                context.push(
                                  RouteNames.videoFeed,
                                  extra: {'biteId': m.videoPostId!},
                                );
                              }
                            },
                          );
                        },
                      ),

                // Misc (Polls, Shopping lists, Pantry items, Checklists, Cooking sessions)
                miscMessages.isEmpty
                    ? AppEmptyState.empty(
                        iconPair: AppIcons.grid,
                        title: t.noInteractiveItems,
                        compact: true,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        itemCount: miscMessages.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, idx) {
                          final m = miscMessages[idx];
                          AppIconPair icon = AppIcons.grid;
                          String title = 'Interactive item';
                          String subtitle = '';

                          if (m.pollQuestion != null) {
                            icon = AppIcons.chartBar;
                            title = m.pollQuestion!;
                            subtitle = '${m.pollOptions.length} options';
                          } else if (m.shoppingListItems.isNotEmpty ||
                              m.shoppingListTitle != null) {
                            icon = AppIcons.shopping;
                            title = m.shoppingListTitle ?? 'Shopping List';
                            subtitle = '${m.shoppingListItems.length} items';
                          } else if (m.checklistItems.isNotEmpty ||
                              m.checklistTitle != null) {
                            icon = AppIcons.checkSquare;
                            title = m.checklistTitle ?? 'Checklist';
                            subtitle = '${m.checklistItems.length} tasks';
                          } else if (m.pantryItemName != null) {
                            icon = AppIcons.pantry;
                            title = m.pantryItemName!;
                            subtitle = 'Pantry item';
                          } else if (m.cookingSessionId != null) {
                            icon = AppIcons.cook;
                            title = m.cookingRecipeTitle ?? 'Cooking Session';
                            subtitle = 'Live session';
                          }

                          return SleraListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: ext.surfaceAltColor,
                                borderRadius: AppRadius.xsRadius,
                              ),
                              child: AppIcon(
                                icon,
                                selected: true,
                                color: ext.primaryText,
                                size: AppIconSize.control,
                              ),
                            ),
                            title: title,
                            subtitle: subtitle,
                          );
                        },
                      ),
              ],
            ),
          ),

          Divider(height: 1, color: ext.dividerColor),
          const SizedBox(height: AppSpacing.sm),

          // Participants Section Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t.participantsCount(room.participantIds.length),
                  style: AppTypography.headline.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
                SleraButton.ghost(
                  size: SleraButtonSize.small,
                  onPressed: () => AddGroupMembersSheet.show(context, room),
                  icon: const AppIcon(
                    AppIcons.personAdd,
                    size: AppIconSize.inline,
                  ),
                  label: t.addMembersButton,
                ),
              ],
            ),
          ),

          if (room.participantIds.length > 6)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: AppTextField(
                hintText: t.filterParticipantsHint,
                prefixAppIcon: AppIcons.search,
                onChanged: (val) => setState(
                  () => _memberSearchQuery = val.trim().toLowerCase(),
                ),
              ),
            ),

          // Participant List
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: room.participantIds.length,
            itemBuilder: (context, index) {
              final userId = room.participantIds[index];
              final isAdmin = room.adminUserIds.contains(userId);
              final isCreator = room.createdBy == userId;
              final isMe = userId == currentUserId;
              final profileAsync = ref.watch(userProfileProvider(userId));

              return profileAsync.when(
                data: (profile) {
                  final displayName =
                      profile?.displayName ??
                      room.participantNames[userId] ??
                      'Member';

                  if (_memberSearchQuery.isNotEmpty) {
                    final match =
                        displayName.toLowerCase().contains(
                          _memberSearchQuery,
                        ) ||
                        (profile?.username.toLowerCase().contains(
                              _memberSearchQuery,
                            ) ??
                            false);
                    if (!match) return const SizedBox.shrink();
                  }

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    leading: UserAvatar(
                      url: profile?.avatarUrl,
                      radius: 20,
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyEmphasized.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: AppSpacing.xs),
                          SleraBadge(
                            label: t.you,
                            tone: SleraBadgeTone.neutral,
                            compact: true,
                          ),
                        ],
                      ],
                    ),
                    subtitle: profile != null
                        ? Text(
                            '@${profile.username}',
                            style: AppTypography.caption1.copyWith(
                              color: ext.textSecondary,
                            ),
                          )
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCreator) ...[
                          SleraBadge(
                            label: t.owner,
                            tone: SleraBadgeTone.primary,
                            compact: true,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ] else if (isAdmin) ...[
                          SleraBadge(
                            label: t.adminRole,
                            tone: SleraBadgeTone.neutral,
                            compact: true,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        AppIcon(
                          AppIcons.ellipsisVertical,
                          size: AppIconSize.inline,
                          color: ext.textTertiary,
                        ),
                      ],
                    ),
                    onTap: () => _showMemberOptions(
                      context: context,
                      targetUserId: userId,
                      targetUserName: displayName,
                      targetAvatarUrl: profile?.avatarUrl,
                      isTargetAdmin: isAdmin,
                      isCurrentUserAdmin: isCurrentUserAdmin,
                      currentUserId: currentUserId,
                    ),
                  );
                },
                loading: () => ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: ext.surfaceAltColor,
                  ),
                  title: const SizedBox(width: 80, height: 16),
                ),
                error: (context, error) => ListTile(
                  leading: const UserAvatar(url: null, radius: 20),
                  title: Text(
                    room.participantNames[userId] ?? 'Member',
                    style: AppTypography.body.copyWith(color: ext.textPrimary),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: AppSpacing.lg),

          // Danger Actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              children: [
                ListTile(
                  leading: AppIcon(
                    AppIcons.logout,
                    color: ext.errorText,
                  ),
                  title: Text(
                    t.leaveGroupAction,
                    style: AppTypography.bodyEmphasized.copyWith(
                      color: ext.errorText,
                    ),
                  ),
                  shape: SleraShapes.card(radius: AppRadius.md),
                  tileColor: ext.errorBg,
                  onTap: () => _confirmLeaveGroup(context),
                ),
                if (isCurrentUserAdmin) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    leading: AppIcon(
                      AppIcons.delete,
                      color: ext.errorText,
                    ),
                    title: Text(
                      t.deleteGroupAction,
                      style: AppTypography.bodyEmphasized.copyWith(
                        color: ext.errorText,
                      ),
                    ),
                    shape: SleraShapes.card(radius: AppRadius.md),
                    tileColor: ext.errorBg,
                    onTap: () => _confirmDeleteGroup(context),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required AppIconPair icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    final ext = AppThemeExtension.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? AppColors.primary : ext.surfaceAltColor,
            ),
            child: AppIcon(
              icon,
              selected: true,
              size: 22,
              color: isActive ? AppColors.textOnPrimary : ext.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTypography.caption2Emphasized.copyWith(
              color: ext.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
