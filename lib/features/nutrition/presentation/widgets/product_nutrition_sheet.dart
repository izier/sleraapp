import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../domain/entities/open_food_facts_product.dart';
import 'nutriscore_badge.dart';
import 'nutrition_facts_card.dart';

/// Detailed Product Nutrition and OpenFoodFacts Information Modal Sheet.
class ProductNutritionSheet extends StatelessWidget {
  const ProductNutritionSheet({super.key, required this.product});
  final OpenFoodFactsProduct product;

  static Future<void> show(BuildContext context, OpenFoodFactsProduct product) {
    return AppBottomSheet.show<void>(
      context: context,
      scrollable: false,
      maxHeightFactor: 0.88,
      child: ProductNutritionSheet(product: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Product Header Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (product.imageUrl != null)
                ClipRRect(
                  borderRadius: AppRadius.mdRadius,
                  child: CachedNetworkImage(
                    imageUrl: product.imageUrl!,
                    width: 80,
                    height: 80,
                    fit: BoxFit.contain,
                    memCacheWidth: 240,
                    placeholder: (_, _) => Container(
                      width: 80,
                      height: 80,
                      color: ext.surfaceAltColor,
                    ),
                    errorWidget: (_, _, _) => Container(
                      width: 80,
                      height: 80,
                      color: ext.surfaceAltColor,
                      child: Center(
                        child: AppIcon(
                          AppIcons.barcode,
                          size: AppIconSize.nav,
                          color: ext.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: ext.surfaceAltColor,
                    borderRadius: AppRadius.mdRadius,
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.barcode,
                      size: AppIconSize.feature,
                      color: ext.textSecondary,
                    ),
                  ),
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
                          color: ext.primaryText,
                        ),
                      ),
                    Text(
                      product.name,
                      style: AppTypography.title3Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (product.quantity != null)
                      Text(
                        product.quantity!,
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs6),
                    Row(
                      children: [
                        if (product.nutriScore != null)
                          NutriScoreBadge(
                            grade: product.nutriScore!,
                            size: NutriScoreSize.small,
                          ),
                        if (product.novaGroup != null) ...[
                          const SizedBox(width: AppSpacing.xs6),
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
            SleraCard.outlined(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Center(
                child: Text(
                  t.noNutritionData,
                  style: AppTypography.subheadline.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Ingredients List Section
          if (product.ingredientsText != null &&
              product.ingredientsText!.isNotEmpty) ...[
            Text(
              t.ingredientsList,
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SleraCard.outlined(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                product.ingredientsText!,
                style: AppTypography.caption1.copyWith(
                  color: ext.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Allergens Section
          if (product.allergens.isNotEmpty) ...[
            Text(
              t.allergenWarning,
              style: AppTypography.subheadlineEmphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: product.allergens.map((allergy) {
                final clean = allergy.replaceAll('en:', '').replaceAll('id:', '');
                return SleraBadge(
                  label: clean,
                  tone: SleraBadgeTone.error,
                  showBorder: true,
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Barcode Identifier Footer
          Center(
            child: Text(
              '${t.barcodeLabel(product.barcode)} • OpenFoodFacts',
              style: AppTypography.caption2.copyWith(
                color: ext.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
