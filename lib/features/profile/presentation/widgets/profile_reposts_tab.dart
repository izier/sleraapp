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
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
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
    final currentUserId = ref.watch(currentUserIdProvider);
    final isSelf = currentUserId == widget.userId;
    final repostsAsync = ref.watch(userRepostsProvider(widget.userId));
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = SleraBreakpoints.isDesktop(screenWidth);
    final tabMaxWidth = isDesktop
        ? SleraBreakpoints.profileMaxWidth
        : (profileUsesBoundedContentForWidth(screenWidth)
              ? null
              : double.infinity);

    return repostsAsync.when(
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: err.toString(),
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

        return RefreshIndicator(
          color: AppColors.primary,
          displacement: 28,
          onRefresh: () async =>
              ref.refresh(userRepostsProvider(widget.userId)),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              if (reposts.isNotEmpty || _query.isNotEmpty)
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final sidePadding =
                        SleraBreakpoints.contentSidePaddingForWidth(
                          isDesktop ? constraints.crossAxisExtent : screenWidth,
                          compactPadding: AppSpacing.screenPadding,
                        );
                    return SliverToBoxAdapter(
                      child: AdaptiveContentWidth(
                        maxWidth: tabMaxWidth,
                        padding: EdgeInsets.fromLTRB(
                          sidePadding,
                          isDesktop ? AppSpacing.md : AppSpacing.sm,
                          sidePadding,
                          AppSpacing.sm,
                        ),
                        child: isDesktop
                            ? Align(
                                alignment: Alignment.center,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480.0,
                                  ),
                                  child: AppSearchBar(
                                    controller: _searchController,
                                    hintText: t.searchReposts,
                                    onChanged: (v) =>
                                        setState(() => _query = v),
                                  ),
                                ),
                              )
                            : AppSearchBar(
                                controller: _searchController,
                                hintText: t.searchReposts,
                                onChanged: (v) => setState(() => _query = v),
                              ),
                      ),
                    );
                  },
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
              else if (isDesktop)
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final sidePadding =
                        SleraBreakpoints.contentSidePaddingForWidth(
                          constraints.crossAxisExtent,
                          compactPadding: AppSpacing.screenPadding,
                        );
                    const columnCount = 2;
                    final rowCount = (filtered.length / columnCount).ceil();
                    return SliverPadding(
                      padding: EdgeInsets.only(
                        top: AppSpacing.sm,
                        bottom:
                            AppSpacing.xxl +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                      sliver: SliverList.separated(
                        itemCount: rowCount,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, rowIndex) {
                          final start = rowIndex * columnCount;
                          return AdaptiveContentWidth(
                            maxWidth: SleraBreakpoints.profileMaxWidth,
                            padding: EdgeInsets.symmetric(
                              horizontal: sidePadding,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var col = 0; col < columnCount; col++) ...[
                                  if (col > 0)
                                    const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: start + col < filtered.length
                                        ? _RepostCard(
                                            repost: filtered[start + col],
                                            isSelf: isSelf,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      screenWidth,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.xs,
                    SleraBreakpoints.contentSidePaddingForWidth(
                      screenWidth,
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
                          maxWidth: tabMaxWidth,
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
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      borderRadius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Repost header banner
          Row(
            children: [
              AppIcon(
                AppIcons.repost,
                size: AppIconSize.xs,
                color: ext.primaryText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  t.repostedBy(repost.userDisplayName),
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: ext.primaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isSelf)
                SleraIconButton.ghost(
                  size: SleraIconButtonSize.small,
                  appIcon: AppIcons.close,
                  iconColor: ext.textTertiary,
                  tooltip: t.remove,
                  onPressed: () async {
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
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // Target Content preview
          InkWell(
            borderRadius: AppRadius.smRadius,
            onTap: () {
              if (repost.isRecipe) {
                context.push(RouteNames.recipeDetailPath(repost.targetId));
              } else {
                SleraToast.info(context, t.featureComingSoon);
              }
            },
            child: Row(
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: AppRadius.smRadius,
                  child: Container(
                    width: 72,
                    height: 72,
                    color: ext.surfaceAltColor,
                    child:
                        repost.targetImageUrl != null &&
                            repost.targetImageUrl!.isNotEmpty
                        ? RecipeImage(
                            url: repost.targetImageUrl,
                            width: 72,
                            height: 72,
                            borderRadius: AppRadius.smRadius,
                            fit: BoxFit.cover,
                          )
                        : Center(
                            child: AppIcon(
                              repost.isRecipe
                                  ? AppIcons.recipes
                                  : AppIcons.video,
                              color: ext.textSecondary,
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
                      SleraBadge(
                        label: repost.isRecipe ? t.recipes : t.bites,
                        tone: repost.isRecipe
                            ? SleraBadgeTone.primary
                            : SleraBadgeTone.warning,
                        compact: true,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        repost.targetTitle,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (repost.originalAuthorName != null &&
                          repost.originalAuthorName!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          t.byAuthor(repost.originalAuthorName!.trim()),
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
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
                  color: ext.textTertiary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
