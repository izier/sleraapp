import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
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

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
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
            // Header: Category Pill & Expiry
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.cube_box_fill,
                        size: 12,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        t.chatSharedPantryItem.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (location != null && location.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                    child: Text(
                      location,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // Item Name & Quantity
            Text(
              name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              amount != null ? '$amount $unit' : unit,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),

            if (expiryDays != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    expiryDays <= 2
                        ? CupertinoIcons.exclamationmark_triangle_fill
                        : CupertinoIcons.time,
                    size: 12,
                    color: expiryDays <= 2 ? AppColors.error : AppColors.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    expiryDays <= 0
                        ? 'Expired'
                        : 'Expires in $expiryDays ${expiryDays == 1 ? 'day' : 'days'}',
                    style: TextStyle(
                      fontSize: 11,
                      color: expiryDays <= 2 ? AppColors.error : AppColors.secondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 10),

            // Action Buttons: Add to Pantry or Add to Shopping List
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    onPressed: () async {
                      final user = ref.read(authStateProvider).value;
                      if (user == null) return;
                      final householdId = await resolvePantryHouseholdId(user);
                      await ref.read(pantryRepositoryProvider).appendSmartParseAdd(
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
                    child: Text(t.chatAddToPantry, style: const TextStyle(fontSize: 11)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.buttonRadius,
                      ),
                    ),
                    onPressed: () async {
                      await ref.read(shoppingListControllerProvider).addItem(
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
                    child: Text(t.chatAddToShopping, style: const TextStyle(fontSize: 11)),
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
