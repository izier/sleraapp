import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../providers/chat_provider.dart';

class CreateGroupSheet extends ConsumerStatefulWidget {
  const CreateGroupSheet({super.key});

  static Future<void> show(BuildContext context) async {
    await AppBottomSheet.show<void>(
      context: context,
      title: 'New Group Chat',
      child: const CreateGroupSheet(),
    );
  }

  @override
  ConsumerState<CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<CreateGroupSheet> {
  final _groupNameController = TextEditingController();
  final Set<String> _selectedUserIds = {};
  bool _isCreating = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    final name = _groupNameController.text.trim();
    if (name.isEmpty || _selectedUserIds.isEmpty) return;

    setState(() => _isCreating = true);

    try {
      final roomId = await ref.read(chatControllerProvider).createGroup(
            name: name,
            participantIds: _selectedUserIds.toList(),
          );

      if (mounted) {
        Navigator.pop(context);
        context.push(
          RouteNames.chatRoom,
          extra: {
            'roomId': roomId,
            'otherParticipantName': name,
            'otherParticipantId': null,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create group: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Group Title Input
          TextField(
            controller: _groupNameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Group Name (e.g. Family Kitchen)',
              prefixIcon: Icon(CupertinoIcons.group),
              border: OutlineInputBorder(
                borderRadius: AppRadius.pillRadius,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: AppSpacing.md),
          Text(
            'Select Members (${_selectedUserIds.length})',
            style: AppTypography.subheadline.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // User Selection List
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: Consumer(
              builder: (context, ref, child) {
                if (currentUser == null) return const SizedBox.shrink();
                final followingAsync = ref.watch(followingProvider(currentUser.id));

                return followingAsync.when(
                  data: (users) {
                    if (users.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        child: Text(
                          'Follow chefs or friends to add them to a group.',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: users.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final isSelected = _selectedUserIds.contains(user.id);

                        return CheckboxListTile(
                          value: isSelected,
                          onChanged: (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedUserIds.add(user.id);
                              } else {
                                _selectedUserIds.remove(user.id);
                              }
                            });
                          },
                          secondary: UserAvatar(
                            url: user.avatarUrl,
                            radius: 20,
                          ),
                          title: Text(
                            user.displayName.isNotEmpty ? user.displayName : user.username,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            '@${user.username}',
                            style: AppTypography.caption1.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: AppleLoadingIndicator(size: 24),
                    ),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                );
              },
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Create CTA Button
          FilledButton(
            onPressed: (_groupNameController.text.trim().isEmpty ||
                    _selectedUserIds.isEmpty ||
                    _isCreating)
                ? null
                : _createGroup,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.pillRadius,
              ),
            ),
            child: _isCreating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Create Group'),
          ),
        ],
      ),
    );
  }
}
