import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/route_names.dart';
import '../../../../../app/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../../shared/widgets/layout/slera_card.dart';
import '../../../../recipe/presentation/providers/pantry_recipe_matcher_provider.dart';
import '../../../../shopping/presentation/providers/shopping_list_provider.dart';

class PantryReadyToCookShelf extends ConsumerWidget {
  const PantryReadyToCookShelf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref.watch(pantryMatchedRecipesProvider);
    if (matches.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.outlined(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppRadius.md,
      borderColor: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: AppIcon(
                  AppIcons.cook,
                  selected: true,
                  color: theme.colorScheme.primary,
                  size: AppIconSize.inline,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            t.readyToCookTitle,
                            style: AppTypography.subheadlineEmphasized,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        SleraBadge(
                          label: t.readyToCookShelfBadge(matches.length),
                          tone: SleraBadgeTone.primary,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.readyToCookSubtitle,
                      style: AppTypography.caption2.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Horizontal Recipe Cards Carousel
          SizedBox(
            height: 275,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: matches.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final match = matches[index];
                return _PantryMatchCard(match: match);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PantryMatchCard extends ConsumerWidget {
  const _PantryMatchCard({required this.match});

  final PantryRecipeMatch match;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;
    final t = AppLocalizations.of(context)!;
    final recipe = match.recipe;

    final hasImage = recipe.mainImageUrl != null && recipe.mainImageUrl!.isNotEmpty;

    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: match.isPerfectMatch
              ? AppColors.success.withValues(alpha: 0.5)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: match.isPerfectMatch ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image / Header Box
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.md),
            ),
            child: SizedBox(
              height: 105,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasImage)
                    Image.network(
                      recipe.mainImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _FallbackRecipeGradient(theme: theme),
                    )
                  else
                    _FallbackRecipeGradient(theme: theme),

                  // Top gradient shadow
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.overlayMid,
                          AppColors.transparent,
                        ],
                        stops: [0.0, 0.6],
                      ),
                    ),
                  ),

                  // Servings Pill (Top Right)
                  Positioned(
                    top: AppSpacing.xs,
                    right: AppSpacing.xs,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.overlayMid,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Text(
                        recipe.servings == 1
                            ? t.servingCountOne
                            : t.servingCountOther(recipe.servings),
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: AppColors.textOnDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content Box
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    recipe.title,
                    style: AppTypography.caption1Emphasized.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),

                  // Match Status Badge
                  if (match.isPerfectMatch)
                    SleraBadge(
                      label: t.perfectPantryMatch,
                      tone: SleraBadgeTone.success,
                      icon: AppIcons.verifiedSeal,
                      compact: true,
                      showBorder: true,
                    )
                  else
                    SleraBadge(
                      label: t.missingItemsCount(match.missingCount),
                      tone: SleraBadgeTone.warning,
                      icon: AppIcons.warning,
                      compact: true,
                      showBorder: true,
                    ),

                  // Zero-Waste Rescue Badge (if applicable)
                  if (match.isRescuingPerishables) ...[
                    const SizedBox(height: AppSpacing.xxs * 2),
                    SleraBadge(
                      label: t.zeroWasteRescueBadge(
                        match.rescuedIngredients.first.displayName,
                      ),
                      tone: SleraBadgeTone.error,
                      icon: AppIcons.tasteRescue,
                      compact: true,
                    ),
                  ],

                  const Spacer(),

                  // Quick Action for Missing Item or Cook Now Button
                  if (!match.isPerfectMatch && match.missingIngredients.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InkWell(
                        onTap: () async {
                          final missingIng = match.missingIngredients.first;
                          await ref.read(shoppingListControllerProvider).addItem(
                            name: missingIng.name,
                            quantity: missingIng.quantity > 0
                                ? '${missingIng.quantity % 1 == 0 ? missingIng.quantity.round() : missingIng.quantity} ${missingIng.unit}'.trim()
                                : '',
                          );
                          if (context.mounted) {
                            SleraToast.success(
                              context,
                              t.addedItemToShoppingToast(missingIng.name),
                              actionLabel: t.tapToView,
                              openRoute: '${RouteNames.kitchen}?tab=shopping',
                            );
                          }
                        },
                        borderRadius: AppRadius.pillRadius,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                            borderRadius: AppRadius.pillRadius,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(
                                AppIcons.addToCart,
                                size: AppIconSize.inline - 5,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xxs * 2),
                              Flexible(
                                child: Text(
                                  '+ Belanja ${match.missingIngredients.first.name}',
                                  style: AppTypography.caption2Emphasized.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Mulai Masak Button
                  SleraButton.tonal(
                    width: double.infinity,
                    size: SleraButtonSize.small,
                    label: t.cookNowAction,
                    onPressed: () => context.push('/recipe/${recipe.id}'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackRecipeGradient extends StatelessWidget {
  const _FallbackRecipeGradient({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.3),
            theme.colorScheme.primaryContainer,
          ],
        ),
      ),
      child: Center(
        child: AppIcon(
          AppIcons.aiSparkles,
          size: AppIconSize.feature,
          color: theme.colorScheme.primary.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}
