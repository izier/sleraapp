import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/social_provider.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../social/presentation/widgets/report_sheet.dart';

import 'package:url_launcher/url_launcher.dart';

bool userProfileDetailUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class UserProfileDetailPage extends ConsumerWidget {
  const UserProfileDetailPage({super.key, required this.userId, this.profile});
  final String userId;
  final UserProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.watch(authStateProvider).value;
    final isMe = currentUser?.id == userId;

    if (profile != null) {
      return _ProfileDetailContent(profile: profile!, isMe: isMe, t: t);
    }

    final profileAsync = ref.watch(userProfileProvider(userId));

    return profileAsync.when(
      data: (profile) {
        if (profile == null) {
          return Scaffold(
            body: CustomScrollView(
              slivers: [
                SliverAppBar.medium(
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  surfaceTintColor: Theme.of(context).colorScheme.surface,
                  scrolledUnderElevation: 3.0,
                  leading: const SleraBackButton(),
                ),
                SliverFillRemaining(
                  child: AppEmptyState(
                    icon: CupertinoIcons.person_crop_circle_badge_exclam,
                    title: t.errorSomethingWentWrong,
                  ),
                ),
              ],
            ),
          );
        }
        return _ProfileDetailContent(profile: profile, isMe: isMe, t: t);
      },
      loading: () => Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.medium(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              leading: const SleraBackButton(),
            ),
            const SliverFillRemaining(
              child: Center(child: AppleLoadingIndicator()),
            ),
          ],
        ),
      ),
      error: (err, _) => Scaffold(
        body: CustomScrollView(
          slivers: [
            const SliverAppBar.medium(),
            SliverFillRemaining(
              child: AppEmptyState.error(
                title: t.errorSomethingWentWrong,
                message: err.toString(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDetailContent extends ConsumerWidget {
  const _ProfileDetailContent({
    required this.profile,
    required this.isMe,
    required this.t,
  });
  final UserProfile profile;
  final bool isMe;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = userProfileDetailUsesBoundedContentForWidth(width);
    final recipesAsync = ref.watch(userRecipesProvider(profile.id));
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.medium(
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            title: Text(profile.displayName),
            leading: const SleraBackButton(),
            actions: [if (!isMe) _ProfileMenuButton(userId: profile.id)],
          ),
          recipesAsync.when(
            data: (recipes) => SliverPadding(
              padding: EdgeInsets.fromLTRB(
                0,
                AppSpacing.base,
                0,
                AppSpacing.huge + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  if (index == 0) {
                    return AdaptiveContentWidth(
                      maxWidth: isBounded ? null : double.infinity,
                      padding: EdgeInsets.fromLTRB(
                        SleraBreakpoints.contentSidePaddingForWidth(
                          MediaQuery.sizeOf(context).width,
                          compactPadding: AppSpacing.screenPadding,
                        ),
                        0,
                        SleraBreakpoints.contentSidePaddingForWidth(
                          MediaQuery.sizeOf(context).width,
                          compactPadding: AppSpacing.screenPadding,
                        ),
                        AppSpacing.md,
                      ),
                      child: _PublicProfileHeader(
                        profile: profile,
                        recipeCount: recipes.length,
                        isMe: isMe,
                      ),
                    );
                  }

                  if (index == 1) {
                    if (recipes.isEmpty) {
                      return AdaptiveContentWidth(
                        maxWidth: isBounded ? null : double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal:
                              SleraBreakpoints.contentSidePaddingForWidth(
                                MediaQuery.sizeOf(context).width,
                                compactPadding: AppSpacing.screenPadding,
                              ),
                        ),
                        child: AppEmptyState(
                          icon: CupertinoIcons.doc_text,
                          title: isMe
                              ? t.profileNoRecipesYetTitle
                              : t.publicProfileNoRecipes,
                          message: isMe
                              ? t.profileNoRecipesYetBody
                              : t.publicProfileNoRecipesDetail,
                          action: isMe
                              ? OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push(RouteNames.recipeEditor),
                                  icon: const Icon(CupertinoIcons.add),
                                  label: Text(t.createRecipe),
                                )
                              : null,
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }

                  final recipe = recipes[index - 2];
                  return AdaptiveContentWidth(
                    maxWidth: isBounded ? null : double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      0,
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      AppSpacing.md,
                    ),
                    child: RecipeCard(
                      recipe: recipe,
                      onTap: () =>
                          context.push(RouteNames.recipeDetailPath(recipe.id)),
                      trailing: _RecipeQuickMenu(recipe: recipe),
                    ),
                  );
                }, childCount: recipes.length + 2),
              ),
            ),
            loading: () => const SliverFillRemaining(
              child: Center(child: AppleLoadingIndicator()),
            ),
            error: (err, stack) => SliverFillRemaining(
              child: AppEmptyState.error(
                title: t.errorSomethingWentWrong,
                message: err.toString(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PublicProfileHeader extends ConsumerWidget {
  const _PublicProfileHeader({
    required this.profile,
    required this.recipeCount,
    required this.isMe,
  });
  final UserProfile profile;
  final int recipeCount;
  final bool isMe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;

    final statsAsync = ref.watch(userStatsProvider(profile.id));

    AsyncValue<bool>? isFollowingAsync;
    if (!isMe && currentUser != null) {
      isFollowingAsync = ref.watch(
        isFollowingProvider((
          followerId: currentUser.id,
          followingId: profile.id,
        )),
      );
    }

    return Column(
      children: [
        GlassContainer(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(url: profile.avatarUrl, radius: 36),
                  const SizedBox(width: AppSpacing.base),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                profile.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            UserTierBadge(
                              tier: profile.subscriptionTier,
                              size: 18,
                            ),
                          ],
                        ),
                        Text(
                          '@${profile.username}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _PublicProfileDetails(profile: profile),
              const Divider(height: AppSpacing.lg),
              statsAsync.when(
                data: (stats) => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatItem(
                      label: t.statRecipes,
                      value: recipeCount,
                      onTap: null,
                    ),
                    _StatItem(
                      label: t.statFollowers,
                      value: stats.followers,
                      onTap: () => context.push(
                        '/profile/followers/${profile.id}?title=${t.statFollowers}',
                      ),
                    ),
                    _StatItem(
                      label: t.statFollowing,
                      value: stats.following,
                      onTap: () => context.push(
                        '/profile/following/${profile.id}?title=${t.statFollowing}',
                      ),
                    ),
                  ],
                ),
                loading: () => const AppleLinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        if (!isMe && currentUser != null && isFollowingAsync != null) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: isFollowingAsync.when(
                  data: (isFollowing) => FilledButton(
                    style: isFollowing
                        ? FilledButton.styleFrom(
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            foregroundColor: theme.colorScheme.onSurfaceVariant,
                          )
                        : null,
                    onPressed: () => ref
                        .read(socialServiceProvider)
                        .toggleFollow(
                          followerId: currentUser.id,
                          followingId: profile.id,
                          currentlyFollowing: isFollowing,
                        ),
                    child: Text(isFollowing ? t.following : t.follow),
                  ),
                  loading: () => const Center(child: AppleLoadingIndicator()),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                ),
                onPressed: () async {
                  final currentUser = ref.read(authStateProvider).value;
                  if (currentUser == null) return;

                  final blockedIds = ref.read(blockedUsersProvider).value ?? {};
                  if (blockedIds.contains(profile.id)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('You have blocked this user.')),
                    );
                    return;
                  }

                  if (profile.allowChatFrom == 'followed') {
                    final followDoc = await FirebaseFirestore.instance
                        .collection('follows')
                        .doc(followDocId(followerId: profile.id, followingId: currentUser.id))
                        .get();
                    if (!followDoc.exists) {
                      if (context.mounted) {
                        AdaptiveDialog.showAlert(
                          context: context,
                          title: 'Messages Restricted',
                          message:
                              '${profile.displayName.isNotEmpty ? profile.displayName : profile.username} only accepts messages from accounts they follow.',
                        );
                      }
                      return;
                    }
                  }

                  final roomId = await ref
                      .read(chatControllerProvider)
                      .getOrCreateRoom(profile.id, profile.displayName);
                  if (context.mounted) {
                    context.push(
                      RouteNames.chatRoom,
                      extra: {
                        'roomId': roomId,
                        'otherParticipantName': profile.displayName,
                        'otherParticipantId': profile.id,
                      },
                    );
                  }
                },
                icon: const Icon(CupertinoIcons.chat_bubble_fill),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _PublicProfileDetails extends StatelessWidget {
  const _PublicProfileDetails({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (profile.bio.isNotEmpty) ...[
          Text(profile.bio, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
        ],
        if (profile.location != null || profile.website != null)
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (profile.location != null && profile.location!.isNotEmpty)
                _InfoItem(
                  icon: CupertinoIcons.location,
                  text: profile.location!,
                ),
              if (profile.website != null && profile.website!.isNotEmpty)
                InkWell(
                  onTap: () => launchUrl(
                    Uri.parse(profile.website!),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: _InfoItem(
                    icon: CupertinoIcons.link,
                    text: profile.website!,
                  ),
                ),
            ],
          ),
        if (profile.socialLinks.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: profile.socialLinks.entries.map((e) {
              return _PublicSocialChip(type: e.key, handle: e.value);
            }).toList(),
          ),
        ],
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxTextWidth = (MediaQuery.sizeOf(context).width - 96)
        .clamp(96.0, 360.0)
        .toDouble();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxTextWidth),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _PublicSocialChip extends StatelessWidget {
  const _PublicSocialChip({required this.type, required this.handle});
  final String type;
  final String handle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _getColor();
    final maxHandleWidth = (MediaQuery.sizeOf(context).width - 112)
        .clamp(96.0, 280.0)
        .toDouble();

    return InkWell(
      onTap: () {
        final url = _getUrl();
        if (url != null) {
          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        }
      },
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_getIcon(), size: 12, color: color),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxHandleWidth),
              child: Text(
                handle.startsWith('@') ? handle : '@$handle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _getUrl() {
    final clean = handle.startsWith('@') ? handle.substring(1) : handle;
    switch (type.toLowerCase()) {
      case 'instagram':
        return 'https://instagram.com/$clean';
      case 'tiktok':
        return 'https://tiktok.com/@$clean';
      case 'youtube':
        return 'https://youtube.com/@$clean';
      case 'x':
      case 'twitter':
        return 'https://x.com/$clean';
      case 'threads':
        return 'https://threads.net/@$clean';
      default:
        return null;
    }
  }

  IconData _getIcon() {
    switch (type.toLowerCase()) {
      case 'instagram':
        return CupertinoIcons.camera;
      case 'tiktok':
        return CupertinoIcons.music_note_2;
      case 'youtube':
        return CupertinoIcons.play_circle;
      case 'x':
      case 'twitter':
        return CupertinoIcons.at;
      case 'threads':
        return CupertinoIcons.at_circle;
      default:
        return CupertinoIcons.globe;
    }
  }

  Color _getColor() {
    switch (type.toLowerCase()) {
      case 'instagram':
        return Colors.purple;
      case 'tiktok':
        return Colors.black;
      case 'youtube':
        return Colors.red;
      case 'x':
      case 'twitter':
        return Colors.black87;
      case 'threads':
        return Colors.black;
      default:
        return Colors.blue;
    }
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value, this.onTap});
  final String label;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('$value', style: theme.textTheme.titleMedium),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeQuickMenu extends ConsumerWidget {
  const _RecipeQuickMenu({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis_vertical,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      onSelected: (value) {
        if (value == 'save') {
          social.toggleSave(recipe.id, recipe.isSavedByMe);
        } else {
          social.togglePlan(recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'save',
          child: Text(
            recipe.isSavedByMe ? t.removedFromSaved : t.saveToCollection,
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(value: 'cooking', child: Text(t.activeCooking)),
        PopupMenuItem(value: 'asap', child: Text(t.cookAsap)),
        PopupMenuItem(value: 'planned', child: Text(t.planned)),
      ],
    );
  }
}

class _ProfileMenuButton extends ConsumerWidget {
  const _ProfileMenuButton({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
    final isBlocked = blockedUsers.contains(userId);
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final t = AppLocalizations.of(context)!;

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onSelected: (value) async {
        if (value == 'block') {
          if (isBlocked) {
            await social.unblockUser(userId);
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(t.userUnblocked)));
            }
          } else {
            await social.blockUser(userId);
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(t.userBlocked)));
            }
          }
        } else if (value == 'report') {
          ReportSheet.show(
            context: context,
            contentId: userId,
            contentType: 'user',
          );
        }
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem(
            value: 'block',
            child: Text(isBlocked ? t.unblockUser : t.blockUser),
          ),
          PopupMenuItem(value: 'report', child: Text(t.reportContent)),
        ];
      },
    );
  }
}
