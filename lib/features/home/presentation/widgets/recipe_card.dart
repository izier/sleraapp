import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';

class RecipeCard extends ConsumerWidget {
  const RecipeCard({super.key, required this.recipe, this.onTap});
  final Recipe recipe;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final duration = recipeTotalDurationLabel(t, recipe);
    final pantryLines = ref.watch(pantryLinesProvider).asData?.value ?? [];
    final personalization = ref.watch(personalizationProvider).asData?.value ?? UserPersonalization.empty();

    final missingCount = _countMissing(recipe.ingredients, pantryLines);
    final sortedTags = _sortTags(recipe.tags, personalization);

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
                width: 76,
                height: 76,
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
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      recipe.description.isEmpty
                          ? _ingredientCountLabel(t, recipe.ingredients.length)
                          : recipe.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (missingCount > 0)
                          _TagBadge(
                            label: '$missingCount items missing',
                            color: theme.colorScheme.error,
                          ),
                        ...sortedTags.take(3).map((tag) => _TagBadge(label: tag)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (duration != null)
                          _Metric(icon: CupertinoIcons.timer, label: duration),
                        _Metric(
                          icon: CupertinoIcons.person_2,
                          label: _servingCountLabel(t, recipe.servings),
                        ),
                        _Metric(
                          icon: CupertinoIcons.square_list,
                          label: _itemCountLabel(t, recipe.ingredients.length),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  CupertinoIcons.chevron_forward,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  size: 16,
                ),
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
    // Prioritize tags that match user's cuisine preferences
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
  // Max cap at 23:59:59 - remove days
  final displayHours = hours > 23 ? 23 : hours;
  final h = displayHours == 1 ? t.hourCountOne : t.hourCountOther(displayHours);
  if (remainingMinutes == 0) return h;
  final m = remainingMinutes == 1
      ? t.minuteCountOne
      : t.minuteCountOther(remainingMinutes);
  return '$h $m';
}

String _ingredientCountLabel(AppLocalizations t, int n) =>
    n == 1 ? t.ingredientCountOne : t.ingredientCountOther(n);

String _servingCountLabel(AppLocalizations t, int n) =>
    n == 1 ? t.servingCountOne : t.servingCountOther(n);

String _itemCountLabel(AppLocalizations t, int n) =>
    n == 1 ? t.itemCountOne : t.itemCountOther(n);

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.7),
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
        color: bgColor.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
