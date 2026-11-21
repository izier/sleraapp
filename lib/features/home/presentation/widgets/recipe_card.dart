import 'package:share_plus/share_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/widgets/step_youtube_embed.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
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
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../meal_planning/presentation/widgets/meal_plan_scheduling_sheet.dart';
import '../../../../shared/widgets/menus/slera_menu_item.dart';
import '../../../../app/theme/tokens/app_icons.dart';

final RegExp _firstDigitsRegex = RegExp(r'\d+');

class RecipeCard extends ConsumerWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    this.onTap,
    this.expanded = false,
    this.trailing,
    this.onTagTap,
    this.authorProfile,
  });
  final Recipe recipe;
  final VoidCallback? onTap;
  final bool expanded;
  final Widget? trailing;
  final ValueChanged<String>? onTagTap;
  final UserProfile? authorProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final duration = recipeTotalDurationLabel(t, recipe);
    final pantryIndex = ref.watch(pantryMatchIndexProvider);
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
    final authorAsync = recipe.sourceAuthor == null && authorProfile == null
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
      final expandedCard = SleraCard.elevated(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: RecipeImage(
                    url: cardImageUrl,
                    borderRadius: BorderRadius.zero,
                  ),
                ),
                if (missingCount == 0 && recipe.ingredients.isNotEmpty)
                  Positioned(
                    top: AppSpacing.sm,
                    right: AppSpacing.sm,
                    child: SleraBadge(
                      label: t.readyToCook,
                      tone: SleraBadgeTone.success,
                      icon: AppIcons.checkCircle,
                      solid: true,
                    ),
                  ),
                Positioned(
                  bottom: AppSpacing.sm,
                  left: AppSpacing.sm,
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
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          recipe.title,
                          style: AppTypography.headline.copyWith(
                            color: ext.textPrimary,
                          ),
                        ),
                      ),
                      if (duration != null)
                        _Metric(icon: AppIcons.timer, label: duration),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (recipe.sourceAuthor != null)
                    Row(
                      children: [
                        AppIcon(
                          AppIcons.profile,
                          size: AppIconSize.xs,
                          color: ext.primaryText,
                        ),
                        const SizedBox(width: AppSpacing.xs6),
                        Expanded(
                          child: Text(
                            t.byAuthor(recipe.sourceAuthor!),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.footnoteEmphasized.copyWith(
                              color: ext.primaryText,
                            ),
                          ),
                        ),
                      ],
                    )
                  else if (authorProfile != null)
                    Row(
                      children: [
                        UserAvatar(url: authorProfile!.avatarUrl, radius: 10),
                        const SizedBox(width: AppSpacing.xs6),
                        Flexible(
                          child: Text(
                            authorProfile!.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.footnote.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        UserTierBadge(
                          tier: authorProfile!.subscriptionTier,
                          size: 13,
                        ),
                      ],
                    )
                  else
                    authorAsync.when(
                      data: (author) => author != null
                          ? Row(
                              children: [
                                UserAvatar(url: author.avatarUrl, radius: 10),
                                const SizedBox(width: AppSpacing.xs6),
                                Flexible(
                                  child: Text(
                                    author.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.footnote.copyWith(
                                      color: ext.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                UserTierBadge(
                                  tier: author.subscriptionTier,
                                  size: 13,
                                ),
                              ],
                            )
                          : const SizedBox.shrink(),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  RecipeTrustLabels(recipe: recipe, maxLabels: 3),
                  const SizedBox(height: AppSpacing.sm),
                  if (recipe.description.isNotEmpty) ...[
                    Text(
                      recipe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnote.copyWith(
                        color: ext.textSecondary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (matchedAllergens.isNotEmpty)
                        _TagBadge(
                          label: t.pantryAllergenWarning(
                            matchedAllergens.first,
                          ),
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
                      if (missingCount > 0)
                        _TagBadge(
                          label:
                              '${t.servingCountOther(missingCount).toString().replaceFirst(_firstDigitsRegex, missingCount.toString()).split(' ').first} ${t.missingIngredients.toLowerCase()}',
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
                ],
              ),
            ),
          ],
        ),
      );
      return RepaintBoundary(child: expandedCard);
    }

    final standardCard = SleraCard.elevated(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      onTap: onTap,
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start, // Align to top for static height consistency
        children: [
          Builder(
            builder: (context) {
              final thumbSize =
                  MediaQuery.sizeOf(context).width < 400 ? 100.0 : 116.0;
              return RecipeImage(
                url: cardImageUrl,
                width: thumbSize,
                height: thumbSize,
                borderRadius: AppRadius.mediaRadius,
              );
            },
          ),
          const SizedBox(width: AppSpacing.base),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, // Keep column compact
              children: [
                Row(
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
                    ratingWidget,
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                if (recipe.sourceAuthor != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                    child: Text(
                      t.byAuthor(recipe.sourceAuthor!),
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
                Row(
                  children: [
                    if (duration != null) ...[
                      _Metric(icon: AppIcons.timer, label: duration),
                      const SizedBox(width: AppSpacing.md),
                    ],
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

    return PopupMenuButton<String>(
      icon: AppIcon(
        AppIcons.ellipsisVertical,
        color: ext.textSecondary,
        size: AppIconSize.control,
      ),
      onSelected: (value) {
        if (value == 'save') {
          social.toggleSave(recipe.id, isSaved);
        } else if (value == 'share') {
          _shareRecipe(context, ref);
        } else if (value == 'schedule') {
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
        } else {
          social.togglePlan(recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        SleraPopupMenuItem(
          value: 'save',
          text: isSaved ? t.removedFromSaved : t.saveRecipe,
          svgAsset: isSaved ? SleraIcons.bookmarkFill : SleraIcons.bookmark,
          color: isSaved ? ext.primaryText : null,
        ),
        const PopupMenuDivider(),
        SleraPopupMenuItem(
          value: 'cooking',
          text: t.activeCooking,
          svgAsset: SleraIcons.flame,
          color: ext.errorText,
        ),
        SleraPopupMenuItem(
          value: 'asap',
          text: t.cookAsap,
          svgAsset: SleraIcons.timer,
          color: ext.warningText,
        ),
        SleraPopupMenuItem(
          value: 'planned',
          text: t.quickPlan,
          svgAsset: SleraIcons.calendar_schedule,
          color: ext.primaryText,
        ),
        SleraPopupMenuItem(
          value: 'schedule',
          text: t.scheduleMeal,
          svgAsset: SleraIcons.calendar,
          color: ext.infoText,
        ),
        const PopupMenuDivider(),
        SleraPopupMenuItem(
          value: 'share',
          text: t.share,
          svgAsset: SleraIcons.share,
        ),
      ],
    );
  }

  void _shareRecipe(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    AppBottomSheet.show(
      context: context,
      title: t.share,
      scrollable: false,
      useNavbarPadding: true,
      child: SleraGroupedSection(
        children: [
          SleraListTile(
            leadingIcon: AppIcons.chat,
            leadingTone: ext.primaryText,
            title: t.chatShareToSlera,
            onTap: () {
              Navigator.pop(context);
              _showChatSelectionSheet(context, ref);
            },
          ),
          SleraListTile(
            leadingIcon: AppIcons.share,
            leadingTone: ext.warningText,
            title: t.chatShareToOther,
            onTap: () {
              Navigator.pop(context);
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
    );
  }

  void _showChatSelectionSheet(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final roomsAsync = ref.watch(chatRoomsProvider);
    final currentUser = ref.read(authStateProvider).value;

    AppBottomSheet.show(
      context: context,
      title: t.chatSendTo,
      useNavbarPadding: true,
      child: roomsAsync.when(
        data: (rooms) => SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.add,
              leadingTone: ext.primaryText,
              title: t.newMessage,
              onTap: () {
                Navigator.pop(context);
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
                  Navigator.pop(context);
                  await ref
                      .read(chatControllerProvider)
                      .sendRecipe(roomId: room.id, recipe: recipe);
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
        Text(
          label,
          style: AppTypography.caption2.copyWith(color: ext.textSecondary),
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
