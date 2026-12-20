import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../domain/entities/user_profile.dart';
import '../../presentation/providers/social_provider.dart';
import 'settings_detail_pages.dart';

class BlockedUsersPage extends ConsumerWidget {
  const BlockedUsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final blockedIdsAsync = ref.watch(blockedUsersProvider);

    return SettingsDetailScaffold(
      title: t.blockedUsers,
      children: [
        blockedIdsAsync.when(
          data: (ids) {
            if (ids.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: AppEmptyState.empty(
                  iconPair: AppIcons.eyeSlash,
                  title: t.noBlockedUsers,
                  compact: true,
                ),
              );
            }

            return SleraGroupedSection(
              dividerIndent: AppSpacing.xxl + AppSpacing.md,
              children: [
                for (final id in ids)
                  Builder(
                    builder: (context) {
                      final profileAsync = ref.watch(userProfileProvider(id));
                      return profileAsync.when(
                        data: (profile) {
                          if (profile == null) {
                            return _BlockedUserFallbackTile(
                              userId: id,
                              title: t.errorLoadingUser,
                            );
                          }
                          return _BlockedUserTile(profile: profile);
                        },
                        loading: () => SleraListTile(
                          leading: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Center(
                              child: AppleLoadingIndicator.small(),
                            ),
                          ),
                          title: t.loadingProfile,
                        ),
                        error: (_, _) => _BlockedUserFallbackTile(
                          userId: id,
                          title: t.errorLoadingUser,
                        ),
                      );
                    },
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: AppleLoadingIndicator.medium(),
            ),
          ),
          error: (err, _) => AppEmptyState.error(
            title: t.failedToLoadBlockedUsers,
            message: err.toString(),
          ),
        ),
      ],
    );
  }
}

class _BlockedUserFallbackTile extends ConsumerStatefulWidget {
  const _BlockedUserFallbackTile({
    required this.userId,
    required this.title,
  });

  final String userId;
  final String title;

  @override
  ConsumerState<_BlockedUserFallbackTile> createState() =>
      _BlockedUserFallbackTileState();
}

class _BlockedUserFallbackTileState
    extends ConsumerState<_BlockedUserFallbackTile> {
  bool _isUnblocking = false;

  Future<void> _unblock() async {
    setState(() => _isUnblocking = true);
    try {
      await ref
          .read(socialActionsProvider.notifier)
          .unblockUser(widget.userId);
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        SleraToast.success(context, t.userUnblockSuccess(widget.userId));
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        AdaptiveDialog.showAlert(
          context: context,
          title: t.errorTitle,
          message: t.failedToUnblockUser(e.toString()),
        );
      }
    } finally {
      if (mounted) setState(() => _isUnblocking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SleraListTile(
      leading: const UserAvatar(url: null, radius: 18),
      title: widget.title,
      trailing: SleraButton.filled(
        label: t.unblock,
        size: SleraButtonSize.small,
        isLoading: _isUnblocking,
        onPressed: _isUnblocking ? null : _unblock,
      ),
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
        final t = AppLocalizations.of(context)!;
        SleraToast.success(
          context,
          t.userUnblockSuccess(widget.profile.displayName),
        );
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        AdaptiveDialog.showAlert(
          context: context,
          title: t.errorTitle,
          message: t.failedToUnblockUser(e.toString()),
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
    final t = AppLocalizations.of(context)!;

    return SleraListTile(
      leading: UserAvatar(url: widget.profile.avatarUrl, radius: 18),
      title: widget.profile.displayName,
      subtitle: widget.profile.username.isNotEmpty
          ? '@${widget.profile.username}'
          : null,
      trailing: SleraButton.filled(
        label: t.unblock,
        size: SleraButtonSize.small,
        isLoading: _isUnblocking,
        onPressed: _isUnblocking ? null : _unblock,
      ),
    );
  }
}
