import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/open_food_facts_product.dart';
import 'nutriscore_badge.dart';
import 'product_nutrition_sheet.dart';

/// Modal sheet shown immediately when a barcode is scanned.
class ScannedProductModal extends ConsumerWidget {
  const ScannedProductModal({super.key, required this.product});
  final OpenFoodFactsProduct product;

  static Future<void> show(BuildContext context, OpenFoodFactsProduct product) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ScannedProductModal(product: product),
    );
  }

  Future<void> _addToPantry(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      final householdId = await resolvePantryHouseholdId(user);
      await ref.read(pantryRepositoryProvider).appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: product.displayName,
              amount: 1.0,
              unit: product.quantity ?? 'pcs',
              confidence: ConfidenceLevel.high,
            ),
          );
      if (context.mounted) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(content: Text(t.addedProductToPantry(product.displayName))),
        );
      }
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
        );
      }
    }
  }

  Future<void> _addToShoppingList(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    try {
      await ref.read(shoppingListControllerProvider).addItem(
            name: product.displayName,
            quantity: product.quantity ?? '1 pack',
            category: product.category ?? 'Other',
            storageType: 'Pantry',
          );
      if (context.mounted) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(content: Text(t.shoppingItemAdded)),
        );
      }
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
        );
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
    final theme = Theme.of(context);
    final personalization = ref.watch(personalizationProvider).asData?.value;
    final userProhibitions = personalization?.allergies ?? [];

    final matchedAllergens = product.findMatchedAllergens(userProhibitions);
    final hasAllergenWarning = matchedAllergens.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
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

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Allergen Warning Alert Banner
                if (hasAllergenWarning) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.12),
                      borderRadius: AppRadius.cardRadius,
                      border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.exclamationmark_triangle_fill, color: AppColors.error, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t.containsAllergens(matchedAllergens.join(', ')),
                            style: AppTypography.caption1Emphasized.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Product Tile
                Row(
                  children: [
                    if (product.imageUrl != null)
                      ClipRRect(
                        borderRadius: AppRadius.cardRadius,
                        child: CachedNetworkImage(
                          imageUrl: product.imageUrl!,
                          width: 64,
                          height: 64,
                          fit: BoxFit.contain,
                        ),
                      )
                    else
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: AppRadius.cardRadius,
                        ),
                        child: const Icon(CupertinoIcons.barcode, size: 28),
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
                              ),
                            ),
                          Text(
                            product.name,
                            style: AppTypography.subheadlineEmphasized,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (product.nutriScore != null)
                                NutriScoreBadge(grade: product.nutriScore!, size: NutriScoreSize.small),
                              if (product.nutrition?.calories != null) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '${product.nutrition!.calories.round()} kcal',
                                  style: AppTypography.caption2Emphasized,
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
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
                        ),
                        onPressed: () => _addToPantry(context, ref),
                        icon: const Icon(CupertinoIcons.archivebox_fill, size: 18),
                        label: Text(t.pantry),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
                        ),
                        onPressed: () => _addToShoppingList(context, ref),
                        icon: const Icon(CupertinoIcons.cart_fill, size: 18),
                        label: Text(t.shopping),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.sm),

                // Secondary Action: Find Recipes using this ingredient
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
                  ),
                  onPressed: () => _findRecipes(context),
                  icon: const Icon(CupertinoIcons.book, size: 18),
                  label: Text(t.cookWithThis),
                ),

                // Full Nutrition Facts Sheet Button
                if (product.nutrition != null) ...[
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: () => ProductNutritionSheet.show(context, product),
                    icon: const Icon(CupertinoIcons.info_circle, size: 16),
                    label: Text(t.nutritionFacts),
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
