import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/utils/logger.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/recipe_price_estimator_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/services/recipe_cost_sidecar_service.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/recipe.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';
import '../../../shopping/domain/entities/regional_price_index.dart';
import '../../../shopping/domain/services/commodity_proxy_registry.dart';
import '../../../shopping/domain/services/generated_ingredient_price_cache_service.dart';
import '../../../shopping/domain/services/ingredient_cost_resolver.dart';
import '../../../shopping/domain/services/regional_price_index_service.dart';

const Object _recipeCostUnset = Object();

/// Resolves a non-empty region/currency pricing scope, falling back to the
/// Indonesian price index benchmark when user personalization is unset.
({String region, String currency}) resolveRecipeCostScope({
  String? region,
  String? currency,
}) {
  final trimmedRegion = region?.trim() ?? '';
  final trimmedCurrency = currency?.trim().toUpperCase() ?? '';
  if (trimmedRegion.isNotEmpty) {
    return (
      region: trimmedRegion,
      currency: trimmedCurrency.isNotEmpty
          ? trimmedCurrency
          : _defaultCurrencyForRecipeRegion(trimmedRegion),
    );
  }
  return (
    region: 'Indonesia',
    currency: trimmedCurrency.isNotEmpty ? trimmedCurrency : 'IDR',
  );
}

String _defaultCurrencyForRecipeRegion(String region) {
  final normalized = region.trim().toLowerCase();
  if (normalized.contains('indonesia') ||
      normalized == 'id' ||
      normalized.startsWith('id-')) {
    return 'IDR';
  }
  if (normalized == 'usa' ||
      normalized == 'us' ||
      normalized.startsWith('en-us') ||
      normalized.contains('united states')) {
    return 'USD';
  }
  if (normalized == 'canada' || normalized == 'ca') return 'CAD';
  if (normalized == 'uk' ||
      normalized == 'gb' ||
      normalized.contains('united kingdom')) {
    return 'GBP';
  }
  if (normalized.contains('europe') || normalized == 'eu') return 'EUR';
  if (normalized.contains('australia') || normalized == 'au') return 'AUD';
  if (normalized.contains('japan') || normalized == 'jp') return 'JPY';
  if (normalized.contains('korea') || normalized == 'kr') return 'KRW';
  if (normalized.contains('mexico') || normalized == 'mx') return 'MXN';
  if (normalized.contains('india') || normalized == 'in') return 'INR';
  return 'USD';
}

/// Regions backed by curated retail SKU price baselines in Slera today.
/// Regions outside this set fall back to explicit estimate/currency messaging
/// rather than mislabeled IDR figures.
bool hasVerifiedRegionalPriceBaseline(String region) {
  final normalized = region.trim().toLowerCase();
  return normalized.isEmpty ||
      normalized.contains('indonesia') ||
      normalized == 'id' ||
      normalized == 'usa' ||
      normalized == 'us' ||
      normalized.contains('united states') ||
      normalized == 'uk' ||
      normalized == 'gb' ||
      normalized.contains('united kingdom');
}

class RecipeCostRequest {
  RecipeCostRequest._({
    required this.recipe,
    required this.region,
    required this.currency,
    required this.ingredientRevision,
  }) : stableKey = _stableKeyFor(
         recipe: recipe,
         region: region,
         currency: currency,
         ingredientRevision: ingredientRevision,
       );

  factory RecipeCostRequest.forRecipe(
    Recipe recipe, {
    String? region,
    String? currency,
  }) {
    final scope = resolveRecipeCostScope(region: region, currency: currency);
    return RecipeCostRequest._(
      recipe: recipe,
      region: scope.region,
      currency: scope.currency,
      ingredientRevision: RecipeCostSidecarService.ingredientRevisionFor(
        recipe,
      ),
    );
  }

  final Recipe recipe;
  final String region;
  final String currency;
  final String ingredientRevision;
  final String stableKey;

  static String _stableKeyFor({
    required Recipe recipe,
    required String region,
    required String currency,
    required String ingredientRevision,
  }) {
    final recipeIdentity = recipe.id.trim().isNotEmpty
        ? recipe.id.trim()
        : (recipe.sourceUrl?.trim().isNotEmpty == true
              ? recipe.sourceUrl!.trim()
              : recipe.title.trim());
    return [
      recipeIdentity,
      recipe.sourceType,
      recipe.servings,
      region.toLowerCase(),
      currency.toUpperCase(),
      ingredientRevision,
    ].join('|');
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is RecipeCostRequest && other.stableKey == stableKey;
  }

