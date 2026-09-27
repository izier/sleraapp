import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../social/domain/entities/slera_repost.dart';
import '../../../social/presentation/providers/repost_provider.dart';
import 'profile_user_recipes_tab.dart' show profileUsesBoundedContentForWidth;

class ProfileRepostsTab extends ConsumerStatefulWidget {
  const ProfileRepostsTab({
    super.key,
    required this.userId,
    this.userDisplayName,
  });

  final String userId;
  final String? userDisplayName;

  @override
  ConsumerState<ProfileRepostsTab> createState() => _ProfileRepostsTabState();
}

class _ProfileRepostsTabState extends ConsumerState<ProfileRepostsTab> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.watch(authStateProvider).value;
    final isSelf = currentUser?.id == widget.userId;
    final repostsAsync = ref.watch(userRepostsProvider(widget.userId));

    return repostsAsync.when(
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (err, _) => Center(
        child: Text(
          err.toString(),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
      data: (reposts) {
        final filtered = reposts.where((r) {
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          return r.targetTitle.toLowerCase().contains(q) ||
              (r.originalAuthorName?.toLowerCase().contains(q) ?? false);
        }).toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async =>
              ref.refresh(userRepostsProvider(widget.userId)),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              if (reposts.isNotEmpty || _query.isNotEmpty)
                SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
                    maxWidth:
                        profileUsesBoundedContentForWidth(
                          MediaQuery.sizeOf(context).width,
                        )
                        ? null
                        : double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      AppSpacing.sm,
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      AppSpacing.sm,
                    ),
                    child: AppSearchBar(
                      controller: _searchController,
                      hintText: t.searchReposts,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                ),
              if (filtered.isEmpty && _query.isNotEmpty)
                SliverFillRemaining(
                  child: AppEmptyState(
                    icon: CupertinoIcons.search,
                    title: t.noRepostsTitle,
                    message: t.tryAnotherSearchOrAddRecipe,
                  ),
                )
              else if (reposts.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ),
                      child: AppEmptyState(
                        icon: CupertinoIcons.arrow_2_squarepath,
                        title: t.noRepostsTitle,
                        message: isSelf
                            ? t.noRepostsSelfSubtitle
                            : t.noRepostsOtherSubtitle(
                                widget.userDisplayName ?? 'Chef',
                              ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.xs,
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.xxl,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final repost = filtered[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: AdaptiveContentWidth(
                          maxWidth:
                              profileUsesBoundedContentForWidth(
                                MediaQuery.sizeOf(context).width,
                              )
                              ? null
                              : double.infinity,
                          child: _RepostCard(repost: repost, isSelf: isSelf),
                        ),
                      );
                    }, childCount: filtered.length),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RepostCard extends ConsumerWidget {
  const _RepostCard({required this.repost, required this.isSelf});

  final SleraRepost repost;
  final bool isSelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GlassContainer(
      borderRadius: AppRadius.cardRadius,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Repost header banner
          Row(
            children: [
              const Icon(
                CupertinoIcons.arrow_2_squarepath,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  t.repostedBy(repost.userDisplayName),
                  style: AppTypography.caption1.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isSelf)
                GestureDetector(
                  onTap: () async {
                    final removed = await ref
                        .read(repostControllerProvider)
                        .toggleRepost(
                          targetId: repost.targetId,
                          targetType: repost.targetType,
                          targetTitle: repost.targetTitle,
                        );
                    if (!removed && context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(t.repostRemoved)));
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(2.0),
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.6,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // Target Content preview
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () {
              if (repost.isRecipe) {
                context.push(RouteNames.recipeDetailPath(repost.targetId));
              } else {
                context.push(RouteNames.videoFeed);
              }
            },
            child: Row(
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Container(
                    width: 72,
                    height: 72,
                    color: isDark
                        ? AppColors.surfaceAltDark
                        : AppColors.surfaceAlt,
                    child:
                        repost.targetImageUrl != null &&
                            repost.targetImageUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: repost.targetImageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => Container(
                              color: isDark
                                  ? AppColors.surfaceAltDark
                                  : AppColors.surfaceAlt,
                            ),
                            errorWidget: (_, _, _) => Icon(
                              repost.isRecipe
                                  ? CupertinoIcons.book
                                  : CupertinoIcons.play_rectangle,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        : Icon(
                            repost.isRecipe
                                ? CupertinoIcons.book
                                : CupertinoIcons.play_rectangle,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (repost.isRecipe
                                      ? AppColors.primary
                                      : AppColors.secondary)
                                  .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                        child: Text(
                          repost.isRecipe ? t.recipes : t.bites,
                          style: AppTypography.caption2.copyWith(
                            color: repost.isRecipe
                                ? AppColors.primary
                                : AppColors.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        repost.targetTitle,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (repost.originalAuthorName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'by @${repost.originalAuthorName}',
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
