import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/presentation/providers/social_provider.dart';

class RecipeCard extends ConsumerWidget {
  const RecipeCard({super.key, required this.recipe, this.onTap, this.expanded = false});
  final Recipe recipe;
  final VoidCallback? onTap;
  final bool expanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final duration = recipeTotalDurationLabel(t, recipe);
    final pantryLines = ref.watch(pantryLinesProvider).asData?.value ?? [];
    final personalization = ref.watch(personalizationProvider).asData?.value ?? UserPersonalization.empty();

    final missingCount = _countMissing(recipe.ingredients, pantryLines);
    final sortedTags = _sortTags(recipe.tags, personalization);
    final authorAsync = ref.watch(userProfileProvider(recipe.authorId));

    if (expanded) {
      return Card(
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
                      url: recipe.mainImageUrl ?? (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null),
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  if (missingCount == 0 && recipe.ingredients.isNotEmpty)
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(CupertinoIcons.checkmark_circle_fill, color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              t.readyToCook,
                              style: theme.textTheme.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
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
                            style: AppTypography.h4.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        if (duration != null)
                          _Metric(icon: CupertinoIcons.timer, label: duration),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    authorAsync.when(
                      data: (author) => author != null
                          ? Row(
                              children: [
                                UserAvatar(url: author.avatarUrl, radius: 10),
                                const SizedBox(width: 6),
                                Text(
                                  author.displayName,
                                  style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                                ),
                              ],
                            )
                          : const SizedBox.shrink(),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (recipe.description.isNotEmpty) ...[
                      Text(
                        recipe.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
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
                        if (missingCount > 0)
                          _TagBadge(
                            label: '${t.shoppingRecipeIngredientsAdded(missingCount).split(' ').take(2).join(' ')} missing',
                            color: theme.colorScheme.error,
                          )
                        else if (recipe.ingredients.isNotEmpty)
                          _TagBadge(
                            label: t.allIngredientsInStock,
                            color: Colors.green,
                          ),
                        ...sortedTags.take(3).map((tag) => _TagBadge(label: tag)),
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

    return Card(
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
            children: [
              RecipeImage(
                url: recipe.mainImageUrl ?? (recipe.imageUrls.isNotEmpty ? recipe.imageUrls.first : null),
                width: 84,
                height: 84,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              const SizedBox(width: AppSpacing.base),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h4.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    authorAsync.when(
                      data: (author) => author != null
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(
                                author.displayName,
                                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary, fontSize: 11),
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
                        style: AppTypography.bodySmall.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: 2,
                      children: [
                        if (missingCount > 0)
                          _TagBadge(
                            label: '$missingCount missing',
                            color: theme.colorScheme.error,
                          )
                        else if (recipe.ingredients.isNotEmpty)
                          _TagBadge(
                            label: t.readyToCook,
                            color: Colors.green,
                          ),
                        ...sortedTags.take(2).map((tag) => _TagBadge(label: tag)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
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
              Icon(
                CupertinoIcons.chevron_forward,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _countMissing(List<dynamic> recipeIngredients, List<dynamic> pantry) {
    if (pantry.isEmpty) return recipeIngredients.length;

    int missing = 0;
    final pantryNames = pantry.map((e) => e.displayName.toLowerCase()).toSet();

    for (final ing in recipeIngredients) {
      final name = ing.name.toLowerCase();
      if (!pantryNames.any((p) => p.contains(name) || name.contains(p))) {
        missing++;
      }
    }
    return missing;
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
    (total, step) => total + step.timers.fold(0, (sum, t) => sum + t),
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

class _TagBadge extends StatelessWidget {
  const _TagBadge({required this.label, this.color});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = color ?? theme.colorScheme.secondaryContainer;
    final textColor = color != null ? Colors.white : theme.colorScheme.onSecondaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: color != null ? 0.8 : 0.6),
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
