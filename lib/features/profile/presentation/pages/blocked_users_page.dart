import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../presentation/providers/social_provider.dart';
import '../../domain/entities/user_profile.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import 'settings_detail_pages.dart';

class BlockedUsersPage extends ConsumerWidget {
  const BlockedUsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final blockedIdsAsync = ref.watch(blockedUsersProvider);

    return SettingsDetailScaffold(
      title: t.blockedUsers,
      children: [
        blockedIdsAsync.when(
          data: (ids) {
            if (ids.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Column(
                    children: [
                      Icon(
                        CupertinoIcons.eye,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'No blocked users',
                        style: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SettingsSurface(
              padding: EdgeInsets.zero,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: ids.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, indent: 56),
                itemBuilder: (context, index) {
                  final id = ids.elementAt(index);
                  final profileAsync = ref.watch(userProfileProvider(id));

                  return profileAsync.when(
                    data: (profile) {
                      if (profile == null) {
                        return const SizedBox.shrink();
                      }

                      return _BlockedUserTile(profile: profile);
                    },
                    loading: () => const ListTile(
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white10,
                        child: AppleLoadingIndicator(size: 14),
                      ),
                      title: Text('Loading profile...'),
                    ),
                    error: (_, _) => ListTile(
                      title: const Text('Error loading user'),
                      trailing: CupertinoButton(
                        padding: EdgeInsets.zero,
                        child: const Icon(CupertinoIcons.clear),
                        onPressed: () {
                          ref
                              .read(socialActionsProvider.notifier)
                              .unblockUser(id);
                        },
                      ),
                    ),
                  );
                },
              ),
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: AppleLoadingIndicator(size: 24),
            ),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                'Failed to load blocked users',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BlockedUserTile extends ConsumerStatefulWidget {
  const _BlockedUserTile({required this.profile});
  final UserProfile profile;

  @override
  ConsumerState<_BlockedUserTile> createState() => _BlockedUserTileState();
}

class _BlockedUserTileState extends ConsumerState<_BlockedUserTile> {
  bool _isUnblocking = false;

  Future<void> _unblock() async {
    setState(() => _isUnblocking = true);
    try {
      await ref
          .read(socialActionsProvider.notifier)
          .unblockUser(widget.profile.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.profile.displayName} has been unblocked.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error'),
            content: Text('Failed to unblock user: $e'),
            actions: [
              TextButton(
                child: const Text('OK'),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUnblocking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: Colors.white10,
        backgroundImage: widget.profile.avatarUrl != null
            ? NetworkImage(widget.profile.avatarUrl!)
            : null,
        child: widget.profile.avatarUrl == null
            ? const Icon(
                CupertinoIcons.person_fill,
                color: Colors.white54,
                size: 18,
              )
            : null,
      ),
      title: Text(
        widget.profile.displayName,
        style: AppTypography.bodyEmphasized,
      ),
      subtitle: widget.profile.username.isNotEmpty
          ? Text(
              '@${widget.profile.username}',
              style: AppTypography.caption1.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null,
      trailing: _isUnblocking
          ? const AppleLoadingIndicator(size: 16)
          : CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              color: theme.colorScheme.primary,
              borderRadius: AppRadius.pillRadius,
              onPressed: _unblock,
              child: Text(
                'Unblock',
                style: AppTypography.caption1Emphasized.copyWith(
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ),
    );
  }
}
