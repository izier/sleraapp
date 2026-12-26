import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../services/grocery/grocery_ecommerce_service.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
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
        color: ext.successText,
      ),
      (
        platform: GroceryEcommercePlatform.astro,
        title: 'Astro',
        subtitle: t.storeAstroDesc,
        icon: AppIcons.rocket,
        color: ext.aiText,
      ),
      (
        platform: GroceryEcommercePlatform.tokopedia,
        title: 'Tokopedia NOW!',
        subtitle: t.storeTokopediaDesc,
        icon: AppIcons.bag,
        color: ext.successText,
      ),
      (
        platform: GroceryEcommercePlatform.shopee,
        title: 'ShopeeSupermarket',
        subtitle: t.storeShopeeDesc,
        icon: AppIcons.shopping,
        color: ext.primaryText,
      ),
      (
        platform: GroceryEcommercePlatform.amazonFresh,
        title: 'Amazon Fresh',
        subtitle: t.storeAmazonFreshDesc,
        icon: AppIcons.shopping,
        color: ext.warningText,
      ),
      (
        platform: GroceryEcommercePlatform.instacart,
        title: 'Instacart',
        subtitle: t.storeInstacartDesc,
        icon: AppIcons.repost,
        color: ext.infoText,
      ),
      (
        platform: GroceryEcommercePlatform.walmart,
        title: 'Walmart',
        subtitle: t.storeInstacartDesc,
        icon: AppIcons.bag,
        color: ext.primaryText,
      ),
      (
        platform: GroceryEcommercePlatform.tesco,
        title: 'Tesco',
        subtitle: t.storeTescoDesc,
        icon: AppIcons.shopping,
        color: ext.infoText,
      ),
      (
        platform: GroceryEcommercePlatform.amazonUk,
        title: 'Amazon UK',
        subtitle: t.storeAmazonUkDesc,
        icon: AppIcons.bag,
        color: ext.warningText,
      ),
      (
        platform: GroceryEcommercePlatform.carrefour,
        title: 'Carrefour',
        subtitle: t.storeCarrefourDesc,
        icon: AppIcons.shopping,
        color: ext.infoText,
      ),
      (
        platform: GroceryEcommercePlatform.amazonEu,
        title: 'Amazon Grocery',
        subtitle: t.storeAmazonEuDesc,
        icon: AppIcons.bag,
        color: ext.warningText,
      ),
      (
        platform: GroceryEcommercePlatform.woolworths,
        title: 'Woolworths',
        subtitle: t.storeWoolworthsDesc,
        icon: AppIcons.shopping,
        color: ext.successText,
      ),
      (
        platform: GroceryEcommercePlatform.coles,
        title: 'Coles',
        subtitle: t.storeColesDesc,
        icon: AppIcons.bag,
        color: ext.errorText,
      ),
      (
        platform: GroceryEcommercePlatform.whatsapp,
        title: t.storeClipboardWhatsApp,
        subtitle: t.storeClipboardDesc,
        icon: AppIcons.chat,
        color: ext.successText,
      ),
    ];

    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final locale = Localizations.localeOf(context);
    final instacartIdpEnabled = ref.watch(
      isFeatureEnabledProvider(AppFeature.instacartIdp),
    );
    final effectiveRegion = personalization.effectiveRegion;
    final inNorthAmerica = GroceryEcommerceService.isNorthAmericaRegion(
      region: effectiveRegion,
      countryCode: locale.countryCode,
    );
    final allowedPlatforms = GroceryEcommerceService.platformsForRegion(
      region: effectiveRegion,
      countryCode: locale.countryCode,
      languageCode: locale.languageCode,
    );
    final filteredPlatforms = [
      for (final allowed in allowedPlatforms)
        ...platforms.where((p) => p.platform == allowed),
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
        const SizedBox(height: AppSpacing.sm),
        SleraButton.tonal(
          label: t.copyFullShoppingList,
          icon: const AppIcon(AppIcons.copy, size: AppIconSize.inline),
          onPressed: items.isEmpty
              ? null
              : () async {
                  final copied = await service.copyCartToClipboard(items);
                  if (copied && context.mounted) {
                    Navigator.pop(context);
                    SleraToast.success(context, t.shoppingCartCopied);
                  }
                },
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          children: [
            for (final p in filteredPlatforms)
              SleraListTile(
                leadingIcon: p.icon,
                leadingTone: p.color,
                title: p.title,
                subtitle:
                    p.platform == GroceryEcommercePlatform.instacart &&
                        inNorthAmerica &&
                        instacartIdpEnabled
                    ? t.storeInstacartMultiItemDesc
                    : p.subtitle,
                showChevron: true,
                onTap: () async {
                  final result = await service.exportCartWithResult(
                    context,
                    p.platform,
                    items,
                    region: personalization.region,
                    countryCode: locale.countryCode,
                    instacartIdpEnabled: instacartIdpEnabled,
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    final message = result.usedMultiItemIdp
                        ? t.shoppingCartOpeningMultiItem(p.title)
                        : (result.launched
                              ? t.shoppingCartCopiedOpening(p.title)
                              : t.shoppingCartCopied);
                    SleraToast.success(context, message);
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t.groceryStoreRegionalHint,
          style: AppTypography.caption1.copyWith(color: ext.textTertiary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
