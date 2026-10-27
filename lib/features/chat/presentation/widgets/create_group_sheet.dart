import 'dart:io';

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
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../providers/chat_provider.dart';

class CreateGroupSheet extends ConsumerStatefulWidget {
  const CreateGroupSheet({super.key});

  static Future<void> show(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    await AppBottomSheet.show<void>(
      context: context,
      title: t.createGroupTitle,
      child: const CreateGroupSheet(),
    );
  }

  @override
  ConsumerState<CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<CreateGroupSheet> {
  final _groupNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _searchController = TextEditingController();
  final _imagePicker = ImagePicker();

  String? _selectedAvatarPath;
  final Map<String, UserProfile> _selectedUsers = {};
  String _searchQuery = '';
  bool _isCreating = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final t = AppLocalizations.of(context)!;
    final source = await AppBottomSheet.showImageSourcePicker(
      context,
      title: t.groupPhotoLabel,
      onRemove: _selectedAvatarPath != null
          ? () => setState(() => _selectedAvatarPath = null)
          : null,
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
          setState(() => _selectedAvatarPath = picked.path);
        }
      } catch (e) {
        if (mounted) {
          final t = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.failedToPickImage(e.toString()))),
          );
        }
      }
    }
  }

  Future<void> _createGroup() async {
    final name = _groupNameController.text.trim();
    if (name.isEmpty || _selectedUsers.isEmpty) return;

    setState(() => _isCreating = true);

    try {
      final participantIds = _selectedUsers.keys.toList();
      final participantNames = {
        for (final entry in _selectedUsers.entries)
          entry.key: entry.value.displayName.isNotEmpty
              ? entry.value.displayName
              : entry.value.username,
      };

      final roomId = await ref.read(chatControllerProvider).createGroup(
            name: name,
            description: _descriptionController.text.trim().isEmpty
                ? null
                : _descriptionController.text.trim(),
            avatarFilePath: _selectedAvatarPath,
            participantIds: participantIds,
            participantNames: participantNames,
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
        final t = AppLocalizations.of(context)!;
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.failedToCreateGroup(e.toString())),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;
    final t = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          // Group Avatar & Basic Info Section
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.surfaceContainerHighest,
                      border: Border.all(
                        color: theme.colorScheme.primary.withValues(alpha: 0.2),
                        width: 2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _selectedAvatarPath != null
                        ? Image.file(
                            File(_selectedAvatarPath!),
                            fit: BoxFit.cover,
                          )
                        : Icon(
                            CupertinoIcons.group_solid,
                            size: 38,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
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
                        color: AppColors.textOnPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Text(
              'Set Group Icon',
              style: AppTypography.caption1.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Group Name Field
          AppTextField(
            controller: _groupNameController,
            textCapitalization: TextCapitalization.words,
            hintText: t.chatGroupNameHint,
            prefixIcon: CupertinoIcons.group,
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Group Description Field (Optional)
          AppTextField(
            controller: _descriptionController,
            textCapitalization: TextCapitalization.sentences,
            hintText: t.groupDescriptionOptional,
            prefixIcon: CupertinoIcons.text_alignleft,
            onChanged: (_) => setState(() {}),
          ),

          const SizedBox(height: AppSpacing.md),

          // Selected Participants Carousel (Chips)
          if (_selectedUsers.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                children: [
                  Text(
                    '${t.chatSelectParticipants} (${_selectedUsers.length})',
                    style: AppTypography.subheadline.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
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
            hintText: t.searchFriendsHint,
            prefixIcon: CupertinoIcons.search,
            onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Contacts List
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: Consumer(
              builder: (context, ref, child) {
                if (currentUser == null) return const SizedBox.shrink();
                final followersAsync = ref.watch(followersProvider(currentUser.id));

                return followersAsync.when(
                  data: (users) {
                    final filteredUsers = users.where((u) {
                      if (_searchQuery.isEmpty) return true;
                      return u.displayName.toLowerCase().contains(_searchQuery) ||
                          u.username.toLowerCase().contains(_searchQuery);
                    }).toList();

                    if (filteredUsers.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                        child: Text(
                          _searchQuery.isEmpty ? t.chatNoUsersFound : 'No matching contacts found',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: filteredUsers.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final user = filteredUsers[index];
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

          // Create CTA Button
          FilledButton(
            onPressed: (_groupNameController.text.trim().isEmpty ||
                    _selectedUsers.isEmpty ||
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
                      color: AppColors.textOnPrimary,
                    ),
                  )
                : Text(
                    '${t.chatCreateGroup} (${_selectedUsers.length})',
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
