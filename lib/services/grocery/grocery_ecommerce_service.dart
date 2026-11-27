import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/cloud_functions_config.dart';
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

/// Structured result returned by [InstacartRecipeLinkAdapter.createRecipeLink].
class InstacartRecipeLinkResult {
  const InstacartRecipeLinkResult({
    required this.ok,
    this.url,
    this.code,
    this.fallbackMode,
  });

  final bool ok;
  final String? url;
  final String? code;
  final String? fallbackMode;

  bool get isIdpSuccess => ok && url != null && url!.isNotEmpty;
}

/// Adapter interface for Instacart Developer Platform (IDP) multi-item recipe
/// page link creation. Inject a fake/mock implementation in tests.
abstract class InstacartRecipeLinkAdapter {
  Future<InstacartRecipeLinkResult> createRecipeLink({
    required List<ShoppingListItem> items,
    String? title,
    String? countryCode,
  });
}

/// Default HTTP implementation calling Slera's `createinstacartrecipelink`
/// Cloud Function proxy with Firebase Auth ID token and App Check headers.
class HttpInstacartRecipeLinkAdapter implements InstacartRecipeLinkAdapter {
  HttpInstacartRecipeLinkAdapter({
    Dio? dio,
    FirebaseAuth? auth,
    FirebaseAppCheck? appCheck,
    String? endpointUrl,
  }) : _dio = dio,
       _auth = auth,
       _appCheck = appCheck,
       _endpointUrl = endpointUrl;

  final Dio? _dio;
  final FirebaseAuth? _auth;
  final FirebaseAppCheck? _appCheck;
  final String? _endpointUrl;

  @override
  Future<InstacartRecipeLinkResult> createRecipeLink({
    required List<ShoppingListItem> items,
    String? title,
    String? countryCode,
  }) async {
    final sanitizedItems = items
        .where((item) => item.name.trim().isNotEmpty)
        .take(50)
        .map(
          (item) => <String, dynamic>{
            'name': item.name.trim(),
            if (item.quantityValue > 0) 'quantity': item.quantityValue,
            if (item.quantityUnit.trim().isNotEmpty)
              'unit': item.quantityUnit.trim(),
          },
        )
        .toList(growable: false);

    if (sanitizedItems.isEmpty) {
      return const InstacartRecipeLinkResult(
        ok: false,
        code: 'empty_items',
        fallbackMode: 'search_url',
      );
    }

    String? idToken;
    try {
      final auth = _auth ?? FirebaseAuth.instance;
      idToken = await auth.currentUser?.getIdToken();
    } catch (_) {
      idToken = null;
    }

    if (idToken == null || idToken.trim().isEmpty) {
      return const InstacartRecipeLinkResult(
        ok: false,
        code: 'unauthenticated',
        fallbackMode: 'search_url',
      );
    }

    String? appCheckToken;
    try {
      final appCheck = _appCheck ?? FirebaseAppCheck.instance;
      appCheckToken = await appCheck.getToken();
    } catch (_) {
      appCheckToken = null;
    }

    final headers = <String, dynamic>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
      if (appCheckToken != null && appCheckToken.trim().isNotEmpty)
        'X-Firebase-AppCheck': appCheckToken.trim(),
    };

    final dio =
        _dio ??
        Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 12),
          ),
        );

    final endpoint =
        _endpointUrl ?? CloudFunctionsConfig.endpoint('createinstacartrecipelink');

    try {
      final response = await dio.post<Map<String, dynamic>>(
        endpoint,
        data: <String, dynamic>{
          if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
          if (countryCode != null && countryCode.trim().isNotEmpty)
            'countryCode': countryCode.trim().toUpperCase(),
          'items': sanitizedItems,
        },
        options: Options(
          headers: headers,
          validateStatus: (status) => status != null && status < 600,
        ),
      );

      final data = response.data ?? const <String, dynamic>{};
      final statusCode = response.statusCode ?? 500;
      final rawUrl =
          (data['products_link_url'] ?? data['url'])?.toString().trim() ?? '';
      final parsedUri = Uri.tryParse(rawUrl);
      final isValidHttps =
          parsedUri != null &&
          parsedUri.scheme == 'https' &&
          parsedUri.host.isNotEmpty;

      if (statusCode >= 200 && statusCode < 300 && isValidHttps) {
        return InstacartRecipeLinkResult(
          ok: true,
          url: parsedUri.toString(),
        );
      }

      return InstacartRecipeLinkResult(
        ok: false,
        code: data['code']?.toString() ?? 'http_$statusCode',
        fallbackMode: data['fallbackMode']?.toString() ?? 'search_url',
      );
    } catch (_) {
      return const InstacartRecipeLinkResult(
        ok: false,
        code: 'network_error',
        fallbackMode: 'search_url',
      );
    }
  }
}

/// Structured outcome of [GroceryEcommerceService.exportCartWithResult].
class GroceryCartExportResult {
  const GroceryCartExportResult({
    required this.launched,
    required this.usedMultiItemIdp,
    this.launchedUrl,
    this.fallbackReason,
  });

