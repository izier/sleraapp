import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../services/grocery/grocery_ecommerce_service.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/shopping_item.dart';
import '../providers/grocery_ecommerce_provider.dart';

class GroceryCartExportSheet extends ConsumerWidget {
  const GroceryCartExportSheet({
    super.key,
    required this.items,
  });

  final List<ShoppingListItem> items;

  static Future<void> show(BuildContext context, List<ShoppingListItem> items) {
    final t = AppLocalizations.of(context);
    return AppBottomSheet.show(
      context: context,
      title: t?.exportGroceryCartTitle ?? 'Export Grocery Cart',
      useNavbarPadding: true,
      child: GroceryCartExportSheet(items: items),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final service = ref.read(groceryEcommerceServiceProvider);

    final platforms = [
      (
        platform: GroceryEcommercePlatform.sayurbox,
        title: 'Sayurbox',
        subtitle: t.storeSayurboxDesc,
        icon: CupertinoIcons.leaf_arrow_circlepath,
        color: AppColors.success,
      ),
      (
        platform: GroceryEcommercePlatform.astro,
        title: 'Astro',
        subtitle: t.storeAstroDesc,
        icon: CupertinoIcons.rocket_fill,
        color: AppColors.aiMagic,
      ),
      (
        platform: GroceryEcommercePlatform.tokopedia,
        title: 'Tokopedia NOW!',
        subtitle: t.storeTokopediaDesc,
        icon: CupertinoIcons.bag_fill,
        color: AppColors.nutriScoreA,
      ),
      (
        platform: GroceryEcommercePlatform.shopee,
        title: 'ShopeeSupermarket',
        subtitle: t.storeShopeeDesc,
        icon: CupertinoIcons.cart_fill,
        color: AppColors.secondary,
      ),
      (
        platform: GroceryEcommercePlatform.amazonFresh,
        title: 'Amazon Fresh',
        subtitle: t.storeAmazonFreshDesc,
        icon: CupertinoIcons.cart,
        color: AppColors.secondaryDark,
      ),
      (
        platform: GroceryEcommercePlatform.instacart,
        title: 'Instacart',
        subtitle: t.storeInstacartDesc,
        icon: CupertinoIcons.arrow_right_arrow_left_circle,
        color: AppColors.nutriScoreB,
      ),
      (
        platform: GroceryEcommercePlatform.whatsapp,
        title: 'Clipboard / WhatsApp Text',
        subtitle: t.storeClipboardDesc,
        icon: CupertinoIcons.chat_bubble_text_fill,
        color: AppColors.brandWhatsApp,
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Select your preferred grocery delivery store (${items.length} items)',
          style: AppTypography.subheadline.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: platforms.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final p = platforms[index];
            return Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: p.color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(p.icon, color: p.color, size: 22),
                ),
                title: Text(p.title, style: AppTypography.subheadlineEmphasized),
                subtitle: Text(p.subtitle, style: AppTypography.footnote),
                trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final success = await service.exportCart(context, p.platform, items);
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        success
                            ? 'Cart list copied to clipboard & opening ${p.title}!'
                            : 'Cart list copied to clipboard!',
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}
