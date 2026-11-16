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
  whatsapp,
}

/// Copies the shopping list to clipboard and opens a single-item search URL
/// on external grocery storefronts (no partner checkout API or affiliate links
/// in Phase 1).
class GroceryEcommerceService {
  const GroceryEcommerceService();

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
