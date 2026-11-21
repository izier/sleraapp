import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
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
        final addedCount = _selectedUsers.length;
        Navigator.pop(context);
        SleraToast.success(context, t.addedMembersCount(addedCount));
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        setState(() => _isAdding = false);
        SleraToast.error(context, t.failedToAddMembers(e.toString()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final currentUserId = ref.watch(currentUserIdProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Selected Participants Carousel
        if (_selectedUsers.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              t.selectedCount(_selectedUsers.length),
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: ext.textSecondary,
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
                              child: const AppIcon(
                                AppIcons.close,
                                size: 10,
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SizedBox(
                        width: 54,
                        child: Text(
                          firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption2.copyWith(
                            color: ext.textPrimary,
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
          prefixAppIcon: AppIcons.search,
          onChanged: (val) =>
              setState(() => _searchQuery = val.trim().toLowerCase()),
        ),

        const SizedBox(height: AppSpacing.sm),

        // Contacts List (Filter out existing members)
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 250),
          child: Consumer(
            builder: (context, ref, child) {
              if (currentUserId == null) return const SizedBox.shrink();
              final followersAsync = ref.watch(
                followersProvider(currentUserId),
              );

              return followersAsync.when(
                data: (users) {
                  final availableUsers = users.where((u) {
                    if (widget.room.participantIds.contains(u.id)) return false;
                    if (_searchQuery.isEmpty) return true;
                    return u.displayName.toLowerCase().contains(_searchQuery) ||
                        u.username.toLowerCase().contains(_searchQuery);
                  }).toList();

                  if (availableUsers.isEmpty) {
                    return AppEmptyState(
                      svgAsset: SleraIcons.person_2,
                      title: _searchQuery.isEmpty
                          ? 'All contacts are already in this group'
                          : 'No matching contacts found',
                      compact: true,
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: availableUsers.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: ext.dividerColor),
                    itemBuilder: (context, index) {
                      final user = availableUsers[index];
                      final isSelected = _selectedUsers.containsKey(user.id);

                      return SleraListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        leading: UserAvatar(url: user.avatarUrl, radius: 20),
                        title: user.displayName.isNotEmpty
                            ? user.displayName
                            : user.username,
                        subtitle: '@${user.username}',
                        trailing: AnimatedContainer(
                          duration: AppAnimations.fast,
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.transparent,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : ext.borderHairline,
                              width: 1.5,
                            ),
                          ),
                          child: isSelected
                              ? const AppIcon(
                                  AppIcons.check,
                                  size: AppIconSize.xs,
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
        SleraButton.filled(
          size: SleraButtonSize.large,
          width: double.infinity,
          isLoading: _isAdding,
          label: '${t.addMembersButton} (${_selectedUsers.length})',
          onPressed: (_selectedUsers.isEmpty || _isAdding) ? null : _addMembers,
        ),
      ],
    );
  }
}
