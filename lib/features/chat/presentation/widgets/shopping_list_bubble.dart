import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/chat_message.dart';

class ShoppingListBubble extends ConsumerWidget {
  const ShoppingListBubble({
    super.key,
    required this.message,
    required this.isCurrentUser,
  });

  final ChatMessage message;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    final title = message.shoppingListTitle ?? t.chatSharedShoppingList;
    final items = message.shoppingListItems;
    final estimatedCost = message.shoppingListEstimatedCost;
    final currency = message.shoppingListCurrency ?? '\$';

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 290),
      child: SleraCard.elevated(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: ext.successBg,
                    borderRadius: AppRadius.xsRadius,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    SleraIcons.cartFill,
                    size: AppIconSize.inline,
                    color: ext.successText,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.chatSharedShoppingList,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  t.chatItemsCount(items.length),
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Title & Estimated Cost
            Text(
              title,
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),
            if (estimatedCost != null && estimatedCost > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.chatEstTotal('$currency${estimatedCost.toStringAsFixed(2)}'),
                style: AppTypography.caption1Emphasized
                    .copyWith(color: ext.successText)
                    .tabularFigures(),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),

            // Items Preview (up to 5 items shown)
            ...items
                .take(5)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        AppIcon.svg(
                          SleraIcons.checkmark_circle,
                          size: AppIconSize.inline,
                          color: ext.successText,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            item,
                            style: AppTypography.subheadline.copyWith(
                              color: ext.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

            if (items.length > 5) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.chatMoreItemsCount(items.length - 5),
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // Import All Action Button
            SleraButton.filled(
              size: SleraButtonSize.small,
              width: double.infinity,
              icon: const AppIcon.svg(
                SleraIcons.arrow_down_docFill,
                size: AppIconSize.control,
                color: AppColors.textOnPrimary,
              ),
              label: t.chatAddToShopping,
              onPressed: () async {
                final controller = ref.read(shoppingListControllerProvider);
                await controller.addItems([
                  for (final item in items)
                    (
                      name: item,
                      quantity: '',
                      category: null,
                      storageType: null,
                      price: null,
                      currency: null,
                      ingredientId: null,
                      needsMapping: null,
                    ),
                ]);
                if (context.mounted) {
                  SleraToast.success(
                    context,
                    t.chatImportedShoppingList(items.length),
                    openRoute: '${RouteNames.kitchen}?tab=shopping',
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
