import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

class GroupInfoSheet extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Group Header Avatar & Title
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    CupertinoIcons.group_solid,
                    size: 36,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  room.groupName ?? 'Group Chat',
                  style: AppTypography.title2.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${room.participantIds.length} Members',
                  style: AppTypography.subheadline.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          Text(
            'Participants',
            style: AppTypography.subheadline.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // Participant List
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 260),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: room.participantIds.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final userId = room.participantIds[index];
                final isAdmin = room.adminUserIds.contains(userId);
                final profileAsync = ref.watch(userProfileProvider(userId));

                return profileAsync.when(
                  data: (profile) {
                    final isSelf = currentUser?.id == userId;
                    final displayName = isSelf
                        ? 'You'
                        : (profile?.displayName.isNotEmpty == true
                            ? profile!.displayName
                            : (room.participantNames[userId] ?? 'Member'));

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: profile != null
                          ? UserAvatar(url: profile.avatarUrl, radius: 20)
                          : CircleAvatar(
                              radius: 20,
                              child: Text(displayName.isNotEmpty ? displayName[0] : '?'),
                            ),
                      title: Text(
                        displayName,
                        style: AppTypography.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: isAdmin
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: AppRadius.pillRadius,
                              ),
                              child: Text(
                                'Admin',
                                style: AppTypography.caption2.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            )
                          : null,
                    );
                  },
                  loading: () => const ListTile(
                    leading: CircleAvatar(radius: 20),
                    title: SizedBox(width: 100, height: 16),
                  ),
                  error: (_, _) => ListTile(
                    leading: const CircleAvatar(radius: 20),
                    title: Text(room.participantNames[userId] ?? 'Member'),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Leave Group CTA Button
          OutlinedButton.icon(
            icon: const Icon(CupertinoIcons.square_arrow_right, color: Colors.red),
            label: const Text('Leave Group', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: const BorderSide(color: Colors.red),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.pillRadius,
              ),
            ),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Leave Group'),
                  content: const Text('Are you sure you want to leave this group chat?'),
                  actions: [
                    TextButton(
                      child: const Text('Cancel'),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    TextButton(
                      child: const Text('Leave', style: TextStyle(color: Colors.red)),
                      onPressed: () => Navigator.pop(context, true),
                    ),
                  ],
                ),
              );

              if (confirm == true && context.mounted) {
                await ref.read(chatControllerProvider).leaveGroup(roomId: room.id);
                if (context.mounted) {
                  Navigator.pop(context); // Close bottom sheet
                  Navigator.pop(context); // Leave room page
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
