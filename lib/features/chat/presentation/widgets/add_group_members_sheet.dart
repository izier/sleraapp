import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

class AddGroupMembersSheet extends ConsumerStatefulWidget {
  const AddGroupMembersSheet({
    super.key,
    required this.room,
  });

  final ChatRoom room;

  static Future<void> show(BuildContext context, ChatRoom room) async {
    final t = AppLocalizations.of(context)!;
    await AppBottomSheet.show<void>(
      context: context,
      title: t.addGroupMembersTitle,
      child: AddGroupMembersSheet(room: room),
    );
  }

  @override
  ConsumerState<AddGroupMembersSheet> createState() => _AddGroupMembersSheetState();
}

class _AddGroupMembersSheetState extends ConsumerState<AddGroupMembersSheet> {
  final _searchController = TextEditingController();
  final Map<String, UserProfile> _selectedUsers = {};
  String _searchQuery = '';
  bool _isAdding = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addMembers() async {
    if (_selectedUsers.isEmpty || _isAdding) return;

    setState(() => _isAdding = true);

    try {
      final newParticipantIds = _selectedUsers.keys.toList();
      final newParticipantNames = {
        for (final entry in _selectedUsers.entries)
          entry.key: entry.value.displayName.isNotEmpty
              ? entry.value.displayName
              : entry.value.username,
      };

      await ref.read(chatControllerProvider).addGroupParticipants(
            roomId: widget.room.id,
            newParticipantIds: newParticipantIds,
            newParticipantNames: newParticipantNames,
          );

      if (mounted) {
        final t = AppLocalizations.of(context)!;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.addedMembersCount(_selectedUsers.length)),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        setState(() => _isAdding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.failedToAddMembers(e.toString())),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          // Selected Participants Carousel
          if (_selectedUsers.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                'Selected (${_selectedUsers.length})',
                style: AppTypography.subheadline.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _selectedUsers.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final user = _selectedUsers.values.elementAt(index);
                  final firstName = user.displayName.isNotEmpty
                      ? user.displayName.split(' ').first
                      : user.username;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedUsers.remove(user.id);
                      });
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          children: [
                            UserAvatar(url: user.avatarUrl, radius: 22),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: AppColors.error,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  CupertinoIcons.xmark,
                                  size: 10,
                                  color: AppColors.textOnPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 54,
                          child: Text(
                            firstName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTypography.caption2.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Search Contacts Field
          AppTextField(
            controller: _searchController,
            hintText: t.searchFriendsToAdd,
            prefixIcon: CupertinoIcons.search,
            onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Contacts List (Filter out existing members)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 250),
            child: Consumer(
              builder: (context, ref, child) {
                if (currentUser == null) return const SizedBox.shrink();
                final followersAsync = ref.watch(followersProvider(currentUser.id));

                return followersAsync.when(
                  data: (users) {
                    final availableUsers = users.where((u) {
                      if (widget.room.participantIds.contains(u.id)) return false;
                      if (_searchQuery.isEmpty) return true;
                      return u.displayName.toLowerCase().contains(_searchQuery) ||
                          u.username.toLowerCase().contains(_searchQuery);
                    }).toList();

                    if (availableUsers.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        child: Text(
                          _searchQuery.isEmpty
                              ? 'All contacts are already in this group'
                              : 'No matching contacts found',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: availableUsers.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final user = availableUsers[index];
                        final isSelected = _selectedUsers.containsKey(user.id);

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                          leading: UserAvatar(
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
                          trailing: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : AppColors.transparent,
                              border: Border.all(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.outline,
                                width: 1.5,
                              ),
                            ),
                            child: isSelected
                                ? const Icon(
                                    CupertinoIcons.checkmark,
                                    size: 14,
                                    color: AppColors.textOnPrimary,
                                  )
                                : null,
                          ),
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedUsers.remove(user.id);
                              } else {
                                _selectedUsers[user.id] = user;
                              }
                            });
                          },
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

          // Add CTA Button
          FilledButton(
            onPressed: (_selectedUsers.isEmpty || _isAdding) ? null : _addMembers,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.pillRadius,
              ),
            ),
            child: _isAdding
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textOnPrimary,
                    ),
                  )
                : Text(
                    '${t.addMembersButton} (${_selectedUsers.length})',
                    style: AppTypography.headline.copyWith(
                      color: AppColors.textOnPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ],
      );
  }
}
