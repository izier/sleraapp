import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../providers/social_provider.dart';

import 'package:url_launcher/url_launcher.dart';

bool profileUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final authState = ref.watch(authStateProvider);
    final user = authState.value;

    if (user == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.profile),
            ),
            SliverFillRemaining(
              child: Center(
                child: authState.isLoading
                    ? const AppleLoadingIndicator()
                    : AppEmptyState(
                        isFullPage: true,
                        icon: CupertinoIcons.person_crop_circle_badge_exclam,
                        title: t.notAuthenticated,
                      ),
              ),
            ),
          ],
        ),
      );
    }

    final recipesAsync = ref.watch(userRecipesProvider(user.id));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar.large(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.profile),
              actions: [
                IconButton(
                  tooltip: t.createRecipe,
                  onPressed: () => context.push(RouteNames.recipeEditor),
                  icon: const Icon(CupertinoIcons.add),
                ),
                IconButton(
                  tooltip: t.settings,
                  onPressed: () => context.push(RouteNames.profileMenu),
                  icon: const Icon(CupertinoIcons.line_horizontal_3),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                maxWidth:
                    profileUsesBoundedContentForWidth(
                      MediaQuery.sizeOf(context).width,
                    )
                    ? null
                    : double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                ),
                child: _ProfileHeader(
                  user: user,
                  recipeCount: recipesAsync.value?.length ?? 0,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            SliverPersistentHeader(
              pinned: true,
              delegate: SliverTabBarDelegate(
                tabController: null, // DefaultTabController handles it
                tabs: [
                  Tab(text: t.statRecipes),
                  Tab(text: t.savedRecipes),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _UserRecipeList(userId: user.id),
              _SavedRecipeList(),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserRecipeList extends ConsumerStatefulWidget {
  const _UserRecipeList({required this.userId});
  final String userId;

  @override
  ConsumerState<_UserRecipeList> createState() => _UserRecipeListState();
}

class _UserRecipeListState extends ConsumerState<_UserRecipeList> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recipesAsync = ref.watch(userRecipesProvider(widget.userId));
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return recipesAsync.when(
      data: (recipes) {
        final filtered = recipes
            .where((r) => r.title.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async =>
              ref.refresh(userRecipesProvider(widget.userId)),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (recipes.isNotEmpty)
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
                      AppSpacing.md,
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      0,
                    ),
                    child: SearchBar(
                      controller: _searchController,
                      hintText: t.searchForRecipe, // Task 11: Simpler hint
                      leading: const Icon(CupertinoIcons.search, size: 18),
                      onChanged: (v) => setState(() => _query = v),
                      elevation: const WidgetStatePropertyAll(0),
                      backgroundColor: WidgetStatePropertyAll(
                        theme.colorScheme.surfaceContainerHighest.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),

              if (filtered.isEmpty && _query.isNotEmpty)
                SliverFillRemaining(
                  child: AppEmptyState(
                    icon: CupertinoIcons.search,
                    title: t.noRecipesFound,
                    message: t.tryAnotherSearchOrAddRecipe,
                  ),
                )
              else if (recipes.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                      ), // Task 11: Added horizontal margin
                      child: AppEmptyState(
                        icon: CupertinoIcons.doc_text,
                        title: t.profileNoRecipesYetTitle,
                        message: t.profileNoRecipesYetBody,
                        action: OutlinedButton.icon(
                          onPressed: () =>
                              context.push(RouteNames.recipeEditor),
                          icon: const Icon(CupertinoIcons.add),
                          label: Text(t.createRecipe),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.screenPadding,
                    bottom: AppSpacing.screenPadding,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final recipe = filtered[index];
                      return AdaptiveContentWidth(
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
                          0,
                          SleraBreakpoints.contentSidePaddingForWidth(
                            MediaQuery.sizeOf(context).width,
                            compactPadding: AppSpacing.screenPadding,
                          ),
                          AppSpacing.md,
                        ),
                        child: RecipeCard(
                          recipe: recipe,
                          onTap: () => context.push(
                            RouteNames.recipeDetailPath(recipe.id),
                          ),
                          trailing: _UserRecipeMenuButton(recipe: recipe),
                        ),
                      );
                    }, childCount: filtered.length),
                  ),
                ),
            ],
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _UserRecipeMenuButton extends ConsumerWidget {
  const _UserRecipeMenuButton({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis_vertical,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      onSelected: (value) {
        if (value == 'edit') {
          context.push(RouteNames.recipeEditor, extra: recipe);
        } else if (value == 'delete') {
          _confirmDelete(context, ref, recipe);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              const Icon(CupertinoIcons.pencil, size: 18),
              const SizedBox(width: 8),
              Text(t.editRecipe.split(' ').first),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              const Icon(
                CupertinoIcons.trash,
                size: 18,
                color: AppColors.error,
              ),
              const SizedBox(width: 8),
              Text(t.delete, style: const TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Recipe recipe,
  ) async {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.deleteRecipe, style: AppTypography.title3Emphasized),
        backgroundColor: theme.colorScheme.surface,
        content: Text(
          t.deleteRecipeConfirmation,
          style: AppTypography.subheadline,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              t.cancel,
              style: AppTypography.buttonMedium.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              t.delete,
              style: AppTypography.buttonMedium.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await ref.read(recipeControllerProvider.notifier).delete(recipe.id);
    }
  }
}

class _SavedRecipeList extends ConsumerStatefulWidget {
  @override
  ConsumerState<_SavedRecipeList> createState() => _SavedRecipeListState();
}

class _SavedRecipeListState extends ConsumerState<_SavedRecipeList> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final savedAsync = ref.watch(savedRecipesProvider);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return savedAsync.when(
      data: (recipes) {
        final filtered = recipes
            .where((r) => r.title.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(savedRecipesProvider),
          child: Column(
            children: [
              if (recipes.isNotEmpty)
                AdaptiveContentWidth(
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
                    AppSpacing.md,
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    0,
                  ),
                  child: SearchBar(
                    controller: _searchController,
                    hintText: t.searchForRecipe, // Task 11: Simpler hint
                    leading: const Icon(CupertinoIcons.search, size: 18),
                    onChanged: (v) => setState(() => _query = v),
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(
                      theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: filtered.isEmpty && _query.isNotEmpty
                    ? AppEmptyState(
                        icon: CupertinoIcons.search,
                        title: t.noRecipesFound,
                        message: t.tryAnotherSearchOrAddRecipe,
                      )
                    : recipes.isEmpty
                    ? CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.screenPadding,
                                ), // Task 11: Added horizontal margin
                                child: AppEmptyState(
                                  icon: CupertinoIcons.bookmark,
                                  title: t.noSavedRecipes,
                                  message: t.yourRecipesWillAppearHere,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.screenPadding,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final recipe = filtered[index];
                          return AdaptiveContentWidth(
                            maxWidth:
                                profileUsesBoundedContentForWidth(
                                  MediaQuery.sizeOf(context).width,
                                )
                                ? null
                                : double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal:
                                  SleraBreakpoints.contentSidePaddingForWidth(
                                    MediaQuery.sizeOf(context).width,
                                    compactPadding: AppSpacing.screenPadding,
                                  ),
                            ),
                            child: RecipeCard(
                              recipe: recipe,
                              onTap: () => context.push(
                                RouteNames.recipeDetailPath(recipe.id),
                              ),
                              trailing: _SavedRecipeMenuButton(recipe: recipe),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _SavedRecipeMenuButton extends ConsumerWidget {
  const _SavedRecipeMenuButton({required this.recipe});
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
        if (value == 'remove') {
          social.toggleSave(recipe.id, true);
        } else {
          social.togglePlan(recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'cooking', child: Text(t.activeCooking)),
        PopupMenuItem(value: 'asap', child: Text(t.cookAsap)),
        PopupMenuItem(value: 'planned', child: Text(t.planned)),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'remove',
          child: Text(t.remove, style: const TextStyle(color: AppColors.error)),
        ),
      ],
    );
  }
}

class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader({required this.user, required this.recipeCount});
  final AppUser user;
  final int recipeCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final statsAsync = ref.watch(userStatsProvider(user.id));

    return GlassContainer(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(url: user.avatarUrl, radius: 36),
              const SizedBox(width: AppSpacing.base),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.displayName.isEmpty
                                ? user.email
                                : user.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        UserTierBadge(tier: user.subscriptionTier, size: 18),
                      ],
                    ),
                    if (user.username.isNotEmpty) ...[
                      Text(
                        '@${user.username}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _ProfileDetails(user: user),
          const Divider(height: AppSpacing.lg),
          statsAsync.when(
            data: (stats) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(label: t.statRecipes, value: recipeCount),
                _StatItem(
                  label: t.statFollowers,
                  value: stats.followers,
                  onTap: () => context.push(
                    '/profile/followers/${user.id}?title=${t.statFollowers}',
                  ),
                ),
                _StatItem(
                  label: t.statFollowing,
                  value: stats.following,
                  onTap: () => context.push(
                    '/profile/following/${user.id}?title=${t.statFollowing}',
                  ),
                ),
              ],
            ),
            loading: () => const AppleLinearProgressIndicator(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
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
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('$value', style: AppTypography.title3Emphasized),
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

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (user.bio?.isNotEmpty == true) ...[
          Text(user.bio!, style: AppTypography.subheadline),
          const SizedBox(height: AppSpacing.md),
        ],
        if (user.location?.isNotEmpty == true ||
            user.website?.isNotEmpty == true)
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (user.location?.isNotEmpty == true)
                _InfoItem(icon: CupertinoIcons.location, text: user.location!),
              if (user.website?.isNotEmpty == true)
                InkWell(
                  onTap: () => launchUrl(
                    Uri.parse(user.website!),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: _InfoItem(
                    icon: CupertinoIcons.link,
                    text: user.website!,
                  ),
                ),
            ],
          ),
        if (user.socialLinks.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: user.socialLinks.entries.map((e) {
              return _SocialChip(type: e.key, handle: e.value);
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

class _SocialChip extends StatelessWidget {
  const _SocialChip({required this.type, required this.handle});
  final String type;
  final String handle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _getColor(context);
    final isDark = theme.brightness == Brightness.dark;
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.15 : 0.1),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.3 : 0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_getIcon(), size: 16, color: color),
            const SizedBox(width: 6),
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

  IconData _getIcon() {
    switch (type.toLowerCase()) {
      case 'instagram':
        return Icons.camera_alt;
      case 'tiktok':
        return Icons.music_note;
      case 'youtube':
        return Icons.play_circle_filled;
      case 'x':
      case 'twitter':
        return Icons.close;
      case 'threads':
        return Icons.alternate_email;
      default:
        return Icons.language;
    }
  }

  Color _getColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (type.toLowerCase()) {
      case 'instagram':
        return const Color(0xFFE1306C);
      case 'tiktok':
        return isDark ? Colors.white : Colors.black;
      case 'youtube':
        return const Color(0xFFFF0000);
      case 'x':
      case 'twitter':
        return isDark ? Colors.white : Colors.black87;
      case 'threads':
        return isDark ? Colors.white : Colors.black;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }
}