  @override
  int get hashCode => stableKey.hashCode;

  @override
  String toString() => 'RecipeCostRequest($stableKey)';
}

class RegionalPPPService {
  static const Map<String, double> regionMultipliers = {
    'Indonesia': 0.3,
    'USA': 1.0,
    'UK': 0.85,
    'Europe': 0.8,
    'Japan': 0.9,
    'India': 0.25,
    'Mexico': 0.4,
  };

  static double getRatio({
    required String fromRegion,
    required String toRegion,
  }) {
    final from = regionMultipliers[fromRegion] ?? 1.0;
    final to = regionMultipliers[toRegion] ?? 1.0;
    return to / from;
  }
}

class RecipeCostState {
  const RecipeCostState({
    this.totalCost = 0,
    this.currency = 'IDR',
    this.priceCount = 0,
    this.isAiEstimated = false,
    this.isLoading = false,
    this.error,
    this.ingredientCosts = const {},
    this.ingredientResolutions = const {},
    this.missingPriceCount = 0,
    this.hasRegionalBaseline = true,
    this.isGeneratingNationalEstimate = false,
    this.generationDeniedReason,
    this.generationRefunded = false,
  });

  final double totalCost;
  final String currency;
  final int priceCount;
  final bool isAiEstimated;
  final bool isLoading;
  final String? error;
  final Map<String, double> ingredientCosts;
  final Map<String, IngredientCostResolution> ingredientResolutions;
  final int missingPriceCount;
  final bool hasRegionalBaseline;
  final bool isGeneratingNationalEstimate;
  final AiCreditDenialReason? generationDeniedReason;
  final bool generationRefunded;

  bool get canGenerateNationalEstimate =>
      missingPriceCount > 0 && !isLoading && !isGeneratingNationalEstimate;

  RecipeCostState copyWith({
    double? totalCost,
    String? currency,
    int? priceCount,
    bool? isAiEstimated,
    bool? isLoading,
    Object? error = _recipeCostUnset,
    Map<String, double>? ingredientCosts,
    Map<String, IngredientCostResolution>? ingredientResolutions,
    int? missingPriceCount,
    bool? hasRegionalBaseline,
    bool? isGeneratingNationalEstimate,
    Object? generationDeniedReason = _recipeCostUnset,
    bool? generationRefunded,
  }) {
    return RecipeCostState(
      totalCost: totalCost ?? this.totalCost,
      currency: currency ?? this.currency,
      priceCount: priceCount ?? this.priceCount,
      isAiEstimated: isAiEstimated ?? this.isAiEstimated,
      isLoading: isLoading ?? this.isLoading,
      error: identical(error, _recipeCostUnset) ? this.error : error as String?,
      ingredientCosts: ingredientCosts ?? this.ingredientCosts,
      ingredientResolutions:
          ingredientResolutions ?? this.ingredientResolutions,
      missingPriceCount: missingPriceCount ?? this.missingPriceCount,
      hasRegionalBaseline: hasRegionalBaseline ?? this.hasRegionalBaseline,
      isGeneratingNationalEstimate:
          isGeneratingNationalEstimate ?? this.isGeneratingNationalEstimate,
      generationDeniedReason:
          identical(generationDeniedReason, _recipeCostUnset)
          ? this.generationDeniedReason
          : generationDeniedReason as AiCreditDenialReason?,
      generationRefunded: generationRefunded ?? this.generationRefunded,
    );
  }
}

final recipeCostProvider = StateNotifierProvider.autoDispose
    .family<RecipeCostController, RecipeCostState, RecipeCostRequest>((
      ref,
      request,
    ) {
      final link = ref.keepAlive();
      Timer? keepAliveTimer;
      ref.onCancel(() {
        keepAliveTimer = Timer(const Duration(minutes: 2), link.close);
      });
      ref.onResume(() {
        keepAliveTimer?.cancel();
        keepAliveTimer = null;
      });
      ref.onDispose(() {
        keepAliveTimer?.cancel();
      });

      return RecipeCostController(
        ref,
        request.recipe,
        initialRegion: request.region,
        initialCurrency: request.currency,
      );
    });

