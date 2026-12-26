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
import '../../../../shared/utils/ingredient_name_cleaner.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/domain/entities/shopping_item.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../shopping/presentation/widgets/subwidgets/shopping_summary_card.dart'
    show formatShoppingCurrency;
import '../../domain/entities/chat_message.dart';

String _cleanSharedShoppingLine(String raw) {
  final trimmed = raw.trim();
  // Remove duplicated consecutive unit tokens like "187.5 g g" -> "187.5 g".
  final deduped = trimmed.replaceAllMapped(
    RegExp(r'\b([a-zA-Z]{1,10})\s+\1\b', caseSensitive: false),
    (m) => m.group(1)!,
  );
  return IngredientNameCleaner.displayName(deduped.replaceFirst(' - ', ' '));
}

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
    final currency = message.shoppingListCurrency ?? 'IDR';
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final liveItems = isCurrentUser
        ? (ref.watch(shoppingListProvider).asData?.value ??
              const <ShoppingListItem>[])
        : const <ShoppingListItem>[];

    ShoppingListItem? findLiveMatch(String line) {
      if (!isCurrentUser || liveItems.isEmpty) return null;
      final cleaned = _cleanSharedShoppingLine(line).toLowerCase();
      for (final li in liveItems) {
        final liName = IngredientNameCleaner.displayName(li.name).toLowerCase();
        if (liName.isNotEmpty &&
            (cleaned == liName || cleaned.endsWith(' $liName'))) {
          return li;
        }
      }
      return null;
    }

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
                t.chatEstTotal(
                  formatShoppingCurrency(
                    estimatedCost,
                    currency,
                    personalization,
                  ),
                ),
                style: AppTypography.caption1Emphasized
                    .copyWith(color: ext.successText)
                    .tabularFigures(),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),

            // Items Preview (up to 5 items shown); sender gets live-synced checkboxes
            ...items.take(5).map((item) {
              final cleanedItem = _cleanSharedShoppingLine(item);
              final liveMatch = findLiveMatch(item);
              final isChecked = liveMatch?.isChecked ?? false;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: InkWell(
                  borderRadius: AppRadius.xsRadius,
                  onTap: liveMatch == null
                      ? null
                      : () => ref
                            .read(shoppingListControllerProvider)
                            .toggleItem(liveMatch.id, !liveMatch.isChecked),
                  child: Row(
                    children: [
                      AppIcon.svg(
                        liveMatch == null
                            ? SleraIcons.checkmark_circle
                            : (isChecked
                                  ? SleraIcons.checkmark_circleFill
                                  : SleraIcons.circle),
                        size: AppIconSize.inline,
                        color: liveMatch == null || isChecked
                            ? ext.successText
                            : ext.textTertiary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          cleanedItem,
                          style: AppTypography.subheadline.copyWith(
                            color: isChecked
                                ? ext.textSecondary
                                : ext.textPrimary,
                            decoration: isChecked
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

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

            if (!isCurrentUser)
              // Import All Action Button (receiver only)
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
                      () {
                        final parsed = UnitConverter.parseSmart(
                          _cleanSharedShoppingLine(item),
                        );
                        final qtyLabel = parsed.quantity > 0
                            ? '${parsed.quantity == parsed.quantity.toInt() ? parsed.quantity.toInt() : parsed.quantity}${parsed.unit.isNotEmpty ? ' ${parsed.unit}' : ''}'
                            : '';
                        return (
                          name: parsed.name.isNotEmpty
                              ? parsed.name
                              : _cleanSharedShoppingLine(item),
                          quantity: qtyLabel,
                          category: null,
                          storageType: null,
                          price: null,
                          currency: null,
                          ingredientId: null,
                          needsMapping: null,
                        );
                      }(),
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
