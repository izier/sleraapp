import 'package:share_plus/share_plus.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../../../shared/utils/allergen_dictionary.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../../app/router/route_names.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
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
import '../../../pantry/presentation/providers/pantry_providers.dart';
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
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final duration = recipeTotalDurationLabel(t, recipe);
    final pantryLines = ref.watch(pantryLinesProvider).asData?.value ?? [];
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();

    final missingCount = const RecipePantryMatcher().countMissing(
      recipe,
      pantryLines,
    );
    final locale = Localizations.localeOf(context).languageCode;

    final matchedAllergens = <String>[];
    final matchedProhibitions = <String>[];
    final matchedCustom = <String>[];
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
    for (final tag in personalization.customTags) {
      if (haystack.contains(tag.toLowerCase())) {
        matchedCustom.add(tag);
      }
    }

    final sortedTags = _sortTags(recipe.tags, personalization).map((t) {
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

    if (expanded) {
      final expandedCard = Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardRadius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: RecipeImage(
                      url:
                          recipe.mainImageUrl ??
                          (recipe.imageUrls.isNotEmpty
                              ? recipe.imageUrls.first
                              : null),
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  if (missingCount == 0 && recipe.ingredients.isNotEmpty)
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.checkmark_circle_fill,
                              color: AppColors.textOnPrimary,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              t.readyToCook,
                              style: AppTypography.footnoteEmphasized.copyWith(
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: AppSpacing.sm,
                    left: AppSpacing.sm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.overlayMid,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                      child: ratingWidget,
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
                              color: theme.colorScheme.onSurface,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        if (duration != null)
                          _Metric(icon: CupertinoIcons.timer, label: duration),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (recipe.sourceAuthor != null)
                      Row(
                        children: [
                          Icon(
                            CupertinoIcons.person_circle,
                            size: 14,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              t.byAuthor(recipe.sourceAuthor!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.footnoteEmphasized.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      )
                    else if (authorProfile != null)
                      Row(
                        children: [
                          UserAvatar(url: authorProfile!.avatarUrl, radius: 10),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              authorProfile!.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.footnote.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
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
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      author.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.footnote.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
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
                          color: theme.colorScheme.onSurfaceVariant,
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
                            color: theme.colorScheme.error,
                          ),
                        if (matchedProhibitions.isNotEmpty)
                          _TagBadge(
                            label: matchedProhibitions.first,
                            color: theme.colorScheme.tertiary,
                          ),
                        if (matchedCustom.isNotEmpty)
                          _TagBadge(
                            label: matchedCustom.first,
                            color: theme.colorScheme.outline,
                          ),
                        if (missingCount > 0)
                          _TagBadge(
                            label:
                                '${t.servingCountOther(missingCount).toString().replaceFirst(RegExp(r'\d+'), missingCount.toString()).split(' ').first} ${t.missingIngredients.toLowerCase()}',
                            color: theme.colorScheme.error,
                          )
                        else if (recipe.ingredients.isNotEmpty)
                          _TagBadge(
                            label: t.allIngredientsInStock,
                            color: AppColors.success,
                          ),
                        ...sortedTags
                            .take(6)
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
        ),
      );
      return RepaintBoundary(child: expandedCard);
    }

    final standardCard = Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment
                .start, // Align to top for static height consistency
            children: [
              RecipeImage(
                url:
                    recipe.mainImageUrl ??
                    (recipe.imageUrls.isNotEmpty
                        ? recipe.imageUrls.first
                        : null),
                width: 120, // Increased width
                height: 120, // Tallest possible height
                borderRadius: BorderRadius.circular(AppRadius.lg),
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
                            style: AppTypography.headline.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        ratingWidget,
                      ],
                    ),
                    const SizedBox(height: 2),
                    if (recipe.sourceAuthor != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          t.byAuthor(recipe.sourceAuthor!),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.footnoteEmphasized.copyWith(
                            color: theme.colorScheme.primary,
                            fontSize: 11,
                          ),
                        ),
                      )
                    else if (authorProfile != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                authorProfile!.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.footnote.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontSize: 11,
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
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        author.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.footnote.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontSize: 11,
                                        ),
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
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: 4,
                      children: [
                        if (matchedAllergens.isNotEmpty)
                          _TagBadge(
                            label: t.pantryAllergenWarning(
                              matchedAllergens.first,
                            ),
                            color: theme.colorScheme.error,
                          ),
                        if (matchedProhibitions.isNotEmpty)
                          _TagBadge(
                            label: matchedProhibitions.first,
                            color: theme.colorScheme.tertiary,
                          ),
                        if (matchedCustom.isNotEmpty)
                          _TagBadge(
                            label: matchedCustom.first,
                            color: theme.colorScheme.outline,
                          ),
                        ...RecipeTrustSignals.forRecipe(recipe)
                            .take(1)
                            .map(
                              (signal) => _TagBadge(
                                label: recipeTrustSignalLabel(t, signal),
                                color: theme.colorScheme.primary,
                              ),
                            ),
                        if (missingCount > 0)
                          _TagBadge(
                            label:
                                '$missingCount ${t.missingIngredients.toLowerCase()}',
                            color: theme.colorScheme.error,
                          )
                        else if (recipe.ingredients.isNotEmpty)
                          _TagBadge(
                            label: t
                                .allIngredientsInStock, // Changed back to correct label
                            color: AppColors.success,
                          ),
                        ...sortedTags
                            .take(3)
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
                          _Metric(icon: CupertinoIcons.timer, label: duration),
                          const SizedBox(width: AppSpacing.md),
                        ],
                        _Metric(
                          icon: CupertinoIcons.person_2,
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
        ),
      ),
    );
    return RepaintBoundary(child: standardCard);
  }

  List<String> _sortTags(List<String> tags, UserPersonalization prefs) {
    final sorted = List<String>.from(tags);
    sorted.sort((a, b) {
      final aMatch = prefs.cuisinePreferences.contains(a);
      final bMatch = prefs.cuisinePreferences.contains(b);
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
    final theme = Theme.of(context);
    final social = ref.read(socialActionsProvider.notifier);

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis_vertical,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      onSelected: (value) {
        if (value == 'save') {
          social.toggleSave(recipe.id, recipe.isSavedByMe);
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
          text: recipe.isSavedByMe ? t.removedFromSaved : t.saveToCollection,
          svgAsset: recipe.isSavedByMe
              ? SleraIcons.bookmarkFill
              : SleraIcons.bookmark,
          color: recipe.isSavedByMe ? theme.colorScheme.primary : null,
        ),
        const PopupMenuDivider(),
        SleraPopupMenuItem(
          value: 'cooking',
          text: t.activeCooking,
          svgAsset: SleraIcons.flame,
          color: AppColors.error,
        ),
        SleraPopupMenuItem(
          value: 'asap',
          text: t.cookAsap,
          svgAsset: SleraIcons.timer,
          color: AppColors.warning,
        ),
        SleraPopupMenuItem(
          value: 'planned',
          text: t.quickPlan,
          svgAsset: SleraIcons.calendar_schedule,
          color: theme.colorScheme.primary,
        ),
        SleraPopupMenuItem(
          value: 'schedule',
          text: t.scheduleMeal,
          svgAsset: SleraIcons.calendar,
          color: theme.colorScheme.secondary,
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
    final theme = Theme.of(context);

    AppBottomSheet.show(
      context: context,
      title: t.share,
      scrollable: false,
      useNavbarPadding: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Icon(
                CupertinoIcons.chat_bubble_2,
                color: theme.colorScheme.primary,
              ),
            ),
            title: Text(t.chatShareToSlera, style: AppTypography.labelMedium),
            onTap: () {
              Navigator.pop(context);
              _showChatSelectionSheet(context, ref);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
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
  const _RecipeRatingBadge({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final count = recipe.ratingCount;
    if (count <= 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return InkWell(
      onTap: () => RatingListSheet.show(context, recipe.id),
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(CupertinoIcons.star_fill, color: AppColors.star, size: 12),
          const SizedBox(width: 2),
          Text(
            recipe.ratingAverage.toStringAsFixed(1),
            style: AppTypography.footnoteEmphasized.copyWith(fontSize: 11),
          ),
          const SizedBox(width: 2),
          Text(
            '($count)',
            style: AppTypography.caption1.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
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
          style: AppTypography.caption1.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _TagBadge extends StatelessWidget {
  const _TagBadge({required this.label, this.color, this.onTap});
  final String label;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = color ?? theme.colorScheme.secondaryContainer;
    final textColor = color != null
        ? AppColors.textOnPrimary
        : theme.colorScheme.onSecondaryContainer;

    Widget content = Container(
      constraints: const BoxConstraints(maxWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: color != null ? 0.8 : 0.6),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption2Emphasized.copyWith(color: textColor),
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        child: content,
      );
    }

    return content;
  }
}