class RecipeCostController extends StateNotifier<RecipeCostState> {
  RecipeCostController(
    this.ref,
    this.recipe, {
    this.initialRegion = 'Indonesia',
    this.initialCurrency = 'IDR',
  }) : super(RecipeCostState(currency: initialCurrency)) {
    calculate();
  }

  final Ref ref;
  final Recipe recipe;
  final String initialRegion;
  final String initialCurrency;

  Future<int> calculate({bool allowAiGeneration = false}) async {
    state = state.copyWith(
      isLoading: !allowAiGeneration,
      isGeneratingNationalEstimate: allowAiGeneration,
      error: null,
      generationDeniedReason: null,
      generationRefunded: false,
    );

    try {
      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty();
      final scope = resolveRecipeCostScope(
        region: personalization.region.trim().isNotEmpty
            ? personalization.region
            : initialRegion,
        currency: personalization.currency.trim().isNotEmpty
            ? personalization.currency
            : initialCurrency,
      );
      final hasBaseline = hasVerifiedRegionalPriceBaseline(scope.region);

      final pantryLines = await ref.read(pantryLinesProvider.future);
      final pantryById = <String, PantryLine>{
        for (final line in pantryLines) line.id: line,
      };
      double total = 0;
      int count = 0;
      String currency = scope.currency.isNotEmpty ? scope.currency : 'IDR';
      bool anyAi = false;
      int missingPriceCount = 0;
      int generatedPriceCount = 0;
      AiCreditDenialReason? generationDeniedReason;
      var generationRefunded = false;
      final List<Ingredient> missingPriceIngredients = [];
      final Map<String, double> ingredientCosts = {};
      final Map<String, IngredientCostResolution> ingredientResolutions = {};

      for (final ing in recipe.ingredients) {
        final ingredientId = PantryIngredientIds.canonicalize(
          ingredientId: ing.ingredientId,
          name: ing.name,
        );
        final line = pantryById[ingredientId];

        if (line != null &&
            line.lastPurchasePrice != null &&
            line.quantityValue > 0) {
          final requestedUnit = ing.unit.trim().isNotEmpty
              ? ing.unit.trim()
              : (ing.quantity <= 0 ? 'secukupnya' : 'pcs');
          final resolution = IngredientCostResolver.fromPantryLine(
            itemId: ing.id,
            itemName: ing.name,
            quantity: ing.quantity > 0 ? ing.quantity : 1,
            unit: requestedUnit,
            line: line,
          );
          if (resolution == null) {
            missingPriceIngredients.add(ing);
            continue;
          }

          total += resolution.estimatedPrice;
          ingredientCosts[ing.id] = resolution.estimatedPrice;
          ingredientResolutions[ing.id] = resolution;
          currency = resolution.currency;
          count++;
        } else {
          missingPriceIngredients.add(ing);
        }
      }

      if (missingPriceIngredients.isNotEmpty) {
        final resolutionResult = await _fetchResolutions(
          missingPriceIngredients,
          scope.region,
          scope.currency,
          allowAiGeneration: allowAiGeneration,
          hasRegionalBaseline: hasBaseline,
        );

        missingPriceCount += resolutionResult.missingCount;
        generatedPriceCount += resolutionResult.generatedCount;
        generationDeniedReason = resolutionResult.denialReason;
        generationRefunded = resolutionResult.refunded;

        for (final resolution in resolutionResult.resolutions) {
          total += resolution.estimatedPrice;
          ingredientCosts[resolution.itemId] = resolution.estimatedPrice;
          ingredientResolutions[resolution.itemId] = resolution;
          currency = resolution.currency;
          anyAi =
              anyAi ||
              resolution.source == IngredientCostSource.generatedNational;
          count++;
        }
      }

      state = state.copyWith(
        totalCost: total,
        currency: currency,
        priceCount: count,
        isAiEstimated: anyAi,
        isLoading: false,
        isGeneratingNationalEstimate: false,
        missingPriceCount: missingPriceCount,
        hasRegionalBaseline: hasBaseline,
        generationDeniedReason: generationDeniedReason,
        generationRefunded: generationRefunded,
        ingredientCosts: ingredientCosts,
        ingredientResolutions: ingredientResolutions,
      );
      return generatedPriceCount;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isGeneratingNationalEstimate: false,
        error: e.toString(),
      );
      return 0;
    }
  }

  Future<int> generateMissingNationalPrices() {
    if (!state.canGenerateNationalEstimate) {
      return Future.value(0);
    }
    return calculate(allowAiGeneration: true);
  }

  Future<_ResolutionFetchResult> _fetchResolutions(
    List<Ingredient> ingredients,
    String location,
    String currency, {
    bool allowAiGeneration = false,
    bool hasRegionalBaseline = true,
  }) async {
    final List<IngredientCostResolution> results = [];
    final List<_PricingRequest> toFetchFromAi = [];

    final personalization =
        ref.read(personalizationProvider).value ?? UserPersonalization.empty();
    final user = ref.read(authStateProvider).value;
    final city = personalization.city?.trim();
    final venueId = personalization.preferredVenueId?.trim();
    final preferredStore = personalization.preferredStores.isEmpty
        ? ''
        : personalization.preferredStores.first;
    final storeType = RegionalPriceIndexService.storeTypeFromPreference(
      preferredStore,
    );

    final indexColl = FirebaseFirestore.instance.collection(
      'ingredient_price_index',
    );
    final legacyColl = FirebaseFirestore.instance.collection(
      'ingredient_prices',
    );
    final sidecarService = ref.read(recipeCostSidecarServiceProvider);
    final sidecarFutures = await Future.wait([
      user == null
          ? Future.value(null)
          : sidecarService.getFreshSidecar(
              userId: user.id,
              recipe: recipe,
              region: location,
              currency: currency,
            ),
      hasRegionalBaseline
          ? sidecarService.getFreshPublicGeneratedSidecar(
              recipe: recipe,
              region: location,
              currency: currency,
            )
          : Future.value(null),
    ]);
    final sidecar = sidecarFutures[0];
    final publicGeneratedSidecar = sidecarFutures[1];

    final legacyRegion = RegionalPriceIndexService.normalizeIdPart(location);
    final legacyCity = RegionalPriceIndexService.normalizeIdPart(city ?? '');

    final preparedIngredients = <
      ({
        Ingredient ingredient,
        String name,
        String ingredientId,
        double requestedQuantity,
        String requestedUnit,
        List<String> indexDocIds,
        List<String> legacyDocIds,
        CommodityProxy? proxy,
        List<String> proxyDocIds,
      })
    >[];

    final allIndexDocIds = <String>{};
    for (final ingredient in ingredients) {
      final name = ingredient.name;
      final ingredientId = PantryIngredientIds.canonicalize(
        ingredientId: ingredient.ingredientId,
        name: name,
      );
      final requestedQuantity = ingredient.quantity > 0
          ? ingredient.quantity
          : 1.0;
      final requestedUnit = ingredient.unit.trim().isNotEmpty
          ? ingredient.unit.trim()
          : (ingredient.quantity <= 0 ? 'secukupnya' : 'pcs');

      final indexDocIds = hasRegionalBaseline
          ? RegionalPriceIndexService.candidateDocIds(
              ingredientId: ingredientId,
              region: location,
              city: city,
              venueId: venueId,
              storeType: storeType,
            )
          : const <String>[];
      allIndexDocIds.addAll(indexDocIds);

      final legacyDocIds = hasRegionalBaseline
          ? <String>[
              if (legacyRegion.isNotEmpty && legacyCity.isNotEmpty)
                '${ingredientId}_${legacyRegion}_$legacyCity',
              if (legacyRegion.isNotEmpty) '${ingredientId}_$legacyRegion',
            ]
          : const <String>[];

      final proxy = hasRegionalBaseline
          ? CommodityProxyRegistry.findProxy(ingredientId)
          : null;
      final proxyDocIds = proxy != null
          ? RegionalPriceIndexService.candidateDocIds(
              ingredientId: proxy.targetIngredientId,
              region: location,
              city: city,
              venueId: venueId,
              storeType: storeType,
            )
          : const <String>[];
      allIndexDocIds.addAll(proxyDocIds);

      preparedIngredients.add((
        ingredient: ingredient,
        name: name,
        ingredientId: ingredientId,
        requestedQuantity: requestedQuantity,
        requestedUnit: requestedUnit,
        indexDocIds: indexDocIds,
        legacyDocIds: legacyDocIds,
        proxy: proxy,
        proxyDocIds: proxyDocIds,
      ));
    }

    final indexById = <String, RegionalPriceIndex>{};
    if (allIndexDocIds.isNotEmpty) {
      try {
        final chunks = _chunkIds(allIndexDocIds.toList(growable: false), 30);
        final snapshots = await Future.wait(
          chunks.map(
            (chunk) =>
                indexColl.where(FieldPath.documentId, whereIn: chunk).get(),
          ),
        );
        for (final snapshot in snapshots) {
          for (final doc in snapshot.docs) {
            indexById[doc.id] = RegionalPriceIndex.fromMap(doc.id, doc.data());
          }
        }
      } catch (e) {
        Logger.error('Recipe cost batch index lookup failed', e, null, {
          'checkedDocIds': allIndexDocIds.join(', '),
        });
      }
    }

    final legacyIdsToFetch = <String>{};
    final directResolutionsByItemId = <String, IngredientCostResolution>{};
    for (final prep in preparedIngredients) {
      var matchedDirectIndex = false;
      for (final docId in prep.indexDocIds) {
        final index = indexById[docId];
        if (index == null ||
            index.averagePrice <= 0 ||
            !_isFreshIndexEntry(index)) {
          continue;
        }
        final resolution = IngredientCostResolver.fromRegionalIndex(
          itemId: prep.ingredient.id,
          itemName: prep.name,
          quantity: prep.requestedQuantity,
          unit: prep.requestedUnit,
          index: index,
        );
        if (resolution != null) {
          directResolutionsByItemId[prep.ingredient.id] = resolution;
          matchedDirectIndex = true;
          break;
        }
      }
      if (!matchedDirectIndex) {
        legacyIdsToFetch.addAll(prep.legacyDocIds);
      }
    }

    final legacyById = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    if (legacyIdsToFetch.isNotEmpty) {
      try {
        final chunks = _chunkIds(legacyIdsToFetch.toList(growable: false), 30);
        final snapshots = await Future.wait(
          chunks.map(
            (chunk) =>
                legacyColl.where(FieldPath.documentId, whereIn: chunk).get(),
          ),
        );
        for (final snapshot in snapshots) {
          for (final doc in snapshot.docs) {
            legacyById[doc.id] = doc;
          }
        }
      } catch (e) {
        Logger.error('Recipe cost batch legacy lookup failed', e, null, {
          'checkedDocIds': legacyIdsToFetch.join(', '),
        });
      }
    }

    final pendingCacheCheck = <
      ({
        Ingredient ingredient,
        String name,
        String ingredientId,
        double requestedQuantity,
        String requestedUnit,
      })
    >[];

    ingredientLoop:
    for (final prep in preparedIngredients) {
      final ingredient = prep.ingredient;
      final name = prep.name;
      final ingredientId = prep.ingredientId;
      final requestedQuantity = prep.requestedQuantity;
      final requestedUnit = prep.requestedUnit;

      final directResolution = directResolutionsByItemId[ingredient.id];
      if (directResolution != null) {
        results.add(directResolution);
        continue ingredientLoop;
      }

      QueryDocumentSnapshot<Map<String, dynamic>>? legacyDoc;
      for (final docId in prep.legacyDocIds) {
        final candidate = legacyById[docId];
        if (candidate != null) {
          legacyDoc = candidate;
          break;
        }
      }

      if (legacyDoc != null) {
        final data = legacyDoc.data();
        final updatedAtVal = data['updatedAt'];
        final priceVal = data['price'];

        DateTime? updatedAt;
        if (updatedAtVal is Timestamp) {
          updatedAt = updatedAtVal.toDate();
        } else if (updatedAtVal is String) {
          updatedAt = DateTime.tryParse(updatedAtVal);
        }

        final double? price = priceVal is num
            ? priceVal.toDouble()
            : (priceVal is String ? double.tryParse(priceVal) : null);

        if (price != null && _isFreshPrice(updatedAt, maxAgeDays: 30)) {
          final unit = data['unit']?.toString();
          final source = (city != null && city.isNotEmpty)
              ? IngredientCostSource.localIndex
              : IngredientCostSource.regionalIndex;
          final resolution = IngredientCostResolver.fromPricedQuantity(
            itemId: ingredient.id,
            itemName: name,
            quantity: requestedQuantity,
            unit: requestedUnit,
            pricedQuantity: _cacheUnitQuantity(unit),
            pricedUnit: _cacheUnitName(unit),
            estimatedPrice: price,
            minPrice: price,
            maxPrice: price,
            currency: data['currency']?.toString() ?? currency,
            source: source,
            confidence: 0.45,
            sourceId: legacyDoc.id,
            pricedAt: updatedAt,
          );
          if (resolution != null) {
            results.add(resolution);
            continue ingredientLoop;
          }
        }
      }

      final proxy = prep.proxy;
      if (proxy != null) {
        for (final docId in prep.proxyDocIds) {
          final parentIndex = indexById[docId];
          if (parentIndex == null ||
              parentIndex.averagePrice <= 0 ||
              !_isFreshIndexEntry(parentIndex)) {
            continue;
          }

          final proxyResolution =
              IngredientCostResolver.fromProxyCommodityIndex(
                itemId: ingredient.id,
                itemName: name,
                quantity: requestedQuantity,
                unit: requestedUnit,
                parentIndex: parentIndex,
                priceMultiplier: proxy.priceMultiplier,
                confidenceDiscount: proxy.confidenceDiscount,
              );
          if (proxyResolution != null) {
            results.add(proxyResolution);
            continue ingredientLoop;
          }
        }
      }

      final sidecarResolution =
          (sidecar == null
              ? null
              : RecipeCostSidecarService.resolutionForIngredient(
                  ingredient: ingredient,
                  sidecar: sidecar,
                )) ??
          (publicGeneratedSidecar == null
              ? null
              : RecipeCostSidecarService.resolutionForIngredient(
                  ingredient: ingredient,
                  sidecar: publicGeneratedSidecar,
                ));
      if (sidecarResolution != null && sidecarResolution.estimatedPrice > 0) {
        results.add(sidecarResolution);
        continue ingredientLoop;
      }

      pendingCacheCheck.add((
        ingredient: ingredient,
        name: name,
        ingredientId: ingredientId,
        requestedQuantity: requestedQuantity,
        requestedUnit: requestedUnit,
      ));
    }

    if (pendingCacheCheck.isNotEmpty) {
      if (user != null) {
        final cacheService = ref.read(
          generatedIngredientPriceCacheServiceProvider,
        );
        final cachedEstimates = await Future.wait(
          pendingCacheCheck.map(
            (item) => cacheService.getFreshEstimate(
              userId: user.id,
              ingredientId: item.ingredientId,
              ingredient: item.name,
              region: location,
              currency: currency,
              quantity: item.requestedQuantity,
              unit: item.requestedUnit,
            ),
          ),
        );
        for (var i = 0; i < pendingCacheCheck.length; i++) {
          final item = pendingCacheCheck[i];
          final cache = cachedEstimates[i];
          if (cache != null) {
            final resolution = IngredientCostResolver.fromGeneratedEstimate(
              itemId: item.ingredient.id,
              itemName: item.name,
              quantity: item.requestedQuantity,
              unit: item.requestedUnit,
              estimate: cache,
            );
            if (resolution != null) {
              results.add(resolution);
              continue;
            }
          }
          toFetchFromAi.add(
            _PricingRequest(
              ingredient: item.ingredient,
              ingredientId: item.ingredientId,
              request: IngredientPriceRequest(
                name: item.name,
                quantity: item.requestedQuantity,
                unit: item.requestedUnit,
              ),
            ),
          );
        }
      } else {
        for (final item in pendingCacheCheck) {
          toFetchFromAi.add(
            _PricingRequest(
              ingredient: item.ingredient,
              ingredientId: item.ingredientId,
              request: IngredientPriceRequest(
                name: item.name,
                quantity: item.requestedQuantity,
                unit: item.requestedUnit,
              ),
            ),
          );
        }
      }
    }

    if (toFetchFromAi.isEmpty) {
      return _ResolutionFetchResult(resolutions: results);
    }

    if (!allowAiGeneration) {
      return _ResolutionFetchResult(
        resolutions: results,
        missingCount: toFetchFromAi.length,
      );
    }

    if (user == null) {
      return _ResolutionFetchResult(
        resolutions: results,
        missingCount: toFetchFromAi.length,
        denialReason: AiCreditDenialReason.unauthenticated,
      );
    }

    final creditResult = await ref
        .read(aiCreditServiceProvider)
        .spend(
          user: user,
          action: AiCreditAction.recipePriceEstimate,
          sourceId: _recipeCostPriceSourceId(location, currency),
        );

    if (!creditResult.allowed) {
      return _ResolutionFetchResult(
        resolutions: results,
        missingCount: toFetchFromAi.length,
        denialReason: creditResult.reason ?? AiCreditDenialReason.unknown,
      );
    }

    final creditSpend = creditResult.spend;
    final estimator = ref.read(recipePriceEstimatorServiceProvider);
    final List<IngredientPriceEstimate> aiEstimates;
    try {
      aiEstimates = await estimator.estimatePrices(
        ingredients: toFetchFromAi.map((item) => item.request).toList(),
        location: location,
        currency: currency,
        servings: recipe.servings,
      );
    } catch (e, st) {
      Logger.error('AI ingredient price estimation failed', e, st);
      await ref.read(aiCreditServiceProvider).refund(creditSpend);
      rethrow;
    }

    if (aiEstimates.isEmpty) {
      await ref.read(aiCreditServiceProvider).refund(creditSpend);
      return _ResolutionFetchResult(
        resolutions: results,
        missingCount: toFetchFromAi.length,
        refunded: true,
      );
    }

    final generatedCaches = <GeneratedIngredientPriceEstimate>[];
    final matchedRequestIds = <String>{};
    var generatedResolutionCount = 0;
    for (final est in aiEstimates) {
      final request = _matchPricingRequest(
        est,
        toFetchFromAi,
        matchedRequestIds,
      );
      if (request == null) continue;
      matchedRequestIds.add(request.ingredient.id);
      final estimate = _generatedCacheFromAiEstimate(
        est,
        request,
        user.id,
        location,
        currency,
        estimator.templateVersion,
      );
      generatedCaches.add(estimate);

      final resolution = IngredientCostResolver.fromGeneratedEstimate(
        itemId: request.ingredient.id,
        itemName: request.ingredient.name,
        quantity: request.request.quantity,
        unit: request.request.unit,
        estimate: estimate,
      );
      if (resolution != null) {
        results.add(resolution);
        generatedResolutionCount++;
      }
    }

    if (generatedCaches.isEmpty) {
      await ref.read(aiCreditServiceProvider).refund(creditSpend);
      return _ResolutionFetchResult(
        resolutions: results,
        missingCount: toFetchFromAi.length,
        refunded: true,
      );
    }

    try {
      await ref
          .read(generatedIngredientPriceCacheServiceProvider)
          .setEstimates(user.id, generatedCaches);
    } catch (e) {
      Logger.error('Recipe cost generated price cache write failed', e);
    }

    return _ResolutionFetchResult(
      resolutions: results,
      missingCount: (toFetchFromAi.length - generatedResolutionCount).clamp(
        0,
        toFetchFromAi.length,
      ),
      generatedCount: generatedResolutionCount,
    );
  }

  bool _isFreshIndexEntry(RegionalPriceIndex index) {
    // Grounded regional baselines (sampleCount == 0) remain valid across seed
    // cycles; live crowdsourced aggregates expire after 180 days.
    if (index.sampleCount <= 0) return true;
    return _isFreshPrice(index.updatedAt, maxAgeDays: 180);
  }

  bool _isFreshPrice(DateTime? updatedAt, {int maxAgeDays = 45}) {
    if (updatedAt == null) return true;
    return DateTime.now().difference(updatedAt).inDays < maxAgeDays;
  }

  static final RegExp _cacheUnitRegex = RegExp(
    r'^(\d+(?:[\.,]\d+)?)\s*([a-zA-Z]+)$',
  );

  static List<List<String>> _chunkIds(List<String> ids, int size) {
    final chunks = <List<String>>[];
    for (var i = 0; i < ids.length; i += size) {
      final end = (i + size) < ids.length ? (i + size) : ids.length;
      chunks.add(ids.sublist(i, end));
    }
    return chunks;
  }

  double _cacheUnitQuantity(String? rawUnit) {
    final raw = rawUnit?.trim() ?? '';
    final match = _cacheUnitRegex.firstMatch(raw);
    if (match == null) return 1;
    return double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 1;
  }

  String _cacheUnitName(String? rawUnit) {
    final raw = rawUnit?.trim() ?? '';
    final match = _cacheUnitRegex.firstMatch(raw);
    if (match == null) return raw.isEmpty ? 'pcs' : raw;
    return match.group(2) ?? 'pcs';
  }

  String _recipeCostPriceSourceId(String location, String currency) {
    final stableKey = [
      recipe.id,
      recipe.sourceUrl ?? '',
      location,
      currency,
      recipe.servings,
      for (final ingredient in recipe.ingredients)
        [
          ingredient.ingredientId ?? ingredient.id,
          ingredient.name,
          ingredient.quantity,
          ingredient.unit,
        ].join(':'),
    ].join('|').toLowerCase();
    final hash = sha256.convert(utf8.encode(stableKey)).toString();
    return 'recipe_cost_price_$hash';
  }
}

