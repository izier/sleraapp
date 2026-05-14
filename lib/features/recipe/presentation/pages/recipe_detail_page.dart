import 'package:bumbu/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../shared/utils/uri_helper.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../domain/entities/recipe.dart';
import '../providers/recipe_provider.dart';
import '../providers/recipe_translation_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';

class RecipeDetailPage extends ConsumerStatefulWidget {
  const RecipeDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _DetailTagChip extends StatelessWidget {
  const _DetailTagChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.secondary.withValues(alpha: 0.1)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PersonalizationWarning extends StatelessWidget {
  const _PersonalizationWarning({
    required this.icon,
    required this.color,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecipeDetailPageState extends ConsumerState<RecipeDetailPage> {
  var _isAddingIngredients = false;
  var _showTranslated = false;

  @override
  void initState() {
    super.initState();
    _loadRecipe();
  }

  @override
  void didUpdateWidget(covariant RecipeDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _showTranslated = false;
      _loadRecipe();
    }
  }

  void _loadRecipe() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(recipeControllerProvider.notifier).load(widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final state = ref.watch(recipeControllerProvider);
    final authState = ref.watch(authStateProvider);
    final currentUser = authState.value;
    final recipe = state.maybeWhen(
      data: (recipe) => recipe,
      orElse: () => null,
    );

    final translationState = ref.watch(recipeTranslationProvider(widget.id));
    final personalizationAsync = ref.watch(personalizationProvider);
    final authorAsync = recipe != null ? ref.watch(userProfileProvider(recipe.authorId)) : const AsyncValue.loading();
    final canEditRecipe = recipe != null && currentUser?.id == recipe.authorId;

    final personalization = personalizationAsync.asData?.value ?? UserPersonalization.empty();
    final List<String> matchedAllergens = [];
    final List<String> matchedProhibitions = [];

    if (recipe != null) {
      final haystack = '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'.toLowerCase();
      for (final allergy in personalization.allergies) {
        if (haystack.contains(allergy.toLowerCase())) {
          matchedAllergens.add(allergy);
        }
      }
      for (final prohibition in personalization.foodProhibitions) {
        if (haystack.contains(prohibition.toLowerCase())) {
          matchedProhibitions.add(prohibition);
        }
      }
    }

    return Scaffold(
      body: state.when(
        loading: () => CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: theme.scaffoldBackgroundColor,
              surfaceTintColor: theme.colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.recipe),
            ),
            SliverFillRemaining(
              child: Center(
                child: AppleLoadingOverlay(message: t.loadingRecipes),
              ),
            ),
          ],
        ),
        error: (e, _) => CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: theme.scaffoldBackgroundColor,
              surfaceTintColor: theme.colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.recipe),
            ),
            SliverFillRemaining(
              child: Center(
                child: AppStatePanel(
                  icon: CupertinoIcons.exclamationmark_triangle,
                  title: t.couldNotLoadRecipes,
                  message: e.toString(),
                ),
              ),
            ),
          ],
        ),
        data: (recipe) {
          if (recipe == null || recipe.id != widget.id) {
            return CustomScrollView(
              slivers: [
                SliverAppBar.large(
                  backgroundColor: theme.scaffoldBackgroundColor,
                  surfaceTintColor: theme.colorScheme.surface,
                  scrolledUnderElevation: 3.0,
                  title: Text(t.recipe),
                ),
                SliverFillRemaining(
                  child: Center(
                    child: AppleLoadingOverlay(message: t.loadingRecipes),
                  ),
                ),
              ],
            );
          }

          final locale = Localizations.localeOf(context).languageCode;
          final canTranslate = recipe.originalLanguage != locale;
          final displayRecipe = _showTranslated &&
                  translationState.translatedRecipe != null
              ? translationState.translatedRecipe!
              : recipe;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverAppBar.large(
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: theme.colorScheme.surface,
                scrolledUnderElevation: 3.0,
                expandedHeight: 280,
                flexibleSpace: FlexibleSpaceBar(
                  background: recipe.mainImageUrl != null || recipe.imageUrls.isNotEmpty
                      ? RecipeImage(
                          url: recipe.mainImageUrl ?? recipe.imageUrls.first,
                          borderRadius: BorderRadius.zero,
                        )
                      : null,
                ),
                title: Text(displayRecipe.title),
                actions: [
                  if (canTranslate)
                    IconButton(
                      tooltip: _showTranslated
                          ? t.showOriginalRecipe
                          : t.translateRecipe,
                      onPressed: translationState.isTranslating
                          ? null
                          : () => _toggleTranslation(recipe, locale),
                      icon: translationState.isTranslating
                          ? const AppleLoadingIndicator(
                              size: AppSpacing.lg,
                              strokeWidth: 2,
                            )
                          : Icon(
                              _showTranslated
                                  ? CupertinoIcons.textformat
                                  : CupertinoIcons.globe,
                            ),
                    ),
                  IconButton(
                    tooltip: t.addMissingToShoppingTooltip,
                    onPressed: _isAddingIngredients
                        ? null
                        : () => _addMissingIngredients(displayRecipe),
                    icon: _isAddingIngredients
                        ? const AppleLoadingIndicator(
                            size: AppSpacing.lg,
                            strokeWidth: 2,
                          )
                        : const Icon(CupertinoIcons.cart_badge_plus),
                  ),
                  if (canEditRecipe)
                    PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'edit') {
                          context.push(RouteNames.recipeEditor, extra: recipe);
                        } else if (value == 'delete') {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(t.deleteRecipe),
                              content: Text(t.deleteRecipeConfirmation),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: Text(t.cancel),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: TextButton.styleFrom(
                                    foregroundColor: theme.colorScheme.error,
                                  ),
                                  child: Text(t.delete),
                                ),
                              ],
                            ),
                          );

                          if (confirmed != true) return;
                          if (!context.mounted) return;

                          final messenger = ScaffoldMessenger.of(context);
                          final router = GoRouter.of(context);
                          await ref
                              .read(recipeControllerProvider.notifier)
                              .delete(recipe.id);
                          if (!context.mounted) return;

                          messenger.showSnackBar(
                            SnackBar(content: Text(t.recipeDeleted)),
                          );
                          router.pop();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              const Icon(CupertinoIcons.pencil, size: 20),
                              const SizedBox(width: 12),
                              Text(t.editRecipe),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.trash,
                                size: 20,
                                color: theme.colorScheme.error,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                t.deleteRecipe,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  IconButton(
                    tooltip: t.cookingMode,
                    onPressed: () => context.push(RouteNames.cooking, extra: recipe),
                    icon: const Icon(CupertinoIcons.flame),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                    vertical: AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (matchedAllergens.isNotEmpty) ...[
                        _PersonalizationWarning(
                          icon: CupertinoIcons.exclamationmark_octagon_fill,
                          color: theme.colorScheme.error,
                          message: t.containsAllergen(matchedAllergens.join(', ')),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (matchedProhibitions.isNotEmpty) ...[
                        _PersonalizationWarning(
                          icon: CupertinoIcons.info_circle_fill,
                          color: theme.colorScheme.tertiary,
                          message: t.containsProhibition(matchedProhibitions.join(', ')),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (translationState.isTranslating) ...[
                        AppleLoadingOverlay(message: t.translatingRecipe),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (recipe.sourceAuthor != null) ...[
                        Text(
                          t.byAuthor(recipe.sourceAuthor!),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ] else if (recipe.authorId != 'external_source') ...[
                        authorAsync.when(
                          data: (author) => author != null
                              ? Padding(
                                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  child: InkWell(
                                    onTap: () => context.push(RouteNames.userProfilePath(author.id)),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          UserAvatar(url: author.avatarUrl, radius: 12),
                                          const SizedBox(width: 8),
                                          Text(
                                            t.byAuthor(author.displayName),
                                            style: theme.textTheme.titleSmall?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ],
                      if (recipe.sourceUrl != null) ...[
                        InkWell(
                          onTap: () async {
                            final uri = Uri.tryParse(recipe.sourceUrl!);
                            if (uri != null && await canLaunchUrl(uri)) {
                              await launchUrl(uri);
                            }
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.link,
                                size: 14,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                UriHelper.getDomainName(recipe.sourceUrl!),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (recipe.tags.isNotEmpty) ...[
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: recipe.tags.map((tag) => _DetailTagChip(label: tag)).toList(),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Text(
                        displayRecipe.description,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppSpacing.lg),
                      Text(t.ingredients, style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final ingredient = displayRecipe.ingredients[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ListTile(
                        dense: true,
                        title: Text(ingredient.displayName),
                      ),
                    );
                  }, childCount: displayRecipe.ingredients.length),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppSpacing.xl),
                      Text(t.steps, style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final step = displayRecipe.steps[index];
                    final duration = step.duration == null
                        ? null
                        : friendlyDurationLabel(
                            t,
                            Duration(seconds: step.duration!),
                          );

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${index + 1}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  step.instruction,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                if (duration != null) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  Row(
                                    children: [
                                      Icon(
                                        CupertinoIcons.timer,
                                        size: 14,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        duration,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }, childCount: displayRecipe.steps.length),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: FloatingNavBar.totalHeight(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addMissingIngredients(Recipe recipe) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isAddingIngredients = true);

    try {
      final pantryLines = ref
          .read(pantryLinesProvider)
          .maybeWhen<List<PantryLine>>(
            data: (lines) => lines,
            orElse: () => const <PantryLine>[],
          );
      final added = await ref
          .read(shoppingListControllerProvider)
          .addMissingRecipeIngredients(
            recipeIngredients: recipe.ingredients,
            pantryLines: pantryLines,
          );
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            added == 0
                ? t.shoppingRecipeAlreadyCovered
                : t.shoppingRecipeIngredientsAdded(added),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    } finally {
      if (mounted) setState(() => _isAddingIngredients = false);
    }
  }

  Future<void> _toggleTranslation(Recipe recipe, String locale) async {
    if (_showTranslated) {
      setState(() => _showTranslated = false);
      return;
    }

    final translationController =
        ref.read(recipeTranslationProvider(widget.id).notifier);

    if (ref.read(recipeTranslationProvider(widget.id)).translatedRecipe !=
        null) {
      setState(() => _showTranslated = true);
      return;
    }

    await translationController.translate(recipe, locale);
    if (!mounted) return;

    if (ref.read(recipeTranslationProvider(widget.id)).error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.errorSomethingWentWrong),
        ),
      );
    } else {
      setState(() => _showTranslated = true);
    }
  }
}
