import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';
import 'add_group_members_sheet.dart';

class GroupInfoSheet extends ConsumerStatefulWidget {
  const GroupInfoSheet({
    super.key,
    required this.room,
  });

  final ChatRoom room;

  static Future<void> show(BuildContext context, ChatRoom room) async {
    await AppBottomSheet.show<void>(
      context: context,
      title: room.groupName ?? 'Group Info',
      child: GroupInfoSheet(room: room),
    );
  }

  @override
  ConsumerState<GroupInfoSheet> createState() => _GroupInfoSheetState();
}

class _GroupInfoSheetState extends ConsumerState<GroupInfoSheet> {
  final _imagePicker = ImagePicker();
  String _memberSearchQuery = '';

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
          await ref.read(chatControllerProvider).updateGroupInfo(
                roomId: widget.room.id,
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
      await ref.read(chatControllerProvider).updateGroupInfo(
            roomId: widget.room.id,
            removeAvatar: true,
          );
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

    if (newName != null && newName.isNotEmpty && newName != currentRoom.groupName && mounted) {
      await ref.read(chatControllerProvider).updateGroupInfo(
            roomId: widget.room.id,
            name: newName,
          );
    }
  }

  Future<void> _editGroupDescription(ChatRoom currentRoom) async {
    final controller = TextEditingController(text: currentRoom.groupDescription ?? '');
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
      await ref.read(chatControllerProvider).updateGroupInfo(
            roomId: widget.room.id,
            description: newDesc,
          );
    }
  }

  void _startGroupCall(CallType type) async {
    try {
      final callId = await ref.read(chatControllerProvider).initiateGroupCall(
            roomId: widget.room.id,
            type: type,
          );
      if (mounted) {
        Navigator.pop(context); // Close sheet
        context.push(
          RouteNames.callScreen,
          extra: {
            'callId': callId,
            'roomId': widget.room.id,
            'isCaller': true,
            'receiverName': widget.room.groupName ?? 'Group Call',
            'receiverAvatarUrl': widget.room.groupAvatarUrl,
            'isVideo': type == CallType.video,
            'isGroupCall': true,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start call: $e')),
        );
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
                leading: Icon(CupertinoIcons.person_crop_circle, color: theme.colorScheme.primary),
                title: const Text('View Profile'),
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
                  leading: Icon(CupertinoIcons.chat_bubble_fill, color: theme.colorScheme.primary),
                  title: Text('Message $targetUserName'),
                  onTap: () async {
                    Navigator.pop(context);
                    Navigator.pop(context); // Close group sheet
                    final dmRoomId = await ref.read(chatControllerProvider).getOrCreateRoom(
                          targetUserId,
                          targetUserName,
                        );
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
                  title: Text(isTargetAdmin ? 'Dismiss as Admin' : 'Make Group Admin'),
                  onTap: () async {
                    Navigator.pop(context);
                    await ref.read(chatControllerProvider).toggleGroupAdmin(
                          roomId: widget.room.id,
                          userId: targetUserId,
                          userName: targetUserName,
                          makeAdmin: !isTargetAdmin,
                        );
                  },
                ),
                ListTile(
                  leading: const Icon(CupertinoIcons.person_crop_circle_badge_minus, color: AppColors.error),
                  title: const Text('Remove from Group', style: TextStyle(color: AppColors.error)),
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
                      await ref.read(chatControllerProvider).removeGroupParticipant(
                            roomId: widget.room.id,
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
    final currentUser = ref.watch(authStateProvider).value;
    final currentUserId = currentUser?.id ?? '';

    // Watch live single chat room doc for realtime reactive updates
    final roomStreamAsync = ref.watch(singleChatRoomStreamProvider(widget.room.id));
    final room = roomStreamAsync.value ?? widget.room;

    final isCurrentUserAdmin = room.adminUserIds.contains(currentUserId);
    final isMuted = room.isMutedFor(currentUserId);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Group Header Avatar & Title
          Center(
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.colorScheme.surfaceContainerHighest,
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(alpha: 0.2),
                          width: 2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: room.groupAvatarUrl != null && room.groupAvatarUrl!.isNotEmpty
                          ? UserAvatar(url: room.groupAvatarUrl, radius: 44)
                          : Icon(
                              CupertinoIcons.group_solid,
                              size: 42,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                    ),
                    if (isCurrentUserAdmin)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () => _pickAvatar(room),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.colorScheme.surface,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              CupertinoIcons.camera_fill,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // Group Name Row
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      room.groupName ?? 'Group Chat',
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

                // Subtitle: Member Count & Creator
                Text(
                  'Group · ${room.participantIds.length} members',
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),

                // Group Description
                if (room.groupDescription != null && room.groupDescription!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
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
                    label: const Text('Add group description', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Quick Action Bar (Audio Call, Video Call, Add Members, Mute)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildQuickActionButton(
                icon: CupertinoIcons.phone_fill,
                label: 'Audio',
                onTap: () => _startGroupCall(CallType.audio),
              ),
              _buildQuickActionButton(
                icon: CupertinoIcons.videocam_fill,
                label: 'Video',
                onTap: () => _startGroupCall(CallType.video),
              ),
              _buildQuickActionButton(
                icon: CupertinoIcons.person_badge_plus,
                label: 'Add',
                onTap: () => AddGroupMembersSheet.show(context, room),
              ),
              _buildQuickActionButton(
                icon: isMuted ? CupertinoIcons.bell_slash_fill : CupertinoIcons.bell_fill,
                label: isMuted ? 'Muted' : 'Mute',
                isActive: isMuted,
                onTap: () {
                  ref.read(chatControllerProvider).toggleMuteChat(
                        roomId: room.id,
                        isMuted: !isMuted,
                      );
                },
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),

          // Members Section Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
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
                  icon: const Icon(CupertinoIcons.person_add, size: 16),
                  label: const Text('Add', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),

          // Filter members field if > 8
          if (room.participantIds.length > 8) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppTextField(
                hintText: 'Filter participants...',
                prefixIcon: CupertinoIcons.search,
                onChanged: (val) => setState(() => _memberSearchQuery = val.trim().toLowerCase()),
              ),
            ),
          ],

          // Member List
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 250),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: room.participantIds.length,
              itemBuilder: (context, index) {
                final userId = room.participantIds[index];
                final isAdmin = room.adminUserIds.contains(userId);
                final isCreator = room.createdBy == userId;
                final isMe = userId == currentUserId;
                final profileAsync = ref.watch(userProfileProvider(userId));

                return profileAsync.when(
                  data: (profile) {
                    final displayName = profile?.displayName ??
                        room.participantNames[userId] ??
                        'Member';

                    if (_memberSearchQuery.isNotEmpty) {
                      final match = displayName.toLowerCase().contains(_memberSearchQuery) ||
                          (profile?.username.toLowerCase().contains(_memberSearchQuery) ?? false);
                      if (!match) return const SizedBox.shrink();
                    }

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                      leading: profile != null
                          ? UserAvatar(url: profile.avatarUrl, radius: 20)
                          : CircleAvatar(
                              radius: 20,
                              backgroundColor: theme.colorScheme.surfaceContainerHighest,
                              child: Text(
                                displayName.isNotEmpty ? displayName[0] : '?',
                                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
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
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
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
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                  loading: () => ListTile(
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                    title: const SizedBox(width: 100, height: 16),
                  ),
                  error: (_, _) => ListTile(
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    ),
                    title: Text(room.participantNames[userId] ?? 'Member'),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Danger Zone Actions: Leave Group & Delete Group (for Admin)
          Row(
            children: [
              // Leave Group Button
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(CupertinoIcons.square_arrow_right, color: Colors.redAccent, size: 18),
                  label: const Text('Leave', style: TextStyle(color: Colors.redAccent)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Colors.redAccent),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.pillRadius,
                    ),
                  ),
                  onPressed: () async {
                    final confirm = await AdaptiveDialog.showConfirmation(
                      context: context,
                      title: 'Leave Group',
                      message:
                          'Are you sure you want to leave this group chat? You will no longer receive new messages.',
                      confirmText: 'Leave',
                      isDestructive: true,
                    );

                    if (confirm == true && mounted) {
                      await ref.read(chatControllerProvider).leaveGroup(roomId: room.id);
                      if (context.mounted) {
                        Navigator.pop(context); // Close sheet
                        Navigator.pop(context); // Leave room page
                      }
                    }
                  },
                ),
              ),

              // Delete / Disband Group Button (Admin only)
              if (isCurrentUserAdmin) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(CupertinoIcons.trash, color: Colors.white, size: 18),
                    label: const Text('Delete Group', style: TextStyle(color: Colors.white)),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.pillRadius,
                      ),
                    ),
                    onPressed: () async {
                      final confirm = await AdaptiveDialog.showConfirmation(
                        context: context,
                        title: 'Delete Group',
                        message:
                            'Are you sure you want to disband and delete this group? All messages and media will be permanently deleted for all members. This cannot be undone.',
                        confirmText: 'Delete',
                        isDestructive: true,
                      );

                      if (confirm == true && mounted) {
                        await ref.read(chatControllerProvider).deleteGroup(roomId: room.id);
                        if (context.mounted) {
                          Navigator.pop(context); // Close sheet
                          Navigator.pop(context); // Leave room page
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Group deleted')),
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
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
              color: isActive
                  ? Colors.white
                  : theme.colorScheme.primary,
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