class _ResolutionFetchResult {
  const _ResolutionFetchResult({
    required this.resolutions,
    this.missingCount = 0,
    this.generatedCount = 0,
    this.denialReason,
    this.refunded = false,
  });

  final List<IngredientCostResolution> resolutions;
  final int missingCount;
  final int generatedCount;
  final AiCreditDenialReason? denialReason;
  final bool refunded;
}

class _PricingRequest {
  const _PricingRequest({
    required this.ingredient,
    required this.ingredientId,
    required this.request,
  });

  final Ingredient ingredient;
  final String ingredientId;
  final IngredientPriceRequest request;
}

_PricingRequest? _matchPricingRequest(
  IngredientPriceEstimate estimate,
  List<_PricingRequest> requests,
  Set<String> alreadyMatchedIds,
) {
  final estimateName = _normalizedName(estimate.name);
  if (estimateName.isEmpty) return _firstUnmatched(requests, alreadyMatchedIds);

  for (final request in requests) {
    if (alreadyMatchedIds.contains(request.ingredient.id)) continue;
    if (_normalizedName(request.request.name) == estimateName) return request;
  }

  for (final request in requests) {
    if (alreadyMatchedIds.contains(request.ingredient.id)) continue;
    final requestName = _normalizedName(request.request.name);
    if (requestName.contains(estimateName) ||
        estimateName.contains(requestName)) {
      return request;
    }
  }

  return _firstUnmatched(requests, alreadyMatchedIds);
}

