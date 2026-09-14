import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';
import '../widgets/add_group_members_sheet.dart';
import '../widgets/chat_mute_modal.dart';
import '../widgets/media_gallery_viewer.dart';
import '../widgets/voice_note_bubble.dart';
import 'profile_picture_viewer_page.dart';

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
    _tabController = TabController(length: 4, vsync: this);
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update group image: $e')),
          );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to remove group image: $e')),
        );
      }
    }
  }

  Future<void> _editGroupName(ChatRoom currentRoom) async {
    final controller = TextEditingController(text: currentRoom.groupName ?? '');
    final newName = await AdaptiveDialog.show<String>(
      context,
      title: 'Edit Group Name',
      contentWidget: AppTextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        hintText: 'Group Name',
        prefixIcon: CupertinoIcons.group,
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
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
    final controller = TextEditingController(
      text: currentRoom.groupDescription ?? '',
    );
    final newDesc = await AdaptiveDialog.show<String>(
      context,
      title: 'Edit Group Description',
      contentWidget: AppTextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        hintText: 'Add group topic or description...',
        prefixIcon: CupertinoIcons.text_alignleft,
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );

    if (newDesc != null && mounted) {
      await ref
          .read(chatControllerProvider)
          .updateGroupInfo(roomId: widget.roomId, description: newDesc);
    }
  }

  void _startGroupCall(CallType type, ChatRoom room) async {
    try {
      final callId = await ref
          .read(chatControllerProvider)
          .initiateGroupCall(roomId: widget.roomId, type: type);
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to start call: $e')));
      }
    }
  }

  void _showMuteDialog(ChatRoom room) {
    final currentUser = ref.read(authStateProvider).value;
    final isMuted = room.isMutedFor(currentUser?.id ?? '');

    if (isMuted) {
      ref
          .read(chatControllerProvider)
          .toggleMuteChat(roomId: widget.roomId, isMuted: false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Notifications unmuted')));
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Notifications muted')));
      },
    );
  }

  Future<void> _confirmClearHistory(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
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
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.chatClearHistory)),
        );
      }
    }
  }

  Future<void> _confirmLeaveGroup(BuildContext context) async {
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: 'Leave Group',
      message:
          'Are you sure you want to leave this group chat? You will no longer receive new messages.',
      confirmText: 'Leave',
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      await ref
          .read(chatControllerProvider)
          .leaveGroup(roomId: widget.roomId);
      if (context.mounted) {
        GoRouter.of(context).pop(); // Pop info page
        GoRouter.of(context).pop(); // Pop room page back to chat list
      }
    }
  }

  Future<void> _confirmDeleteGroup(BuildContext context) async {
    final confirm = await AdaptiveDialog.showConfirmation(
      context: context,
      title: 'Delete Group',
      message:
          'Are you sure you want to disband and delete this group? All messages and media will be permanently deleted for all members. This cannot be undone.',
      confirmText: 'Delete Group',
      isDestructive: true,
    );

    if (confirm == true && mounted) {
      await ref
          .read(chatControllerProvider)
          .deleteGroup(roomId: widget.roomId);
      if (context.mounted) {
        GoRouter.of(context).pop(); // Pop info page
        GoRouter.of(context).pop(); // Pop room page back to chat list
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Group deleted')));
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
    final theme = Theme.of(context);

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
                    Text(
                      targetUserName,
                      style: AppTypography.headline.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // View Profile
              ListTile(
                leading: Icon(
                  CupertinoIcons.person_crop_circle,
                  color: theme.colorScheme.onSurface,
                ),
                title: Text(
                  'View Profile',
                  style: TextStyle(color: theme.colorScheme.onSurface),
                ),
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
                ListTile(
                  leading: Icon(
                    CupertinoIcons.chat_bubble_fill,
                    color: theme.colorScheme.onSurface,
                  ),
                  title: Text(
                    'Message $targetUserName',
                    style: TextStyle(color: theme.colorScheme.onSurface),
                  ),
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
                  leading: Icon(
                    isTargetAdmin
                        ? CupertinoIcons.person_badge_minus
                        : CupertinoIcons.person_badge_plus,
                    color: Colors.blueAccent,
                  ),
                  title: Text(
                    isTargetAdmin ? 'Dismiss as Admin' : 'Make Group Admin',
                    style: const TextStyle(color: Colors.blueAccent),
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
                ListTile(
                  leading: const Icon(
                    CupertinoIcons.person_crop_circle_badge_minus,
                    color: AppColors.error,
                  ),
                  title: const Text(
                    'Remove from Group',
                    style: TextStyle(color: AppColors.error),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    final confirm = await AdaptiveDialog.showConfirmation(
                      context: context,
                      title: 'Remove Member',
                      message: 'Remove $targetUserName from the group?',
                      confirmText: 'Remove',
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.watch(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';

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
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Group Info'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(CupertinoIcons.ellipsis_vertical),
            tooltip: 'Group options',
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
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
              PopupMenuItem(
                value: 'search',
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.search,
                      size: 18,
                      color: theme.colorScheme.onSurface,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      t.chatSearchInChat,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontSize: 14,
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
                      isMuted ? CupertinoIcons.bell : CupertinoIcons.bell_slash,
                      size: 18,
                      color: theme.colorScheme.onSurface,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isMuted
                          ? t.chatUnmuteNotifications
                          : t.chatMuteNotifications,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'sharing',
                child: Row(
                  children: [
                    Icon(
                      isSharingRestricted
                          ? CupertinoIcons.share_solid
                          : CupertinoIcons.slash_circle,
                      size: 18,
                      color: theme.colorScheme.onSurface,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isSharingRestricted
                          ? 'Enable sharing'
                          : 'Disable sharing',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontSize: 14,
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
                      size: 18,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      t.chatClearHistory,
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'leave',
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.square_arrow_right,
                      size: 18,
                      color: AppColors.error,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Leave group',
                      style: TextStyle(color: AppColors.error, fontSize: 14),
                    ),
                  ],
                ),
              ),
              if (isCurrentUserAdmin)
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.trash,
                        size: 18,
                        color: AppColors.error,
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Delete group',
                        style: TextStyle(color: AppColors.error, fontSize: 14),
                      ),
                    ],
                  ),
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
                            color: theme.colorScheme.surfaceContainerHighest,
                            border: Border.all(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.25,
                              ),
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
                                  placeholder: (context, url) =>
                                      const AppleLoadingIndicator(size: 24),
                                  errorWidget: (context, url, error) => Icon(
                                    CupertinoIcons.group_solid,
                                    size: 48,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                )
                              : Icon(
                                  CupertinoIcons.group_solid,
                                  size: 48,
                                  color: theme.colorScheme.onSurfaceVariant,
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
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.colorScheme.surface,
                                width: 2.5,
                              ),
                            ),
                            child: const Icon(
                              CupertinoIcons.camera_fill,
                              size: 16,
                              color: Colors.white,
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
                      style: AppTypography.title2.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isCurrentUserAdmin) ...[
                      const SizedBox(width: AppSpacing.xs),
                      GestureDetector(
                        onTap: () => _editGroupName(room),
                        child: Icon(
                          CupertinoIcons.pencil,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),

                // Subtitle
                Text(
                  'Group · ${room.participantIds.length} members',
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (isCurrentUserAdmin) ...[
                          const SizedBox(width: AppSpacing.xs),
                          GestureDetector(
                            onTap: () => _editGroupDescription(room),
                            child: Icon(
                              CupertinoIcons.pencil,
                              size: 14,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else if (isCurrentUserAdmin) ...[
                  const SizedBox(height: AppSpacing.xs),
                  TextButton.icon(
                    onPressed: () => _editGroupDescription(room),
                    icon: const Icon(CupertinoIcons.plus, size: 14),
                    label: const Text(
                      'Add group description',
                      style: TextStyle(fontSize: 12),
                    ),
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
              _buildQuickActionButton(
                icon: CupertinoIcons.phone_fill,
                label: 'Audio',
                onTap: () => _startGroupCall(CallType.audio, room),
              ),
              _buildQuickActionButton(
                icon: CupertinoIcons.videocam_fill,
                label: 'Video',
                onTap: () => _startGroupCall(CallType.video, room),
              ),
              _buildQuickActionButton(
                icon: CupertinoIcons.person_badge_plus,
                label: 'Add',
                onTap: () => AddGroupMembersSheet.show(context, room),
              ),
              _buildQuickActionButton(
                icon: isMuted
                    ? CupertinoIcons.bell_slash_fill
                    : CupertinoIcons.bell_fill,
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
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: SleraSubTabBar<int>.controller(
              tabController: _tabController,
              items: [
                SleraSubTabItem(
                  value: 0,
                  label: 'Media',
                  badge: '${mediaItems.length}',
                ),
                SleraSubTabItem(
                  value: 1,
                  label: 'Docs',
                  badge: '${docs.length}',
                ),
                SleraSubTabItem(
                  value: 2,
                  label: 'Links',
                  badge: '${links.length}',
                ),
                SleraSubTabItem(
                  value: 3,
                  label: 'Audio',
                  badge: '${audioMessages.length}',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          SizedBox(
            height: 220,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Media Grid
                mediaItems.isEmpty
                    ? Center(
                        child: Text(
                          'No shared media',
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(8),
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
                                  placeholder: (context, url) =>
                                      Container(color: Colors.black12),
                                  errorWidget: (context, url, error) =>
                                      const Icon(CupertinoIcons.photo),
                                ),
                                if (item.isVideo)
                                  const Center(
                                    child: Icon(
                                      CupertinoIcons.play_circle_fill,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),

                // Docs
                Center(
                  child: Text(
                    'No shared documents',
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),

                // Links
                links.isEmpty
                    ? Center(
                        child: Text(
                          'No shared links',
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: links.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final m = links[idx];
                          return ListTile(
                            leading: const Icon(CupertinoIcons.link),
                            title: Text(
                              m.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              final match = RegExp(
                                r'https?://[^\s]+',
                              ).firstMatch(m.text);
                              if (match != null) {
                                launchUrl(Uri.parse(match.group(0)!));
                              }
                            },
                          );
                        },
                      ),

                // Audio
                audioMessages.isEmpty
                    ? Center(
                        child: Text(
                          'No voice notes',
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: audioMessages.length,
                        itemBuilder: (context, idx) => VoiceNoteBubble(
                          message: audioMessages[idx],
                          isCurrentUser:
                              audioMessages[idx].senderId == currentUserId,
                        ),
                      ),
              ],
            ),
          ),

          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),

          // Participants Section Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Participants (${room.participantIds.length})',
                  style: AppTypography.headline.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => AddGroupMembersSheet.show(context, room),
                  icon: const Icon(CupertinoIcons.person_badge_plus, size: 16),
                  label: const Text('Add', style: TextStyle(fontSize: 13)),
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
                hintText: 'Filter participants...',
                prefixIcon: CupertinoIcons.search,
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
                    leading: profile != null
                        ? UserAvatar(url: profile.avatarUrl, radius: 20)
                        : CircleAvatar(
                            radius: 20,
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            child: Text(
                              displayName.isNotEmpty ? displayName[0] : '?',
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              'You',
                              style: AppTypography.caption2.copyWith(
                                color: theme.colorScheme.onSecondaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: profile != null
                        ? Text(
                            '@${profile.username}',
                            style: AppTypography.caption1.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCreator)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              'Owner',
                              style: AppTypography.caption2.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          )
                        else if (isAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              'Admin',
                              style: AppTypography.caption2.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        const Icon(CupertinoIcons.ellipsis_vertical, size: 16),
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
                loading: () => const ListTile(
                  leading: CircleAvatar(radius: 20),
                  title: SizedBox(width: 80, height: 16),
                ),
                error: (context, error) => ListTile(
                  leading: const CircleAvatar(radius: 20),
                  title: Text(room.participantNames[userId] ?? 'Member'),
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
                  leading: const Icon(
                    CupertinoIcons.square_arrow_right,
                    color: AppColors.error,
                  ),
                  title: const Text(
                    'Leave Group',
                    style: TextStyle(
                      color: AppColors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  tileColor: AppColors.error.withValues(alpha: 0.08),
                  onTap: () => _confirmLeaveGroup(context),
                ),
                if (isCurrentUserAdmin) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    leading: const Icon(
                      CupertinoIcons.trash,
                      color: AppColors.error,
                    ),
                    title: const Text(
                      'Delete Group',
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    tileColor: AppColors.error.withValues(alpha: 0.08),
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
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    final theme = Theme.of(context);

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
              color: isActive
                  ? theme.colorScheme.primary
                  : theme.colorScheme.surfaceContainerHighest,
            ),
            child: Icon(
              icon,
              size: 22,
              color: isActive ? Colors.white : theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTypography.caption2.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