  final bool launched;
  final bool usedMultiItemIdp;
  final String? launchedUrl;
  final String? fallbackReason;
}

/// Exports the shopping list to external grocery storefronts.
///
/// In US/CA when `feature_instacart_idp_enabled` is active, Instacart exports
/// attempt a multi-item IDP recipe link via [InstacartRecipeLinkAdapter],
/// transparently falling back to single-item search URL + clipboard copy on
/// disabled flags, unauthenticated users, HTTP 503 (`idp_not_configured`), or
/// network errors. All non-US regional platforms remain search-URL + clipboard.
class GroceryEcommerceService {
  const GroceryEcommerceService({
    InstacartRecipeLinkAdapter? instacartAdapter,
    bool Function()? isInstacartIdpEnabled,
    Future<bool> Function(Uri uri)? urlLauncher,
    Future<void> Function(String text)? clipboardWriter,
  }) : _instacartAdapter = instacartAdapter,
       _isInstacartIdpEnabled = isInstacartIdpEnabled,
       _urlLauncher = urlLauncher,
       _clipboardWriter = clipboardWriter;

  final InstacartRecipeLinkAdapter? _instacartAdapter;
  final bool Function()? _isInstacartIdpEnabled;
  final Future<bool> Function(Uri uri)? _urlLauncher;
  final Future<void> Function(String text)? _clipboardWriter;

  static bool isNorthAmericaRegion({
    String? region,
    String? countryCode,
  }) {
    final normalizedRegion = region?.trim().toLowerCase() ?? '';
    final normalizedCountry = countryCode?.trim().toLowerCase() ?? '';
    return normalizedRegion == 'usa' ||
        normalizedRegion == 'us' ||
        normalizedRegion == 'ca' ||
        normalizedRegion == 'canada' ||
        normalizedRegion.contains('united states') ||
        normalizedRegion.contains('canada') ||
        normalizedCountry == 'us' ||
        normalizedCountry == 'ca';
  }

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

    if (isNorthAmericaRegion(region: region, countryCode: countryCode)) {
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
    await _writeClipboard(cartText);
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

  Future<GroceryCartExportResult> exportCartWithResult(
    BuildContext context,
    GroceryEcommercePlatform platform,
    List<ShoppingListItem> items, {
    String? region,
    String? countryCode,
    bool? instacartIdpEnabled,
    String? title,
  }) async {
    if (items.isEmpty) {
      return const GroceryCartExportResult(
        launched: false,
        usedMultiItemIdp: false,
        fallbackReason: 'empty_items',
      );
    }

    // Always copy full formatted cart text to clipboard for convenient pasting
    final cartText = generateCartText(items);
    await _writeClipboard(cartText);

    final idpEnabled =
        instacartIdpEnabled ?? _isInstacartIdpEnabled?.call() ?? false;
    final inNorthAmerica = isNorthAmericaRegion(
      region: region,
      countryCode: countryCode,
    );

    String? fallbackReason;
    if (platform == GroceryEcommercePlatform.instacart &&
        inNorthAmerica &&
        idpEnabled) {
      final adapter = _instacartAdapter ?? HttpInstacartRecipeLinkAdapter();
      final idpResult = await adapter.createRecipeLink(
        items: items,
        title: title,
        countryCode: countryCode,
      );
      if (idpResult.isIdpSuccess) {
        final idpUri = Uri.tryParse(idpResult.url!);
        if (idpUri != null &&
            idpUri.scheme == 'https' &&
            idpUri.host.isNotEmpty) {
          final launched = await _launchExternalUri(idpUri);
          if (launched) {
            return GroceryCartExportResult(
              launched: true,
              usedMultiItemIdp: true,
              launchedUrl: idpUri.toString(),
            );
          }
          fallbackReason = 'launch_failed';
        } else {
          fallbackReason = 'invalid_idp_url';
        }
      } else {
        fallbackReason = idpResult.code ?? 'idp_unavailable';
      }
    }

    final searchQuery = platform == GroceryEcommercePlatform.whatsapp
        ? cartText
        : items.first.name;

    final url = generatePlatformSearchUrl(platform, searchQuery);
    final uri = Uri.parse(url);
    final launched = await _launchExternalUri(uri);

    return GroceryCartExportResult(
      launched: launched,
      usedMultiItemIdp: false,
      launchedUrl: url,
      fallbackReason: fallbackReason,
    );
  }

  Future<bool> exportCart(
    BuildContext context,
    GroceryEcommercePlatform platform,
    List<ShoppingListItem> items, {
    String? region,
    String? countryCode,
    bool? instacartIdpEnabled,
    String? title,
  }) async {
    final result = await exportCartWithResult(
      context,
      platform,
      items,
      region: region,
      countryCode: countryCode,
      instacartIdpEnabled: instacartIdpEnabled,
      title: title,
    );
    return result.launched;
  }

  Future<void> _writeClipboard(String text) async {
    final writer = _clipboardWriter;
    if (writer != null) {
      await writer(text);
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
  }

  Future<bool> _launchExternalUri(Uri uri) async {
    final launcher = _urlLauncher;
    if (launcher != null) {
      return launcher(uri);
    }
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
