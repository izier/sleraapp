import 'package:slera/features/chat/presentation/providers/chat_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/shared/utils/allergen_dictionary.dart';
import 'package:slera/shared/widgets/ads/banner_ad_widget.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/creator_claim_provider.dart';
import '../widgets/creator_claim_sheet.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../collections/domain/entities/collection_item.dart';
import '../../../collections/presentation/widgets/save_to_collection_sheet.dart';
import '../../../nutrition/presentation/widgets/nutrition_facts_card.dart';



import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../cooking/presentation/widgets/meal_prep_scheduler_sheet.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/recipe_rating.dart';
import '../../domain/entities/step.dart';
import '../../domain/services/variation_goal_catalog.dart';
import '../../data/services/public_variation_service.dart';
import '../providers/recipe_provider.dart';
import '../widgets/rating_list_sheet.dart';
import '../providers/recipe_translation_provider.dart';
import '../providers/recipe_adaptation_provider.dart';
import '../providers/recipe_cost_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/domain/services/ingredient_cost_resolver.dart';
import '../../../shopping/domain/services/price_trust_summary.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../widgets/price_contribution_sheet.dart';
import '../widgets/recipe_cost_tier_breakdown_sheet.dart';
import '../widgets/recipe_trust_labels.dart';
import '../widgets/variation_selection_sheet.dart';
import '../widgets/variation_selector.dart';

bool recipeDetailUsesTwoPaneForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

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

          final isVariationDerived =
              recipe.sourceType == 'variation' ||
              (recipe.parentRecipeId != null &&
                  recipe.parentRecipeId!.isNotEmpty) ||
              (recipe.inspiredByRecipeId != null &&
                  recipe.inspiredByRecipeId!.isNotEmpty) ||
              recipe.variationKind != null;

          final List<String> matchedAllergens = [];
          final List<String> matchedProhibitions = [];

          final haystack =
              '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'
                  .toLowerCase();
          for (final allergy in personalization.allergies) {
            if (AllergenDictionary.matchesAllergy(allergy, haystack)) {
              matchedAllergens.add(allergy);
            }
          }
          for (final prohibition in personalization.foodProhibitions) {
            if (AllergenDictionary.matchesProhibition(prohibition, haystack)) {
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
          final effectiveScale = displayServings == recipe.servings
              ? 1.0
              : _servingScale;

          // Apply default household size if scale is exactly 1.0 (meaning not yet changed)
          var finalScale = effectiveScale;
          var finalServings = displayServings;
          if (effectiveScale == 1.0 &&
              personalization.householdSize > 0 &&
              recipe.servings != personalization.householdSize) {
            finalScale = personalization.householdSize / recipe.servings;
            finalServings = personalization.householdSize;
          }

          final displayRecipe = activeRecipe.copyWith(
            servings: finalServings,
            ingredients: activeRecipe.ingredients.map((ing) {
              final scaledQty = ing.quantity * finalScale;
              return ing.copyWith(
                quantity: scaledQty,
                unit: ing.unit,
              );
            }).toList(),
          );

          final costRequest = RecipeCostRequest.forRecipe(
            activeRecipe,
            region: personalization.region,
            currency: personalization.currency,
          );
          final costState = ref.watch(recipeCostProvider(costRequest));

          final allImages = _deduplicateImageUrls([
            if (recipe.mainImageUrl != null) recipe.mainImageUrl!,
            ...recipe.imageUrls,
          ]);

          final publicVariations =
              ref
                  .watch(publicRecipeVariationsProvider(recipe.id))
                  .asData
                  ?.value ??
              const <Recipe>[];
          final variations = _mergedVariationList(
            inlineVariations: recipe.variations.values,
            publicVariations: publicVariations,
          );
          final variationSuggestions = VariationGoalCatalog.suggestions(
            dietaryPreferences: personalization.dietaryPreferences,
            foodProhibitions: personalization.foodProhibitions,
            allergies: personalization.allergies,
            cuisinePreferences: personalization.cuisinePreferences,
            primaryGoals: personalization.primaryGoals,
            appliances: personalization.appliances,
            mealFocus: personalization.mealFocus,
            region: personalization.region,
            householdSize: personalization.householdSize,
          );

          final width = MediaQuery.sizeOf(context).width;
          final useTwoPane = recipeDetailUsesTwoPaneForWidth(width);

          if (useTwoPane) {
            return _buildTwoPaneLayout(
              context: context,
              recipe: recipe,
              displayRecipe: displayRecipe,
              activeRecipe: activeRecipe,
              isVariationDerived: isVariationDerived,
              isOwner: isOwner,
              currentUser: currentUser,
              authorAsync: authorAsync,
              personalization: personalization,
              matchedAllergens: matchedAllergens,
              matchedProhibitions: matchedProhibitions,
              locale: locale,
              canTranslate: canTranslate,
              translationState: translationState,
              adaptationState: adaptationState,
              costState: costState,
              finalScale: finalScale,
              allImages: allImages,
              variations: variations,
              variationSuggestions: variationSuggestions,
              theme: theme,
              t: t,
            );
          }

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
                    backgroundColor: theme.scaffoldBackgroundColor.withValues(
                      alpha: 0.75,
                    ),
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
                                      final currentPage =
                                          (_headerController.hasClients &&
                                              _headerController.page != null)
                                          ? _headerController.page!.round()
                                          : 0;
                                      return Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            color: AppColors.textOnPrimary,
                                            disabledColor: AppColors
                                                .textOnPrimary
                                                .withValues(alpha: 0.25),
                                            icon: const Icon(
                                              CupertinoIcons.chevron_left,
                                              size: 16,
                                            ),
                                            onPressed: currentPage > 0
                                                ? () {
                                                    _headerController
                                                        .previousPage(
                                                          duration:
                                                              const Duration(
                                                                milliseconds:
                                                                    300,
                                                              ),
                                                          curve:
                                                              Curves.easeInOut,
                                                        );
                                                  }
                                                : null,
                                          ),
                                          const SizedBox(width: 4),
                                          ...List.generate(allImages.length, (
                                            i,
                                          ) {
                                            final isActive = currentPage == i;
                                            return GestureDetector(
                                              onTap: () {
                                                _headerController.animateToPage(
                                                  i,
                                                  duration: const Duration(
                                                    milliseconds: 300,
                                                  ),
                                                  curve: Curves.easeInOut,
                                                );
                                              },
                                              child: Container(
                                                width: 8,
                                                height: 8,
                                                margin:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isActive
                                                      ? AppColors.textOnPrimary
                                                      : AppColors.textOnPrimary
                                                            .withValues(
                                                              alpha: 0.5,
                                                            ),
                                                ),
                                              ),
                                            );
                                          }),
                                          const SizedBox(width: 4),
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                            color: AppColors.textOnPrimary,
                                            disabledColor: AppColors
                                                .textOnPrimary
                                                .withValues(alpha: 0.25),
                                            icon: const Icon(
                                              CupertinoIcons.chevron_right,
                                              size: 16,
                                            ),
                                            onPressed:
                                                currentPage <
                                                    allImages.length - 1
                                                ? () {
                                                    _headerController.nextPage(
                                                      duration: const Duration(
                                                        milliseconds: 300,
                                                      ),
                                                      curve: Curves.easeInOut,
                                                    );
                                                  }
                                                : null,
                                          ),
                                        ],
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
                          : Icon(
                              _showTranslated
                                  ? CupertinoIcons.textformat
                                  : CupertinoIcons.globe,
                            ),
                      onPressed: () => _toggleTranslation(recipe, locale),
                    ),
                  _AppBarAction(
                    icon: adaptationState.isAdapting
                        ? const AppleLoadingIndicator(size: 20)
                        : Icon(
                            _showAdapted
                                ? CupertinoIcons.sparkles
                                : CupertinoIcons.sparkles,
                          ),
                    onPressed: () => _showAdaptationMenu(
                      recipe,
                      variations,
                      variationSuggestions,
                    ),
                  ),
                  _AppBarAction(
                    icon: _isAddingIngredients
                        ? const AppleLoadingIndicator(size: 20)
                        : const Icon(CupertinoIcons.cart_badge_plus),
                    onPressed: () => _addMissingIngredients(displayRecipe),
                  ),
                  _AppBarAction(
                    icon: const Icon(CupertinoIcons.square_stack_3d_up),
                    onPressed: () => MealPrepSchedulerSheet.show(
                      context,
                      initialRecipes: [displayRecipe],
                    ),
                  ),
                  Consumer(
                    builder: (context, ref, _) {
                      final user = ref.watch(authStateProvider).value;
                      final claimService = ref.read(creatorClaimServiceProvider);
                      if (!claimService.canUserClaimRecipe(recipe, user)) {
                        return const SizedBox.shrink();
                      }

                      return _AppBarAction(
                        icon: const Icon(
                          CupertinoIcons.checkmark_seal_fill,
                          color: Colors.amber,
                        ),
                        onPressed: () => CreatorClaimSheet.show(context, recipe),
                      );
                    },
                  ),

                  if (recipe.isPlanned)
                    Consumer(
                      builder: (context, ref, _) {
                        final plans =
                            ref.watch(cookingPlansProvider).asData?.value ?? [];
                        final plan = plans.cast<PlannedRecipe?>().firstWhere(
                          (p) => p?.recipe.id == recipe.id,
                          orElse: () => null,
                        );
                        if (plan?.type == 'cooking') {
                          return _AppBarAction(
                            icon: const Icon(
                              CupertinoIcons.play_circle_fill,
                              color: AppColors.secondary,
                            ),
                            onPressed: () {
                              ref
                                  .read(cookingProvider.notifier)
                                  .startCooking(displayRecipe);
                              context.push(
                                RouteNames.cooking,
                                extra: displayRecipe,
                              );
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
                            context.push(
                              RouteNames.cooking,
                              extra: displayRecipe,
                            );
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
                  Consumer(
                    builder: (context, ref, _) {
                      final isSaved = ref
                              .watch(savedRecipesProvider)
                              .value
                              ?.any((r) => r.id == recipe.id) ??
                          false;
                      return _AppBarAction(
                        icon: Icon(
                          isSaved
                              ? CupertinoIcons.bookmark_fill
                              : CupertinoIcons.bookmark,
                          color: isSaved ? AppColors.primary : null,
                        ),
                        onPressed: () {
                          ref
                              .read(socialActionsProvider.notifier)
                              .toggleSave(recipe.id, isSaved);
                        },
                      );
                    },
                  ),
                  _AppBarAction(
                    icon: const Icon(CupertinoIcons.ellipsis_vertical),
                    onPressed: () {
                      if (isOwner) {
                        _showEditMenu(recipe);
                      } else {
                        _showSocialMenu(recipe);
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ),
              SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  padding: EdgeInsets.all(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (matchedAllergens.isNotEmpty) ...[
                        _PersonalizationWarning(
                          icon: CupertinoIcons.exclamationmark_octagon_fill,
                          color: theme.colorScheme.error,
                          message: t.containsAllergen(
                            matchedAllergens.join(', '),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (matchedProhibitions.isNotEmpty) ...[
                        _PersonalizationWarning(
                          icon: CupertinoIcons.info_circle_fill,
                          color: theme.colorScheme.tertiary,
                          message: t.containsProhibition(
                            matchedProhibitions.join(', '),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (recipe.inspiredByRecipeId != null &&
                          recipe.inspiredByRecipeId!.isNotEmpty) ...[
                        _InspiredBySection(
                          inspiredByRecipeId: recipe.inspiredByRecipeId!,
                          variationRequest: recipe.inspiredByVariationRequest,
                        ),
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
                                              currentUser.id,
                                            ),
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.sm,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              UserAvatar(
                                                url: currentUser.avatarUrl,
                                                radius: 14,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Flexible(
                                                child: Text(
                                                  t.byAuthor(
                                                    currentUser
                                                            .displayName
                                                            .isNotEmpty
                                                        ? currentUser
                                                              .displayName
                                                        : currentUser.username,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        color: theme
                                                            .colorScheme
                                                            .primary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                              UserTierBadge(
                                                tier: currentUser
                                                    .subscriptionTier,
                                                size: 16,
                                              ),
                                            ],
                                          ),
                                        )
                                      : authorAsync.when(
                                          data: (author) => author != null
                                              ? InkWell(
                                                  onTap: () => context.push(
                                                    RouteNames.userProfilePath(
                                                      author.id,
                                                    ),
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadius.sm,
                                                      ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      UserAvatar(
                                                        url: author.avatarUrl,
                                                        radius: 14,
                                                      ),
                                                      const SizedBox(
                                                        width: AppSpacing.sm,
                                                      ),
                                                      Flexible(
                                                        child: Text(
                                                          t.byAuthor(
                                                            author.displayName,
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: theme
                                                              .textTheme
                                                              .titleSmall
                                                              ?.copyWith(
                                                                color: theme
                                                                    .colorScheme
                                                                    .primary,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                      ),
                                                      UserTierBadge(
                                                        tier: author
                                                            .subscriptionTier,
                                                        size: 16,
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              : const SizedBox.shrink(),
                                          loading: () =>
                                              const SizedBox.shrink(),
                                          error: (_, _) =>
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
                                    sum + (doc.data()['rating'] ?? 0.0),
                              );
                              final avg = count > 0 ? total / count : 0.0;

                              return InkWell(
                                onTap: () =>
                                    RatingListSheet.show(context, recipe.id),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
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
                                                    ? theme
                                                          .colorScheme
                                                          .onSurface
                                                    : theme.colorScheme.outline,
                                              ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '$count ${count == 1 ? t.review : t.reviews}',
                                      style: AppTypography.caption1.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      RecipeTrustLabels(recipe: recipe),
                      const SizedBox(height: AppSpacing.md),
                      if (displayRecipe.tags.isNotEmpty) ...[
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: displayRecipe.tags.map((tag) {
                            final translated = TagTranslator.translate(
                              tag,
                              locale,
                            );
                            final capitalized = translated.isEmpty
                                ? translated
                                : translated[0].toUpperCase() +
                                      translated.substring(1).toLowerCase();
                            return _DetailTagChip(
                              label: capitalized,
                              onTap: () => context.push(
                                '${RouteNames.search}?tag=${Uri.encodeComponent(tag)}',
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (recipe.sourceUrl != null &&
                          recipe.sourceUrl!.isNotEmpty) ...[
                        TextButton.icon(
                          onPressed: () =>
                              launchUrl(Uri.parse(recipe.sourceUrl!)),
                          icon: const Icon(CupertinoIcons.link, size: 14),
                          label: Text(
                            t.viewOriginalOn(_getSourceName(recipe.sourceUrl!)),
                          ),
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
                      if (!isVariationDerived) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          t.variations,
                          style: AppTypography.title3Emphasized,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (variations.isNotEmpty)
                          VariationSelector(
                            activeTitle:
                                _showAdapted &&
                                    adaptationState.adaptedRecipe != null
                                ? adaptationState.adaptedRecipe!.title
                                : '${t.original}: ${recipe.title}',
                            onTap: () {
                              VariationSelectionSheet.show(
                                context: context,
                                originalRecipe: recipe,
                                variations: variations,
                                suggestions: variationSuggestions,
                                onSelected: (v) {
                                  setState(() {
                                    if (v == null) {
                                      _showAdapted = false;
                                    } else {
                                      ref
                                          .read(
                                            recipeAdaptationProvider(
                                              widget.id,
                                            ).notifier,
                                          )
                                          .selectVariation(v);
                                      _showAdapted = true;
                                    }
                                  });
                                },
                                onGenerate: (goal, {goalKey}) {
                                  Navigator.pop(context);
                                  _adaptRecipe(recipe, goal, goalKey: goalKey);
                                },
                              );
                            },
                          )
                        else
                          InkWell(
                            onTap: () => _showAdaptationMenu(
                              recipe,
                              variations,
                              variationSuggestions,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                  style: BorderStyle.solid,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    CupertinoIcons.sparkles,
                                    color: theme.colorScheme.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.noVariationsYet,
                                          style: AppTypography.labelLarge,
                                        ),
                                        Text(
                                          t.noVariationsYetSubtitle,
                                          style: AppTypography.footnote
                                              .copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    CupertinoIcons.add_circled,
                                    color: theme.colorScheme.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.servings,
                                  style: AppTypography.caption1.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                PopupMenuButton<double>(
                                  initialValue: _servingScale,
                                  onSelected: (v) {
                                    if (v == -1) {
                                      _showCustomServingsDialog(
                                        recipe.servings,
                                      );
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
                                      final count = (recipe.servings * s)
                                          .round();
                                      if (count < 1) continue;
                                      if (seenServings.contains(count)) {
                                        continue;
                                      }
                                      seenServings.add(count);
                                      items.add(
                                        PopupMenuItem(
                                          value: s,
                                          child: Text(
                                            friendlyServingsLabel(t, count),
                                          ),
                                        ),
                                      );
                                    }

                                    items.add(const PopupMenuDivider());
                                    items.add(
                                      PopupMenuItem(
                                        value: -1,
                                        child: Text(t.customServings),
                                      ),
                                    );

                                    return items;
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest
                                          .withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                      border: Border.all(
                                        color: theme.colorScheme.outlineVariant,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('${displayRecipe.servings}'),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          CupertinoIcons.chevron_down,
                                          size: 14,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isVariationDerived &&
                              (matchedProhibitions.isNotEmpty ||
                                  matchedAllergens.isNotEmpty))
                            ActionChip(
                              label: Text(t.personalizeWithAi),
                              onPressed: () => _adaptRecipe(
                                recipe,
                                t.variationGoalPersonalizedProfile,
                              ),
                              avatar: const Icon(
                                CupertinoIcons.sparkles,
                                size: 14,
                                color: AppColors.aiProcessing,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (displayRecipe.description.isNotEmpty) ...[
                        _CollapsableDescription(
                          description: displayRecipe.description,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (displayRecipe.hardware.isNotEmpty) ...[
                        _HardwareSection(
                          requiredHardware: displayRecipe.hardware,
                          userHardware: personalization.appliances,
                        ),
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
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.notes, style: AppTypography.headline),
                              const SizedBox(height: 4),
                              Text(
                                displayRecipe.notes!,
                                style: AppTypography.subheadline,
                              ),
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
                              Text(
                                t.ingredients,
                                style: AppTypography.title3Emphasized,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Icon(
                                CupertinoIcons.chevron_up_chevron_down,
                                size: 16,
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.5),
                              ),
                            ],
                          ),
                          trailing: _Metric(
                            icon: CupertinoIcons.person_2,
                            label: friendlyServingsLabel(
                              t,
                              displayRecipe.servings,
                            ),
                          ),
                          children: [
                            ref
                                .watch(pantryLinesProvider)
                                .when(
                                  data: (pantry) {
                                    final Map<
                                      String,
                                      ({String status, String label})
                                    >
                                    statusMap = {};
                                    for (final line in pantry) {
                                      final name = line.displayName
                                          .toLowerCase();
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

                                      statusMap[name] = (
                                        status: status,
                                        label: label,
                                      );
                                    }

                                    return Column(
                                      children: displayRecipe.ingredients.map((
                                        ing,
                                      ) {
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

                                        bool isSwitched = false;
                                        String? originalName;

                                        final originalIng = recipe.ingredients
                                            .cast<Ingredient>()
                                            .firstWhere(
                                              (x) => x.id == ing.id,
                                              orElse: () {
                                                final idx = displayRecipe
                                                    .ingredients
                                                    .indexOf(ing);
                                                if (idx >= 0 &&
                                                    idx <
                                                        recipe
                                                            .ingredients
                                                            .length) {
                                                  return recipe
                                                      .ingredients[idx];
                                                }
                                                return ing;
                                              },
                                            );

                                        if (originalIng.name.toLowerCase() !=
                                            ing.name.toLowerCase()) {
                                          isSwitched = true;
                                          originalName = originalIng.name;
                                        }

                                        final List<String> ingViolations = [];
                                        if (!isSwitched) {
                                          for (final allergy
                                              in personalization.allergies) {
                                            if (AllergenDictionary.matchesAllergy(
                                              allergy,
                                              ing.name,
                                            )) {
                                              ingViolations.add(allergy);
                                            }
                                          }
                                          for (final prohibition
                                              in personalization
                                                  .foodProhibitions) {
                                            if (AllergenDictionary.matchesProhibition(
                                              prohibition,
                                              ing.name,
                                            )) {
                                              ingViolations.add(prohibition);
                                            }
                                          }
                                        }

                                        final resolution = costState
                                            .ingredientResolutions[ing.id];
                                        final rawCost =
                                            resolution?.estimatedPrice ??
                                            costState.ingredientCosts[ing.id];
                                        final scaledCost = rawCost != null
                                            ? rawCost * finalScale
                                            : null;
                                        final priceLabel =
                                            scaledCost != null && scaledCost > 0
                                            ? _formatRecipeCurrency(
                                                scaledCost,
                                                resolution?.currency ??
                                                    costState.currency,
                                                personalization,
                                              )
                                            : null;
                                        final priceSourceLabel =
                                            resolution != null
                                            ? _recipeCostSourceLabel(
                                                t,
                                                resolution.source,
                                              )
                                            : null;

                                        return _IngredientListItem(
                                          ingredient: ing,
                                          status: itemStatus,
                                          statusLabel: statusLabel,
                                          isSwitched: isSwitched,
                                          originalName: originalName,
                                          violations: ingViolations,
                                          priceLabel: priceLabel,
                                          priceSourceLabel: priceSourceLabel,
                                          onTap: () =>
                                              _showIngredientAlternatives(
                                                ing,
                                                ingViolations,
                                                recipe,
                                              ),
                                        );
                                      }).toList(),
                                    );
                                  },
                                  loading: () =>
                                      const AppleSmallLoadingIndicator(),
                                  error: (_, _) => Column(
                                    children: displayRecipe.ingredients.map((
                                      ing,
                                    ) {
                                      bool isSwitched = false;
                                      String? originalName;

                                      final originalIng = recipe.ingredients
                                          .cast<Ingredient>()
                                          .firstWhere(
                                            (x) => x.id == ing.id,
                                            orElse: () {
                                              final idx = displayRecipe
                                                  .ingredients
                                                  .indexOf(ing);
                                              if (idx >= 0 &&
                                                  idx <
                                                      recipe
                                                          .ingredients
                                                          .length) {
                                                return recipe.ingredients[idx];
                                              }
                                              return ing;
                                            },
                                          );

                                      if (originalIng.name.toLowerCase() !=
                                          ing.name.toLowerCase()) {
                                        isSwitched = true;
                                        originalName = originalIng.name;
                                      }

                                      final List<String> ingViolations = [];
                                      if (!isSwitched) {
                                        for (final allergy
                                            in personalization.allergies) {
                                          if (AllergenDictionary.matchesAllergy(
                                            allergy,
                                            ing.name,
                                          )) {
                                            ingViolations.add(allergy);
                                          }
                                        }
                                        for (final prohibition
                                            in personalization
                                                .foodProhibitions) {
                                          if (AllergenDictionary.matchesProhibition(
                                            prohibition,
                                            ing.name,
                                          )) {
                                            ingViolations.add(prohibition);
                                          }
                                        }
                                      }

                                      final resolution = costState
                                          .ingredientResolutions[ing.id];
                                      final rawCost =
                                          resolution?.estimatedPrice ??
                                          costState.ingredientCosts[ing.id];
                                      final scaledCost = rawCost != null
                                          ? rawCost * finalScale
                                          : null;
                                      final priceLabel =
                                          scaledCost != null && scaledCost > 0
                                          ? _formatRecipeCurrency(
                                              scaledCost,
                                              resolution?.currency ??
                                                  costState.currency,
                                              personalization,
                                            )
                                          : null;
                                      final priceSourceLabel =
                                          resolution != null
                                          ? _recipeCostSourceLabel(
                                              t,
                                              resolution.source,
                                            )
                                          : null;

                                      return _IngredientListItem(
                                        ingredient: ing,
                                        isSwitched: isSwitched,
                                        originalName: originalName,
                                        violations: ingViolations,
                                        priceLabel: priceLabel,
                                        priceSourceLabel: priceSourceLabel,
                                      );
                                    }).toList(),
                                  ),
                                ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _RecipeCostSummary(
                        recipe: activeRecipe,
                        scale: finalScale,
                      ),
                      if (activeRecipe.nutrition != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        NutritionFactsCard(
                          nutrition: activeRecipe.nutrition!,
                          servings: (activeRecipe.servings * finalScale).round().clamp(1, 99),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      Text(t.steps, style: AppTypography.title3Emphasized),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: AdaptiveContentWidth(
                  padding: EdgeInsets.symmetric(
                    horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                  ),
                  child: Column(
                    children: [
                      for (
                        var index = 0;
                        index < displayRecipe.steps.length;
                        index++
                      )
                        _StepItem(
                          index: index,
                          step: displayRecipe.steps[index],
                        ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: BannerAdWidget()),
              SliverToBoxAdapter(
                child: SizedBox(height: FloatingNavBar.totalHeight(context)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTwoPaneLayout({
    required BuildContext context,
    required Recipe recipe,
    required Recipe displayRecipe,
    required Recipe activeRecipe,
    required bool isVariationDerived,
    required bool isOwner,
    required AppUser? currentUser,
    required AsyncValue<UserProfile?> authorAsync,
    required UserPersonalization personalization,
    required List<String> matchedAllergens,
    required List<String> matchedProhibitions,
    required String locale,
    required bool canTranslate,
    required RecipeTranslationState translationState,
    required RecipeAdaptationState adaptationState,
    required RecipeCostState costState,
    required double finalScale,
    required List<String> allImages,
    required List<Recipe> variations,
    required List<VariationGoalSuggestion> variationSuggestions,
    required ThemeData theme,
    required AppLocalizations t,
  }) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: theme.colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: Text(
          displayRecipe.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.title3Emphasized,
        ),
        actions: [
          if (canTranslate)
            _AppBarAction(
              icon: translationState.isTranslating
                  ? const AppleLoadingIndicator(size: 20)
                  : Icon(
                      _showTranslated
                          ? CupertinoIcons.textformat
                          : CupertinoIcons.globe,
                    ),
              onPressed: () => _toggleTranslation(recipe, locale),
            ),
          _AppBarAction(
            icon: adaptationState.isAdapting
                ? const AppleLoadingIndicator(size: 20)
                : const Icon(CupertinoIcons.sparkles),
            onPressed: () =>
                _showAdaptationMenu(recipe, variations, variationSuggestions),
          ),
          _AppBarAction(
            icon: _isAddingIngredients
                ? const AppleLoadingIndicator(size: 20)
                : const Icon(CupertinoIcons.cart_badge_plus),
            onPressed: () => _addMissingIngredients(displayRecipe),
          ),
          if (recipe.isPlanned)
            Consumer(
              builder: (context, ref, _) {
                final plans =
                    ref.watch(cookingPlansProvider).asData?.value ?? [];
                final plan = plans.cast<PlannedRecipe?>().firstWhere(
                  (p) => p?.recipe.id == recipe.id,
                  orElse: () => null,
                );
                if (plan?.type == 'cooking') {
                  return _AppBarAction(
                    icon: const Icon(
                      CupertinoIcons.play_circle_fill,
                      color: AppColors.secondary,
                    ),
                    onPressed: () {
                      ref
                          .read(cookingProvider.notifier)
                          .startCooking(displayRecipe);
                      context.push(RouteNames.cooking, extra: displayRecipe);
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
                    context.push(RouteNames.cooking, extra: displayRecipe);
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
                ref.read(cookingProvider.notifier).startCooking(displayRecipe);
                context.push(RouteNames.cooking, extra: displayRecipe);
              },
            ),
          _AppBarAction(
            icon: const Icon(CupertinoIcons.ellipsis_vertical),
            onPressed: () {
              if (isOwner) {
                _showEditMenu(recipe);
              } else {
                _showSocialMenu(recipe);
              }
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: AdaptiveContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPadding,
              vertical: AppSpacing.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Column
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (allImages.isNotEmpty) ...[
                            RecipeImage(
                              url: allImages.first,
                              height: 280,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              enableFullscreen: true,
                              galleryUrls: allImages,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (matchedAllergens.isNotEmpty) ...[
                            _PersonalizationWarning(
                              icon: CupertinoIcons.exclamationmark_octagon_fill,
                              color: theme.colorScheme.error,
                              message: t.containsAllergen(
                                matchedAllergens.join(', '),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          if (matchedProhibitions.isNotEmpty) ...[
                            _PersonalizationWarning(
                              icon: CupertinoIcons.info_circle_fill,
                              color: theme.colorScheme.tertiary,
                              message: t.containsProhibition(
                                matchedProhibitions.join(', '),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (recipe.inspiredByRecipeId != null &&
                              recipe.inspiredByRecipeId!.isNotEmpty) ...[
                            _InspiredBySection(
                              inspiredByRecipeId: recipe.inspiredByRecipeId!,
                              variationRequest:
                                  recipe.inspiredByVariationRequest,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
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
                          ] else if (recipe.authorId != 'external_source') ...[
                            isOwner && currentUser != null
                                ? InkWell(
                                    onTap: () => context.push(
                                      RouteNames.userProfilePath(
                                        currentUser.id,
                                      ),
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        UserAvatar(
                                          url: currentUser.avatarUrl,
                                          radius: 14,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Flexible(
                                          child: Text(
                                            t.byAuthor(
                                              currentUser.displayName.isNotEmpty
                                                  ? currentUser.displayName
                                                  : currentUser.username,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                        ),
                                        UserTierBadge(
                                          tier: currentUser.subscriptionTier,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                  )
                                : authorAsync.when(
                                    data: (author) => author != null
                                        ? InkWell(
                                            onTap: () => context.push(
                                              RouteNames.userProfilePath(
                                                author.id,
                                              ),
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.sm,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                UserAvatar(
                                                  url: author.avatarUrl,
                                                  radius: 14,
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.sm,
                                                ),
                                                Flexible(
                                                  child: Text(
                                                    t.byAuthor(
                                                      author.displayName,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme
                                                        .titleSmall
                                                        ?.copyWith(
                                                          color: theme
                                                              .colorScheme
                                                              .primary,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                  ),
                                                ),
                                                UserTierBadge(
                                                  tier: author.subscriptionTier,
                                                  size: 16,
                                                ),
                                              ],
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                    loading: () => const SizedBox.shrink(),
                                    error: (e, s) => const SizedBox.shrink(),
                                  ),
                          ],
                          const SizedBox(height: AppSpacing.md),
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
                                    sum + (doc.data()['rating'] ?? 0.0),
                              );
                              final avg = count > 0 ? total / count : 0.0;

                              return InkWell(
                                onTap: () =>
                                    RatingListSheet.show(context, recipe.id),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                child: Row(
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
                                      avg > 0 ? avg.toStringAsFixed(1) : '—',
                                      style: AppTypography.title3Emphasized
                                          .copyWith(
                                            color: count > 0
                                                ? theme.colorScheme.onSurface
                                                : theme.colorScheme.outline,
                                          ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '($count ${count == 1 ? t.review : t.reviews})',
                                      style: AppTypography.caption1.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          RecipeTrustLabels(recipe: recipe),
                          const SizedBox(height: AppSpacing.md),
                          if (displayRecipe.tags.isNotEmpty) ...[
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: displayRecipe.tags.map((tag) {
                                final translated = TagTranslator.translate(
                                  tag,
                                  locale,
                                );
                                final capitalized = translated.isEmpty
                                    ? translated
                                    : translated[0].toUpperCase() +
                                          translated.substring(1).toLowerCase();
                                return _DetailTagChip(
                                  label: capitalized,
                                  onTap: () => context.push(
                                    '${RouteNames.search}?tag=${Uri.encodeComponent(tag)}',
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (recipe.sourceUrl != null &&
                              recipe.sourceUrl!.isNotEmpty) ...[
                            TextButton.icon(
                              onPressed: () =>
                                  launchUrl(Uri.parse(recipe.sourceUrl!)),
                              icon: const Icon(CupertinoIcons.link, size: 14),
                              label: Text(
                                t.viewOriginalOn(
                                  _getSourceName(recipe.sourceUrl!),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          _SocialInteractionRow(recipe: recipe),
                          const SizedBox(height: AppSpacing.md),
                          _CookRatingsSection(recipeId: recipe.id),
                          if (!isVariationDerived) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              t.variations,
                              style: AppTypography.title3Emphasized,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (variations.isNotEmpty)
                              VariationSelector(
                                activeTitle:
                                    _showAdapted &&
                                        adaptationState.adaptedRecipe != null
                                    ? adaptationState.adaptedRecipe!.title
                                    : '${t.original}: ${recipe.title}',
                                onTap: () {
                                  VariationSelectionSheet.show(
                                    context: context,
                                    originalRecipe: recipe,
                                    variations: variations,
                                    suggestions: variationSuggestions,
                                    onSelected: (v) {
                                      setState(() {
                                        if (v == null) {
                                          _showAdapted = false;
                                        } else {
                                          ref
                                              .read(
                                                recipeAdaptationProvider(
                                                  widget.id,
                                                ).notifier,
                                              )
                                              .selectVariation(v);
                                          _showAdapted = true;
                                        }
                                      });
                                    },
                                    onGenerate: (goal, {goalKey}) {
                                      Navigator.pop(context);
                                      _adaptRecipe(
                                        recipe,
                                        goal,
                                        goalKey: goalKey,
                                      );
                                    },
                                  );
                                },
                              )
                            else
                              InkWell(
                                onTap: () => _showAdaptationMenu(
                                  recipe,
                                  variations,
                                  variationSuggestions,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest
                                        .withValues(alpha: 0.3),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border: Border.all(
                                      color: theme.colorScheme.outlineVariant,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        CupertinoIcons.sparkles,
                                        color: theme.colorScheme.primary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              t.noVariationsYet,
                                              style: AppTypography.labelLarge,
                                            ),
                                            Text(
                                              t.noVariationsYetSubtitle,
                                              style: AppTypography.footnote
                                                  .copyWith(
                                                    color: theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        CupertinoIcons.add_circled,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                          if (displayRecipe.description.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              displayRecipe.description,
                              style: AppTypography.subheadline.copyWith(
                                height: 1.5,
                              ),
                            ),
                          ],
                          if (displayRecipe.portionSize != null &&
                              displayRecipe.portionSize!.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            _RecipeMetricRow(
                              icon: CupertinoIcons.info_circle,
                              label:
                                  '${t.portionSize}: ${displayRecipe.portionSize}',
                            ),
                          ],
                          if (displayRecipe.notes != null &&
                              displayRecipe.notes!.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.lg),
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: theme.colorScheme.outlineVariant,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.notes, style: AppTypography.headline),
                                  const SizedBox(height: 4),
                                  Text(
                                    displayRecipe.notes!,
                                    style: AppTypography.subheadline,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                // Divider
                Container(
                  width: 1,
                  height: double.infinity,
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.5,
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                // Right Column
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.servings,
                                    style: AppTypography.caption1.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  PopupMenuButton<double>(
                                    initialValue: _servingScale,
                                    onSelected: (v) {
                                      if (v == -1) {
                                        _showCustomServingsDialog(
                                          recipe.servings,
                                        );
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
                                        final count = (recipe.servings * s)
                                            .round();
                                        if (count < 1) continue;
                                        if (seenServings.contains(count)) {
                                          continue;
                                        }
                                        seenServings.add(count);
                                        items.add(
                                          PopupMenuItem(
                                            value: s,
                                            child: Text(
                                              friendlyServingsLabel(t, count),
                                            ),
                                          ),
                                        );
                                      }
                                      items.add(const PopupMenuDivider());
                                      items.add(
                                        PopupMenuItem(
                                          value: -1,
                                          child: Text(t.customServings),
                                        ),
                                      );
                                      return items;
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme
                                            .colorScheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.3),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.md,
                                        ),
                                        border: Border.all(
                                          color:
                                              theme.colorScheme.outlineVariant,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text('${displayRecipe.servings}'),
                                          const SizedBox(width: 8),
                                          const Icon(
                                            CupertinoIcons.chevron_down,
                                            size: 14,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!isVariationDerived &&
                                (matchedProhibitions.isNotEmpty ||
                                    matchedAllergens.isNotEmpty))
                              ActionChip(
                                label: Text(t.personalizeWithAi),
                                onPressed: () => _adaptRecipe(
                                  recipe,
                                  t.variationGoalPersonalizedProfile,
                                ),
                                avatar: const Icon(
                                  CupertinoIcons.sparkles,
                                  size: 14,
                                  color: AppColors.aiProcessing,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (displayRecipe.hardware.isNotEmpty) ...[
                          _HardwareSection(
                            requiredHardware: displayRecipe.hardware,
                            userHardware: personalization.appliances,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        _RecipeCostSummary(
                          recipe: activeRecipe,
                          scale: finalScale,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          t.ingredients,
                          style: AppTypography.title3Emphasized,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ref
                            .watch(pantryLinesProvider)
                            .when(
                              data: (pantry) {
                                final Map<
                                  String,
                                  ({String status, String label})
                                >
                                statusMap = {};
                                for (final line in pantry) {
                                  final name = line.displayName.toLowerCase();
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
                                  statusMap[name] = (
                                    status: status,
                                    label: label,
                                  );
                                }

                                return Column(
                                  children: displayRecipe.ingredients.map((
                                    ing,
                                  ) {
                                    final name = ing.name.toLowerCase();
                                    String? itemStatus;
                                    String? statusLabel;

                                    for (final entry in statusMap.entries) {
                                      if (entry.key.contains(name) ||
                                          name.contains(entry.key)) {
                                        if (itemStatus == null ||
                                            (entry.value.status ==
                                                'in_stock') ||
                                            (entry.value.status == 'unsure' &&
                                                itemStatus == 'empty')) {
                                          itemStatus = entry.value.status;
                                          statusLabel = entry.value.label;
                                        }
                                      }
                                    }

                                    bool isSwitched = false;
                                    String? originalName;
                                    final originalIng = recipe.ingredients
                                        .cast<Ingredient>()
                                        .firstWhere(
                                          (x) => x.id == ing.id,
                                          orElse: () {
                                            final idx = displayRecipe
                                                .ingredients
                                                .indexOf(ing);
                                            if (idx >= 0 &&
                                                idx <
                                                    recipe.ingredients.length) {
                                              return recipe.ingredients[idx];
                                            }
                                            return ing;
                                          },
                                        );

                                    if (originalIng.name.toLowerCase() !=
                                        ing.name.toLowerCase()) {
                                      isSwitched = true;
                                      originalName = originalIng.name;
                                    }

                                    final List<String> ingViolations = [];
                                    if (!isSwitched) {
                                      for (final allergy
                                          in personalization.allergies) {
                                        if (AllergenDictionary.matchesAllergy(
                                          allergy,
                                          ing.name,
                                        )) {
                                          ingViolations.add(allergy);
                                        }
                                      }
                                      for (final prohibition
                                          in personalization.foodProhibitions) {
                                        if (AllergenDictionary.matchesProhibition(
                                          prohibition,
                                          ing.name,
                                        )) {
                                          ingViolations.add(prohibition);
                                        }
                                      }
                                    }

                                    final resolution =
                                        costState.ingredientResolutions[ing.id];
                                    final rawCost =
                                        resolution?.estimatedPrice ??
                                        costState.ingredientCosts[ing.id];
                                    final scaledCost = rawCost != null
                                        ? rawCost * finalScale
                                        : null;
                                    final priceLabel =
                                        scaledCost != null && scaledCost > 0
                                        ? _formatRecipeCurrency(
                                            scaledCost,
                                            resolution?.currency ??
                                                costState.currency,
                                            personalization,
                                          )
                                        : null;
                                    final priceSourceLabel = resolution != null
                                        ? _recipeCostSourceLabel(
                                            t,
                                            resolution.source,
                                          )
                                        : null;

                                    return _IngredientListItem(
                                      ingredient: ing,
                                      status: itemStatus,
                                      statusLabel: statusLabel,
                                      isSwitched: isSwitched,
                                      originalName: originalName,
                                      violations: ingViolations,
                                      priceLabel: priceLabel,
                                      priceSourceLabel: priceSourceLabel,
                                      onTap: () => _showIngredientAlternatives(
                                        ing,
                                        ingViolations,
                                        recipe,
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                              loading: () => const AppleSmallLoadingIndicator(),
                              error: (e, s) => const SizedBox.shrink(),
                            ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(t.steps, style: AppTypography.title3Emphasized),
                        const SizedBox(height: AppSpacing.md),
                        for (
                          var index = 0;
                          index < displayRecipe.steps.length;
                          index++
                        )
                          _StepItem(
                            index: index,
                            step: displayRecipe.steps[index],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
            hintStyle: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              t.cancel,
              style: AppTypography.buttonMedium.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              final val = double.tryParse(controller.text);
              if (val != null && val > 0) {
                setState(() => _servingScale = val / originalServings);
              }
              Navigator.pop(context);
            },
            child: Text(
              t.save,
              style: AppTypography.buttonMedium.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditMenu(Recipe recipe) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.read(authStateProvider).value;
    final isAuthor = user?.id == recipe.authorId;

    if (!isAuthor) return; // âœ… Only author can see the edit menu

    AppBottomSheet.show(
      context: context,
      title: t.menu,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                CupertinoIcons.folder_badge_plus,
                color: Colors.orange,
              ),
              title: const Text('Save to Collection...', style: AppTypography.headline),
              onTap: () {
                Navigator.pop(menuContext);
                SaveToCollectionSheet.show(
                  context,
                  itemType: CollectionItemType.recipe,
                  refId: recipe.id,
                  title: recipe.title,
                  thumbnailUrl: recipe.mainImageUrl ?? recipe.thumbnailUrl,
                  authorName: recipe.sourceAuthor,
                );
              },
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.pencil),
              title: Text(t.editRecipe, style: AppTypography.headline),
              onTap: () {
                Navigator.pop(menuContext);
                context.push(RouteNames.recipeEditor, extra: recipe);
              },
            ),
            ListTile(
              leading: Icon(
                CupertinoIcons.trash,
                color: theme.colorScheme.error,
              ),
              title: Text(
                t.deleteRecipe,
                style: AppTypography.headline.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(
                      t.deleteRecipe,
                      style: AppTypography.title3Emphasized,
                    ),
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
                if (confirmed == true) {
                  if (!mounted || !menuContext.mounted) return;
                  final goRouter = GoRouter.of(context);
                  Navigator.pop(menuContext);
                  await ref
                      .read(recipeControllerProvider.notifier)
                      .delete(recipe.id);
                  if (goRouter.canPop()) {
                    goRouter.pop();
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSocialMenu(Recipe recipe) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
    final isBlocked = blockedUsers.contains(recipe.authorId);

    AppBottomSheet.show(
      context: context,
      title: t.menu,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                CupertinoIcons.folder_badge_plus,
                color: Colors.orange,
              ),
              title: const Text('Save to Collection...', style: AppTypography.headline),
              onTap: () {
                Navigator.pop(menuContext);
                SaveToCollectionSheet.show(
                  context,
                  itemType: CollectionItemType.recipe,
                  refId: recipe.id,
                  title: recipe.title,
                  thumbnailUrl: recipe.mainImageUrl ?? recipe.thumbnailUrl,
                  authorName: recipe.sourceAuthor,
                );
              },
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.flag),
              title: Text(t.reportRecipe, style: AppTypography.headline),
              onTap: () {
                Navigator.pop(menuContext);
                ReportSheet.show(
                  context: context,
                  contentId: recipe.id,
                  contentType: 'recipe',
                );
              },
            ),
            ListTile(
              leading: Icon(
                isBlocked
                    ? CupertinoIcons.person_crop_circle_fill_badge_checkmark
                    : CupertinoIcons.person_crop_circle_badge_xmark,
                color: isBlocked ? null : theme.colorScheme.error,
              ),
              title: Text(
                isBlocked ? t.unblockUser : t.blockUser,
                style: AppTypography.headline.copyWith(
                  color: isBlocked ? null : theme.colorScheme.error,
                ),
              ),
              onTap: () async {
                Navigator.pop(menuContext);
                if (isBlocked) {
                  await social.unblockUser(recipe.authorId);
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(t.userUnblocked)));
                  }
                } else {
                  await social.blockUser(recipe.authorId);
                  if (mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(t.userBlocked)));
                  }
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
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
            scale: 1.0,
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
    final translationController = ref.read(
      recipeTranslationProvider(widget.id).notifier,
    );
    final currentState = ref.read(recipeTranslationProvider(widget.id));

    if (currentState.translatedRecipe != null) {
      setState(() => _showTranslated = true);
      return;
    }

    final t = AppLocalizations.of(context)!;

    await translationController.translate(recipe, locale);

    if (!mounted) return;

    final newState = ref.read(recipeTranslationProvider(widget.id));
    if (newState.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.translationFailed(newState.error!))),
      );
    } else if (newState.translatedRecipe != null) {
      setState(() => _showTranslated = true);
    }
  }

  void _showAdaptationMenu(
    Recipe recipe,
    List<Recipe> variations, [
    List<VariationGoalSuggestion> suggestions = const [],
  ]) {
    if (_showAdapted) {
      setState(() => _showAdapted = false);
      return;
    }

    VariationSelectionSheet.show(
      context: context,
      originalRecipe: recipe,
      variations: variations,
      suggestions: suggestions,
      onSelected: (v) {
        setState(() {
          if (v == null) {
            _showAdapted = false;
          } else {
            _showAdapted = true;
          }
        });
      },
      onGenerate: (goal, {goalKey}) {
        Navigator.pop(context);
        _adaptRecipe(recipe, goal, goalKey: goalKey);
      },
    );
  }

  Future<void> _adaptRecipe(
    Recipe recipe,
    String goal, {
    String? goalKey,
  }) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final normalizedKey = goalKey ?? normalizedVariationGoalKey(goal);

    if (recipe.variations.containsKey(normalizedKey)) {
      setState(() => _showAdapted = true);
      return;
    }

    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.generateNewWithAi,
      cost: AiCreditPolicy.costFor(AiCreditAction.recipeAdaptation),
    );
    if (!confirmed || !mounted) return;

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(minutes: 2),
        content: Row(
          children: [
            const AppleSmallLoadingIndicator(),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(t.variationGenerationStarted)),
          ],
        ),
      ),
    );

    final adaptationController = ref.read(
      recipeAdaptationProvider(widget.id).notifier,
    );
    await adaptationController.adapt(recipe, goal, goalKey: goalKey);

    if (!mounted) return;

    final newState = ref.read(recipeAdaptationProvider(widget.id));
    messenger.hideCurrentSnackBar();
    if (newState.error != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.adaptationFailed(newState.error!)),
          action: SnackBarAction(
            label: t.retry,
            onPressed: () => _adaptRecipe(recipe, goal, goalKey: goalKey),
          ),
        ),
      );
    } else if (newState.adaptedRecipe != null) {
      final adapted = newState.adaptedRecipe!;
      setState(() => _showAdapted = true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.variationGenerationFinished(adapted.title)),
          action: adapted.id.isNotEmpty && adapted.id != recipe.id
              ? SnackBarAction(
                  label: t.openRecipe,
                  onPressed: () {
                    context.push(RouteNames.recipeDetailPath(adapted.id));
                  },
                )
              : null,
        ),
      );
    }
  }

  void _showIngredientAlternatives(
    Ingredient ingredient,
    List<String> violations,
    Recipe recipe,
  ) {
    final alternatives = _getAlternatives(ingredient.name);
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    AppBottomSheet.show(
      context: context,
      title: ingredient.name,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (violations.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                'Matches your restrictions: ${violations.join(', ')}',
                style: AppTypography.footnote.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (alternatives.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                'Common alternatives:',
                style: AppTypography.labelMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...alternatives.map(
              (alt) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.arrow_right,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(alt, style: AppTypography.subheadline),
                  ],
                ),
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                t.noIngredientAlternativesFound,
                style: AppTypography.footnote.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (!(recipe.sourceType == 'variation' ||
              (recipe.parentRecipeId != null &&
                  recipe.parentRecipeId!.isNotEmpty) ||
              (recipe.inspiredByRecipeId != null &&
                  recipe.inspiredByRecipeId!.isNotEmpty) ||
              recipe.variationKind != null)) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  final goal = violations.isNotEmpty
                      ? t.variationGoalReplaceUnsafeIngredient(
                          violations.first,
                          ingredient.name,
                        )
                      : t.variationGoalPersonalizedProfile;
                  _adaptRecipe(recipe, goal);
                },
                icon: const Icon(CupertinoIcons.sparkles, size: 18),
                label: Text(t.personalizeWithAi),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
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
                Text(step.instruction, style: AppTypography.subheadline),
                if (step.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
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
                        label: Text(
                          friendlyDurationLabel(t, Duration(seconds: seconds)),
                        ),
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
          backgroundColor: theme.scaffoldBackgroundColor.withValues(
            alpha: 0.75,
          ),
        ),
        onPressed: onPressed,
      ),
    );
  }
}

class _DetailTagChip extends StatelessWidget {
  const _DetailTagChip({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: AppTypography.caption2Emphasized),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _IngredientListItem extends ConsumerWidget {
  const _IngredientListItem({
    required this.ingredient,
    this.status,
    this.statusLabel,
    this.isSwitched = false,
    this.originalName,
    this.violations = const [],
    this.priceLabel,
    this.priceSourceLabel,
    this.onTap,
  });
  final Ingredient ingredient;
  final String? status;
  final String? statusLabel;
  final bool isSwitched;
  final String? originalName;
  final List<String> violations;
  final String? priceLabel;
  final String? priceSourceLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final isMetric = personalization.isMetric;
    final t = AppLocalizations.of(context)!;
    final languageCode = Localizations.localeOf(context).languageCode;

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
        onTap: (isSwitched || violations.isNotEmpty) ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ingredient.localizedDisplayName(
                              isMetric,
                              region: personalization.region,
                              languageCode: languageCode,
                              style: personalization.quantityDisplayStyle,
                            ),
                            style: AppTypography.subheadline.copyWith(
                              fontWeight: status == 'in_stock'
                                  ? FontWeight.w600
                                  : null,
                            ),
                          ),
                        ),
                        if (isSwitched) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                              border: Border.all(
                                color: AppColors.success.withValues(alpha: 0.3),
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              'SWITCHED',
                              style: AppTypography.caption2Emphasized.copyWith(
                                color: AppColors.success,
                                fontSize: 9,
                              ),
                            ),
                          ),
                        ] else if (violations.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppRadius.xs),
                              border: Border.all(
                                color: Colors.amber.withValues(alpha: 0.3),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  CupertinoIcons.info_circle,
                                  size: 8,
                                  color: Colors.amber,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'SWAPPABLE',
                                  style: AppTypography.caption2Emphasized
                                      .copyWith(
                                        color: Colors.amber.shade800,
                                        fontSize: 9,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (isSwitched && originalName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Originally: $originalName',
                        style: AppTypography.labelSmall.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          decoration: TextDecoration.lineThrough,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    if (ingredient.note != null)
                      Text(
                        ingredient.note!,
                        style: AppTypography.labelSmall.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (priceLabel != null && priceLabel!.isNotEmpty) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      priceLabel!,
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (priceSourceLabel != null &&
                        priceSourceLabel!.isNotEmpty)
                      Text(
                        priceSourceLabel!,
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              if (statusLabel != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    statusLabel!,
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: color,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                icon: const Icon(CupertinoIcons.tag, size: 18),
                tooltip: t.contributePriceTooltip,
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.6,
                ),
                onPressed: () {
                  PriceContributionSheet.show(
                    context,
                    ingredient.name,
                    ingredient.unit.isNotEmpty ? ingredient.unit : 'pcs',
                  );
                },
              ),
              if (status != 'in_stock') ...[
                const SizedBox(width: AppSpacing.sm),
                IconButton(
                  icon: const Icon(CupertinoIcons.cart_badge_plus),
                  iconSize: 20,
                  color: theme.colorScheme.primary,
                  onPressed: () async {
                    final t = AppLocalizations.of(context)!;
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await ref
                          .read(shoppingListControllerProvider)
                          .addItem(
                            name: ingredient.name,
                            quantity: ingredient.quantity > 0
                                ? '${ingredient.quantity == ingredient.quantity.toInt() ? ingredient.quantity.toInt() : ingredient.quantity}${ingredient.unit.isNotEmpty ? ' ${ingredient.unit}' : ''}'
                                : '',
                          );
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(t.shoppingRecipeIngredientsAdded(1)),
                        ),
                      );
                    } catch (_) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(t.errorSomethingWentWrong)),
                      );
                    }
                  },
                ),
              ],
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

class _SocialInteractionRow extends ConsumerStatefulWidget {
  const _SocialInteractionRow({required this.recipe});
  final Recipe recipe;

  @override
  ConsumerState<_SocialInteractionRow> createState() =>
      _SocialInteractionRowState();
}

class _SocialInteractionRowState extends ConsumerState<_SocialInteractionRow> {
  bool? _isLikedOptimistic;
  int? _likesCountOptimistic;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    final isLiked = _isLikedOptimistic ?? widget.recipe.isLikedByMe;
    final likesCount = _likesCountOptimistic ?? widget.recipe.likesCount;

    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        _SocialButton(
          icon: isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
          label: '$likesCount',
          color: isLiked ? AppColors.error : null,
          onTap: () {
            setState(() {
              _isLikedOptimistic = !isLiked;
              _likesCountOptimistic = likesCount + (isLiked ? -1 : 1);
            });
            social.toggleLike(widget.recipe.id, widget.recipe.isLikedByMe);
          },
        ),
        _SocialButton(
          icon: CupertinoIcons.chat_bubble,
          label: '${widget.recipe.commentsCount}',
          onTap: () => _showComments(context, widget.recipe),
        ),
        _SocialButton(
          icon: widget.recipe.isSavedByMe
              ? CupertinoIcons.bookmark_fill
              : CupertinoIcons.bookmark,
          label: '',
          color: widget.recipe.isSavedByMe ? theme.colorScheme.primary : null,
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            final wasSaved = widget.recipe.isSavedByMe;
            await social.toggleSave(widget.recipe.id, wasSaved);
            if (context.mounted) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    wasSaved ? t.removedFromSaved : t.savedToCollection,
                  ),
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
          icon: widget.recipe.isPlanned
              ? CupertinoIcons.calendar_badge_plus
              : CupertinoIcons.calendar,
          label: '',
          color: widget.recipe.isPlanned ? AppColors.secondary : null,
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
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.1,
                ),
                child: Icon(
                  CupertinoIcons.chat_bubble_2,
                  color: theme.colorScheme.primary,
                ),
              ),
              title: Text(t.chatShareToSlera, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.pop(menuContext);
                _showChatSelectionSheet(context, ref);
              },
            ),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.secondary.withValues(
                  alpha: 0.1,
                ),
                child: Icon(
                  CupertinoIcons.share,
                  color: theme.colorScheme.secondary,
                ),
              ),
              title: Text(t.chatShareToOther, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.pop(menuContext);
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Check out this recipe on Slera: ${widget.recipe.title}\n\nDownload Slera to see more!',
                    subject: widget.recipe.title,
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  void _showChatSelectionSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.read(authStateProvider).value;

    AppBottomSheet.show(
      context: context,
      title: t.chatSendTo,
      useNavbarPadding: true,
      child: roomsAsync.when(
        data: (rooms) => Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.1,
                ),
                child: Icon(
                  CupertinoIcons.plus,
                  color: theme.colorScheme.primary,
                  size: 20,
                ),
              ),
              title: Text(t.newMessage, style: AppTypography.labelMedium),
              onTap: () {
                Navigator.pop(context);
                _showNewChatSearch(context);
              },
            ),
            const Divider(),
            ...rooms.map((room) {
              final otherParticipantId = room.participantIds.firstWhere(
                (id) => id != currentUser?.id,
                orElse: () => '',
              );
              final otherParticipantName =
                  room.participantNames[otherParticipantId] ?? 'Unknown';

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const UserAvatar(radius: 20, url: null),
                title: Text(
                  otherParticipantName,
                  style: AppTypography.labelMedium,
                ),
                trailing: const Icon(CupertinoIcons.paperplane, size: 18),
                onTap: () async {
                  Navigator.pop(context);
                  await ref
                      .read(chatControllerProvider)
                      .sendRecipe(roomId: room.id, recipe: widget.recipe);
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(t.chatSharedToChat)));
                  }
                },
              );
            }),
          ],
        ),
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Text(e.toString()),
      ),
    );
  }

  void _showNewChatSearch(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show(
      context: context,
      title: t.newMessage,
      useNavbarPadding: true,
      child: const UserSearchSheet(),
    );
  }

  void _showComments(BuildContext context, Recipe recipe) {
    AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.comments,
      scrollable: false,
      useNavbarPadding:
          false, // Recipe Detail usually doesn't have floating navbar
      child: _CommentSheetBody(recipe: recipe),
    );
  }

  void _showPlanOptions(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) {
    final social = ref.read(socialActionsProvider.notifier);
    final router = GoRouter.of(context);

    AppBottomSheet.show(
      context: context,
      title: t.planToCook,
      child: Builder(
        builder: (menuContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(CupertinoIcons.flame, color: AppColors.error),
              title: Text(t.activeCooking, style: AppTypography.labelMedium),
              onTap: () async {
                ref.read(cookingProvider.notifier).startCooking(widget.recipe);
                await social.togglePlan(
                  widget.recipe.id,
                  false,
                  type: 'cooking',
                );
                if (context.mounted) {
                  Navigator.pop(menuContext);
                  router.push(RouteNames.cooking, extra: widget.recipe);
                }
              },
            ),
            ListTile(
              leading: const Icon(
                CupertinoIcons.bolt_fill,
                color: AppColors.secondary,
              ),
              title: Text(t.cookAsap, style: AppTypography.labelMedium),
              onTap: () async {
                await social.togglePlan(widget.recipe.id, false, type: 'asap');
                if (context.mounted) {
                  Navigator.pop(menuContext);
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
              title: Text(t.quickPlan, style: AppTypography.labelMedium),
              onTap: () async {
                await social.togglePlan(
                  widget.recipe.id,
                  false,
                  type: 'planned',
                );
                if (context.mounted) {
                  Navigator.pop(menuContext);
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
            ListTile(
              leading: const Icon(CupertinoIcons.calendar_badge_plus),
              title: Text(t.scheduleMeal, style: AppTypography.labelMedium),
              onTap: () async {
                Navigator.pop(menuContext);
                final result = await MealPlanSchedulingSheet.show(
                  context: context,
                  recipeId: widget.recipe.id,
                  recipeTitle: widget.recipe.title,
                  defaultServings: widget.recipe.servings,
                );
                if (result != null && context.mounted) {
                  await social.togglePlan(
                    widget.recipe.id,
                    false,
                    type: result.type,
                    plannedFor: result.plannedFor,
                    servings: result.servings,
                    leftoversPlanned: result.leftoversPlanned,
                    leftoverServings: result.leftoverServings,
                  );
                  if (context.mounted) {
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
                }
              },
            ),
            if (widget.recipe.isPlanned)
              ListTile(
                leading: const Icon(
                  CupertinoIcons.trash,
                  color: AppColors.aiProcessing,
                ),
                title: Text(
                  t.remove,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.aiProcessing,
                  ),
                ),
                onTap: () async {
                  await social.togglePlan(widget.recipe.id, true);
                  if (context.mounted) {
                    Navigator.pop(menuContext);
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(t.removedFromPlan)));
                  }
                },
              ),
          ],
        ),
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
  final _focusNode = FocusNode();
  String? replyingToId;
  String? replyingToName;
  String? replyingToUserId;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Consumer(
      builder: (context, ref, _) {
        final commentsAsync = ref.watch(
          recipeCommentsProvider(widget.recipe.id),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: commentsAsync.when(
                data: (comments) => comments.isEmpty
                    ? Center(
                        child: AppEmptyState(
                          icon: CupertinoIcons.chat_bubble,
                          title: t.noCommentsYet,
                          message: t.startConversationAboutRecipe,
                          compact: true,
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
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
                              _focusNode.requestFocus();
                            },
                          );
                        },
                      ),
                loading: () => const Center(child: AppleLoadingIndicator()),
                error: (e, _) => Center(
                  child: Text(e.toString(), style: AppTypography.subheadline),
                ),
              ),
            ),
            if (replyingToName != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.replyingTo(replyingToName!),
                        style: AppTypography.footnote,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 16,
                      ),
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
                    child: AppTextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      hintText: t.addAComment,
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
                            .postComment(widget.recipe.id, text, parentId: pId);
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
    this.indentation = 0,
  });

  final RecipeComment comment;
  final String recipeId;
  final void Function(String id, String name, String userId) onReply;
  final int indentation;

  @override
  ConsumerState<_CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends ConsumerState<_CommentItem> {
  bool _showReplies = false;
  bool? _isLikedOptimistic;
  int? _likesCountOptimistic;
  bool _isEditing = false;
  late final TextEditingController _editController;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController(text: widget.comment.text);
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final profileAsync = ref.watch(userProfileProvider(widget.comment.userId));

    final isLiked = _isLikedOptimistic ?? widget.comment.isLikedByMe;
    final likesCount = _likesCountOptimistic ?? widget.comment.likesCount;

    final repliesAsync = _showReplies
        ? ref.watch(
            commentRepliesProvider((
              recipeId: widget.recipeId,
              commentId: widget.comment.id,
            )),
          )
        : const AsyncValue<List<RecipeComment>>.data([]);

    final isReply = widget.comment.parentId != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.md + (widget.indentation * 12),
            right: AppSpacing.md,
            top: AppSpacing.xs,
            bottom: AppSpacing.xs,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.indentation > 0)
                Container(
                  width: 1.5,
                  height: 38, // Increased height to connect
                  margin: const EdgeInsets.only(right: 12, top: 0),
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.7,
                  ),
                ),
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  context.push(
                    RouteNames.userProfilePath(widget.comment.userId),
                  );
                },
                child: UserAvatar(
                  url:
                      profileAsync.value?.avatarUrl ?? widget.comment.avatarUrl,
                  radius: isReply ? 12 : 16,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              Navigator.pop(context);
                              context.push(
                                RouteNames.userProfilePath(
                                  widget.comment.userId,
                                ),
                              );
                            },
                            child: Text(
                              profileAsync.value != null
                                  ? '@${profileAsync.value!.username}'
                                  : (widget.comment.username.isNotEmpty
                                        ? '@${widget.comment.username}'
                                        : widget.comment.displayName),
                              style: AppTypography.labelLarge.copyWith(
                                color: theme.colorScheme.primary,
                                fontSize: isReply ? 12 : 13,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatCommentTime(widget.comment.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(width: 4),
                        _CommentMenuButton(
                          comment: widget.comment,
                          recipeId: widget.recipeId,
                          onEdit: () => setState(() => _isEditing = true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    if (_isEditing)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _editController,
                            style: AppTypography.subheadline,
                            maxLines: null,
                            autofocus: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 8),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                onPressed: () => setState(() {
                                  _isEditing = false;
                                  _editController.text = widget.comment.text;
                                }),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () async {
                                  final newText = _editController.text.trim();
                                  if (newText.isNotEmpty &&
                                      newText != widget.comment.text) {
                                    await social.editComment(
                                      widget.recipeId,
                                      widget.comment.id,
                                      newText,
                                      parentId: widget.comment.parentId,
                                    );
                                  }
                                  setState(() => _isEditing = false);
                                },
                                child: const Text('Save'),
                              ),
                            ],
                          ),
                        ],
                      )
                    else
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
                          icon: isLiked
                              ? CupertinoIcons.heart_fill
                              : CupertinoIcons.heart,
                          label: likesCount > 0 ? '$likesCount' : t.likes,
                          color: isLiked ? AppColors.error : null,
                          onTap: () {
                            setState(() {
                              _isLikedOptimistic = !isLiked;
                              _likesCountOptimistic =
                                  likesCount + (isLiked ? -1 : 1);
                            });
                            social.toggleCommentLike(
                              widget.recipeId,
                              widget.comment.id,
                              widget.comment.isLikedByMe,
                              parentId: widget.comment.parentId,
                            );
                          },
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
                                color: theme.colorScheme.outlineVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _showReplies
                                    ? 'Hide replies'
                                    : 'View ${widget.comment.replyCount} ${widget.comment.replyCount == 1 ? 'reply' : 'replies'}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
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
            data: (replies) => Column(
              children: replies
                  .map(
                    (r) => _CommentItem(
                      comment: r,
                      recipeId: widget.recipeId,
                      onReply: widget.onReply,
                      indentation: widget.indentation + 1,
                    ),
                  )
                  .toList(),
            ),
            loading: () => const Padding(
              padding: EdgeInsets.only(left: 56, bottom: 8),
              child: AppleSmallLoadingIndicator(),
            ),
            error: (_, _) => const SizedBox.shrink(),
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

class _CommentMenuButton extends ConsumerWidget {
  const _CommentMenuButton({
    required this.comment,
    required this.recipeId,
    required this.onEdit,
  });
  final RecipeComment comment;
  final String recipeId;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentUser = ref.watch(authStateProvider).value;
    final isOwner = currentUser?.id == comment.userId;
    final social = ref.read(socialActionsProvider.notifier);

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis,
        size: 14,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onSelected: (value) async {
        final t = AppLocalizations.of(context)!;
        if (value == 'edit') {
          onEdit();
        } else if (value == 'delete') {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(t.deleteComment),
              content: Text(t.deleteCommentConfirmation),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(t.cancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    t.delete,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          );
          if (confirmed == true) {
            await social.deleteComment(
              recipeId,
              comment.id,
              parentId: comment.parentId,
            );
          }
        } else if (value == 'report') {
          ReportSheet.show(
            context: context,
            contentId: comment.id,
            contentType: 'comment',
          );
        } else if (value == 'block') {
          await social.blockUser(comment.userId);
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(t.userBlocked)));
          }
        }
      },
      itemBuilder: (context) {
        final t = AppLocalizations.of(context)!;
        return [
          if (isOwner) ...[
            PopupMenuItem(value: 'edit', child: Text(t.edit)),
            PopupMenuItem(
              value: 'delete',
              child: Text(
                t.delete,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          ] else ...[
            PopupMenuItem(value: 'report', child: Text(t.reportContent)),
            PopupMenuItem(value: 'block', child: Text(t.blockUser)),
          ],
        ];
      },
    );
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
          Icon(
            icon,
            size: 14,
            color: color ?? theme.colorScheme.onSurfaceVariant,
          ),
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
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: color ?? theme.colorScheme.onSurfaceVariant,
            ),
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
    final t = AppLocalizations.of(context)!;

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
                  t.cookRatings,
                  style: AppTypography.headline.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                TextButton(
                  onPressed: () => RatingListSheet.show(context, recipeId),
                  child: Text(t.viewAll, style: AppTypography.buttonMedium),
                ),
              ],
            ),
            SizedBox(
              height: 120,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final rating = RecipeRating.fromMap(
                    docs[index].id,
                    docs[index].data(),
                  );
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
    final t = AppLocalizations.of(context)!;
    final profileAsync = ref.watch(userProfileProvider(rating.userId));

    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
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
                    Text(rating.comment, style: AppTypography.footnote),
                  if (rating.notes != null && rating.notes!.isNotEmpty) ...[
                    if (rating.comment.isNotEmpty) const SizedBox(height: 4),
                    Text(
                      '${t.notes}: ${rating.notes!}',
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

class _RecipeCostSummary extends ConsumerWidget {
  const _RecipeCostSummary({required this.recipe, required this.scale});
  final Recipe recipe;
  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final costRequest = RecipeCostRequest.forRecipe(
      recipe,
      region: personalization.region,
      currency: personalization.currency,
    );
    final costState = ref.watch(recipeCostProvider(costRequest));

    if (costState.isLoading) {
      return const Center(child: AppleSmallLoadingIndicator());
    }

    if (costState.error != null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: theme.colorScheme.error.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              color: theme.colorScheme.error,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                t.recipeCostLoadError,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (costState.priceCount == 0 && costState.missingPriceCount == 0) {
      return const SizedBox.shrink();
    }

    final hasPrices = costState.priceCount > 0;
    final totalCost = costState.totalCost * scale;
    final scaledServings = (recipe.servings * scale).round().clamp(1, 1000);
    final pricePerServing = totalCost / scaledServings;
    final sourceLabel = _recipeCostSummaryLabel(t, costState);
    final trustSummary = PriceTrustSummary.fromRecipeResolutions(
      resolutions: costState.ingredientResolutions.values,
      missingCount: costState.missingPriceCount,
    );
    final pricedCount = trustSummary.pricedCount > 0
        ? trustSummary.pricedCount
        : costState.priceCount;
    final trustLine = t.recipeCostTrustLine(
      trustSummary.confidencePercent,
      trustSummary.missingCount,
      pricedCount,
      _recipeCostTrustScope(personalization, costState.currency),
    );
    final totalCostLabel = _formatRecipeCurrency(
      totalCost,
      costState.currency,
      personalization,
    );
    final perServingLabel = _formatRecipeCurrency(
      pricePerServing,
      costState.currency,
      personalization,
    );

    return InkWell(
      onTap: () => RecipeCostTierBreakdownSheet.show(
        context,
        recipe: recipe,
        scale: scale,
      ),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasPrices)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.totalEstimatedCost,
                          style: AppTypography.caption1,
                        ),
                        Text(
                          sourceLabel,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          trustLine,
                          style: AppTypography.caption2.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        totalCostLabel,
                        style: AppTypography.title3Emphasized.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        t.recipeCostPerServing(perServingLabel),
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            if (costState.missingPriceCount > 0) ...[
              if (hasPrices) ...[
                const SizedBox(height: AppSpacing.sm),
                Divider(
                  height: AppSpacing.md,
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.6,
                  ),
                ),
              ],
              _RecipeCostMissingPriceAction(recipe: recipe, state: costState),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecipeCostMissingPriceAction extends ConsumerWidget {
  const _RecipeCostMissingPriceAction({
    required this.recipe,
    required this.state,
  });

  final Recipe recipe;
  final RecipeCostState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final creditCost = AiCreditPolicy.costFor(
      AiCreditAction.recipePriceEstimate,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              CupertinoIcons.tag,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.recipeCostMissingPrices(state.missingPriceCount),
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    t.recipeCostGenerateCreditHint(creditCost),
                    style: AppTypography.caption2.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: state.canGenerateNationalEstimate
                ? () => _generateMissingPrices(context, ref, t)
                : null,
            icon: state.isGeneratingNationalEstimate
                ? const AppleSmallLoadingIndicator()
                : const Icon(CupertinoIcons.sparkles, size: 16),
            label: Text(
              state.isGeneratingNationalEstimate
                  ? t.recipeCostGeneratingMissing
                  : t.recipeCostGenerateMissing,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _generateMissingPrices(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations t,
  ) async {
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.recipeCostGenerateMissing,
      cost: AiCreditPolicy.costFor(AiCreditAction.recipePriceEstimate),
    );
    if (!confirmed || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final personalization =
        ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final costRequest = RecipeCostRequest.forRecipe(
      recipe,
      region: personalization.region,
      currency: personalization.currency,
    );
    final generatedCount = await ref
        .read(recipeCostProvider(costRequest).notifier)
        .generateMissingNationalPrices();
    if (!context.mounted) return;

    final latest = ref.read(recipeCostProvider(costRequest));
    messenger.showSnackBar(
      SnackBar(
        content: Text(_recipeCostGenerationSnack(t, latest, generatedCount)),
      ),
    );
  }
}

String _recipeCostGenerationSnack(
  AppLocalizations t,
  RecipeCostState state,
  int generatedCount,
) {
  if (generatedCount > 0) {
    return t.recipeCostGeneratedMissing(generatedCount);
  }

  if (state.generationRefunded) {
    return 'AI credit refunded because nothing usable was generated.';
  }

  return switch (state.generationDeniedReason) {
    AiCreditDenialReason.insufficientCredits => t.aiCreditsInsufficient,
    AiCreditDenialReason.dailyGuardrail => t.aiCreditsDailyGuardrail,
    AiCreditDenialReason.unauthenticated => t.notAuthenticated,
    AiCreditDenialReason.unavailable => t.aiCreditsUnavailable,
    AiCreditDenialReason.invalidAction => t.aiCreditsUnavailable,
    AiCreditDenialReason.unknown => t.recipeCostNoGeneratedPrices,
    null => t.recipeCostNoGeneratedPrices,
  };
}

String _recipeCostSummaryLabel(AppLocalizations t, RecipeCostState state) {
  final sources = state.ingredientResolutions.values
      .map((resolution) => resolution.source)
      .toSet();
  if (sources.length > 1) return t.recipeCostSourceMixed;
  if (sources.length == 1) {
    return _recipeCostSourceLabel(t, sources.single);
  }
  return state.isAiEstimated
      ? t.recipeCostSourceGeneratedNational
      : t.recipeCostBasedOnHistory(state.priceCount);
}

String _recipeCostSourceLabel(AppLocalizations t, IngredientCostSource source) {
  return switch (source) {
    IngredientCostSource.pantryLastPurchase => t.recipeCostSourcePantry,
    IngredientCostSource.manualShopping => t.recipeCostSourceManual,
    IngredientCostSource.localIndex => t.recipeCostSourceLocalIndex,
    IngredientCostSource.regionalIndex => t.recipeCostSourceRegionalIndex,
    IngredientCostSource.generatedNational =>
      t.recipeCostSourceGeneratedNational,
  };
}

String _recipeCostTrustScope(
  UserPersonalization personalization,
  String currency,
) {
  final city = personalization.city?.trim() ?? '';
  final region = personalization.region.trim();
  final resolvedCurrency = currency.trim().isNotEmpty
      ? currency.trim().toUpperCase()
      : personalization.currency.trim().toUpperCase();
  final parts = [
    if (city.isNotEmpty) city,
    if (region.isNotEmpty) region,
    if (resolvedCurrency.isNotEmpty) resolvedCurrency,
  ];
  return parts.isEmpty ? 'local kitchen' : parts.join(' · ');
}

String _formatRecipeCurrency(
  num amount,
  String currency,
  UserPersonalization personalization,
) {
  final resolvedCurrency = currency.trim().isNotEmpty
      ? currency.trim().toUpperCase()
      : personalization.currency.trim().toUpperCase();
  final userCurrency = personalization.currency.trim().toUpperCase();
  if (resolvedCurrency.isEmpty || resolvedCurrency == userCurrency) {
    return personalization.currencyFormat.format(amount);
  }
  final symbol = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
  return NumberFormat.currency(
    symbol: symbol == resolvedCurrency ? '$symbol ' : symbol,
    decimalDigits: amount % 1 == 0 ? 0 : 2,
    locale: resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US',
  ).format(amount);
}

List<String> _deduplicateImageUrls(List<String> urls) {
  final result = <String>[];
  final seenNormalized = <String>{};

  for (final url in urls) {
    if (url.isEmpty) continue;

    var normalized = url.toLowerCase().trim();

    // 1. YouTube specific deduplication (extract video ID)
    final ytMatch = RegExp(
      r'(?:youtube\.com|img\.youtube\.com|i\.ytimg\.com)\/(?:vi|shorts)\/([^/\?]+)',
    ).firstMatch(normalized);
    if (ytMatch != null) {
      final videoId = ytMatch.group(1);
      if (seenNormalized.contains('yt_$videoId')) {
        if (url.contains('maxres') &&
            !result.any((r) => r.contains('maxres') && r.contains(videoId!))) {
          result.removeWhere((r) => r.contains(videoId!));
          result.add(url);
        }
        continue;
      }
      seenNormalized.add('yt_$videoId');
      result.add(url);
      continue;
    }

    // 2. Query param stripping & common crop suffix detection
    var baseUri = Uri.tryParse(normalized);
    if (baseUri != null) {
      var cleanPath = baseUri.replace(queryParameters: {}).toString();
      cleanPath = cleanPath
          .replaceAll(
            RegExp(r'[-_](?:cropped|crop)(?:\d+x\d+)?(?=\.[a-z]{3,4}$)'),
            '',
          )
          .replaceAll(RegExp(r'-\d+x\d+(?=\.[a-z]{3,4}$)'), '');

      if (seenNormalized.contains(cleanPath)) {
        final isCropped =
            url.toLowerCase().contains('crop') ||
            RegExp(r'\d+x\d+').hasMatch(url);
        if (!isCropped) {
          result.removeWhere(
            (r) =>
                r.toLowerCase().contains(cleanPath) ||
                r.toLowerCase().contains('crop') ||
                RegExp(r'\d+x\d+').hasMatch(r),
          );
          result.add(url);
        }
        continue;
      }
      seenNormalized.add(cleanPath);
    }

    result.add(url);
  }
  return result;
}

class _HardwareSection extends StatelessWidget {
  const _HardwareSection({
    required this.requiredHardware,
    required this.userHardware,
  });

  final List<String> requiredHardware;
  final List<String> userHardware;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final missingHardware = requiredHardware
        .where(
          (h) => !userHardware.any(
            (u) =>
                u.toLowerCase().contains(h.toLowerCase()) ||
                h.toLowerCase().contains(u.toLowerCase()),
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.requiredHardware, style: AppTypography.title3Emphasized),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: requiredHardware.map((h) {
            final isMissing = missingHardware.contains(h);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isMissing
                    ? theme.colorScheme.errorContainer.withValues(alpha: 0.1)
                    : theme.colorScheme.primaryContainer.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: isMissing
                      ? theme.colorScheme.error.withValues(alpha: 0.3)
                      : theme.colorScheme.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isMissing
                        ? CupertinoIcons.exclamationmark_triangle
                        : CupertinoIcons.wrench,
                    size: 14,
                    color: isMissing
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    h,
                    style: AppTypography.subheadline.copyWith(
                      color: isMissing
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurface,
                      fontWeight: isMissing ? FontWeight.bold : null,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        if (missingHardware.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            t.missingHardwareWarning(missingHardware.join(', ')),
            style: AppTypography.caption1.copyWith(
              color: theme.colorScheme.error,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}

List<Recipe> _mergedVariationList({
  required Iterable<Recipe> inlineVariations,
  required Iterable<Recipe> publicVariations,
}) {
  final byKey = <String, Recipe>{};

  for (final variation in inlineVariations) {
    final key = variation.goalKey?.isNotEmpty == true
        ? variation.goalKey!
        : variation.id;
    byKey[key] = variation;
  }

  for (final variation in publicVariations) {
    final key = variation.goalKey?.isNotEmpty == true
        ? variation.goalKey!
        : variation.id;
    byKey[key] = variation;
  }

  final result = byKey.values.toList();
  result.sort((a, b) {
    final aTemplate = a.variationKind == 'template' ? 0 : 1;
    final bTemplate = b.variationKind == 'template' ? 0 : 1;
    if (aTemplate != bTemplate) return aTemplate - bTemplate;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return result;
}

class _InspiredBySection extends ConsumerWidget {
  const _InspiredBySection({
    required this.inspiredByRecipeId,
    this.variationRequest,
  });

  final String inspiredByRecipeId;
  final String? variationRequest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final parentRecipeAsync = ref.watch(
      recipeStreamProvider(inspiredByRecipeId),
    );

    return parentRecipeAsync.when(
      data: (parentRecipe) {
        if (parentRecipe == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: InkWell(
            onTap: () =>
                context.push(RouteNames.recipeDetailPath(inspiredByRecipeId)),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.arrow_turn_down_right,
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.inspiredBy(parentRecipe.title),
                          style: AppTypography.labelLarge,
                        ),
                        if (variationRequest != null &&
                            variationRequest!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            variationRequest!,
                            style: AppTypography.footnote.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_right,
                    color: theme.colorScheme.outline,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, s) => const SizedBox.shrink(),
    );
  }
}
