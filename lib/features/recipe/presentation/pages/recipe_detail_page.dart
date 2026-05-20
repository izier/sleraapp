import 'package:bumbu/features/chat/presentation/providers/chat_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:bumbu/app/theme/tokens/app_typography.dart';
import 'package:bumbu/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:bumbu/features/auth/presentation/providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/recipe_rating.dart';
import '../../domain/entities/step.dart';
import '../providers/recipe_provider.dart';
import '../widgets/rating_list_sheet.dart';
import '../providers/recipe_translation_provider.dart';
import '../providers/recipe_adaptation_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';

import '../widgets/variation_selection_sheet.dart';
import '../widgets/variation_selector.dart';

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
          child: AppEmptyState.error(
            title: t.couldNotLoadRecipes,
            message: e.toString(),
          ),
        ),
        data: (recipe) {
          if (recipe == null) {
            return Center(
              child: AppEmptyState(
                icon: CupertinoIcons.search,
                title: t.errorSomethingWentWrong,
                message: 'Recipe not found',
              ),
            );
          }

          final isOwner = currentUser?.id == recipe.authorId;
          final authorAsync = ref.watch(userProfileProvider(recipe.authorId));
          final personalization =
              personalizationAsync.asData?.value ?? UserPersonalization.empty();

          final List<String> matchedAllergens = [];
          final List<String> matchedProhibitions = [];

          final haystack =
              '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'
                  .toLowerCase();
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
          } else if (_showTranslated &&
              translationState.translatedRecipe != null) {
            activeRecipe = translationState.translatedRecipe!;
          }

          // Item 2 Fix: Stable serving scaling
          // Calculate scale properly to avoid halving when same as original
          final displayServings = (recipe.servings * _servingScale).round();
          final effectiveScale =
              displayServings == recipe.servings ? 1.0 : _servingScale;

          final displayRecipe = activeRecipe.copyWith(
            servings: displayServings,
            ingredients: activeRecipe.ingredients.map((ing) {
              var name = ing.name;
              var quantity = ing.quantity * effectiveScale;

              final isNonNumeric =
                  ing.name.toLowerCase().contains('secukupnya') ||
                      ing.name.toLowerCase().contains('menyesuaikan') ||
                      ing.unit.toLowerCase().contains('secukupnya') ||
                      ing.unit.toLowerCase().contains('to taste');

              final qtyStr = isNonNumeric || quantity == 0
                  ? ''
                  : (quantity == quantity.toInt()
                      ? quantity.toInt().toString()
                      : quantity.toStringAsFixed(1));

              // Item 3 Fix: Ensure non-numeric units are shown
              var displayName = isNonNumeric ||
                      (quantity == 0 &&
                          ing.unit.isNotEmpty &&
                          ing.unit.toLowerCase() != 'unit')
                  ? (ing.unit.isNotEmpty && ing.unit.toLowerCase() != 'unit'
                      ? '${qtyStr.isNotEmpty ? '$qtyStr ' : ''}$name ${ing.unit}'
                      : name)
                  : '$qtyStr ${ing.unit} $name'.trim();

              if (_isHalalVariation) {
                final lower = name.toLowerCase();
                if (lower.contains('pork') ||
                    lower.contains('babi') ||
                    lower.contains('ham') ||
                    lower.contains('bacon')) {
                  name = 'Beef (Halal alternative)';
                  displayName =
                      isNonNumeric ? name : '$qtyStr ${ing.unit} $name'.trim();
                } else if (lower.contains('wine') ||
                    lower.contains('mirin') ||
                    lower.contains('alcohol') ||
                    lower.contains('arak')) {
                  name = 'Vinegar with sugar (Halal alternative)';
                  displayName =
                      isNonNumeric ? name : '$qtyStr ${ing.unit} $name'.trim();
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

          final variations = recipe.variations.values.toList();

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
                    backgroundColor:
                        theme.scaffoldBackgroundColor.withValues(alpha: 0.75),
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
                                        AppColors.overlayLight,
                                        Colors.transparent,
                                        Colors.transparent,
                                        AppColors.overlayMid,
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
                                        children: List.generate(
                                            allImages.length, (i) {
                                          final isActive =
                                              (_headerController.page ?? 0)
                                                      .round() ==
                                                  i;
                                          return Container(
                                            width: 8,
                                            height: 8,
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 4,),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isActive
                                                  ? AppColors.textOnPrimary
                                                  : AppColors.textOnPrimary
                                                      .withValues(alpha: 0.5),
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
                          : Icon(_showTranslated
                              ? CupertinoIcons.textformat
                              : CupertinoIcons.globe,),
                      onPressed: () => _toggleTranslation(recipe, locale),
                    ),
                  _AppBarAction(
                    icon: adaptationState.isAdapting
                        ? const AppleLoadingIndicator(size: 20)
                        : Icon(_showAdapted
                            ? CupertinoIcons.sparkles
                            : CupertinoIcons.sparkles,),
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
                  if (recipe.isPlanned)
                    Consumer(
                      builder: (context, ref, _) {
                        final plans =
                            ref.watch(cookingPlansProvider).asData?.value ?? [];
                        final plan = plans.cast<PlannedRecipe?>().firstWhere(
                            (p) => p?.recipe.id == recipe.id,
                            orElse: () => null,);
                        if (plan?.type == 'cooking') {
                          return _AppBarAction(
                            icon: const Icon(CupertinoIcons.play_circle_fill,
                                color: AppColors.secondary,),
                            onPressed: () {
                              ref
                                  .read(cookingProvider.notifier)
                                  .startCooking(displayRecipe);
                              context.push(RouteNames.cooking,
                                  extra: displayRecipe,);
                            },
                          );
                        }
                        return _AppBarAction(
                          icon: const Icon(CupertinoIcons.flame),
                          onPressed: () {
                            ref
                                .read(socialActionsProvider.notifier)
                                .togglePlan(recipe.id, false, type: 'cooking');
                            ref
                                .read(cookingProvider.notifier)
                                .startCooking(displayRecipe);
                            context.push(RouteNames.cooking,
                                extra: displayRecipe,);
                          },
                        );
                      },
                    )
                  else
                    _AppBarAction(
                      icon: const Icon(CupertinoIcons.flame),
                      onPressed: () {
                        ref
                            .read(socialActionsProvider.notifier)
                            .togglePlan(recipe.id, false, type: 'cooking');
                        ref
                            .read(cookingProvider.notifier)
                            .startCooking(displayRecipe);
                        context.push(RouteNames.cooking, extra: displayRecipe);
                      },
                    ),
                  const SizedBox(width: AppSpacing.md),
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
                          message:
                              t.containsAllergen(matchedAllergens.join(', ')),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (matchedProhibitions.isNotEmpty) ...[
                        _PersonalizationWarning(
                          icon: CupertinoIcons.info_circle_fill,
                          color: theme.colorScheme.tertiary,
                          message: t.containsProhibition(
                              matchedProhibitions.join(', '),),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayRecipe.title,
                                  style: AppTypography.title2Emphasized,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                if (recipe.sourceAuthor != null) ...[
                                  Text(
                                    t.byAuthor(recipe.sourceAuthor!),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ] else if (recipe.authorId !=
                                    'external_source') ...[
                                  isOwner && currentUser != null
                                      ? InkWell(
                                          onTap: () => context.push(
                                              RouteNames.userProfilePath(
                                                  currentUser.id,),),
                                          borderRadius: BorderRadius.circular(
                                              AppRadius.sm,),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              UserAvatar(
                                                  url: currentUser.avatarUrl,
                                                  radius: 14,),
                                              const SizedBox(
                                                  width: AppSpacing.sm,),
                                              Text(
                                                t.byAuthor(currentUser
                                                        .displayName.isNotEmpty
                                                    ? currentUser.displayName
                                                    : currentUser.username,),
                                                style: theme
                                                    .textTheme.titleSmall
                                                    ?.copyWith(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : authorAsync.when(
                                          data: (author) => author != null
                                              ? InkWell(
                                                  onTap: () => context.push(
                                                      RouteNames
                                                          .userProfilePath(
                                                              author.id,),),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          AppRadius.sm,),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      UserAvatar(
                                                          url: author.avatarUrl,
                                                          radius: 14,),
                                                      const SizedBox(
                                                          width: AppSpacing.sm,),
                                                      Text(
                                                        t.byAuthor(
                                                            author.displayName,),
                                                        style: theme.textTheme
                                                            .titleSmall
                                                            ?.copyWith(
                                                          color: theme
                                                              .colorScheme
                                                              .primary,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              : const SizedBox.shrink(),
                                          loading: () =>
                                              const SizedBox.shrink(),
                                          error: (_, __) =>
                                              const SizedBox.shrink(),
                                        ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('recipe_ratings')
                                .where('recipeId', isEqualTo: recipe.id)
                                .snapshots(),
                            builder: (context, snapshot) {
                              final docs = snapshot.data?.docs ?? [];
                              final count = docs.length;
                              final total = docs.fold<double>(
                                  0,
                                  (double sum, doc) =>
                                      sum + (doc.data()['rating'] ?? 0.0),);
                              final avg = count > 0 ? total / count : 0.0;

                              return InkWell(
                                onTap: () =>
                                    RatingListSheet.show(context, recipe.id),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.md),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          count > 0
                                              ? CupertinoIcons.star_fill
                                              : CupertinoIcons.star,
                                          color: count > 0
                                              ? AppColors.star
                                              : theme.colorScheme.outline,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          avg > 0
                                              ? avg.toStringAsFixed(1)
                                              : '—',
                                          style: AppTypography.title3Emphasized
                                              .copyWith(
                                            color: count > 0
                                                ? theme.colorScheme.onSurface
                                                : theme.colorScheme.outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '$count ${count == 1 ? 'review' : 'reviews'}',
                                      style: AppTypography.caption1.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (displayRecipe.tags.isNotEmpty) ...[
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: displayRecipe.tags
                              .map((tag) => _DetailTagChip(
                                  label: TagTranslator.translate(tag, locale),),)
                              .toList(),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (recipe.sourceUrl != null &&
                          recipe.sourceUrl!.isNotEmpty) ...[
                        TextButton.icon(
                          onPressed: () =>
                              launchUrl(Uri.parse(recipe.sourceUrl!)),
                          icon: const Icon(CupertinoIcons.link, size: 14),
                          label: Text(t.viewOriginalOn(
                              _getSourceName(recipe.sourceUrl!),),),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      _SocialInteractionRow(recipe: recipe),
                      const SizedBox(height: AppSpacing.md),
                      _CookRatingsSection(recipeId: recipe.id),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        t.variations,
                        style: AppTypography.title3Emphasized,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (variations.isNotEmpty)
                        VariationSelector(
                          activeTitle: _showAdapted &&
                                  adaptationState.adaptedRecipe != null
                              ? adaptationState.adaptedRecipe!.title
                              : 'Original: ${recipe.title}',
                          onTap: () {
                            VariationSelectionSheet.show(
                              context: context,
                              originalRecipe: recipe,
                              variations: variations,
                              onSelected: (v) {
                                setState(() {
                                  if (v == null) {
                                    _showAdapted = false;
                                  } else {
                                    _showAdapted = true;
                                  }
                                });
                              },
                              onGenerate: (goal) {
                                Navigator.pop(context); // Close the sheet
                                _adaptRecipe(recipe, goal);
                              },
                            );
                          },
                        )
                      else
                        InkWell(
                          onTap: () => _showAdaptationMenu(recipe),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                  style: BorderStyle.solid,),
                            ),
                            child: Row(
                              children: [
                                Icon(CupertinoIcons.sparkles,
                                    color: theme.colorScheme.primary, size: 20,),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'No variations yet',
                                        style: AppTypography.labelLarge,
                                      ),
                                      Text(
                                        'Use AI to create a personalized version of this recipe!',
                                        style: AppTypography.footnote.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(CupertinoIcons.add_circled,
                                    color: theme.colorScheme.primary,),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.servings,
                                    style: AppTypography.caption1.copyWith(
                                        color: theme
                                            .colorScheme.onSurfaceVariant,),),
                                const SizedBox(height: 4),
                                PopupMenuButton<double>(
                                  initialValue: _servingScale,
                                  onSelected: (v) {
                                    if (v == -1) {
                                      _showCustomServingsDialog(
                                          recipe.servings,);
                                    } else {
                                      setState(() => _servingScale = v);
                                    }
                                  },
                                  itemBuilder: (context) {
                                    final scales = [
                                      0.25,
                                      0.5,
                                      1.0,
                                      2.0,
                                      3.0,
                                      4.0,
                                    ];
                                    final List<PopupMenuEntry<double>> items =
                                        [];

                                    final seenServings = <int>{};
                                    for (final s in scales) {
                                      final count =
                                          (recipe.servings * s).round();
                                      if (count < 1) continue;
                                      if (seenServings.contains(count)) {
                                        continue;
                                      }
                                      seenServings.add(count);
                                      items.add(PopupMenuItem(
                                        value: s,
                                        child: Text(
                                            friendlyServingsLabel(t, count),),
                                      ),);
                                    }

                                    items.add(const PopupMenuDivider());
                                    items.add(PopupMenuItem(
                                      value: -1,
                                      child: Text(t.customServings),
                                    ),);

                                    return items;
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8,),
                                    decoration: BoxDecoration(
                                      color: theme
                                          .colorScheme.surfaceContainerHighest
                                          .withValues(alpha: 0.3),
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.md),
                                      border: Border.all(
                                          color:
                                              theme.colorScheme.outlineVariant,),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('${displayRecipe.servings}'),
                                        const SizedBox(width: 8),
                                        const Icon(CupertinoIcons.chevron_down,
                                            size: 14,),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (matchedProhibitions.any((p) =>
                              p.toLowerCase().contains('pork') ||
                              p.toLowerCase().contains('alcohol'),))
                            FilterChip(
                              label: Text(t.halalVersion),
                              selected: _isHalalVariation,
                              onSelected: (v) =>
                                  setState(() => _isHalalVariation = v),
                              avatar:
                                  const Icon(CupertinoIcons.sparkles, size: 14),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (displayRecipe.description.isNotEmpty) ...[
                        _CollapsableDescription(
                            description: displayRecipe.description,),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (displayRecipe.portionSize != null &&
                          displayRecipe.portionSize!.isNotEmpty) ...[
                        _RecipeMetricRow(
                          icon: CupertinoIcons.info_circle,
                          label:
                              '${t.portionSize}: ${displayRecipe.portionSize}',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (displayRecipe.notes != null &&
                          displayRecipe.notes!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(
                                color: theme.colorScheme.outlineVariant,),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.notes, style: AppTypography.headline),
                              const SizedBox(height: 4),
                              Text(displayRecipe.notes!,
                                  style: AppTypography.subheadline,),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      const Divider(),
                      const SizedBox(height: AppSpacing.md),
                      Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: true,
                          tilePadding: EdgeInsets.zero,
                          title: Row(
                            children: [
                              Text(t.ingredients,
                                  style: AppTypography.title3Emphasized,),
                              const SizedBox(width: AppSpacing.sm),
                              Icon(CupertinoIcons.chevron_up_chevron_down,
                                  size: 16,
                                  color: theme.colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.5),),
                            ],
                          ),
                          trailing: _Metric(
                              icon: CupertinoIcons.person_2,
                              label: friendlyServingsLabel(
                                  t, displayRecipe.servings,),),
                          children: [
                            ref.watch(pantryLinesProvider).when(
                                  data: (pantry) {
                                    final Map<String,
                                            ({String status, String label})>
                                        statusMap = {};
                                    for (final line in pantry) {
                                      final name =
                                          line.displayName.toLowerCase();
                                      final conf = line.effectiveConfidence;

                                      String status = 'empty';
                                      String label = t.pantryStatusOut;

                                      if (conf >= 0.5) {
                                        status = 'in_stock';
                                        label = t.inStock;
                                      } else if (conf > 0) {
                                        status = 'unsure';
                                        label = t.pantryStatusUnsure;
                                      }

                                      statusMap[name] =
                                          (status: status, label: label);
                                    }

                                    return Column(
                                      children:
                                          displayRecipe.ingredients.map((ing) {
                                        final name = ing.name.toLowerCase();

                                        String? itemStatus;
                                        String? statusLabel;

                                        for (final entry in statusMap.entries) {
                                          if (entry.key.contains(name) ||
                                              name.contains(entry.key)) {
                                            // Prefer better status if multiple matches
                                            if (itemStatus == null ||
                                                (entry.value.status ==
                                                    'in_stock') ||
                                                (entry.value.status ==
                                                        'unsure' &&
                                                    itemStatus == 'empty')) {
                                              itemStatus = entry.value.status;
                                              statusLabel = entry.value.label;
                                            }
                                          }
                                        }

                                        return _IngredientListItem(
                                          ingredient: ing,
                                          status: itemStatus,
                                          statusLabel: statusLabel,
                                          onTap: () =>
                                              _showIngredientAlternatives(ing),
                                        );
                                      }).toList(),
                                    );
                                  },
                                  loading: () =>
                                      const AppleSmallLoadingIndicator(),
                                  error: (_, __) => Column(
                                    children: displayRecipe.ingredients
                                        .map((ing) => _IngredientListItem(
                                            ingredient: ing,),)
                                        .toList(),
                                  ),
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(t.steps, style: AppTypography.title3Emphasized),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final step = displayRecipe.steps[index];
                    return _StepItem(index: index, step: step);
                  }, childCount: displayRecipe.steps.length,),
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

  String _getSourceName(String url) {
    try {
      final uri = Uri.parse(url);
      final host = uri.host.toLowerCase();
      if (host.contains('youtube.com') || host.contains('youtu.be')) {
        return 'YouTube';
      }
      if (host.contains('tiktok.com')) return 'TikTok';
      if (host.contains('instagram.com')) return 'Instagram';
      if (host.contains('cookpad.com')) return 'Cookpad';
      return host.replaceFirst('www.', '');
    } catch (_) {
      return 'Source';
    }
  }

  void _showCustomServingsDialog(int originalServings) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.customServings, style: AppTypography.title3Emphasized),
        backgroundColor: theme.colorScheme.surface,
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            hintText: t.enterServings,
            hintStyle: AppTypography.subheadline
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.cancel,
                style: AppTypography.buttonMedium
                    .copyWith(color: theme.colorScheme.primary),),
          ),
          TextButton(
            onPressed: () {
              final val = double.tryParse(controller.text);
              if (val != null && val > 0) {
                setState(() => _servingScale = val / originalServings);
              }
              Navigator.pop(context);
            },
            child: Text(t.save,
                style: AppTypography.buttonMedium
                    .copyWith(color: theme.colorScheme.primary),),
          ),
        ],
      ),
    );
  }

  void _showEditMenu(Recipe recipe) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    AppBottomSheet.show(
      context: context,
      title: t.menu,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(CupertinoIcons.pencil),
            title: Text(t.editRecipe, style: AppTypography.headline),
            onTap: () {
              Navigator.pop(context);
              context.push(RouteNames.recipeEditor, extra: recipe);
            },
          ),
          ListTile(
            leading: Icon(CupertinoIcons.trash, color: theme.colorScheme.error),
            title: Text(t.deleteRecipe,
                style: AppTypography.headline
                    .copyWith(color: theme.colorScheme.error),),
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(t.deleteRecipe,
                      style: AppTypography.title3Emphasized,),
                  backgroundColor: theme.colorScheme.surface,
                  content: Text(t.deleteRecipeConfirmation,
                      style: AppTypography.subheadline,),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(t.cancel,
                          style: AppTypography.buttonMedium
                              .copyWith(color: theme.colorScheme.primary),),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(t.delete,
                          style: AppTypography.buttonMedium
                              .copyWith(color: theme.colorScheme.error),),
                    ),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                final goRouter = GoRouter.of(context);
                Navigator.of(context).pop();
                await ref
                    .read(recipeControllerProvider.notifier)
                    .delete(recipe.id);
                if (context.mounted) goRouter.pop();
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _addMissingIngredients(Recipe recipe) async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isAddingIngredients = true);

    try {
      final pantryLines =
          ref.read(pantryLinesProvider).maybeWhen<List<PantryLine>>(
                data: (lines) => lines,
                orElse: () => const <PantryLine>[],
              );
      final added = await ref
          .read(shoppingListControllerProvider)
          .addMissingRecipeIngredients(
            recipe: recipe,
            pantryLines: pantryLines,
            scale: _servingScale,
          );
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            added == 0
                ? t.shoppingRecipeAlreadyCovered
                : t.shoppingRecipeIngredientsAdded(added),
          ),
          action: SnackBarAction(
            label: t.tapToView,
            onPressed: () => context.go('${RouteNames.kitchen}?tab=shopping'),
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

    VariationSelectionSheet.show(
      context: context,
      originalRecipe: recipe,
      variations: recipe.variations.values.toList(),
      onSelected: (v) {
        setState(() {
          if (v == null) {
            _showAdapted = false;
          } else {
            _showAdapted = true;
          }
        });
      },
      onGenerate: (goal) {
        Navigator.pop(context); // Close the sheet
        _adaptRecipe(recipe, goal);
      },
    );
  }

  Future<void> _adaptRecipe(Recipe recipe, String goal) async {
    // Check for existing variations first
    final lowerGoal = goal.toLowerCase();
    String normalizedKey = goal;
    if (lowerGoal.contains('halal')) {
      normalizedKey = 'halal';
    } else if (lowerGoal.contains('vegan')) {
      normalizedKey = 'vegan';
    } else if (lowerGoal.contains('calorie') || lowerGoal.contains('low cal')) {
      normalizedKey = 'low_cal';
    } else if (lowerGoal.contains('budget') || lowerGoal.contains('cheap')) {
      normalizedKey = 'budget';
    }

    if (recipe.variations.containsKey(normalizedKey)) {
      setState(() => _showAdapted = true);
      // We need to manually set the adapted recipe in the provider state or just use the local recipe
      // Actually, adaptationState.adaptedRecipe is what determines display.
      // So we should call adapt anyway, it will handle the cache check.
    }

    final adaptationController =
        ref.read(recipeAdaptationProvider(widget.id).notifier);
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
    final alternatives = _getAlternatives(ingredient.name);

    if (alternatives.isEmpty) return;

    AppBottomSheet.show(
      context: context,
      title: ingredient.name,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...alternatives.map((alt) => ListTile(
                leading: const Icon(CupertinoIcons.arrow_right_arrow_left),
                title: Text(alt, style: AppTypography.labelMedium),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Switched to $alt')),
                  );
                },
              ),),
        ],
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
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: theme.colorScheme.primary,
            child: Text('${index + 1}',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onPrimary),),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.instruction, style: AppTypography.subheadline),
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
                        label: Text(friendlyDurationLabel(
                            t, Duration(seconds: seconds),),),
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
          backgroundColor:
              theme.scaffoldBackgroundColor.withValues(alpha: 0.75),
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
      label: Text(label, style: AppTypography.caption2Emphasized),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _IngredientListItem extends StatelessWidget {
  const _IngredientListItem(
      {required this.ingredient, this.status, this.statusLabel, this.onTap,});
  final Ingredient ingredient;
  final String? status;
  final String? statusLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = status == 'in_stock'
        ? AppColors.success
        : (status == 'unsure' ? Colors.orange : theme.colorScheme.outline);

    final icon = status == 'in_stock'
        ? CupertinoIcons.checkmark_circle_fill
        : (status == 'unsure'
            ? CupertinoIcons.question_circle
            : CupertinoIcons.circle);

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
                icon,
                size: 18,
                color: color,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ingredient.displayName,
                      style: AppTypography.subheadline.copyWith(
                        fontWeight:
                            status == 'in_stock' ? FontWeight.w600 : null,
                      ),
                    ),
                    if (ingredient.note != null)
                      Text(
                        ingredient.note!,
                        style: AppTypography.labelSmall.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,),
                      ),
                  ],
                ),
              ),
              if (statusLabel != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    statusLabel!,
                    style:
                        AppTypography.caption2Emphasized.copyWith(color: color),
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
        Text(label, style: AppTypography.subheadline),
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

String friendlyDurationLabel(AppLocalizations t, Duration duration) {
  if (duration.inSeconds < 60) {
    return duration.inSeconds == 1
        ? t.secondCountOne
        : t.secondCountOther(duration.inSeconds);
  } else if (duration.inMinutes < 60) {
    return duration.inMinutes == 1
        ? t.minuteCountOne
        : t.minuteCountOther(duration.inMinutes);
  } else {
    return duration.inHours == 1
        ? t.hourCountOne
        : t.hourCountOther(duration.inHours);
  }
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
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        _SocialButton(
          icon: recipe.isLikedByMe
              ? CupertinoIcons.heart_fill
              : CupertinoIcons.heart,
          label: '${recipe.likesCount}',
          color: recipe.isLikedByMe ? AppColors.error : null,
          onTap: () => social.toggleLike(recipe.id, recipe.isLikedByMe),
        ),
        _SocialButton(
          icon: CupertinoIcons.chat_bubble,
          label: '${recipe.commentsCount}',
          onTap: () => _showComments(context, recipe),
        ),
        _SocialButton(
          icon: recipe.isSavedByMe
              ? CupertinoIcons.bookmark_fill
              : CupertinoIcons.bookmark,
          label: '',
          color: recipe.isSavedByMe ? theme.colorScheme.primary : null,
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            final wasSaved = recipe.isSavedByMe;
            await social.toggleSave(recipe.id, wasSaved);
            if (context.mounted) {
              messenger.showSnackBar(
                SnackBar(
                  content:
                      Text(wasSaved ? t.removedFromSaved : t.savedToCollection),
                  action: wasSaved
                      ? null
                      : SnackBarAction(
                          label: t.tapToView,
                          onPressed: () => context.go(RouteNames.profile),
                        ),
                ),
              );
            }
          },
        ),
        _SocialButton(
          icon: recipe.isPlanned
              ? CupertinoIcons.calendar_badge_plus
              : CupertinoIcons.calendar,
          label: '',
          color: recipe.isPlanned ? AppColors.secondary : null,
          onTap: () => _showPlanOptions(context, ref, t),
        ),
        IconButton(
          icon: const Icon(CupertinoIcons.share, size: 20),
          onPressed: () => _shareRecipe(context, ref),
        ),
      ],
    );
  }

  void _shareRecipe(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    AppBottomSheet.show(
      context: context,
      title: t.share,
      scrollable: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Icon(CupertinoIcons.chat_bubble_2,
                  color: theme.colorScheme.primary,),
            ),
            title: Text(t.chatShareToBumbu, style: AppTypography.labelMedium),
            onTap: () {
              Navigator.pop(context);
              _showChatSelectionSheet(context, ref);
            },
          ),
          ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  theme.colorScheme.secondary.withValues(alpha: 0.1),
              child: Icon(CupertinoIcons.share,
                  color: theme.colorScheme.secondary,),
            ),
            title: Text(t.chatShareToOther, style: AppTypography.labelMedium),
            onTap: () {
              Navigator.pop(context);
              Share.share(
                'Check out this recipe on Bumbu: ${recipe.title}\n\nDownload Bumbu to see more!',
                subject: recipe.title,
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  void _showChatSelectionSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.read(authStateProvider).value;

    AppBottomSheet.show(
      context: context,
      title: t.chatSendTo,
      child: roomsAsync.when(
        data: (rooms) => Column(
          children: rooms.map((room) {
            final otherParticipantId = room.participantIds.firstWhere(
              (id) => id != currentUser?.id,
              orElse: () => '',
            );
            final otherParticipantName =
                room.participantNames[otherParticipantId] ?? 'Unknown';

            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const UserAvatar(
                  radius: 20, url: null,), // Could fetch avatar if needed
              title:
                  Text(otherParticipantName, style: AppTypography.labelMedium),
              trailing: const Icon(CupertinoIcons.paperplane, size: 18),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(chatControllerProvider).sendMessage(
                      roomId: room.id,
                      text: 'Check out this recipe: ${recipe.title}',
                      type: 'recipe',
                      recipeId: recipe.id,
                      recipeTitle: recipe.title,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.chatSharedToChat)),
                  );
                }
              },
            );
          }).toList(),
        ),
        loading: () => const AppleLoadingIndicator(),
        error: (e, _) => Text(e.toString()),
      ),
    );
  }

  void _showComments(BuildContext context, Recipe recipe) {
    AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.comments,
      useNavbarPadding:
          false, // Recipe Detail usually doesn't have floating navbar
      child: _CommentSheetBody(recipe: recipe),
    );
  }

  void _showPlanOptions(
      BuildContext context, WidgetRef ref, AppLocalizations t,) {
    final social = ref.read(socialActionsProvider.notifier);
    final router = GoRouter.of(context);

    AppBottomSheet.show(
      context: context,
      title: t.planToCook,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(CupertinoIcons.flame, color: AppColors.error),
            title: Text(t.activeCooking, style: AppTypography.labelMedium),
            onTap: () async {
              ref.read(cookingProvider.notifier).startCooking(recipe);
              await social.togglePlan(recipe.id, false, type: 'cooking');
              if (context.mounted) {
                Navigator.pop(context);
                router.push(RouteNames.cooking, extra: recipe);
              }
            },
          ),
          ListTile(
            leading: const Icon(CupertinoIcons.bolt_fill,
                color: AppColors.secondary,),
            title: Text(t.cookAsap, style: AppTypography.labelMedium),
            onTap: () async {
              await social.togglePlan(recipe.id, false, type: 'asap');
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t.markedAsCookAsap),
                    action: SnackBarAction(
                      label: t.tapToView,
                      onPressed: () => router.go(RouteNames.activity),
                    ),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(CupertinoIcons.calendar),
            title: Text(t.planned, style: AppTypography.labelMedium),
            onTap: () async {
              await social.togglePlan(recipe.id, false, type: 'planned');
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t.addedToMealPlan),
                    action: SnackBarAction(
                      label: t.tapToView,
                      onPressed: () => router.go(RouteNames.activity),
                    ),
                  ),
                );
              }
            },
          ),
          if (recipe.isPlanned)
            ListTile(
              leading: const Icon(CupertinoIcons.trash,
                  color: AppColors.aiProcessing,),
              title: Text(t.remove,
                  style: AppTypography.labelMedium
                      .copyWith(color: AppColors.aiProcessing),),
              onTap: () async {
                await social.togglePlan(recipe.id, true);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(t.removedFromPlan)));
                }
              },
            ),
        ],
      ),
    );
  }
}

