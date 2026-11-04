import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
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

    return Container(
      constraints: const BoxConstraints(maxWidth: 290),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.cart_fill, size: 12, color: AppColors.success),
                      const SizedBox(width: 4),
                      Text(
                        t.chatSharedShoppingList.toUpperCase(),
                        style: AppTypography.caption2.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  t.chatItemsCount(items.length),
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Title & Estimated Cost
            Text(
              title,
              style: AppTypography.headline.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (estimatedCost != null && estimatedCost > 0) ...[
              const SizedBox(height: 2),
              Text(
                t.chatEstTotal('$currency${estimatedCost.toStringAsFixed(2)}'),
                style: AppTypography.caption1.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFF4ADE80) : AppColors.success,
                ),
              ),
            ],
            const SizedBox(height: 8),

            // Items Preview (up to 5 items shown)
            ...items.take(5).map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_circle,
                        size: 14,
                        color: isDark ? const Color(0xFF4ADE80) : AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item,
                          style: AppTypography.subheadline.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                )),

            if (items.length > 5) ...[
              const SizedBox(height: 4),
              Text(
                t.chatMoreItemsCount(items.length - 5),
                style: AppTypography.caption1.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],

            const SizedBox(height: 10),

            // Import All Action Button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(CupertinoIcons.arrow_down_doc_fill, size: 16),
                label: Text(t.chatAddToShopping),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 8),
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
