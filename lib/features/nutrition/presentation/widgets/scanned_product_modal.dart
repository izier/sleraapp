import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../domain/entities/open_food_facts_product.dart';
import 'nutriscore_badge.dart';
import 'product_nutrition_sheet.dart';

/// Modal sheet shown immediately when a barcode is scanned.
class ScannedProductModal extends ConsumerWidget {
  const ScannedProductModal({super.key, required this.product});
  final OpenFoodFactsProduct product;

  static Future<void> show(BuildContext context, OpenFoodFactsProduct product) {
    return AppBottomSheet.show<void>(
      context: context,
      scrollable: true,
      child: ScannedProductModal(product: product),
    );
  }

  Future<void> _addToPantry(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            barcode: product.barcode,
            storeName: product.stores.isNotEmpty ? product.stores.first : null,
            draft: (
              name: product.displayName,
              amount: 1.0,
              unit: product.quantity ?? 'pcs',
              confidence: ConfidenceLevel.high,
            ),
          );
      if (context.mounted) {
        Navigator.of(context).pop();
        SleraToast.success(
          context,
          t.addedProductToPantry(product.displayName),
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=pantry',
        );
      }
    } catch (_) {
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  Future<void> _addToShoppingList(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;

    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: product.displayName,
            quantity: product.quantity ?? '1 pack',
            category: product.category ?? 'Other',
            storageType: 'Pantry',
            storeName: product.stores.isNotEmpty ? product.stores.first : null,
          );
      if (context.mounted) {
        Navigator.of(context).pop();
        SleraToast.success(
          context,
          t.shoppingItemAdded,
          actionLabel: t.tapToView,
          openRoute: '${RouteNames.kitchen}?tab=shopping',
        );
      }
    } catch (_) {
      if (context.mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  void _findRecipes(BuildContext context) {
    Navigator.of(context).pop();
    final searchQuery = product.name.split(' ').take(2).join(' ');
    context.push('${RouteNames.search}?q=${Uri.encodeComponent(searchQuery)}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final personalization = ref.watch(personalizationProvider).asData?.value;
    final userProhibitions = personalization?.allergies ?? [];

    final matchedAllergens = product.findMatchedAllergens(userProhibitions);
    final hasAllergenWarning = matchedAllergens.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Allergen Warning Alert Banner
        if (hasAllergenWarning) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SleraCard.outlined(
              padding: const EdgeInsets.all(AppSpacing.sm),
              color: ext.errorBg,
              borderColor: ext.errorText.withValues(alpha: 0.35),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.warning,
                    selected: true,
                    color: ext.errorText,
                    size: AppIconSize.control,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      t.containsAllergens(matchedAllergens.join(', ')),
                      style: AppTypography.caption1Emphasized.copyWith(
                        color: ext.errorText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // Product Tile
        Row(
          children: [
            if (product.imageUrl != null)
              ClipRRect(
                borderRadius: AppRadius.mdRadius,
                child: CachedNetworkImage(
                  imageUrl: product.imageUrl!,
                  width: 64,
                  height: 64,
                  fit: BoxFit.contain,
                  memCacheWidth: 192,
                ),
              )
            else
              Container(
                width: 64,
                height: 64,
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
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      if (product.nutriScore != null)
                        NutriScoreBadge(
                          grade: product.nutriScore!,
                          size: NutriScoreSize.small,
                        ),
                      if (product.nutrition?.calories != null) ...[
                        const SizedBox(width: AppSpacing.xs6),
                        Text(
                          '${product.nutrition!.calories.round()} kcal',
                          style: AppTypography.caption2Emphasized.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.lg),

        // Primary Actions Grid
        Row(
          children: [
            Expanded(
              child: SleraButton.filled(
                onPressed: () => _addToPantry(context, ref),
                icon: const AppIcon(
                  AppIcons.pantry,
                  selected: true,
                  size: AppIconSize.inline,
                ),
                label: t.pantry,
                width: double.infinity,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SleraButton.tonal(
                onPressed: () => _addToShoppingList(context, ref),
                icon: const AppIcon(
                  AppIcons.shopping,
                  selected: true,
                  size: AppIconSize.inline,
                ),
                label: t.shopping,
                width: double.infinity,
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.sm),

        // Secondary Action: Find Recipes using this ingredient
        SleraButton.outlined(
          onPressed: () => _findRecipes(context),
          icon: const AppIcon(AppIcons.recipes, size: AppIconSize.inline),
          label: t.cookWithThis,
          width: double.infinity,
        ),

        // Full Nutrition Facts Sheet Button
        if (product.nutrition != null) ...[
          const SizedBox(height: AppSpacing.xs),
          SleraButton.ghost(
            onPressed: () => ProductNutritionSheet.show(context, product),
            icon: const AppIcon(AppIcons.info, size: AppIconSize.inline),
            label: t.nutritionFacts,
            width: double.infinity,
          ),
        ],
      ],
    );
  }
}
