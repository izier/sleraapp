import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/widgets/step_youtube_embed.dart';
import '../../../plates/presentation/widgets/share_plate_sheet.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../domain/services/user_feed_affinity_service.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/social/social_action_bar.dart';
import '../../../../shared/widgets/social/threaded_comments_sheet.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/tag_translator.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/presentation/providers/social_provider.dart';
import '../../../recipe/domain/services/recipe_trust_signals.dart';
import '../../../recipe/presentation/widgets/rating_list_sheet.dart';
import '../../../recipe/presentation/widgets/recipe_trust_labels.dart';
import '../../../social/presentation/providers/repost_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import '../../../../app/theme/tokens/app_icons.dart';

class RecipeCard extends ConsumerWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    this.onTap,
    this.expanded = false,
    this.gridLayout = false,
    this.trailing,
    this.onTagTap,
    this.authorProfile,
  });
  final Recipe recipe;
  final VoidCallback? onTap;
  final bool expanded;
  final bool gridLayout;
  final Widget? trailing;
  final ValueChanged<String>? onTagTap;
  final UserProfile? authorProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final duration = recipeTotalDurationLabel(t, recipe);
    final pantryIndex = ref.watch(pantryMatchIndexWithStaplesProvider);
    final cardPrefs = ref.watch(
      personalizationProvider.select((s) {
        final p = s.asData?.value;
        if (p == null) {
          return (
            allergies: const <String>[],
            foodProhibitions: const <String>[],
            customTags: const <String>[],
            cuisinePreferences: const <String>[],
          );
        }
        return (
          allergies: p.allergies,
          foodProhibitions: p.foodProhibitions,
          customTags: p.customTags,
          cuisinePreferences: p.cuisinePreferences,
        );
      }),
    );

    final missingCount = const RecipePantryMatcher().countMissingWithIndex(
      recipe,
      pantryIndex,
    );
    final locale = Localizations.localeOf(context).languageCode;

    final matchedAllergens = <String>[];
    final matchedProhibitions = <String>[];
    final matchedCustom = <String>[];
    final hasDietaryChecks =
        cardPrefs.allergies.isNotEmpty ||
        cardPrefs.foodProhibitions.isNotEmpty ||
        cardPrefs.customTags.isNotEmpty;
    if (hasDietaryChecks) {
      final haystack =
          '${recipe.title} ${recipe.description} ${recipe.ingredients.map((e) => e.name).join(' ')}'
              .toLowerCase();

      if (cardPrefs.allergies.isNotEmpty ||
          cardPrefs.foodProhibitions.isNotEmpty) {
        final risks = AllergenDictionary.matchDietaryRisks(
          haystack: haystack,
          allergies: cardPrefs.allergies,
          prohibitions: cardPrefs.foodProhibitions,
        );
        matchedAllergens.addAll(risks.allergies);
        matchedProhibitions.addAll(risks.prohibitions);
      }
      for (final tag in cardPrefs.customTags) {
        if (haystack.contains(tag.toLowerCase())) {
          matchedCustom.add(tag);
        }
      }
    }

    final sortedTags = _sortTags(
      recipe.tags,
      cardPrefs.cuisinePreferences,
    ).map((t) {
      final translated = TagTranslator.translate(t, locale);
      return translated.isEmpty
          ? translated
          : translated[0].toUpperCase() + translated.substring(1).toLowerCase();
    }).toList();
    final resolvedSourceAuthor = recipe.resolvedSourceAuthor;
    final authorAsync = resolvedSourceAuthor == null && authorProfile == null
        ? ref.watch(userProfileProvider(recipe.authorId))
        : const AsyncData<UserProfile?>(null);

    final actualTrailing = trailing ?? _StandardRecipeMenu(recipe: recipe);

    final ratingWidget = _RecipeRatingBadge(recipe: recipe);
    final cardImageUrl =
        recipe.mainImageUrl ??
        recipe.thumbnailUrl ??
        (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null) ??
        youtubeVideoThumbnailUrl(recipe.videoUrl ?? recipe.sourceUrl);

    if (expanded) {
      return _SocialExpandedRecipeCard(
        recipe: recipe,
        onTap: onTap ?? () => context.push(RouteNames.recipeDetailPath(recipe.id)),
        trailing: actualTrailing,
        authorProfile: authorProfile ?? authorAsync.asData?.value,
        missingCount: missingCount,
        duration: duration,
        matchedAllergens: matchedAllergens,
        matchedProhibitions: matchedProhibitions,
        matchedCustom: matchedCustom,
        sortedTags: sortedTags,
        onTagTap: onTagTap,
      );
    }

    if (gridLayout) {
      return _buildGridCard(
        context: context,
        ext: ext,
        t: t,
        cardImageUrl: cardImageUrl,
        actualTrailing: actualTrailing,
        resolvedSourceAuthor: resolvedSourceAuthor,
        effectiveAuthor: authorProfile ?? authorAsync.asData?.value,
        missingCount: missingCount,
        duration: duration,
        matchedAllergens: matchedAllergens,
        matchedProhibitions: matchedProhibitions,
        matchedCustom: matchedCustom,
        sortedTags: sortedTags,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        if (availableWidth < 300.0) {
          return _buildGridCard(
            context: context,
            ext: ext,
            t: t,
            cardImageUrl: cardImageUrl,
            actualTrailing: actualTrailing,
            resolvedSourceAuthor: resolvedSourceAuthor,
            effectiveAuthor: authorProfile ?? authorAsync.asData?.value,
            missingCount: missingCount,
            duration: duration,
            matchedAllergens: matchedAllergens,
            matchedProhibitions: matchedProhibitions,
            matchedCustom: matchedCustom,
            sortedTags: sortedTags,
          );
        }

        final isCompactCard = availableWidth < 360.0;
        final thumbSize = isCompactCard
            ? 84.0
            : (availableWidth < 400.0 ? 96.0 : 112.0);

        final standardCard = SleraCard.elevated(
          padding: EdgeInsets.all(
            isCompactCard ? AppSpacing.base : AppSpacing.cardPadding,
          ),
          onTap: onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment
                .start, // Align to top for static height consistency
            children: [
              RecipeImage(
                url: cardImageUrl,
                width: thumbSize,
                height: thumbSize,
                borderRadius: AppRadius.mediaRadius,
              ),
              SizedBox(width: isCompactCard ? AppSpacing.sm : AppSpacing.base),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, // Keep column compact
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        recipe.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.calloutEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    if (recipe.ratingCount > 0) ...[
                      const SizedBox(width: AppSpacing.xs),
                      ratingWidget,
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                if (recipe.resolvedSourceAuthor != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                    child: Text(
                      t.byAuthor(recipe.resolvedSourceAuthor!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  )
                else if (authorProfile != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            authorProfile!.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2Emphasized.copyWith(
                              color: ext.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        UserTierBadge(
                          tier: authorProfile!.subscriptionTier,
                          size: 12,
                        ),
                      ],
                    ),
                  )
                else
                  authorAsync.when(
                    data: (author) => author != null
                        ? Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xxs,
                            ),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    author.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption2Emphasized
                                        .copyWith(color: ext.primaryText),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                UserTierBadge(
                                  tier: author.subscriptionTier,
                                  size: 12,
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                if (recipe.description.isNotEmpty)
                  Text(
                    recipe.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.footnote.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (matchedAllergens.isNotEmpty)
                      _TagBadge(
                        label: t.pantryAllergenWarning(matchedAllergens.first),
                        tone: SleraBadgeTone.error,
                      ),
                    if (matchedProhibitions.isNotEmpty)
                      _TagBadge(
                        label: matchedProhibitions.first,
                        tone: SleraBadgeTone.warning,
                      ),
                    if (matchedCustom.isNotEmpty)
                      _TagBadge(
                        label: matchedCustom.first,
                        tone: SleraBadgeTone.neutral,
                      ),
                    ...RecipeTrustSignals.forRecipe(recipe)
                        .take(1)
                        .map(
                          (signal) => _TagBadge(
                            label: recipeTrustSignalLabel(t, signal),
                            tone: SleraBadgeTone.primary,
                          ),
                        ),
                    if (missingCount > 0)
                      _TagBadge(
                        label: t.missingItemsCount(missingCount),
                        tone: SleraBadgeTone.error,
                      )
                    else if (recipe.ingredients.isNotEmpty)
                      _TagBadge(
                        label: t.allIngredientsInStock,
                        tone: SleraBadgeTone.success,
                      ),
                    ...sortedTags
                        .take(2)
                        .map(
                          (tag) => _TagBadge(
                            label: tag,
                            onTap: onTagTap != null
                                ? () => onTagTap!(tag)
                                : null,
                          ),
                        ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (duration != null)
                      _Metric(icon: AppIcons.timer, label: duration),
                    _Metric(
                      icon: AppIcons.people,
                      label: _servingCountLabel(t, recipe.servings),
                    ),
                  ],
                ),
              ],
            ),
          ),
                  const SizedBox(width: AppSpacing.xs),
                  actualTrailing,
                ],
              ),
            );
        return RepaintBoundary(child: standardCard);
      },
    );
  }

  Widget _buildGridCard({
    required BuildContext context,
    required AppThemeExtension ext,
    required AppLocalizations t,
    required String? cardImageUrl,
    required Widget actualTrailing,
    required String? resolvedSourceAuthor,
    required UserProfile? effectiveAuthor,
    required int missingCount,
    required String? duration,
    required List<String> matchedAllergens,
    required List<String> matchedProhibitions,
    required List<String> matchedCustom,
    required List<String> sortedTags,
  }) {
    final hasImage = cardImageUrl != null && cardImageUrl.trim().isNotEmpty;
    final showReadyOverlay = missingCount == 0 && recipe.ingredients.isNotEmpty;

    final badges = <Widget>[
      if (matchedAllergens.isNotEmpty)
        _TagBadge(
          label: t.pantryAllergenWarning(matchedAllergens.first),
          tone: SleraBadgeTone.error,
        )
      else if (matchedProhibitions.isNotEmpty)
        _TagBadge(
          label: matchedProhibitions.first,
          tone: SleraBadgeTone.warning,
        )
      else if (matchedCustom.isNotEmpty)
        _TagBadge(
          label: matchedCustom.first,
          tone: SleraBadgeTone.neutral,
        ),
      ...RecipeTrustSignals.forRecipe(recipe).take(1).map(
        (signal) => _TagBadge(
          label: recipeTrustSignalLabel(t, signal),
          tone: SleraBadgeTone.primary,
        ),
      ),
      if (missingCount > 0 && recipe.ingredients.isNotEmpty)
        _TagBadge(
          label: t.missingItemsCount(missingCount),
          tone: SleraBadgeTone.error,
        ),
      ...sortedTags.take(2).map(
        (tag) => _TagBadge(
          label: tag,
          onTap: onTagTap != null ? () => onTagTap!(tag) : null,
        ),
      ),
    ];

    return RepaintBoundary(
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: hasImage
                      ? RecipeImage(
                          url: cardImageUrl,
                          width: double.infinity,
                          height: double.infinity,
                          borderRadius: BorderRadius.zero,
                        )
                      : Container(
                          color: ext.surfaceAltColor,
                          child: Center(
                            child: AppIcon(
                              AppIcons.recipes,
                              size: AppIconSize.hero,
                              color: ext.textTertiary,
                            ),
                          ),
                        ),
                ),
                Positioned(
                  top: AppSpacing.xs,
                  left: AppSpacing.xs,
                  right: AppSpacing.xs,
                  child: Row(
                    children: [
                      Expanded(
                        child: showReadyOverlay
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: SleraBadge(
                                  label: t.readyToCook,
                                  tone: SleraBadgeTone.success,
                                  icon: AppIcons.checkCircle,
                                  compact: true,
                                  solid: true,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        decoration: BoxDecoration(
                          color: ext.cardColor.withValues(alpha: 0.90),
                          shape: BoxShape.circle,
                        ),
                        child: actualTrailing,
                      ),
                    ],
                  ),
                ),
                if (recipe.ratingCount > 0)
                  Positioned(
                    bottom: AppSpacing.xs,
                    left: AppSpacing.xs,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs6,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.overlayMid,
                        borderRadius: AppRadius.xsRadius,
                      ),
                      child: _RecipeRatingBadge(recipe: recipe, onDark: true),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.calloutEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  if (resolvedSourceAuthor != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      t.byAuthor(resolvedSourceAuthor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ] else if (effectiveAuthor != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            effectiveAuthor.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2Emphasized.copyWith(
                              color: ext.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        UserTierBadge(
                          tier: effectiveAuthor.subscriptionTier,
                          size: 12,
                        ),
                      ],
                    ),
                  ],
                  if (badges.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: badges.take(3).toList(growable: false),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (duration != null)
                        _Metric(icon: AppIcons.timer, label: duration),
                      _Metric(
                        icon: AppIcons.people,
                        label: _servingCountLabel(t, recipe.servings),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _sortTags(
    List<String> tags,
    List<String> cuisinePreferences,
  ) {
    if (cuisinePreferences.isEmpty || tags.length < 2) return tags;
    final sorted = List<String>.from(tags);
    sorted.sort((a, b) {
      final aMatch = cuisinePreferences.contains(a);
      final bMatch = cuisinePreferences.contains(b);
      if (aMatch && !bMatch) return -1;
      if (!aMatch && bMatch) return 1;
      return 0;
    });
    return sorted;
  }
}

String? recipeTotalDurationLabel(AppLocalizations t, Recipe recipe) {
  final seconds = recipe.steps.fold<int>(
    0,
    (total, step) => total + step.timers.fold(0, (int sum, t) => sum + t),
  );
  if (seconds <= 0) return null;
  return friendlyDurationLabel(t, Duration(seconds: seconds));
}

String friendlyDurationLabel(AppLocalizations t, Duration duration) {
  final seconds = duration.inSeconds;
  if (seconds < 60) {
    return seconds == 1 ? t.secondCountOne : t.secondCountOther(seconds);
  }

  final minutes = (seconds / 60).round();
  if (minutes < 60) {
    return minutes == 1 ? t.minuteCountOne : t.minuteCountOther(minutes);
  }

  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;
  final displayHours = hours > 23 ? 23 : hours;
  final h = displayHours == 1 ? t.hourCountOne : t.hourCountOther(displayHours);
  if (remainingMinutes == 0) return h;
  final m = remainingMinutes == 1
      ? t.minuteCountOne
      : t.minuteCountOther(remainingMinutes);
  return '$h $m';
}

String _servingCountLabel(AppLocalizations t, int n) =>
    n == 1 ? t.servingCountOne : t.servingCountOther(n);

class _StandardRecipeMenu extends ConsumerWidget {
  const _StandardRecipeMenu({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final parentId = RecipeSocialOverridesNotifier.parentId(recipe.id);
    final overrideIsSaved = ref.watch(
      recipeSocialOverridesProvider.select((map) => map[parentId]?.isSaved),
    );
    final savedInSet = ref.watch(
      userSavedRecipeIdsProvider.select(
        (asyncIds) => asyncIds.value?.contains(parentId),
      ),
    );
    final isSaved = overrideIsSaved ?? savedInSet ?? recipe.isSavedByMe;

    return SleraIconButton.ghost(
      appIcon: AppIcons.more,
      size: SleraIconButtonSize.small,
      iconColor: ext.textSecondary,
      tooltip: t.menu,
      onPressed: () => AppBottomSheet.showActionMenu(
        context: context,
        items: [
          SleraActionSheetItem(
            title: isSaved ? t.removeFromSaved : t.saveRecipe,
            svgAsset: isSaved ? SleraIcons.bookmarkFill : SleraIcons.bookmark,
            iconColor: isSaved ? ext.primaryText : null,
            onTap: () => social.toggleSave(recipe.id, isSaved),
          ),
          SleraActionSheetItem(
            title: t.activeCooking,
            svgAsset: SleraIcons.flame,
            iconColor: ext.errorText,
            showDividerBefore: true,
            onTap: () => social.togglePlan(recipe.id, false, type: 'cooking'),
          ),
          SleraActionSheetItem(
            title: t.cookAsap,
            svgAsset: SleraIcons.timer,
            iconColor: ext.warningText,
            onTap: () => social.togglePlan(recipe.id, false, type: 'asap'),
          ),
          SleraActionSheetItem(
            title: t.quickPlan,
            svgAsset: SleraIcons.calendar_schedule,
            iconColor: ext.primaryText,
            onTap: () => social.togglePlan(recipe.id, false, type: 'planned'),
          ),
          SleraActionSheetItem(
            title: t.scheduleMeal,
            svgAsset: SleraIcons.calendar,
            iconColor: ext.infoText,
            onTap: () {
              MealPlanSchedulingSheet.show(
                context: context,
                recipeId: recipe.id,
                recipeTitle: recipe.title,
                defaultServings: recipe.servings,
              ).then((result) {
                if (result != null) {
                  social.togglePlan(
                    recipe.id,
                    false,
                    type: result.type,
                    plannedFor: result.plannedFor,
                    servings: result.servings,
                    leftoversPlanned: result.leftoversPlanned,
                    leftoverServings: result.leftoverServings,
                  );
                }
              });
            },
          ),
          SleraActionSheetItem(
            title: t.share,
            svgAsset: SleraIcons.share,
            showDividerBefore: true,
            onTap: () => _shareRecipe(context, ref),
          ),
        ],
      ),
    );
  }

  void _shareRecipe(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;

    AppBottomSheet.show(
      context: context,
      title: t.share,
      scrollable: false,
      useNavbarPadding: true,
      child: Builder(
        builder: (sheetContext) => SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.chat,
              title: t.chatShareToSlera,
              onTap: () {
                Navigator.of(sheetContext, rootNavigator: true).pop();
                _showChatSelectionSheet(context, ref);
              },
            ),
            SleraListTile(
              leadingIcon: AppIcons.share,
              title: t.chatShareToOther,
              onTap: () {
                Navigator.of(sheetContext, rootNavigator: true).pop();
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Check out this recipe on Slera: ${recipe.title}\n\nDownload Slera to see more!',
                    subject: recipe.title,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChatSelectionSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final rootChatController = ref.read(chatControllerProvider);

    AppBottomSheet.show(
      context: context,
      title: t.chatSendTo,
      useNavbarPadding: true,
      child: Consumer(
        builder: (sheetContext, sheetRef, _) {
          final roomsAsync = sheetRef.watch(chatRoomsProvider);
          final currentUser = sheetRef.watch(authStateProvider).value;

          return roomsAsync.when(
            data: (rooms) => SleraGroupedSection(
              children: [
                SleraListTile(
                  leadingIcon: AppIcons.add,
                  title: t.newMessage,
                  onTap: () {
                    Navigator.of(sheetContext, rootNavigator: true).pop();
                    _showNewChatSearch(context);
                  },
                ),
                ...rooms.map((room) {
                  final otherParticipantId = room.participantIds.firstWhere(
                    (id) => id != currentUser?.id,
                    orElse: () => '',
                  );
                  final otherParticipantName =
                      room.participantNames[otherParticipantId] ?? 'Unknown';

                  return SleraListTile(
                    leading: const UserAvatar(radius: 20, url: null),
                    title: otherParticipantName,
                    trailing: AppIcon(
                      AppIcons.send,
                      size: AppIconSize.control,
                      color: ext.textSecondary,
                    ),
                    onTap: () async {
                      Navigator.of(sheetContext, rootNavigator: true).pop();
                      await rootChatController.sendRecipe(
                        roomId: room.id,
                        recipe: recipe,
                      );
                      if (context.mounted) {
                        SleraToast.success(
                          context,
                          t.chatSharedToChat,
                          actionLabel: t.openChat,
                          openRoute: RouteNames.chatRoom,
                          openExtra: {
                            'roomId': room.id,
                            'otherParticipantName': otherParticipantName,
                          },
                        );
                      }
                    },
                  );
                }),
              ],
            ),
            loading: () => const Center(child: AppleLoadingIndicator()),
            error: (e, _) => Text(e.toString()),
          );
        },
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
}

class _RecipeRatingBadge extends StatelessWidget {
  const _RecipeRatingBadge({required this.recipe, this.onDark = false});
  final Recipe recipe;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final count = recipe.ratingCount;
    if (count <= 0) return const SizedBox.shrink();

    final ext = AppThemeExtension.of(context);
    return InkWell(
      onTap: () => RatingListSheet.show(context, recipe.id),
      borderRadius: AppRadius.xsRadius,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(
            AppIcons.star,
            selected: true,
            color: AppColors.star,
            size: AppIconSize.micro,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            recipe.ratingAverage.toStringAsFixed(1),
            style: AppTypography.caption2Emphasized.copyWith(
              color: onDark ? AppColors.textOnDark : ext.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            '($count)',
            style: AppTypography.caption2.copyWith(
              color: onDark ? AppColors.textSecondaryDark : ext.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label});
  final AppIconPair icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: AppIconSize.micro, color: ext.primaryText),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption2.copyWith(color: ext.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _TagBadge extends StatelessWidget {
  const _TagBadge({
    required this.label,
    this.tone = SleraBadgeTone.neutral,
    this.onTap,
  });
  final String label;
  final SleraBadgeTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final badge = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 168),
      child: SleraBadge(label: label, tone: tone, compact: true),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillRadius,
        child: badge,
      );
    }

    return badge;
  }
}

class _SocialExpandedRecipeCard extends ConsumerStatefulWidget {
  const _SocialExpandedRecipeCard({
    required this.recipe,
    required this.onTap,
    required this.trailing,
    required this.authorProfile,
    required this.missingCount,
    required this.duration,
    required this.matchedAllergens,
    required this.matchedProhibitions,
    required this.matchedCustom,
    required this.sortedTags,
    this.onTagTap,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final Widget trailing;
  final UserProfile? authorProfile;
  final int missingCount;
  final String? duration;
  final List<String> matchedAllergens;
  final List<String> matchedProhibitions;
  final List<String> matchedCustom;
  final List<String> sortedTags;
  final ValueChanged<String>? onTagTap;

  @override
  ConsumerState<_SocialExpandedRecipeCard> createState() =>
      _SocialExpandedRecipeCardState();
}

class _SocialExpandedRecipeCardState
    extends ConsumerState<_SocialExpandedRecipeCard> {
  final PageController _carouselController = PageController();
  int _carouselIndex = 0;

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  List<String> _collectImages(Recipe recipe) {
    final seen = <String>{};
    final result = <String>[];
    void addIfValid(String? raw) {
      final clean = raw?.trim() ?? '';
      if (clean.isNotEmpty && seen.add(clean)) {
        result.add(clean);
      }
    }

    addIfValid(recipe.mainImageUrl);
    for (final url in recipe.imageUrls) {
      addIfValid(url);
    }
    addIfValid(recipe.thumbnailUrl);
    if (result.isEmpty) {
      addIfValid(youtubeVideoThumbnailUrl(recipe.videoUrl ?? recipe.sourceUrl));
    }
    return result;
  }

  void _showRepostOrQuoteSheet(BuildContext context, bool isReposted) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final recipe = widget.recipe;

    AppBottomSheet.showActionMenu(
      context: context,
      title: t.repostRecipeAction,
      items: [
        SleraActionSheetItem(
          title: isReposted ? t.removeRepost : t.repostRecipeAction,
          svgAsset: isReposted ? SleraIcons.repostFill : SleraIcons.repost,
          iconColor: isReposted ? ext.successText : ext.primaryText,
          onTap: () async {
            final added = await ref
                .read(repostControllerProvider)
                .toggleRepost(
                  targetId: recipe.id,
                  targetType: 'recipe',
                  targetTitle: recipe.title,
                  targetImageUrl:
                      recipe.mainImageUrl ??
                      (recipe.imageUrls.isNotEmpty
                          ? recipe.imageUrls.first
                          : null),
                  originalAuthorId: recipe.authorId,
                  originalAuthorName: recipe.authorName ?? recipe.sourceAuthor,
                );
            if (context.mounted) {
              if (added) {
                await ref
                    .read(userFeedAffinityServiceProvider)
                    .recordRecipeInteraction(recipe, weight: 5.0);
                if (context.mounted) {
                  SleraToast.success(context, t.repostRecipeSuccess);
                }
              } else {
                SleraToast.info(context, t.repostRemoved);
              }
            }
          },
        ),
        SleraActionSheetItem(
          title: t.quoteWithPlateAction,
          appIcon: AppIcons.star,
          iconColor: ext.starColor,
          onTap: () => SharePlateSheet.show(
            context,
            recipeId: recipe.id,
            recipeTitle: recipe.title,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final recipe = widget.recipe;
    final images = _collectImages(recipe);
    final hasVideo = recipe.videoUrl != null && recipe.videoUrl!.isNotEmpty;

    final social = ref.read(socialActionsProvider.notifier);
    final parentId = RecipeSocialOverridesNotifier.parentId(recipe.id);
    final override = ref.watch(
      recipeSocialOverridesProvider.select((map) => map[parentId]),
    );
    final savedInSet = ref.watch(
      userSavedRecipeIdsProvider.select(
        (asyncIds) => asyncIds.value?.contains(parentId),
      ),
    );

    final isLiked = override?.isLiked ?? recipe.isLikedByMe;
    final likesCount = resolveDisplayedSocialCount(
      serverCount: recipe.likesCount,
      delta: override?.likesDelta ?? 0,
      isActive: isLiked,
    );
    final isSaved = override?.isSaved ?? savedInSet ?? recipe.isSavedByMe;
    final isReposted =
        override?.isReposted ??
        ref.watch(isItemRepostedProvider(recipe.id)).asData?.value ??
        false;
    final repostsCount = resolveDisplayedSocialCount(
      serverCount: recipe.repostsCount,
      delta: override?.repostsDelta ?? 0,
      isActive: isReposted,
    );

    final dateLabel = recipe.sourceType == 'imported'
        ? null
        : DateFormat.MMMd(
            Localizations.localeOf(context).toLanguageTag(),
          ).format(recipe.createdAt);
    final author = widget.authorProfile;
    final resolvedSourceAuthor = recipe.resolvedSourceAuthor;
    final authorLabel =
        resolvedSourceAuthor ??
        (author?.displayName.isNotEmpty == true
            ? author!.displayName
            : (recipe.authorName?.isNotEmpty == true
                  ? recipe.authorName!
                  : 'Slera'));
    final canOpenProfile =
        resolvedSourceAuthor == null &&
        recipe.authorId.isNotEmpty &&
        recipe.authorId != 'external_source';

    return RepaintBoundary(
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        onTap: () {
          ref
              .read(userFeedAffinityServiceProvider)
              .recordRecipeInteraction(recipe, weight: 1.0);
          widget.onTap();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildAuthorHeader(
              context: context,
              ext: ext,
              t: t,
              author: author,
              authorLabel: authorLabel,
              dateLabel: dateLabel,
              canOpenProfile: canOpenProfile,
              recipeId: recipe.authorId,
              showRecipeBadge: images.isEmpty,
            ),
            if (images.isNotEmpty) ...[
              _buildMediaCarousel(
                context: context,
                t: t,
                recipe: recipe,
                images: images,
                hasVideo: hasVideo,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.cardPadding,
                  AppSpacing.sm,
                  AppSpacing.cardPadding,
                  AppSpacing.xs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headline.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    if (recipe.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        recipe.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.footnote.copyWith(
                          color: ext.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    _buildMetaAndCueRow(
                      t: t,
                      ext: ext,
                      recipe: recipe,
                      includeIngredientCount: false,
                    ),
                  ],
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.cardPadding,
                  AppSpacing.xxs,
                  AppSpacing.cardPadding,
                  AppSpacing.xs,
                ),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: ext.surfaceAltColor,
                    borderRadius: AppRadius.mdRadius,
                    border: Border.all(color: ext.borderHairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              recipe.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.headline.copyWith(
                                color: ext.textPrimary,
                              ),
                            ),
                          ),
                          if (recipe.ratingCount > 0) ...[
                            const SizedBox(width: AppSpacing.sm),
                            _RecipeRatingBadge(recipe: recipe),
                          ],
                        ],
                      ),
                      if (recipe.description.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          recipe.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.footnote.copyWith(
                            color: ext.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      _buildMetaAndCueRow(
                        t: t,
                        ext: ext,
                        recipe: recipe,
                        includeIngredientCount: true,
                      ),
                      if (recipe.ingredients.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          recipe.ingredients
                              .take(4)
                              .map((ing) => ing.name.trim())
                              .where((n) => n.isNotEmpty)
                              .join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            SocialActionBar(
              isLiked: isLiked,
              likesCount: likesCount,
              onLikeTap: () {
                if (!requireSignedInUser(context, ref)) return;
                if (!isLiked) {
                  ref
                      .read(userFeedAffinityServiceProvider)
                      .recordRecipeInteraction(recipe, weight: 3.0);
                }
                social.toggleLike(recipe.id, isLiked);
              },
              commentsCount:
                  (recipe.commentsCount + (override?.commentsDelta ?? 0)).clamp(
                    0,
                    1 << 30,
                  ),
              onCommentTap: () {
                ref
                    .read(userFeedAffinityServiceProvider)
                    .recordRecipeInteraction(recipe, weight: 2.0);
                ThreadedCommentsSheet.showForRecipe(
                  context,
                  recipeId: recipe.id,
                );
              },
              isReposted: isReposted,
              repostsCount: repostsCount,
              onRepostTap: () {
                if (!requireSignedInUser(context, ref)) return;
                _showRepostOrQuoteSheet(context, isReposted);
              },
              isSaved: isSaved,
              onSaveTap: () {
                if (!requireSignedInUser(context, ref)) return;
                if (!isSaved) {
                  ref
                      .read(userFeedAffinityServiceProvider)
                      .recordRecipeInteraction(recipe, weight: 4.0);
                }
                social.toggleSave(recipe.id, isSaved);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthorHeader({
    required BuildContext context,
    required AppThemeExtension ext,
    required AppLocalizations t,
    required UserProfile? author,
    required String authorLabel,
    required String? dateLabel,
    required bool canOpenProfile,
    required String recipeId,
    required bool showRecipeBadge,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.cardPadding,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: canOpenProfile
                  ? () => context.push(RouteNames.userProfilePath(recipeId))
                  : null,
              borderRadius: AppRadius.smRadius,
              child: Row(
                children: [
                  UserAvatar(url: author?.avatarUrl, radius: 16),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                authorLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadlineEmphasized
                                    .copyWith(color: ext.textPrimary),
                              ),
                            ),
                            if (author != null) ...[
                              const SizedBox(width: AppSpacing.xs),
                              UserTierBadge(
                                tier: author.subscriptionTier,
                                size: 13,
                              ),
                            ],
                          ],
                        ),
                        if (dateLabel != null && dateLabel.isNotEmpty)
                          Text(
                            dateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showRecipeBadge) ...[
            SleraBadge(
              label: t.recipe,
              tone: SleraBadgeTone.primary,
              compact: true,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          widget.trailing,
        ],
      ),
    );
  }

  Widget _buildMediaCarousel({
    required BuildContext context,
    required AppLocalizations t,
    required Recipe recipe,
    required List<String> images,
    required bool hasVideo,
  }) {
    return Stack(
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: images.length == 1
              ? RecipeImage(
                  url: images.first,
                  borderRadius: BorderRadius.zero,
                )
              : PageView.builder(
                  controller: _carouselController,
                  physics: const BouncingScrollPhysics(),
                  itemCount: images.length,
                  onPageChanged: (index) =>
                      setState(() => _carouselIndex = index),
                  itemBuilder: (context, index) => RecipeImage(
                    url: images[index],
                    borderRadius: BorderRadius.zero,
                  ),
                ),
        ),
        if (hasVideo ||
            (widget.missingCount == 0 && recipe.ingredients.isNotEmpty))
          Positioned(
            top: AppSpacing.sm,
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            child: Row(
              children: [
                if (hasVideo)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs6,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.overlayMid,
                      borderRadius: AppRadius.pillRadius,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppIcon(
                          AppIcons.play,
                          selected: true,
                          color: AppColors.textOnDark,
                          size: AppIconSize.micro,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          t.chatVideo,
                          style: AppTypography.caption2Emphasized.copyWith(
                            color: AppColors.textOnDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                const Spacer(),
                if (widget.missingCount == 0 && recipe.ingredients.isNotEmpty)
                  Flexible(
                    child: SleraBadge(
                      label: t.readyToCook,
                      tone: SleraBadgeTone.success,
                      icon: AppIcons.checkCircle,
                      solid: true,
                    ),
                  ),
              ],
            ),
          ),
        if (recipe.ratingCount > 0 || images.length > 1)
          Positioned(
            bottom: AppSpacing.sm,
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            child: Row(
              children: [
                if (recipe.ratingCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs6,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.overlayMid,
                      borderRadius: AppRadius.xsRadius,
                    ),
                    child: _RecipeRatingBadge(recipe: recipe, onDark: true),
                  )
                else
                  const SizedBox.shrink(),
                if (images.length > 1)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < images.length; i++)
                              Container(
                                width: i == _carouselIndex ? 14 : 6,
                                height: 6,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: i == _carouselIndex
                                      ? AppColors.textOnDark
                                      : AppColors.textOnDark.withValues(
                                          alpha: 0.45,
                                        ),
                                  borderRadius: AppRadius.pillRadius,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (images.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs6,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.overlayMid,
                      borderRadius: AppRadius.pillRadius,
                    ),
                    child: Text(
                      '${_carouselIndex + 1}/${images.length}',
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: AppColors.textOnDark,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMetaAndCueRow({
    required AppLocalizations t,
    required AppThemeExtension ext,
    required Recipe recipe,
    required bool includeIngredientCount,
  }) {
    Widget? cueBadge;
    if (widget.matchedAllergens.isNotEmpty) {
      cueBadge = _TagBadge(
        label: t.pantryAllergenWarning(widget.matchedAllergens.first),
        tone: SleraBadgeTone.error,
      );
    } else if (widget.matchedProhibitions.isNotEmpty) {
      cueBadge = _TagBadge(
        label: widget.matchedProhibitions.first,
        tone: SleraBadgeTone.warning,
      );
    } else if (recipe.ingredients.isNotEmpty && widget.missingCount == 0) {
      cueBadge = _TagBadge(
        label: t.readyToCook,
        tone: SleraBadgeTone.success,
      );
    } else if (recipe.ingredients.isNotEmpty && widget.missingCount <= 2) {
      cueBadge = _TagBadge(
        label: t.missingItemsCount(widget.missingCount),
        tone: SleraBadgeTone.warning,
      );
    } else if (widget.sortedTags.isNotEmpty) {
      final firstTag = widget.sortedTags.first;
      cueBadge = _TagBadge(
        label: firstTag,
        onTap: widget.onTagTap != null ? () => widget.onTagTap!(firstTag) : null,
      );
    }

    final metricsWrap = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (widget.duration != null)
          _Metric(icon: AppIcons.timer, label: widget.duration!),
        _Metric(
          icon: AppIcons.people,
          label: _servingCountLabel(t, recipe.servings),
        ),
        if (includeIngredientCount && recipe.ingredients.isNotEmpty)
          Text(
            t.ingredientCountLabel(recipe.ingredients.length),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption1.copyWith(
              color: ext.textSecondary,
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 300) {
          return Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.duration != null)
                _Metric(icon: AppIcons.timer, label: widget.duration!),
              _Metric(
                icon: AppIcons.people,
                label: _servingCountLabel(t, recipe.servings),
              ),
              if (includeIngredientCount && recipe.ingredients.isNotEmpty)
                Text(
                  t.ingredientCountLabel(recipe.ingredients.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ?cueBadge,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: metricsWrap),
            if (cueBadge != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Flexible(flex: 0, child: cueBadge),
            ],
          ],
        );
      },
    );
  }
}
