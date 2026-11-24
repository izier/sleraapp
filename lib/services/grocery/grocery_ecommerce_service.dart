import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/shopping/domain/entities/shopping_item.dart';

enum GroceryEcommercePlatform {
  sayurbox,
  astro,
  tokopedia,
  shopee,
  amazonFresh,
  instacart,
  walmart,
  tesco,
  amazonUk,
  carrefour,
  amazonEu,
  woolworths,
  coles,
  whatsapp,
}

/// Copies the shopping list to clipboard and opens a single-item search URL
/// on external grocery storefronts (no partner checkout API or affiliate links
/// in Phase 1).
class GroceryEcommerceService {
  const GroceryEcommerceService();

  /// Returns region-relevant storefront platforms while always keeping
  /// cross-border WhatsApp / clipboard sharing available.
  static List<GroceryEcommercePlatform> platformsForRegion({
    String? region,
    String? countryCode,
    String? languageCode,
  }) {
    final normalizedRegion = region?.trim().toLowerCase() ?? '';
    final normalizedCountry = countryCode?.trim().toLowerCase() ?? '';
    final normalizedLang = languageCode?.trim().toLowerCase() ?? '';

    final isIndonesia =
        normalizedRegion.contains('indonesia') ||
        normalizedRegion == 'id' ||
        normalizedCountry == 'id' ||
        (normalizedRegion.isEmpty && normalizedLang == 'id');

    if (isIndonesia) {
      return const [
        GroceryEcommercePlatform.sayurbox,
        GroceryEcommercePlatform.astro,
        GroceryEcommercePlatform.tokopedia,
        GroceryEcommercePlatform.shopee,
        GroceryEcommercePlatform.whatsapp,
      ];
    }

    final isNorthAmerica =
        normalizedRegion == 'usa' ||
        normalizedRegion == 'us' ||
        normalizedRegion.contains('united states') ||
        normalizedRegion.contains('canada') ||
        normalizedCountry == 'us' ||
        normalizedCountry == 'ca';

    if (isNorthAmerica) {
      return const [
        GroceryEcommercePlatform.instacart,
        GroceryEcommercePlatform.amazonFresh,
        GroceryEcommercePlatform.walmart,
        GroceryEcommercePlatform.whatsapp,
      ];
    }

    final isUk =
        normalizedRegion == 'uk' ||
        normalizedRegion == 'gb' ||
        normalizedRegion.contains('united kingdom') ||
        normalizedCountry == 'gb' ||
        normalizedCountry == 'uk';

    if (isUk) {
      return const [
        GroceryEcommercePlatform.tesco,
        GroceryEcommercePlatform.amazonUk,
        GroceryEcommercePlatform.whatsapp,
      ];
    }

    final isEurope =
        normalizedRegion == 'europe' ||
        normalizedRegion == 'eu' ||
        const {'de', 'fr', 'es', 'it', 'nl'}.contains(normalizedCountry);

    if (isEurope) {
      return const [
        GroceryEcommercePlatform.carrefour,
        GroceryEcommercePlatform.amazonEu,
        GroceryEcommercePlatform.whatsapp,
      ];
    }

    final isAustralia =
        normalizedRegion.contains('australia') ||
        normalizedRegion == 'au' ||
        normalizedCountry == 'au';

    if (isAustralia) {
      return const [
        GroceryEcommercePlatform.woolworths,
        GroceryEcommercePlatform.coles,
        GroceryEcommercePlatform.whatsapp,
      ];
    }

    // Default international fallback for regions without dedicated storefront URLs.
    return const [
      GroceryEcommercePlatform.amazonFresh,
      GroceryEcommercePlatform.whatsapp,
    ];
  }

  /// Copies the full formatted grocery list to the system clipboard without
  /// leaving the app.
  Future<bool> copyCartToClipboard(List<ShoppingListItem> items) async {
    if (items.isEmpty) return false;
    final cartText = generateCartText(items);
    await Clipboard.setData(ClipboardData(text: cartText));
    return true;
  }

  String generateCartText(List<ShoppingListItem> items) {
    if (items.isEmpty) return 'No items in shopping cart.';

    final buffer = StringBuffer('🛒 Slera Kitchen Grocery Export:\n');
    for (final item in items) {
      final name = item.name;
      final qty = item.quantityValue > 0 ? '${item.quantityValue} ' : '';
      final unit = item.quantityUnit.isNotEmpty ? '${item.quantityUnit} ' : '';
      final checked = item.isChecked ? '[x]' : '[ ]';
      buffer.writeln('$checked • $qty$unit$name'.trim());
    }
    buffer.writeln('\nGenerated via Slera App');
    return buffer.toString().trim();
  }

  String generatePlatformSearchUrl(GroceryEcommercePlatform platform, String query) {
    final encodedQuery = Uri.encodeComponent(query.trim());
    switch (platform) {
      case GroceryEcommercePlatform.sayurbox:
        return 'https://www.sayurbox.com/search?q=$encodedQuery';
      case GroceryEcommercePlatform.astro:
        return 'https://astro.co.id/search?q=$encodedQuery';
      case GroceryEcommercePlatform.tokopedia:
        return 'https://www.tokopedia.com/search?st=product&q=$encodedQuery';
      case GroceryEcommercePlatform.shopee:
        return 'https://shopee.co.id/search?keyword=$encodedQuery';
      case GroceryEcommercePlatform.amazonFresh:
        return 'https://www.amazon.com/s?k=$encodedQuery&i=amazonfresh';
      case GroceryEcommercePlatform.instacart:
        return 'https://www.instacart.com/store/search/$encodedQuery';
      case GroceryEcommercePlatform.walmart:
        return 'https://www.walmart.com/search?q=$encodedQuery';
      case GroceryEcommercePlatform.tesco:
        return 'https://www.tesco.com/groceries/en-GB/search?query=$encodedQuery';
      case GroceryEcommercePlatform.amazonUk:
        return 'https://www.amazon.co.uk/s?k=$encodedQuery&i=amazonfresh';
      case GroceryEcommercePlatform.carrefour:
        return 'https://www.carrefour.fr/s?q=$encodedQuery';
      case GroceryEcommercePlatform.amazonEu:
        return 'https://www.amazon.de/s?k=$encodedQuery&i=grocery';
      case GroceryEcommercePlatform.woolworths:
        return 'https://www.woolworths.com.au/shop/search/products?searchTerm=$encodedQuery';
      case GroceryEcommercePlatform.coles:
        return 'https://www.coles.com.au/search/products?q=$encodedQuery';
      case GroceryEcommercePlatform.whatsapp:
        return 'https://wa.me/?text=$encodedQuery';
    }
  }

  Future<bool> exportCart(
    BuildContext context,
    GroceryEcommercePlatform platform,
    List<ShoppingListItem> items,
  ) async {
    if (items.isEmpty) return false;

    // Always copy full formatted cart text to clipboard for convenient pasting
    final cartText = generateCartText(items);
    await Clipboard.setData(ClipboardData(text: cartText));

    final searchQuery = platform == GroceryEcommercePlatform.whatsapp
        ? cartText
        : items.first.name;

    final url = generatePlatformSearchUrl(platform, searchQuery);
    final uri = Uri.parse(url);

    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
