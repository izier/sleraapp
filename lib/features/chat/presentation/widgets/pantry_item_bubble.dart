import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    final name = message.pantryItemName ?? t.chatSharedPantryItem;
    final amount = message.pantryItemAmount;
    final unit = message.pantryItemUnit ?? 'pcs';
    final location = message.pantryItemLocation;
    final expiryDays = message.pantryItemExpiryDays;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: SleraCard.elevated(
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
                    color: ext.tonalBg,
                    borderRadius: AppRadius.xsRadius,
                  ),
                  alignment: Alignment.center,
                  child: AppIcon.svg(
                    SleraIcons.pantry_containerFill,
                    size: AppIconSize.inline,
                    color: ext.primaryText,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.chatSharedPantryItem,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (location != null && location.isNotEmpty)
                  SleraBadge(
                    label: location,
                    tone: SleraBadgeTone.neutral,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Item Name & Quantity
            Text(
              name,
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              amount != null ? '$amount $unit' : unit,
              style: AppTypography.subheadlineEmphasized
                  .copyWith(color: ext.primaryText)
                  .tabularFigures(),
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
                    color: expiryDays <= 2 ? ext.errorText : ext.warningText,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    expiryDays <= 0
                        ? t.chatExpired
                        : (expiryDays == 1
                              ? t.chatExpiresInDay
                              : t.chatExpiresInDays(expiryDays)),
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: expiryDays <= 2 ? ext.errorText : ext.warningText,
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
                  child: SleraButton.outlined(
                    size: SleraButtonSize.small,
                    width: double.infinity,
                    foregroundColor: ext.textPrimary,
                    label: t.chatAddToPantry,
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
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: SleraButton.filled(
                    size: SleraButtonSize.small,
                    width: double.infinity,
                    label: t.chatAddToShopping,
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
