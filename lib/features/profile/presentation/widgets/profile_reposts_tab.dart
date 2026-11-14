import 'package:cached_network_image/cached_network_image.dart';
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
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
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
          style: AppTypography.subheadline.copyWith(
            color: AppThemeExtension.of(context).errorText,
          ),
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
                AppEmptyState.searchEmpty(
                  useSliver: true,
                  query: _query,
                  title: t.noRepostsTitle,
                  message: t.tryAnotherSearchOrAddRecipe,
                  onClear: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                )
              else if (reposts.isEmpty)
                AppEmptyState.empty(
                  useSliver: true,
                  iconPair: AppIcons.repost,
                  title: t.noRepostsTitle,
                  message: isSelf
                      ? t.noRepostsSelfSubtitle
                      : t.noRepostsOtherSubtitle(
                          widget.userDisplayName ?? 'Chef',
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

    return SleraCard.elevated(
      borderRadius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Repost header banner
          Row(
            children: [
              const AppIcon(
                AppIcons.repost,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  t.repostedBy(repost.userDisplayName),
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: AppColors.primary,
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
                      SleraToast.info(context, t.repostRemoved);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(2.0),
                    child: AppIcon(
                      AppIcons.close,
                      selected: true,
                      size: AppIconSize.inline,
                      color: AppThemeExtension.of(context).textTertiary,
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
                context.push(
                  RouteNames.videoFeed,
                  extra: {'biteId': repost.targetId},
                );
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
                    color: AppThemeExtension.of(context).surfaceAltColor,
                    child:
                        repost.targetImageUrl != null &&
                            repost.targetImageUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: repost.targetImageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => Container(
                              color: AppThemeExtension.of(
                                context,
                              ).surfaceAltColor,
                            ),
                            errorWidget: (_, _, _) => Center(
                              child: AppIcon(
                                repost.isRecipe
                                    ? AppIcons.recipes
                                    : AppIcons.video,
                                color: AppThemeExtension.of(
                                  context,
                                ).textSecondary,
                              ),
                            ),
                          )
                        : Center(
                            child: AppIcon(
                              repost.isRecipe
                                  ? AppIcons.recipes
                                  : AppIcons.video,
                              color: AppThemeExtension.of(
                                context,
                              ).textSecondary,
                            ),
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
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (repost.originalAuthorName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          t.byAuthor('@${repost.originalAuthorName}'),
                          style: AppTypography.caption1.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppIcon(
                  AppIcons.forward,
                  size: AppIconSize.inline,
                  color: AppThemeExtension.of(context).textTertiary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
