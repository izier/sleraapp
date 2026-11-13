import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_shadows.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final t = AppLocalizations.of(context)!;

    final title = message.shoppingListTitle ?? t.chatSharedShoppingList;
    final items = message.shoppingListItems;
    final estimatedCost = message.shoppingListEstimatedCost;
    final currency = message.shoppingListCurrency ?? '\$';
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 290),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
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
                    color: AppColors.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  alignment: Alignment.center,
                  child: const AppIcon.svg(
                    SleraIcons.cartFill,
                    size: AppIconSize.inline,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.chatSharedShoppingList,
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  t.chatItemsCount(items.length),
                  style: AppTypography.caption1.copyWith(
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Title & Estimated Cost
            Text(
              title,
              style: AppTypography.headline.copyWith(color: textPrimary),
            ),
            if (estimatedCost != null && estimatedCost > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.chatEstTotal('$currency${estimatedCost.toStringAsFixed(2)}'),
                style: AppTypography.caption1.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),

            // Items Preview (up to 5 items shown)
            ...items
                .take(5)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs / 2,
                    ),
                    child: Row(
                      children: [
                        const AppIcon.svg(
                          SleraIcons.checkmark_circle,
                          size: AppIconSize.inline,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            item,
                            style: AppTypography.subheadline.copyWith(
                              color: textPrimary,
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
                style: AppTypography.caption1.copyWith(color: textSecondary),
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // Import All Action Button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const AppIcon.svg(
                  SleraIcons.arrow_down_docFill,
                  size: AppIconSize.control,
                  color: AppColors.textOnPrimary,
                ),
                label: Text(
                  t.chatAddToShopping,
                  style: AppTypography.footnote.copyWith(
                    color: AppColors.textOnPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textOnPrimary,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                ),
                onPressed: () async {
                  final controller = ref.read(shoppingListControllerProvider);
                  for (final item in items) {
                    await controller.addItem(name: item);
                  }
                  if (context.mounted) {
                    SleraToast.success(
                      context,
                      t.chatImportedShoppingList(items.length),
                      openRoute: '${RouteNames.kitchen}?tab=shopping',
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
