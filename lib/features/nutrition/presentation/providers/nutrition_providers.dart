import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/pantry/open_food_facts_service.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../domain/entities/open_food_facts_product.dart';

/// Provider for the OpenFoodFacts Service.
final nutritionOpenFoodFactsServiceProvider = Provider<OpenFoodFactsService>((
  ref,
) {
  return ref.watch(openFoodFactsServiceProvider);
});

/// FutureProvider to look up an OpenFoodFacts product by its barcode.
final productBarcodeLookupProvider =
    FutureProvider.family<OpenFoodFactsProduct?, String>((ref, barcode) async {
      final clean = barcode.trim();
      if (clean.isEmpty) return null;
      final languageCode = ref.watch(localeProvider).languageCode;
      final service = ref.watch(nutritionOpenFoodFactsServiceProvider);
      return service.lookupBarcode(clean, languageCode: languageCode);
    });

/// Search query state for OpenFoodFacts live search.
final openFoodFactsSearchQueryProvider = StateProvider.autoDispose<String>(
  (ref) => '',
);

/// FutureProvider that fetches search results from OpenFoodFacts for the active query.
final openFoodFactsSearchResultsProvider =
    FutureProvider.autoDispose<List<OpenFoodFactsProduct>>((ref) async {
      final query = ref.watch(openFoodFactsSearchQueryProvider).trim();
      if (query.length < 2) return [];

      final languageCode = ref.watch(localeProvider).languageCode;
      final service = ref.watch(nutritionOpenFoodFactsServiceProvider);
      return service.searchProducts(query, languageCode: languageCode);
    });
