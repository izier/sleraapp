import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../services/grocery/grocery_ecommerce_service.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/shopping_item.dart';
import '../providers/grocery_ecommerce_provider.dart';

class GroceryCartExportSheet extends ConsumerWidget {
  const GroceryCartExportSheet({super.key, required this.items});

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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final service = ref.read(groceryEcommerceServiceProvider);

    final platforms = [
      (
        platform: GroceryEcommercePlatform.sayurbox,
        title: 'Sayurbox',
        subtitle: t.storeSayurboxDesc,
        icon: AppIcons.tasteRescue,
        color: AppColors.success,
      ),
      (
        platform: GroceryEcommercePlatform.astro,
        title: 'Astro',
        subtitle: t.storeAstroDesc,
        icon: AppIcons.rocket,
        color: AppColors.aiMagic,
      ),
      (
        platform: GroceryEcommercePlatform.tokopedia,
        title: 'Tokopedia NOW!',
        subtitle: t.storeTokopediaDesc,
        icon: AppIcons.bag,
        color: AppColors.nutriScoreA,
      ),
      (
        platform: GroceryEcommercePlatform.shopee,
        title: 'ShopeeSupermarket',
        subtitle: t.storeShopeeDesc,
        icon: AppIcons.shopping,
        color: AppColors.secondary,
      ),
      (
        platform: GroceryEcommercePlatform.amazonFresh,
        title: 'Amazon Fresh',
        subtitle: t.storeAmazonFreshDesc,
        icon: AppIcons.shopping,
        color: AppColors.secondaryDark,
      ),
      (
        platform: GroceryEcommercePlatform.instacart,
        title: 'Instacart',
        subtitle: t.storeInstacartDesc,
        icon: AppIcons.repost,
        color: AppColors.nutriScoreB,
      ),
      (
        platform: GroceryEcommercePlatform.whatsapp,
        title: t.storeClipboardWhatsApp,
        subtitle: t.storeClipboardDesc,
        icon: AppIcons.chat,
        color: AppColors.brandWhatsApp,
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.shoppingExportCartSubtitle(items.length),
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          children: [
            for (final p in platforms)
              SleraListTile(
                leadingIcon: p.icon,
                leadingTone: p.color,
                title: p.title,
                subtitle: p.subtitle,
                showChevron: true,
                onTap: () async {
                  final success = await service.exportCart(
                    context,
                    p.platform,
                    items,
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    SleraToast.success(
                      context,
                      success
                          ? t.shoppingCartCopiedOpening(p.title)
                          : t.shoppingCartCopied,
                    );
                  }
                },
              ),
          ],
        ),
      ],
    );
  }
}
