import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/open_food_facts_product.dart';
import 'nutriscore_badge.dart';
import 'nutrition_facts_card.dart';

/// Detailed Product Nutrition and OpenFoodFacts Information Modal Sheet.
class ProductNutritionSheet extends StatelessWidget {
  const ProductNutritionSheet({super.key, required this.product});
  final OpenFoodFactsProduct product;

  static Future<void> show(BuildContext context, OpenFoodFactsProduct product) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProductNutritionSheet(product: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.md,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Column(
        children: [
          // Header with Drag Handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                // Product Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (product.imageUrl != null)
                      ClipRRect(
                        borderRadius: AppRadius.cardRadius,
                        child: CachedNetworkImage(
                          imageUrl: product.imageUrl!,
                          width: 80,
                          height: 80,
                          fit: BoxFit.contain,
                          placeholder: (_, _) => Container(
                            width: 80,
                            height: 80,
                            color: theme.colorScheme.surfaceContainerHighest,
                          ),
                          errorWidget: (_, _, _) => Container(
                            width: 80,
                            height: 80,
                            color: theme.colorScheme.surfaceContainerHighest,
                            child: const Icon(CupertinoIcons.barcode_viewfinder),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: AppRadius.cardRadius,
                        ),
                        child: const Icon(CupertinoIcons.barcode_viewfinder, size: 36),
                      ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (product.brand != null)
                            Text(
                              product.brand!,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          Text(
                            product.name,
                            style: AppTypography.title3Emphasized,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (product.quantity != null)
                            Text(
                              product.quantity!,
                              style: AppTypography.caption1.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              if (product.nutriScore != null)
                                NutriScoreBadge(grade: product.nutriScore!, size: NutriScoreSize.small),
                              if (product.novaGroup != null) ...[
                                const SizedBox(width: 6),
                                NovaGroupBadge(group: product.novaGroup!),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.lg),

                // Full Nutrition Facts Card (if available)
                if (product.nutrition != null) ...[
                  NutritionFactsCard(
                    nutrition: product.nutrition!,
                    showServingToggle: false,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: AppRadius.cardRadius,
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Center(
                      child: Text(
                        t.noNutritionData,
                        style: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Ingredients List Section
                if (product.ingredientsText != null && product.ingredientsText!.isNotEmpty) ...[
                  Text(t.ingredientsList, style: AppTypography.subheadlineEmphasized),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: AppRadius.cardRadius,
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Text(
                      product.ingredientsText!,
                      style: AppTypography.caption1.copyWith(height: 1.4),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Allergens Section
                if (product.allergens.isNotEmpty) ...[
                  Text(t.allergenWarning, style: AppTypography.subheadlineEmphasized),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: product.allergens.map((allergy) {
                      final clean = allergy.replaceAll('en:', '').replaceAll('id:', '');
                      return Chip(
                        label: Text(clean, style: const TextStyle(fontSize: 12)),
                        backgroundColor: AppColors.error.withValues(alpha: 0.1),
                        side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Barcode Identifier Footer
                Center(
                  child: Text(
                    'Barcode: ${product.barcode} • OpenFoodFacts',
                    style: AppTypography.caption2.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
