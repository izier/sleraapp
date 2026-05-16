import 'package:bumbu/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_state_panel.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/step.dart';
import '../providers/recipe_provider.dart';
import '../providers/recipe_translation_provider.dart';
import '../providers/recipe_adaptation_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';

class RecipeDetailPage extends ConsumerStatefulWidget {
  const RecipeDetailPage({super.key, required this.id});
  final String id;

  @override
  ConsumerState<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends ConsumerState<RecipeDetailPage> {
  var _isAddingIngredients = false;
  var _showTranslated = false;
  var _showAdapted = false;
  var _isHalalVariation = false;
  var _servingScale = 1.0;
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
      _showAdapted = false;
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
    
    final recipeAsync = ref.watch(recipeStreamProvider(widget.id));
    final authState = ref.watch(authStateProvider);
    final currentUser = authState.value;

    final translationState = ref.watch(recipeTranslationProvider(widget.id));
    final adaptationState = ref.watch(recipeAdaptationProvider(widget.id));
    final personalizationAsync = ref.watch(personalizationProvider);

    return Scaffold(
      body: recipeAsync.when(
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(
          child: AppStatePanel(
            icon: CupertinoIcons.exclamationmark_triangle,
            title: t.couldNotLoadRecipes,
            message: e.toString(),
          ),
        ),
        data: (recipe) {
          if (recipe == null) {
            return Center(
              child: AppStatePanel(
                icon: CupertinoIcons.search,
                title: t.errorSomethingWentWrong,
                message: 'Recipe not found',
              ),
            );
          }

          final isOwner = currentUser?.id == recipe.authorId;
          final authorAsync = ref.watch(userProfileProvider(recipe.authorId));
          final personalization = personalizationAsync.asData?.value ?? UserPersonalization.empty();
          
          final List<String> matchedAllergens = [];
          final List<String> matchedProhibitions = [];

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

          final locale = Localizations.localeOf(context).languageCode;
          final canTranslate = !isOwner && recipe.originalLanguage != locale;

          var activeRecipe = recipe;
          if (_showAdapted && adaptationState.adaptedRecipe != null) {
            activeRecipe = adaptationState.adaptedRecipe!;
          } else if (_showTranslated && translationState.translatedRecipe != null) {
            activeRecipe = translationState.translatedRecipe!;
          }

          final displayRecipe = activeRecipe.copyWith(
            ingredients: activeRecipe.ingredients.map((ing) {
              var name = ing.name;
              var quantity = ing.quantity * _servingScale;
              
              final qtyStr = quantity == quantity.toInt() ? quantity.toInt().toString() : quantity.toStringAsFixed(1);
              var displayName = '$qtyStr ${ing.unit} $name'.trim();

              if (_isHalalVariation) {
                final lower = name.toLowerCase();
                if (lower.contains('pork') || lower.contains('babi') || lower.contains('ham') || lower.contains('bacon')) {
                  name = 'Beef (Halal alternative)';
                  displayName = '$qtyStr ${ing.unit} $name'.trim();
                } else if (lower.contains('wine') || lower.contains('mirin') || lower.contains('alcohol') || lower.contains('arak')) {
                  name = 'Vinegar with sugar (Halal alternative)';
                  displayName = '$qtyStr ${ing.unit} $name'.trim();
                }
              }

              return Ingredient(
                id: ing.id,
                name: name,
                displayName: displayName,
                quantity: quantity,
                unit: ing.unit,
                note: ing.note,
              );
            }).toList(),
          );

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
                    icon: adaptationState.isAdapting
                        ? const AppleLoadingIndicator(size: 20)
                        : Icon(_showAdapted ? CupertinoIcons.sparkles : CupertinoIcons.sparkles),
                    onPressed: () => _showAdaptationMenu(recipe),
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
                    onPressed: () {
                      ref.read(socialActionsProvider.notifier).togglePlan(recipe.id, false, type: 'active');
                      context.push(RouteNames.cooking, extra: displayRecipe);
                    },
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

                      Text(
                        recipe.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      if (recipe.sourceAuthor != null) ...[
                        Text(
                          t.byAuthor(recipe.sourceAuthor!),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ] else if (recipe.authorId != 'external_source') ...[
                        isOwner && currentUser != null
                            ? InkWell(
                                onTap: () => context.push(RouteNames.userProfilePath(currentUser.id)),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    UserAvatar(url: currentUser.avatarUrl, radius: 14),
                                    const SizedBox(width: AppSpacing.sm),
                                    Text(
                                      t.byAuthor(currentUser.displayName.isNotEmpty ? currentUser.displayName : currentUser.username),
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : authorAsync.when(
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

                      _SocialInteractionRow(recipe: recipe),
                      const SizedBox(height: AppSpacing.lg),

                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.servings, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                                const SizedBox(height: 4),
                                PopupMenuButton<double>(
                                  initialValue: _servingScale,
                                  onSelected: (v) => setState(() => _servingScale = v),
                                  itemBuilder: (context) {
                                    // Base scale options
                                    final scales = [0.25, 0.5, 1.0, 2.0, 3.0, 4.0];
                                    // Ensure we can reach 1 serving if possible
                                    if (recipe.servings > 1 && !scales.contains(1.0 / recipe.servings)) {
                                      scales.add(1.0 / recipe.servings);
                                      scales.sort();
                                    }
                                    return scales.map((v) => PopupMenuItem(
                                            value: v,
                                            child: Text(t.servingsScaled((recipe.servings * v).round())),
                                          ))
                                      .toList();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(AppRadius.md),
                                      border: Border.all(color: theme.colorScheme.outlineVariant),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('${(recipe.servings * _servingScale).round()}'),
                                        const SizedBox(width: 8),
                                        const Icon(CupertinoIcons.chevron_down, size: 14),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (matchedProhibitions.any((p) => p.toLowerCase().contains('pork') || p.toLowerCase().contains('alcohol')))
                            FilterChip(
                              label: Text(t.makeHalal),
                              selected: _isHalalVariation,
                              onSelected: (v) => setState(() => _isHalalVariation = v),
                              avatar: const Icon(CupertinoIcons.sparkles, size: 14),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),

                      if (displayRecipe.description.isNotEmpty) ...[
                        Text(displayRecipe.description, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: AppSpacing.lg),
                      ],

                      if (displayRecipe.portionSize != null && displayRecipe.portionSize!.isNotEmpty) ...[
                        _RecipeMetricRow(
                          icon: CupertinoIcons.info_circle,
                          label: '${t.portionSize}: ${displayRecipe.portionSize}',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (displayRecipe.notes != null && displayRecipe.notes!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: theme.colorScheme.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.notes, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(displayRecipe.notes!, style: theme.textTheme.bodyMedium),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],

                      const Divider(),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(child: Text(t.ingredients, style: theme.textTheme.titleLarge)),
                          _Metric(icon: CupertinoIcons.person_2, label: friendlyServingsLabel(t, displayRecipe.servings)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ref.watch(pantryLinesProvider).when(
                            data: (pantry) {
                              final pantryNames = pantry.map((e) => e.displayName.toLowerCase()).toSet();
                              return Column(
                                children: displayRecipe.ingredients.map((ing) {
                                  final name = ing.name.toLowerCase();
                                  final isInStock = pantryNames.any((p) => p.contains(name) || name.contains(p));
                                  return _IngredientListItem(
                                    ingredient: ing,
                                    isInStock: isInStock,
                                    onTap: () => _showIngredientAlternatives(ing),
                                  );
                                }).toList(),
                              );
                            },
                            loading: () => const AppleSmallLoadingIndicator(),
                            error: (_, _) => Column(
                              children: displayRecipe.ingredients.map((ing) => _IngredientListItem(ingredient: ing)).toList(),
                            ),
                          ),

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
                if (confirmed == true && context.mounted) {
                  final navigator = Navigator.of(context);
                  final goRouter = GoRouter.of(context);
                  navigator.pop();
                  await ref.read(recipeControllerProvider.notifier).delete(recipe.id);
                  if (context.mounted) goRouter.pop();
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
        recipe: recipe,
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

  void _showAdaptationMenu(Recipe recipe) {
    if (_showAdapted) {
      setState(() => _showAdapted = false);
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text('Personalize with AI', style: Theme.of(context).textTheme.titleMedium),
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.sparkles, color: Colors.green),
              title: const Text('Make it Halal'),
              onTap: () => _adaptRecipe(recipe, 'Halal version'),
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.leaf_arrow_circlepath, color: Colors.green),
              title: const Text('Make it Vegan'),
              onTap: () => _adaptRecipe(recipe, 'Vegan version'),
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.heart_circle, color: Colors.red),
              title: const Text('Lower Calorie'),
              onTap: () => _adaptRecipe(recipe, 'Lower calorie version'),
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.money_dollar_circle, color: Colors.orange),
              title: const Text('Budget Friendly'),
              onTap: () => _adaptRecipe(recipe, 'Cheaper, budget-friendly version'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _adaptRecipe(Recipe recipe, String goal) async {
    Navigator.pop(context);
    final adaptationController = ref.read(recipeAdaptationProvider(widget.id).notifier);
    await adaptationController.adapt(recipe, goal);
    
    if (!mounted) return;
    
    final newState = ref.read(recipeAdaptationProvider(widget.id));
    if (newState.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Adaptation failed: ${newState.error}')),
      );
    } else if (newState.adaptedRecipe != null) {
      setState(() => _showAdapted = true);
    }
  }

  void _showIngredientAlternatives(Ingredient ingredient) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final alternatives = _getAlternatives(ingredient.name);

    if (alternatives.isEmpty) return;

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                '${t.alternativeIngredient}: ${ingredient.name}',
                style: theme.textTheme.titleMedium,
              ),
            ),
            const Divider(height: 1),
            ...alternatives.map((alt) => ListTile(
                  leading: const Icon(CupertinoIcons.arrow_right_arrow_left),
                  title: Text(alt),
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Switched to $alt')),
                    );
                  },
                )),
          ],
        ),
      ),
    );
  }

  List<String> _getAlternatives(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('pork') || lower.contains('babi')) {
      return ['Beef', 'Chicken', 'Tofu', 'Tempeh'];
    }
    if (lower.contains('milk') || lower.contains('susu')) {
      return ['Soy Milk', 'Oat Milk', 'Almond Milk', 'Coconut Milk'];
    }
    if (lower.contains('butter') || lower.contains('mentega')) {
      return ['Margarine', 'Olive Oil', 'Coconut Oil'];
    }
    if (lower.contains('egg') || lower.contains('telur')) {
      return ['Flax egg', 'Applesauce', 'Mashed Banana'];
    }
    return [];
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

class _IngredientListItem extends StatelessWidget {
  const _IngredientListItem({required this.ingredient, this.isInStock, this.onTap});
  final Ingredient ingredient;
  final bool? isInStock;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(
                isInStock == true ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
                size: 18,
                color: isInStock == true ? Colors.green : theme.colorScheme.outline,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ingredient.displayName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: isInStock == true ? FontWeight.w500 : null,
                      ),
                    ),
                    if (ingredient.note != null)
                      Text(
                        ingredient.note!,
                        style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              if (isInStock == true)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.inStock,
                    style: const TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeMetricRow extends StatelessWidget {
  const _RecipeMetricRow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.primary),
        const SizedBox(width: AppSpacing.sm),
        Text(label, style: theme.textTheme.labelMedium),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: theme.colorScheme.primary),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

String friendlyServingsLabel(AppLocalizations t, int servings) {
  return servings == 1 ? t.servingCountOne : t.servingCountOther(servings);
}

class _SocialInteractionRow extends ConsumerWidget {
  const _SocialInteractionRow({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    return Row(
      children: [
        _SocialButton(
          icon: recipe.isLikedByMe ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
          label: '${recipe.likesCount}',
          color: recipe.isLikedByMe ? Colors.red : null,
          onTap: () => social.toggleLike(recipe.id, recipe.isLikedByMe),
        ),
        _SocialButton(
          icon: CupertinoIcons.chat_bubble,
          label: '${recipe.commentsCount}',
          onTap: () => _showComments(context, recipe),
        ),
        _SocialButton(
          icon: recipe.isSavedByMe ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
          label: t.save,
          color: recipe.isSavedByMe ? theme.colorScheme.primary : null,
          onTap: () async {
            await social.toggleSave(recipe.id, recipe.isSavedByMe);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(recipe.isSavedByMe ? 'Removed from saved' : 'Saved to collection')),
              );
            }
          },
        ),
        _SocialButton(
          icon: recipe.isPlanned ? CupertinoIcons.calendar_badge_plus : CupertinoIcons.calendar,
          label: t.planToCook,
          color: recipe.isPlanned ? Colors.orange : null,
          onTap: () => _showPlanOptions(context, ref, t),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(CupertinoIcons.share),
          onPressed: () {
            // TODO: Share logic
          },
        ),
      ],
    );
  }

  void _showComments(BuildContext context, Recipe recipe) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text('Comments', style: Theme.of(context).textTheme.titleLarge),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: 0,
                itemBuilder: (context, index) => const ListTile(title: Text('No comments yet')),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
                left: AppSpacing.md,
                right: AppSpacing.md,
                top: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.paperplane_fill),
                    onPressed: () {
                      // TODO: Post comment
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPlanOptions(BuildContext context, WidgetRef ref, AppLocalizations t) {
    final social = ref.read(socialActionsProvider.notifier);
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(CupertinoIcons.flame, color: Colors.red),
              title: Text(t.activeCooking),
              onTap: () async {
                await social.togglePlan(recipe.id, false, type: 'cooking');
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Moved to Active Cooking')));
                }
              },
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.bolt_fill, color: Colors.orange),
              title: Text(t.cookAsap),
              onTap: () async {
                await social.togglePlan(recipe.id, false, type: 'asap');
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Marked as Cook ASAP')));
                }
              },
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.calendar),
              title: Text(t.planned),
              onTap: () async {
                await social.togglePlan(recipe.id, false, type: 'planned');
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to meal plan')));
                }
              },
            ),
            if (recipe.isPlanned)
              ListTile(
                leading: const Icon(CupertinoIcons.trash, color: Colors.grey),
                title: Text(t.remove),
                onTap: () async {
                  await social.togglePlan(recipe.id, true);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Removed from plan')));
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color ?? theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: color ?? theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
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