_PricingRequest? _firstUnmatched(
  List<_PricingRequest> requests,
  Set<String> alreadyMatchedIds,
) {
  for (final request in requests) {
    if (!alreadyMatchedIds.contains(request.ingredient.id)) return request;
  }
  return null;
}

GeneratedIngredientPriceEstimate _generatedCacheFromAiEstimate(
  IngredientPriceEstimate estimate,
  _PricingRequest request,
  String userId,
  String region,
  String currency,
  String templateVersion,
) {
  final now = DateTime.now();
  final requestedQuantity = request.request.quantity > 0
      ? request.request.quantity
      : 1.0;
  final requestedUnit = request.request.unit.isNotEmpty
      ? request.request.unit
      : 'pcs';
  final price = estimate.price;
  final id = GeneratedIngredientPriceCacheService.estimateId(
    ingredientId: request.ingredientId,
    ingredient: request.ingredient.name,
    region: region,
    currency: estimate.currency.isNotEmpty ? estimate.currency : currency,
    quantity: requestedQuantity,
    unit: requestedUnit,
  );

  return GeneratedIngredientPriceEstimate(
    id: id,
    userId: userId,
    ingredientId: request.ingredientId,
    ingredient: request.ingredient.name,
    region: region,
    currency: estimate.currency.isNotEmpty ? estimate.currency : currency,
    quantity: requestedQuantity,
    unit: requestedUnit,
    estimatedPrice: price,
    minPrice: estimate.minPrice ?? price,
    maxPrice: estimate.maxPrice ?? price,
    confidence: estimate.confidence,
    source: 'generated_national',
    generatedAt: now,
    expiresAt: now.add(const Duration(days: 14)),
    model: 'firebase_ai',
    templateVersion: templateVersion,
  );
}

final RegExp _nonAlnumPriceNameRegex = RegExp(r'[^a-z0-9]+');

String _normalizedName(String value) {
  return value
      .trim()
      .toLowerCase()
      .replaceAll(_nonAlnumPriceNameRegex, ' ')
      .trim();
}