class _CommentSheetBody extends StatefulWidget {
  const _CommentSheetBody({required this.recipe});
  final Recipe recipe;

  @override
  State<_CommentSheetBody> createState() => _CommentSheetBodyState();
}

class _CommentSheetBodyState extends State<_CommentSheetBody> {
  final _controller = TextEditingController();
  String? replyingToId;
  String? replyingToName;
  String? replyingToUserId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Consumer(
      builder: (context, ref, _) {
        final commentsAsync =
            ref.watch(recipeCommentsProvider(widget.recipe.id));

        return Column(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.5,
              child: commentsAsync.when(
                data: (comments) => comments.isEmpty
                    ? const Center(
                        child: AppEmptyState(
                          icon: CupertinoIcons.chat_bubble,
                          title: 'No comments yet',
                          message: 'Start the conversation about this recipe!',
                          compact: true,
                        ),
                      )
                    : ListView.builder(
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final c = comments[index];
                          return _CommentItem(
                            comment: c,
                            recipeId: widget.recipe.id,
                            onReply: (id, name, userId) {
                              setState(() {
                                replyingToId = id;
                                replyingToName = name;
                                replyingToUserId = userId;
                              });
                            },
                          );
                        },
                      ),
                loading: () => const Center(child: AppleLoadingIndicator()),
                error: (e, _) => Center(
                    child:
                        Text(e.toString(), style: AppTypography.subheadline),),
              ),
            ),
            if (replyingToName != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.xs,),
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
                child: Row(
                  children: [
                    Expanded(
                        child: Text('Replying to ${replyingToName!}',
                            style: AppTypography.footnote,),),
                    IconButton(
                      icon: const Icon(CupertinoIcons.xmark_circle_fill,
                          size: 16,),
                      onPressed: () => setState(() {
                        replyingToId = null;
                        replyingToName = null;
                        replyingToUserId = null;
                      }),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: AppTypography.subheadline,
                      decoration: InputDecoration(
                        hintText: t.addAComment,
                        hintStyle: AppTypography.subheadline.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    icon: const Icon(CupertinoIcons.paperplane_fill),
                    onPressed: () async {
                      if (_controller.text.isNotEmpty) {
                        var text = _controller.text;
                        if (replyingToUserId != null) {
                          text = '@$replyingToName $text';
                        }
                        final pId = replyingToId;
                        _controller.clear();
                        setState(() {
                          replyingToId = null;
                          replyingToName = null;
                          replyingToUserId = null;
                        });
                        await ref
                            .read(socialActionsProvider.notifier)
                            .postComment(
                              widget.recipe.id,
                              text,
                              parentId: pId,
                            );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CommentItem extends ConsumerStatefulWidget {
  const _CommentItem({
    required this.comment,
    required this.recipeId,
    required this.onReply,
  });

  final RecipeComment comment;
  final String recipeId;
  final void Function(String id, String name, String userId) onReply;

  @override
  ConsumerState<_CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends ConsumerState<_CommentItem> {
  bool _showReplies = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final profileAsync = ref.watch(userProfileProvider(widget.comment.userId));

    final repliesAsync = _showReplies
        ? ref.watch(commentRepliesProvider(
            (recipeId: widget.recipeId, commentId: widget.comment.id),),)
        : const AsyncValue<List<RecipeComment>>.data([]);

    final isReply = widget.comment.parentId != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.sm,),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  context
                      .push(RouteNames.userProfilePath(widget.comment.userId));
                },
                child: UserAvatar(
                  url:
                      profileAsync.value?.avatarUrl ?? widget.comment.avatarUrl,
                  radius: isReply ? 14 : 18,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () {
                            Navigator.pop(context);
                            context.push(RouteNames.userProfilePath(
                                widget.comment.userId,),);
                          },
                          child: Text(
                            profileAsync.value != null
                                ? '@${profileAsync.value!.username}'
                                : (widget.comment.username.isNotEmpty
                                    ? '@${widget.comment.username}'
                                    : widget.comment.displayName),
                            style: AppTypography.labelLarge.copyWith(
                              color: theme.colorScheme.primary,
                              fontSize: isReply ? 12 : 14,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatCommentTime(widget.comment.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.comment.text,
                      style: AppTypography.subheadline.copyWith(
                        fontSize: isReply ? 13 : 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _CommentActionButton(
                          icon: widget.comment.isLikedByMe
                              ? CupertinoIcons.heart_fill
                              : CupertinoIcons.heart,
                          label: widget.comment.likesCount > 0
                              ? '${widget.comment.likesCount}'
                              : t.likes,
                          color: widget.comment.isLikedByMe
                              ? AppColors.error
                              : null,
                          onTap: () => social.toggleCommentLike(
                            widget.recipeId,
                            widget.comment.id,
                            widget.comment.isLikedByMe,
                            parentId: widget.comment.parentId,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        _CommentActionButton(
                          icon: CupertinoIcons.reply,
                          label: 'Reply',
                          onTap: () => widget.onReply(
                            widget.comment.parentId ?? widget.comment.id,
                            widget.comment.displayName,
                            widget.comment.userId,
                          ),
                        ),
                      ],
                    ),
                    if (widget.comment.replyCount > 0 && !isReply)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: InkWell(
                          onTap: () =>
                              setState(() => _showReplies = !_showReplies),
                          child: Row(
                            children: [
                              Container(
                                  width: 24,
                                  height: 1,
                                  color: theme.colorScheme.outlineVariant,),
                              const SizedBox(width: 8),
                              Text(
                                _showReplies
                                    ? 'Hide replies'
                                    : 'View ${widget.comment.replyCount} ${widget.comment.replyCount == 1 ? 'reply' : 'replies'}',
                                style: AppTypography.labelSmall
                                    .copyWith(color: theme.colorScheme.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_showReplies && !isReply)
          repliesAsync.when(
            data: (replies) => Padding(
              padding: const EdgeInsets.only(left: 32),
              child: Stack(
                children: [
                  Positioned(
                    left: 18,
                    top: 0,
                    bottom: 0,
                    child: Container(
                        width: 1, color: theme.colorScheme.outlineVariant,),
                  ),
                  Column(
                    children: replies
                        .map((r) => _CommentItem(
                              comment: r,
                              recipeId: widget.recipeId,
                              onReply: widget.onReply,
                            ),)
                        .toList(),
                  ),
                ],
              ),
            ),
            loading: () => const Padding(
              padding: EdgeInsets.only(left: 56, bottom: 8),
              child: AppleSmallLoadingIndicator(),
            ),
            error: (_, __) => const SizedBox.shrink(),
          ),
      ],
    );
  }

  String _formatCommentTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inSeconds < 30) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${time.day}/${time.month}/${time.year.toString().substring(2)}';
  }
}

class _CommentActionButton extends StatelessWidget {
  const _CommentActionButton({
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 14, color: color ?? theme.colorScheme.onSurfaceVariant,),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color ?? theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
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
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm, vertical: AppSpacing.xs,),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 20, color: color ?? theme.colorScheme.onSurfaceVariant,),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: color ?? theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CollapsableDescription extends StatefulWidget {
  const _CollapsableDescription({required this.description});
  final String description;

  @override
  State<_CollapsableDescription> createState() =>
      _CollapsableDescriptionState();
}

class _CollapsableDescriptionState extends State<_CollapsableDescription> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () => setState(() => _isExpanded = !_isExpanded),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  widget.description,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                  maxLines: _isExpanded ? null : 3,
                  overflow: _isExpanded ? null : TextOverflow.ellipsis,
                ),
              ),
              Icon(
                _isExpanded
                    ? CupertinoIcons.chevron_up
                    : CupertinoIcons.chevron_down,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CookRatingsSection extends ConsumerWidget {
  const _CookRatingsSection({required this.recipeId});
  final String recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('recipe_ratings')
          .where('recipeId', isEqualTo: recipeId)
          .orderBy('createdAt', descending: true)
          .limit(3)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data!.docs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cook Ratings', // Might need localization key
                  style: AppTypography.headline.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                TextButton(
                  onPressed: () => RatingListSheet.show(context, recipeId),
                  child:
                      const Text('View All', style: AppTypography.buttonMedium),
                ),
              ],
            ),
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final rating =
                      RecipeRating.fromMap(docs[index].id, docs[index].data());
                  return _CookRatingCard(rating: rating);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Divider(),
            const SizedBox(height: AppSpacing.lg),
          ],
        );
      },
    );
  }
}

class _CookRatingCard extends ConsumerWidget {
  const _CookRatingCard({required this.rating});
  final RecipeRating rating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profileAsync = ref.watch(userProfileProvider(rating.userId));

    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(
                url: profileAsync.value?.avatarUrl ?? rating.avatarUrl,
                radius: 10,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  profileAsync.value?.username != null
                      ? profileAsync.value!.username
                      : rating.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnoteEmphasized,
                ),
              ),
              Row(
                children: List.generate(5, (i) {
                  return Icon(
                    i < rating.rating
                        ? CupertinoIcons.star_fill
                        : CupertinoIcons.star,
                    size: 10,
                    color: i < rating.rating
                        ? AppColors.star
                        : theme.colorScheme.outline,
                  );
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (rating.comment.isNotEmpty)
                    Text(
                      rating.comment,
                      style: AppTypography.footnote,
                    ),
                  if (rating.notes != null && rating.notes!.isNotEmpty) ...[
                    if (rating.comment.isNotEmpty) const SizedBox(height: 4),
                    Text(
                      'Notes: ${rating.notes!}',
                      style: AppTypography.footnote.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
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
