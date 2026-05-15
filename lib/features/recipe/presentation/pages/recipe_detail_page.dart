import 'package:bumbu/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/step.dart';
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

class _RecipeDetailPageState extends ConsumerState<RecipeDetailPage> {
  var _isAddingIngredients = false;
  var _showTranslated = false;
  final _headerController = PageController();

  @override
  void initState() {
    super.initState();
    _loadRecipe();
  }

  @override
  void dispose() {
    _headerController.dispose();
    super.dispose();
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
    final isOwner = recipe != null && currentUser?.id == recipe.authorId;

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
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(
          child: AppStatePanel(
            icon: CupertinoIcons.exclamationmark_triangle,
            title: t.couldNotLoadRecipes,
            message: e.toString(),
          ),
        ),
        data: (recipe) {
          if (recipe == null || recipe.id != widget.id) {
            return const Center(child: AppleLoadingIndicator());
          }

          final locale = Localizations.localeOf(context).languageCode;
          // Only show translation if not owner AND language differs
          final canTranslate = !isOwner && recipe.originalLanguage != locale;

          final displayRecipe = _showTranslated &&
              translationState.translatedRecipe != null
              ? translationState.translatedRecipe!
              : recipe;

          // Unique images: main image first, then others
          final allImages = <String>{
            if (recipe.mainImageUrl != null) recipe.mainImageUrl!,
            ...recipe.imageUrls,
          }.toList();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverAppBar.large(
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: theme.colorScheme.surface,
                scrolledUnderElevation: 3.0,
                expandedHeight: allImages.isNotEmpty ? 340 : 120,
                title: Text(
                  displayRecipe.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                leading: IconButton(
                  icon: const Icon(CupertinoIcons.back),
                  style: IconButton.styleFrom(
                    backgroundColor: theme.scaffoldBackgroundColor.withValues(alpha: 0.75),
                  ),
                  onPressed: () => context.pop(),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: allImages.isNotEmpty
                      ? Stack(
                    fit: StackFit.expand,
                    children: [
                      PageView.builder(
                        controller: _headerController,
                        itemCount: allImages.length,
                        itemBuilder: (context, index) {
                          return RecipeImage(
                            url: allImages[index],
                            borderRadius: BorderRadius.zero,
                            enableFullscreen: true,
                            galleryUrls: allImages,
                          );
                        },
                      ),
                      // Gradient Overlay:
                      // Wrap in IgnorePointer so it doesn't block swipe gestures for PageView
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black26,
                                  Colors.transparent,
                                  Colors.transparent,
                                  Colors.black45,
                                ],
                                stops: [0.0, 0.2, 0.7, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (allImages.length > 1)
                        Positioned(
                          bottom: 64,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: ListenableBuilder(
                              listenable: _headerController,
                              builder: (context, _) {
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(allImages.length, (i) {
                                    final isActive = (_headerController.page ?? 0).round() == i;
                                    return Container(
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isActive ? Colors.white : Colors.white54,
                                      ),
                                    );
                                  }),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  )
                      : null,
                ),
                actions: [
                  if (canTranslate)
                    _AppBarAction(
                      icon: translationState.isTranslating
                          ? const AppleLoadingIndicator(size: 20)
                          : Icon(_showTranslated ? CupertinoIcons.textformat : CupertinoIcons.globe),
                      onPressed: () => _toggleTranslation(recipe, locale),
                    ),
                  _AppBarAction(
                    icon: _isAddingIngredients
                        ? const AppleLoadingIndicator(size: 20)
                        : const Icon(CupertinoIcons.cart_badge_plus),
                    onPressed: () => _addMissingIngredients(displayRecipe),
                  ),
                  if (isOwner)
                    _AppBarAction(
                      icon: const Icon(CupertinoIcons.ellipsis_vertical),
                      onPressed: () => _showEditMenu(recipe),
                    ),
                  _AppBarAction(
                    icon: const Icon(CupertinoIcons.flame),
                    onPressed: () => context.push(RouteNames.cooking, extra: displayRecipe),
                  ),const SizedBox(width: AppSpacing.sm),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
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

                      ...[
                        Text(
                          recipe.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        )],
                      const SizedBox(height: AppSpacing.sm),

                      if (recipe.sourceAuthor != null) ...[
                        Text(
                          t.byAuthor(recipe.sourceAuthor!),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ] else if (recipe.authorId != 'external_source') ...[
                        authorAsync.when(
                          data: (author) => author != null
                              ? InkWell(
                            onTap: () => context.push(RouteNames.userProfilePath(author.id)),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                UserAvatar(url: author.avatarUrl, radius: 14),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  t.byAuthor(author.displayName),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          )
                              : const SizedBox.shrink(),
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ],

                      const SizedBox(height: AppSpacing.md),
                      if (recipe.tags.isNotEmpty) ...[
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: recipe.tags.map((tag) => _DetailTagChip(label: tag)).toList(),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      Text(displayRecipe.description, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: AppSpacing.lg),

                      const Divider(),
                      const SizedBox(height: AppSpacing.lg),
                      Text(t.ingredients, style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.md),
                      ...displayRecipe.ingredients.map((ing) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Text('• ${ing.displayName}', style: theme.textTheme.bodyMedium),
                      )),

                      const SizedBox(height: AppSpacing.xl),
                      Text(t.steps, style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final step = displayRecipe.steps[index];
                    return _StepItem(index: index, step: step);
                  }, childCount: displayRecipe.steps.length),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: FloatingNavBar.totalHeight(context)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditMenu(Recipe recipe) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(CupertinoIcons.pencil),
              title: Text(t.editRecipe),
              onTap: () {
                Navigator.pop(context);
                context.push(RouteNames.recipeEditor, extra: recipe);
              },
            ),
            ListTile(
              leading: Icon(CupertinoIcons.trash, color: theme.colorScheme.error),
              title: Text(t.deleteRecipe, style: TextStyle(color: theme.colorScheme.error)),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(t.deleteRecipe),
                    content: Text(t.deleteRecipeConfirmation),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.cancel)),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                        child: Text(t.delete),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && mounted) {
                  final navigator = Navigator.of(context);
                  final goRouter = GoRouter.of(context);
                  navigator.pop();
                  await ref.read(recipeControllerProvider.notifier).delete(recipe.id);
                  if (mounted) goRouter.pop();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addMissingIngredients(Recipe recipe) async {
    if (!mounted) return;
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
    final translationController = ref.read(recipeTranslationProvider(widget.id).notifier);
    final currentState = ref.read(recipeTranslationProvider(widget.id));
    
    if (currentState.translatedRecipe != null) {
      setState(() => _showTranslated = true);
      return;
    }

    await translationController.translate(recipe, locale);
    
    if (!mounted) return;
    
    final newState = ref.read(recipeTranslationProvider(widget.id));
    if (newState.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Translation failed: ${newState.error}')),
      );
    } else if (newState.translatedRecipe != null) {
      setState(() => _showTranslated = true);
    }
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({required this.index, required this.step});
  final int index;
  final Step step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: theme.colorScheme.primary,
            child: Text('${index + 1}', style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onPrimary)),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.instruction, style: theme.textTheme.bodyMedium),
                if (step.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: step.imageUrls.length,
                      itemBuilder: (context, i) {
                        return Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: RecipeImage(
                            url: step.imageUrls[i],
                            width: 280,
                            height: 200,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            enableFullscreen: true,
                            galleryUrls: step.imageUrls,
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (step.timers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    children: step.timers.map((seconds) {
                      return Chip(
                        avatar: const Icon(CupertinoIcons.timer, size: 14),
                        label: Text(friendlyDurationLabel(t, Duration(seconds: seconds))),
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppBarAction extends StatelessWidget {
  const _AppBarAction({required this.icon, this.onPressed});
  final Widget icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.sm),
      child: IconButton(
        icon: icon,
        style: IconButton.styleFrom(
          backgroundColor: theme.scaffoldBackgroundColor.withValues(alpha: 0.75),
        ),
        onPressed: onPressed,
      ),
    );
  }
}

class _DetailTagChip extends StatelessWidget {
  const _DetailTagChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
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
    final isError = color == theme.colorScheme.error;
    final bgColor = isError
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.tertiaryContainer;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppRadius.md),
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
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}