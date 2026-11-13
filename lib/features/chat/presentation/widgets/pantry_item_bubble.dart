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
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/chat_message.dart';

class PantryItemBubble extends ConsumerWidget {
  const PantryItemBubble({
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

    final name = message.pantryItemName ?? t.chatSharedPantryItem;
    final amount = message.pantryItemAmount;
    final unit = message.pantryItemUnit ?? 'pcs';
    final location = message.pantryItemLocation;
    final expiryDays = message.pantryItemExpiryDays;
    final textPrimary = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final textSecondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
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
            // Header: Category Icon & Location
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  alignment: Alignment.center,
                  child: const AppIcon.svg(
                    SleraIcons.pantry_containerFill,
                    size: AppIconSize.inline,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.chatSharedPantryItem,
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (location != null && location.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xs / 2,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: Text(
                      location,
                      style: AppTypography.caption2.copyWith(
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Item Name & Quantity
            Text(
              name,
              style: AppTypography.headline.copyWith(color: textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              amount != null ? '$amount $unit' : unit,
              style: AppTypography.subheadline.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),

            if (expiryDays != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  AppIcon.svg(
                    expiryDays <= 2
                        ? SleraIcons.exclamationmark_triangleFill
                        : SleraIcons.clock_expiry,
                    size: AppIconSize.inline,
                    color: expiryDays <= 2
                        ? AppColors.error
                        : AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    expiryDays <= 0
                        ? t.chatExpired
                        : (expiryDays == 1
                              ? t.chatExpiresInDay
                              : t.chatExpiresInDays(expiryDays)),
                    style: AppTypography.caption1.copyWith(
                      color: expiryDays <= 2
                          ? AppColors.error
                          : AppColors.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // Action Buttons: Add to Pantry or Add to Shopping List
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textPrimary,
                      side: BorderSide(
                        color: isDark
                            ? AppColors.dividerDark
                            : AppColors.dividerLight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                        horizontal: AppSpacing.xs,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    onPressed: () async {
                      final user = ref.read(authStateProvider).value;
                      if (user == null) return;
                      final householdId = await resolvePantryHouseholdId(user);
                      await ref
                          .read(pantryRepositoryProvider)
                          .appendSmartParseAdd(
                            userId: user.id,
                            householdId: householdId,
                            actorUserId: user.id,
                            draft: (
                              name: name,
                              amount: amount ?? 1.0,
                              unit: unit,
                              confidence: ConfidenceLevel.high,
                            ),
                          );
                      if (context.mounted) {
                        SleraToast.success(
                          context,
                          t.addedItemToPantryToast(name),
                          openRoute: '${RouteNames.kitchen}?tab=pantry',
                        );
                      }
                    },
                    child: Text(
                      t.chatAddToPantry,
                      style: AppTypography.caption1.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textOnPrimary,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                        horizontal: AppSpacing.xs,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    onPressed: () async {
                      await ref
                          .read(shoppingListControllerProvider)
                          .addItem(
                            name: name,
                            quantity: amount != null ? '$amount $unit' : unit,
                          );
                      if (context.mounted) {
                        SleraToast.success(
                          context,
                          t.addedItemToShoppingToast(name),
                          openRoute: '${RouteNames.kitchen}?tab=shopping',
                        );
                      }
                    },
                    child: Text(
                      t.chatAddToShopping,
                      style: AppTypography.caption1.copyWith(
                        color: AppColors.textOnPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
