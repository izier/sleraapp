import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/social_provider.dart';
import '../../../chat/presentation/pages/profile_picture_viewer_page.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../social/presentation/widgets/report_sheet.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../widgets/profile_collection_highlights.dart';
import '../widgets/profile_plates_tab.dart';
import '../widgets/profile_reposts_tab.dart';
import '../widgets/profile_user_recipes_tab.dart';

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
    final ext = AppThemeExtension.of(context);
    final currentUserId = ref.watch(currentUserIdProvider);
    final isMe = currentUserId == userId;
    final isDesktop = SleraBreakpoints.isDesktop(
      MediaQuery.sizeOf(context).width,
    );

    if (profile != null) {
      return _ProfileDetailContent(profile: profile!, isMe: isMe, t: t);
    }

    final profileAsync = ref.watch(userProfileProvider(userId));

    Widget buildFallbackScaffold(Widget bodyChild) {
      if (isDesktop) {
        final canPop = Navigator.of(context).canPop();
        return Scaffold(
          appBar: canPop
              ? AppBar(
                  backgroundColor: ext.bgColor,
                  surfaceTintColor: AppColors.transparent,
                  scrolledUnderElevation: 0,
                  leadingWidth: SleraBackButton.appBarLeadingWidth,
                  leading: const SleraBackButton(),
                )
              : null,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: AdaptiveContentWidth(
                maxWidth: SleraBreakpoints.profileMaxWidth,
                child: bodyChild,
              ),
            ),
          ),
        );
      }
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.medium(
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              leading: const SleraBackButton(),
            ),
            SliverFillRemaining(child: bodyChild),
          ],
        ),
      );
    }

    return profileAsync.when(
      data: (profile) {
        if (profile == null) {
          return buildFallbackScaffold(
            AppEmptyState(
              iconPair: AppIcons.profile,
              title: t.errorSomethingWentWrong,
            ),
          );
        }
        return _ProfileDetailContent(profile: profile, isMe: isMe, t: t);
      },
      loading: () => buildFallbackScaffold(
        const Center(child: AppleLoadingIndicator()),
      ),
      error: (err, _) => buildFallbackScaffold(
        AppEmptyState.error(
          title: t.errorSomethingWentWrong,
          message: err.toString(),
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
    final isMini = SleraBreakpoints.classifyWidth(width).isMini;
    final isDesktop = SleraBreakpoints.isDesktop(width);
    final isBounded = userProfileDetailUsesBoundedContentForWidth(width);
    final recipesAsync = ref.watch(userRecipesProvider(profile.id));
    final ext = AppThemeExtension.of(context);
    final isSignedIn = ref.watch(currentUserIdProvider) != null;
    final bottomPadding =
        MediaQuery.paddingOf(context).bottom + AppSpacing.screenPadding;
    final canPop = Navigator.of(context).canPop();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : width;
            final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
              availableWidth,
              compactPadding: AppSpacing.screenPadding,
            );
            final boundedMaxWidth = isBounded
                ? SleraBreakpoints.contentMaxWidthForWidth(availableWidth)
                : double.infinity;
            final tabHorizontalPadding =
                boundedMaxWidth.isFinite && availableWidth > boundedMaxWidth
                ? math.max(sidePadding, (availableWidth - boundedMaxWidth) / 2)
                : sidePadding;
            final effectiveMaxWidth = isDesktop
                ? SleraBreakpoints.profileMaxWidth
                : (isBounded ? null : double.infinity);

            final nestedScrollView = NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                if (isDesktop)
                  SliverToBoxAdapter(
                    child: canPop
                        ? AdaptiveContentWidth(
                            maxWidth: SleraBreakpoints.profileMaxWidth,
                            padding: EdgeInsets.fromLTRB(
                              sidePadding,
                              AppSpacing.md,
                              sidePadding,
                              AppSpacing.sm,
                            ),
                            child: const Align(
                              alignment: Alignment.centerLeft,
                              child: SleraBackButton(),
                            ),
                          )
                        : const SizedBox(height: AppSpacing.lg),
                  )
                else
                  SliverAppBar.large(
                    backgroundColor: ext.bgColor,
                    surfaceTintColor: AppColors.transparent,
                    scrolledUnderElevation: 0,
                    title: Text(profile.displayName),
                    leadingWidth: SleraBackButton.appBarLeadingWidth,
                    leading: const SleraBackButton(),
                    actionsPadding: EdgeInsetsDirectional.only(
                      end: isMini ? AppSpacing.sm : AppSpacing.screenPadding,
                    ),
                    actions: [
                      if (isMe)
                        SleraIconButton.tonal(
                          appIcon: AppIcons.bookmark,
                          tooltip: t.saved,
                          onPressed: () => context.push(RouteNames.saved),
                        ),
                      if (!isMe && isSignedIn)
                        _ProfileMenuButton(userId: profile.id),
                    ],
                  ),
                SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
                    maxWidth: effectiveMaxWidth,
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop
                          ? sidePadding
                          : SleraBreakpoints.contentSidePaddingForWidth(
                              width,
                              compactPadding: AppSpacing.screenPadding,
                            ),
                    ),
                    child: _PublicProfileHeader(
                      profile: profile,
                      recipeCount: recipesAsync.value?.length ?? 0,
                      isMe: isMe,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: isDesktop ? AppSpacing.lg : AppSpacing.sm,
                  ),
                ),

                // Collection Highlights
                SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
                    maxWidth: effectiveMaxWidth,
                    child: ProfileCollectionHighlights(
                      userId: profile.id,
                      isSelf: isMe,
                      padding: isDesktop
                          ? EdgeInsets.symmetric(horizontal: sidePadding)
                          : null,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: isDesktop ? AppSpacing.sm : AppSpacing.xs,
                  ),
                ),

                if (isDesktop)
                  SliverToBoxAdapter(
                    child: AdaptiveContentWidth(
                      maxWidth: SleraBreakpoints.profileMaxWidth,
                      padding: EdgeInsets.symmetric(horizontal: sidePadding),
                      child: Divider(
                        height: 1,
                        thickness: 0.5,
                        color: ext.borderHairline,
                      ),
                    ),
                  ),

                // Pinned Tab Bar
                SliverPersistentHeader(
                  pinned: true,
                  delegate: SliverSleraTabBarDelegate(
                    tabController: null,
                    isScrollable: false,
                    maxWidth: isDesktop
                        ? SleraBreakpoints.profileMaxWidth
                        : null,
                    desktopAlignment: Alignment.center,
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? sidePadding : tabHorizontalPadding,
                    ),
                    items: [
                      SleraTabItem(
                        value: 0,
                        label: t.recipes,
                        iconPair: AppIcons.recipes,
                      ),
                      SleraTabItem(
                        value: 1,
                        label: t.plates,
                        iconPair: AppIcons.cook,
                      ),
                      SleraTabItem(
                        value: 2,
                        label: t.reposts,
                        iconPair: AppIcons.repost,
                      ),
                    ],
                  ),
                ),
              ],
              body: TabBarView(
                children: [
                  UserRecipeListTab(
                    userId: profile.id,
                    isSelf: isMe,
                    bottomPadding: bottomPadding,
                  ),
                  ProfilePlatesTab(userId: profile.id, isSelf: isMe),
                  ProfileRepostsTab(
                    userId: profile.id,
                    userDisplayName: profile.displayName,
                  ),
                ],
              ),
            );

            return isDesktop
                ? SafeArea(bottom: false, child: nestedScrollView)
                : nestedScrollView;
          },
        ),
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

  void _copyProfileLink(BuildContext context, AppLocalizations t) {
    final handle = profile.username.isNotEmpty ? profile.username : profile.id;
    Clipboard.setData(
      ClipboardData(text: 'https://slera.web.app/@$handle'),
    );
    SleraToast.success(context, t.profileLinkCopied);
  }

  Future<void> _openChat(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.read(authStateProvider).value;
    if (currentUser == null) return;

    final blockedIds = ref.read(blockedUsersProvider).value ?? {};
    if (blockedIds.contains(profile.id)) {
      SleraToast.warning(
        context,
        t.youHaveBlockedUser,
        actionLabel: t.blockedUsers,
        openRoute: RouteNames.blockedUsers,
      );
      return;
    }

    if (profile.allowChatFrom == 'followed') {
      final followDoc = await FirebaseFirestore.instance
          .collection('follows')
          .doc(
            followDocId(
              followerId: profile.id,
              followingId: currentUser.id,
            ),
          )
          .get();
      if (!followDoc.exists) {
        if (context.mounted) {
          AdaptiveDialog.showAlert(
            context: context,
            title: t.messagesRestricted,
            message: t.messagesRestrictedFromUser(
              profile.displayName.isNotEmpty
                  ? profile.displayName
                  : profile.username,
            ),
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
    final currentUserId = ref.watch(currentUserIdProvider);

    final statsAsync = ref.watch(userStatsProvider(profile.id));
    final isMini = SleraBreakpoints.of(context).isMini;
    final isDesktopViewport = SleraBreakpoints.isDesktop(
      MediaQuery.sizeOf(context).width,
    );

    AsyncValue<bool>? isFollowingAsync;
    if (!isMe && currentUserId != null) {
      isFollowingAsync = ref.watch(
        isFollowingProvider((
          followerId: currentUserId,
          followingId: profile.id,
        )),
      );
    }

    final displayName = profile.displayName.isNotEmpty
        ? profile.displayName
        : profile.username;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktopLayout =
            isDesktopViewport &&
            (!constraints.hasBoundedWidth || constraints.maxWidth >= 620);

        if (isDesktopLayout) {
          final avatarRadius =
              (!constraints.hasBoundedWidth || constraints.maxWidth >= 760)
              ? 68.0
              : 56.0;
          final gap =
              (!constraints.hasBoundedWidth || constraints.maxWidth >= 760)
              ? AppSpacing.xxl
              : AppSpacing.xl;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: 'user_profile_avatar_${profile.id}',
                child: UserAvatar(
                  url: profile.avatarUrl,
                  radius: avatarRadius,
                  onTap: UserAvatar.hasImage(profile.avatarUrl)
                      ? () => ProfilePictureViewerPage.show(
                          context,
                          imageUrl: profile.avatarUrl!.trim(),
                          heroTag: 'user_profile_avatar_${profile.id}',
                          title: displayName,
                        )
                      : null,
                ),
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.title2Emphasized.copyWith(
                                  color: ext.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            UserTierBadge(
                              tier: profile.subscriptionTier,
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        if (isMe) ...[
                          SleraButton.tonal(
                            label: t.editProfile,
                            size: SleraButtonSize.small,
                            onPressed: () => context.push(RouteNames.editProfile),
                          ),
                          Tooltip(
                            message: t.saved,
                            child: SleraButton.tonal(
                              label: t.saved,
                              size: SleraButtonSize.small,
                              icon: AppIcon(
                                AppIcons.bookmark,
                                size: AppIconSize.inline,
                                color: ext.primaryText,
                              ),
                              onPressed: () => context.push(RouteNames.saved),
                            ),
                          ),
                        ] else if (currentUserId != null &&
                            isFollowingAsync != null) ...[
                          isFollowingAsync.when(
                            data: (isFollowing) => isFollowing
                                ? SleraButton.tonal(
                                    label: t.following,
                                    size: SleraButtonSize.small,
                                    onPressed: () => ref
                                        .read(socialServiceProvider)
                                        .toggleFollow(
                                          followerId: currentUserId,
                                          followingId: profile.id,
                                          currentlyFollowing: isFollowing,
                                        ),
                                  )
                                : SleraButton.filled(
                                    label: t.follow,
                                    size: SleraButtonSize.small,
                                    onPressed: () => ref
                                        .read(socialServiceProvider)
                                        .toggleFollow(
                                          followerId: currentUserId,
                                          followingId: profile.id,
                                          currentlyFollowing: isFollowing,
                                        ),
                                  ),
                            loading: () => const SizedBox(
                              width: 24,
                              height: 24,
                              child: Center(child: AppleLoadingIndicator()),
                            ),
                            error: (_, _) => const SizedBox.shrink(),
                          ),
                          Tooltip(
                            message: t.chat,
                            child: SleraButton.tonal(
                              label: t.chat,
                              size: SleraButtonSize.small,
                              icon: AppIcon(
                                AppIcons.chat,
                                size: AppIconSize.inline,
                                color: ext.primaryText,
                              ),
                              onPressed: () => _openChat(context, ref),
                            ),
                          ),
                        ],
                        SleraIconButton.tonal(
                          appIcon: AppIcons.share,
                          size: SleraIconButtonSize.small,
                          tooltip: t.shareProfile,
                          onPressed: () => _copyProfileLink(context, t),
                        ),
                        if (!isMe && currentUserId != null)
                          _ProfileMenuButton(
                            userId: profile.id,
                            size: SleraIconButtonSize.small,
                          ),
                      ],
                    ),
                    if (profile.username.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '@${profile.username}',
                        style: AppTypography.subheadline.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    statsAsync.when(
                      data: (stats) => Wrap(
                        spacing: AppSpacing.xl,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _PublicDesktopInlineStat(
                            value: recipeCount,
                            label: t.statRecipes,
                          ),
                          _PublicDesktopInlineStat(
                            value: stats.followers,
                            label: t.statFollowers,
                            onTap: () => context.push(
                              '/profile/followers/${profile.id}?title=${t.statFollowers}',
                            ),
                          ),
                          _PublicDesktopInlineStat(
                            value: stats.following,
                            label: t.statFollowing,
                            onTap: () => context.push(
                              '/profile/following/${profile.id}?title=${t.statFollowing}',
                            ),
                          ),
                        ],
                      ),
                      loading: () => const SizedBox(height: 24),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _PublicProfileDetails(profile: profile),
                  ],
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── TOP ROW: Avatar on left, Stats on right ──────────────────────
            Row(
              children: [
                Hero(
                  tag: 'user_profile_avatar_${profile.id}',
                  child: UserAvatar(
                    url: profile.avatarUrl,
                    radius: isMini ? 34 : 40,
                    onTap: UserAvatar.hasImage(profile.avatarUrl)
                        ? () => ProfilePictureViewerPage.show(
                            context,
                            imageUrl: profile.avatarUrl!.trim(),
                            heroTag: 'user_profile_avatar_${profile.id}',
                            title: displayName,
                          )
                        : null,
                  ),
                ),
                SizedBox(width: isMini ? AppSpacing.md : AppSpacing.lg),
                Expanded(
                  child: statsAsync.when(
                    data: (stats) => Row(
                      children: [
                        Expanded(
                          child: _StatItem(
                            label: t.statRecipes,
                            value: recipeCount,
                            onTap: null,
                          ),
                        ),
                        Expanded(
                          child: _StatItem(
                            label: t.statFollowers,
                            value: stats.followers,
                            onTap: () => context.push(
                              '/profile/followers/${profile.id}?title=${t.statFollowers}',
                            ),
                          ),
                        ),
                        Expanded(
                          child: _StatItem(
                            label: t.statFollowing,
                            value: stats.following,
                            onTap: () => context.push(
                              '/profile/following/${profile.id}?title=${t.statFollowing}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    loading: () => const SizedBox(height: 36),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // ── PROFILE DETAILS: Name, Tier Badge, @username, Bio, Links ─────
            Row(
              children: [
                Flexible(
                  child: Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.headline,
                  ),
                ),
                const SizedBox(width: 4),
                UserTierBadge(tier: profile.subscriptionTier, size: 18),
              ],
            ),
            if (profile.username.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                '@${profile.username}',
                style: AppTypography.caption1.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            _PublicProfileDetails(profile: profile),

            // ── ACTIONS ROW: Follow / Following + Chat + Share ───────────────
            if (!isMe && currentUserId != null && isFollowingAsync != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: isFollowingAsync.when(
                      data: (isFollowing) => isFollowing
                          ? SleraButton.tonal(
                              label: t.following,
                              size: SleraButtonSize.regular,
                              width: double.infinity,
                              onPressed: () => ref
                                  .read(socialServiceProvider)
                                  .toggleFollow(
                                    followerId: currentUserId,
                                    followingId: profile.id,
                                    currentlyFollowing: isFollowing,
                                  ),
                            )
                          : SleraButton.filled(
                              label: t.follow,
                              size: SleraButtonSize.regular,
                              width: double.infinity,
                              onPressed: () => ref
                                  .read(socialServiceProvider)
                                  .toggleFollow(
                                    followerId: currentUserId,
                                    followingId: profile.id,
                                    currentlyFollowing: isFollowing,
                                  ),
                            ),
                      loading: () =>
                          const Center(child: AppleLoadingIndicator()),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SleraIconButton.tonal(
                    appIcon: AppIcons.chat,
                    selected: true,
                    size: SleraIconButtonSize.medium,
                    tooltip: t.chat,
                    onPressed: () => _openChat(context, ref),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SleraIconButton.tonal(
                    appIcon: AppIcons.share,
                    size: SleraIconButtonSize.medium,
                    tooltip: t.shareProfile,
                    onPressed: () => _copyProfileLink(context, t),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PublicDesktopInlineStat extends StatelessWidget {
  const _PublicDesktopInlineStat({
    required this.value,
    required this.label,
    this.onTap,
  });

  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final child = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: AppTypography.calloutEmphasized
                .copyWith(color: ext.textPrimary)
                .tabularFigures(),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.callout.copyWith(color: ext.textSecondary),
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smRadius,
      child: child,
    );
  }
}

Future<void> _launchExternalUrl(BuildContext context, String rawUrl) async {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return;
  final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    if (context.mounted) {
      SleraToast.error(
        context,
        AppLocalizations.of(context)!.errorSomethingWentWrong,
      );
    }
    return;
  }
  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      SleraToast.error(
        context,
        AppLocalizations.of(context)!.errorSomethingWentWrong,
      );
    }
  } catch (_) {
    if (context.mounted) {
      SleraToast.error(
        context,
        AppLocalizations.of(context)!.errorSomethingWentWrong,
      );
    }
  }
}

class _PublicProfileDetails extends StatelessWidget {
  const _PublicProfileDetails({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (profile.bio.isNotEmpty) ...[
          Text(profile.bio, style: AppTypography.body),
          const SizedBox(height: AppSpacing.md),
        ],
        if (profile.location != null || profile.website != null)
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (profile.location != null && profile.location!.isNotEmpty)
                _InfoItem(icon: AppIcons.location, text: profile.location!),
              if (profile.website != null && profile.website!.isNotEmpty)
                InkWell(
                  onTap: () => _launchExternalUrl(context, profile.website!),
                  child: _InfoItem(icon: AppIcons.link, text: profile.website!),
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
  final AppIconPair icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final maxTextWidth = (MediaQuery.sizeOf(context).width - 96)
        .clamp(96.0, 360.0)
        .toDouble();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: AppIconSize.inline, color: ext.textSecondary),
        const SizedBox(width: AppSpacing.xs),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxTextWidth),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption1.copyWith(color: ext.textSecondary),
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
    final color = _getColor(context);
    final maxHandleWidth = (MediaQuery.sizeOf(context).width - 112)
        .clamp(96.0, 280.0)
        .toDouble();

    return InkWell(
      onTap: () {
        final url = _getUrl();
        if (url != null) {
          _launchExternalUrl(context, url);
        }
      },
      borderRadius: AppRadius.pillRadius,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: AppRadius.pillRadius,
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(_getIcon(), size: AppIconSize.micro, color: color),
            const SizedBox(width: AppSpacing.xs),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxHandleWidth),
              child: Text(
                handle.startsWith('@') ? handle : '@$handle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption2Emphasized.copyWith(color: color),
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

  AppIconPair _getIcon() {
    switch (type.toLowerCase()) {
      case 'instagram':
        return AppIcons.camera;
      case 'tiktok':
        return AppIcons.video;
      case 'youtube':
        return AppIcons.play;
      case 'x':
      case 'twitter':
      case 'threads':
        return AppIcons.at;
      default:
        return AppIcons.globe;
    }
  }

  Color _getColor(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    switch (type.toLowerCase()) {
      case 'instagram':
        return ext.aiText;
      case 'tiktok':
      case 'threads':
        return ext.textPrimary;
      case 'youtube':
        return ext.errorText;
      case 'x':
      case 'twitter':
        return ext.infoText;
      default:
        return ext.infoText;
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
    final ext = AppThemeExtension.of(context);
    final isMini = SleraBreakpoints.of(context).isMini;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smRadius,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isMini ? AppSpacing.xs : AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value',
                maxLines: 1,
                style: AppTypography.title3Emphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.caption2.copyWith(color: ext.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMenuButton extends ConsumerWidget {
  const _ProfileMenuButton({
    required this.userId,
    this.size = SleraIconButtonSize.medium,
  });
  final String userId;
  final SleraIconButtonSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
    final isBlocked = blockedUsers.contains(userId);
    final social = ref.read(socialActionsProvider.notifier);
    final t = AppLocalizations.of(context)!;

    return SleraIconButton.tonal(
      appIcon: AppIcons.more,
      size: size,
      tooltip: t.menu,
      onPressed: () => AppBottomSheet.showActionMenu(
        context: context,
        items: [
          SleraActionSheetItem(
            title: isBlocked ? t.unblockUser : t.blockUser,
            appIcon: AppIcons.eyeSlash,
            destructive: !isBlocked,
            onTap: () async {
              if (isBlocked) {
                await social.unblockUser(userId);
                if (context.mounted) {
                  SleraToast.success(context, t.userUnblocked);
                }
              } else {
                await social.blockUser(userId);
                if (context.mounted) {
                  SleraToast.info(
                    context,
                    t.userBlocked,
                    actionLabel: t.blockedUsers,
                    openRoute: RouteNames.blockedUsers,
                  );
                }
              }
            },
          ),
          SleraActionSheetItem(
            title: t.reportContent,
            appIcon: AppIcons.flag,
            onTap: () => ReportSheet.show(
              context: context,
              contentId: userId,
              contentType: 'user',
            ),
          ),
        ],
      ),
    );
  }
}
