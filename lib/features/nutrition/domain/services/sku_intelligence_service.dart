import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../core/utils/logger.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/pantry/open_food_facts_service.dart';
import '../../../pantry/domain/services/pantry_ingredient_service.dart';
import '../entities/open_food_facts_product.dart';
import '../entities/product_sku.dart';
import '../entities/sku_match_result.dart';

final RegExp _skuSlugNonAlnumRegex = RegExp(r'[^a-z0-9]+');
final RegExp _skuSlugEdgeUnderscoreRegex = RegExp(r'^_+|_+$');
final RegExp _skuKgQuantityRegex = RegExp(r'([\d\.,]+)\s*kg(?:\b|$)');
final RegExp _skuGQuantityRegex = RegExp(r'([\d\.,]+)\s*g(?:r|rams?)?(?:\b|$)');
final RegExp _skuLbQuantityRegex = RegExp(r'([\d\.,]+)\s*(?:lbs?|pounds?)(?:\b|$)');
final RegExp _skuOzQuantityRegex = RegExp(r'([\d\.,]+)\s*(?:fl\.?\s*oz|oz|ounces?)(?:\b|$)');
final RegExp _skuGalQuantityRegex = RegExp(r'([\d\.,]+)\s*(?:gal|gallons?)(?:\b|$)');
final RegExp _skuLQuantityRegex = RegExp(r'([\d\.,]+)\s*l(?:iters?|itres?)?(?:\b|$)');
final RegExp _skuMlQuantityRegex = RegExp(r'([\d\.,]+)\s*ml(?:\b|$)');

/// Service responsible for managing Slera's proprietary SKU catalog,
/// dual-intake ingestion (Barcode + OpenFoodFacts vs Receipt OCR + Store POS aliases),
/// and geographic price telemetry.
class SkuIntelligenceService {
  SkuIntelligenceService({
    required FirebaseFirestore firestore,
    required OpenFoodFactsService openFoodFactsService,
    required PantryIngredientService pantryIngredientService,
  }) : _firestore = firestore,
       _openFoodFactsService = openFoodFactsService,
       _pantryIngredientService = pantryIngredientService;

  final FirebaseFirestore _firestore;
  final OpenFoodFactsService _openFoodFactsService;
  final PantryIngredientService _pantryIngredientService;

  // In-memory cache for fast lookups during active sessions
  final Map<String, ProductSku> _barcodeCache = {};
  final Map<String, ProductSku> _skuIdCache = {};
  // Chain -> normalized alias -> ProductSku
  final Map<String, Map<String, ProductSku>> _chainAliasCache = {};
  bool _catalogPreloaded = false;

  /// Looks up a product SKU by barcode.
  /// First checks Slera's own database. If missing, falls back to OpenFoodFacts,
  /// parses into a canonical SKU, and registers it.
  Future<ProductSku?> getSkuByBarcode(
    String rawBarcode, {
    String? userId,
  }) async {
    final barcode = rawBarcode.trim();
    if (barcode.isEmpty) return null;

    if (_barcodeCache.containsKey(barcode)) {
      return _barcodeCache[barcode];
    }

    try {
      // 1. Query Slera's proprietary `products` collection
      final querySnapshot = await _firestore
          .collection('products')
          .where('barcode', isEqualTo: barcode)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        final sku = ProductSku.fromJson({'id': doc.id, ...doc.data()});
        _cacheSku(sku);
        return sku;
      }

      // 2. Fallback to OpenFoodFacts API
      final offProduct = await _openFoodFactsService.lookupBarcode(barcode);
      if (offProduct == null) return null;

      // 3. Convert OpenFoodFacts data to Slera ProductSku
      final derivedSku = await _convertOffProductToSku(offProduct);
      _cacheSku(derivedSku);

      // 4. Auto-register to Slera catalog via contribution pipeline if user is signed in
      if (userId != null && userId.isNotEmpty) {
        await _registerNewSkuContribution(derivedSku, userId);
      }

      return derivedSku;
    } catch (e) {
      Logger.error('Failed to lookup SKU by barcode $barcode: $e');
      return null;
    }
  }

  /// Matches a receipt line item against store POS writing formats.
  /// Checks known corporate chain aliases first (100% confidence), then falls back
  /// to heuristic/brand search for assisted verification.
  Future<SkuMatchResult> matchReceiptLineItem({
    required String rawLine,
    required String storeNameOrChain,
    double? price,
    String? region,
    String? city,
  }) async {
    final cleanChain = ProductSku.normalizeStoreChain(storeNameOrChain);
    final cleanLine = ProductSku.normalizePosText(rawLine);

    if (cleanLine.isEmpty) {
      return SkuMatchResult.unrecognized(
        rawLine: rawLine,
        storeChain: cleanChain,
        observedPrice: price,
      );
    }

    // 1. Check in-memory chain alias cache
    final cachedHit = _chainAliasCache[cleanChain]?[cleanLine];
    if (cachedHit != null) {
      return SkuMatchResult.exactHit(
        rawLine: rawLine,
        storeChain: cleanChain,
        sku: cachedHit,
        observedPrice: price,
      );
    }

    // 2. Query Firestore for an exact match in `storePosAliases.<chain>`
    try {
      final aliasQuery = await _firestore
          .collection('products')
          .where('storePosAliases.$cleanChain', arrayContains: cleanLine)
          .limit(1)
          .get();

      if (aliasQuery.docs.isNotEmpty) {
        final doc = aliasQuery.docs.first;
        final sku = ProductSku.fromJson({'id': doc.id, ...doc.data()});
        _cacheSku(sku);
        return SkuMatchResult.exactHit(
          rawLine: rawLine,
          storeChain: cleanChain,
          sku: sku,
          observedPrice: price,
        );
      }
    } catch (_) {
      // In case arrayContains on nested map field requires specific index, fall through gracefully
    }

    // 3. Preload recent accepted catalog if not loaded
    await _ensureCatalogLoaded();

    // 4. Heuristic / Brand matching against loaded catalog
    final candidate = _findBestCandidate(cleanLine);
    if (candidate != null) {
      return SkuMatchResult.proposal(
        rawLine: rawLine,
        storeChain: cleanChain,
        candidateSku: candidate.sku,
        confidenceScore: candidate.confidence,
        observedPrice: price,
      );
    }

    // 5. Fallback: resolve canonical ingredient ID from generic text
    final fallbackIngredientId = await _pantryIngredientService
        .resolveIngredientId(rawLine);

    return SkuMatchResult.unrecognized(
      rawLine: rawLine,
      storeChain: cleanChain,
      fallbackIngredientId: fallbackIngredientId,
      observedPrice: price,
    );
  }

  /// Option B: User confirms that [rawLine] at [storeChain] corresponds to [skuId].
  /// This registers the store writing alias and records multi-tier regional price telemetry.
  Future<void> confirmStorePosAlias({
    required String skuId,
    required String storeChain,
    required String rawLine,
    required double price,
    required String userId,
    String? region,
    String? city,
    String? venueName,
    String? storeType,
  }) async {
    final cleanChain = ProductSku.normalizeStoreChain(storeChain);
    final cleanLine = ProductSku.normalizePosText(rawLine);
    final effectiveRegion = region ?? 'id_dki_jakarta';
    final effectiveCity = city ?? 'jakarta_selatan';
    final now = DateTime.now();

    // Find the SKU in cache or Firestore
    ProductSku? sku = _skuIdCache[skuId];
    if (sku == null) {
      final doc = await _firestore.collection('products').doc(skuId).get();
      if (doc.exists) {
        sku = ProductSku.fromJson({'id': doc.id, ...doc.data()!});
      }
    }

    final rawIngredientId =
        sku?.ingredientId ??
        await _pantryIngredientService.resolveIngredientId(cleanLine);
    final effectiveIngredientId = rawIngredientId.trim().isNotEmpty
        ? rawIngredientId.trim()
        : (skuId.isNotEmpty ? skuId : 'item_${ProductSku.normalizePosText(cleanLine)}');
    final displayName = sku?.displayName ?? cleanLine;

    // 1. Submit Product Mapping Contribution (registers alias)
    if (userId.isNotEmpty && skuId.isNotEmpty && cleanLine.isNotEmpty) {
      try {
        await _firestore.collection('product_mapping_contributions').add({
          'productId': skuId,
          'name': cleanLine.toLowerCase(),
          'ingredientId': effectiveIngredientId,
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e, st) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'nutrition_sku',
          error: e,
          operation: 'product_mapping_contributions.add',
          path: 'product_mapping_contributions',
          stackTrace: st,
        );
        Logger.warn('Contribution register warning: $e');
      }
    }

    // 2. Submit Price Observation Telemetry if price is valid
    if (price > 0 && userId.isNotEmpty && effectiveIngredientId.isNotEmpty) {
      try {
        final rawPackageGrams = sku?.packageGrams ?? 1000.0;
        final packageGrams = rawPackageGrams > 0 ? rawPackageGrams : 1000.0;
        final baseQuantityKg = packageGrams / 1000.0;
        final baseUnitPrice = price / baseQuantityKg;

        await _firestore.collection('ingredient_price_contributions').add({
          'ingredientId': effectiveIngredientId,
          'ingredient': displayName,
          'region': effectiveRegion,
          'city': effectiveCity,
          'price': price,
          'quantity': baseQuantityKg,
          'unit': 'kg',
          'unitPrice': baseUnitPrice,
          'baseUnit': 'kg',
          'baseQuantity': baseQuantityKg,
          'baseUnitPrice': baseUnitPrice,
          'unitFamily': 'mass',
          'currency': 'IDR',
          'storeName': venueName ?? storeChain,
          'storeType': normalizeStoreType(storeType),
          'barcode': sku?.barcode ?? '',
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e, st) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'nutrition_sku',
          error: e,
          operation: 'ingredient_price_contributions.add',
          path: 'ingredient_price_contributions',
          stackTrace: st,
        );
        Logger.warn('Price telemetry submission warning: $e');
      }
    }

    // 3. Update local cache immediately so subsequent lines during this session match with 100% confidence
    if (sku != null) {
      final existingAliases = List<String>.from(
        sku.storePosAliases[cleanChain] ?? [],
      );
      if (!existingAliases.contains(cleanLine)) {
        existingAliases.add(cleanLine);
      }

      final updatedAliases = Map<String, List<String>>.from(
        sku.storePosAliases,
      );
      updatedAliases[cleanChain] = existingAliases;

      // Update pricing observation in local cache
      final updatedPricing = Map<String, Map<String, SkuPriceObservation>>.from(
        sku.pricingMatrix,
      );
      final regionalMap = Map<String, SkuPriceObservation>.from(
        updatedPricing[effectiveRegion] ?? {},
      );
      regionalMap[cleanChain] = SkuPriceObservation(
        lastPrice: price,
        lastObservedAt: now,
        sampleCount: (regionalMap[cleanChain]?.sampleCount ?? 0) + 1,
      );
      updatedPricing[effectiveRegion] = regionalMap;

      final updatedSku = sku.copyWith(
        storePosAliases: updatedAliases,
        pricingMatrix: updatedPricing,
        lastObservedPrice: price > 0 ? price : sku.lastObservedPrice,
        lastObservedAt: now,
        lastObservedChain: cleanChain,
      );

      _cacheSku(updatedSku);
    }
  }

  // --- Private Helpers ---

  Future<ProductSku> _convertOffProductToSku(OpenFoodFactsProduct off) async {
    final brand = off.brand?.trim() ?? 'Generic';
    final displayName = off.displayName;
    final normalizedName = displayName.toLowerCase().trim();
    final slug = normalizedName
        .replaceAll(_skuSlugNonAlnumRegex, '_')
        .replaceAll(_skuSlugEdgeUnderscoreRegex, '');

    final ingredientId =
        await _pantryIngredientService.resolveBrandToIngredient(displayName) ??
        await _pantryIngredientService.resolveIngredientId(off.name);

    final grams = _parseGramsFromQuantity(off.quantity);

    return ProductSku(
      id: slug.isNotEmpty ? slug : 'sku_${off.barcode}',
      productId: slug.isNotEmpty ? slug : 'sku_${off.barcode}',
      barcode: off.barcode,
      displayName: displayName,
      name: normalizedName,
      brand: brand,
      ingredientId: ingredientId,
      category: off.category ?? 'Other',
      packageSize: off.quantity,
      packageGrams: grams,
      netWeightUnit: grams != null ? 'g' : null,
      dataSource: 'openfoodfacts',
      moderationStatus: 'accepted',
    );
  }

  double? _parseGramsFromQuantity(String? quantity) {
    if (quantity == null || quantity.isEmpty) return null;
    final q = quantity.toLowerCase().trim();

    final kgMatch = _skuKgQuantityRegex.firstMatch(q);
    if (kgMatch != null) {
      final val = double.tryParse(kgMatch.group(1)!.replaceAll(',', '.'));
      if (val != null) return val * 1000.0;
    }

    final lbMatch = _skuLbQuantityRegex.firstMatch(q);
    if (lbMatch != null) {
      final val = double.tryParse(lbMatch.group(1)!.replaceAll(',', '.'));
      if (val != null) return val * 453.592;
    }

    final ozMatch = _skuOzQuantityRegex.firstMatch(q);
    if (ozMatch != null) {
      final val = double.tryParse(ozMatch.group(1)!.replaceAll(',', '.'));
      if (val != null) return val * 28.3495;
    }

    final galMatch = _skuGalQuantityRegex.firstMatch(q);
    if (galMatch != null) {
      final val = double.tryParse(galMatch.group(1)!.replaceAll(',', '.'));
      if (val != null) return val * 3785.41;
    }

    final mlMatch = _skuMlQuantityRegex.firstMatch(q);
    if (mlMatch != null) {
      return double.tryParse(mlMatch.group(1)!.replaceAll(',', '.'));
    }

    final lMatch = _skuLQuantityRegex.firstMatch(q);
    if (lMatch != null) {
      final val = double.tryParse(lMatch.group(1)!.replaceAll(',', '.'));
      if (val != null) return val * 1000.0; // Approximation 1L = 1000g
    }

    final gMatch = _skuGQuantityRegex.firstMatch(q);
    if (gMatch != null) {
      return double.tryParse(gMatch.group(1)!.replaceAll(',', '.'));
    }

    return null;
  }

  Future<void> _registerNewSkuContribution(
    ProductSku sku,
    String userId,
  ) async {
    final effectiveIngredientId = sku.ingredientId.trim().isNotEmpty
        ? sku.ingredientId.trim()
        : (sku.productId.isNotEmpty ? sku.productId : 'sku_${sku.barcode ?? "unknown"}');
    final effectiveName = sku.name.trim().isNotEmpty ? sku.name.trim() : sku.displayName;

    try {
      await _firestore.collection('product_mapping_contributions').add({
        'productId': sku.productId,
        'name': effectiveName,
        'ingredientId': effectiveIngredientId,
        'userId': userId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'nutrition_sku',
        error: e,
        operation: '_registerNewSkuContribution',
        path: 'product_mapping_contributions',
        stackTrace: st,
      );
    }
  }

  void _cacheSku(ProductSku sku) {
    _skuIdCache[sku.id] = sku;
    if (sku.barcode != null && sku.barcode!.isNotEmpty) {
      _barcodeCache[sku.barcode!] = sku;
    }

    for (final entry in sku.storePosAliases.entries) {
      final chain = entry.key;
      _chainAliasCache.putIfAbsent(chain, () => {});
      for (final alias in entry.value) {
        _chainAliasCache[chain]![ProductSku.normalizePosText(alias)] = sku;
      }
    }
  }

  Future<void> _ensureCatalogLoaded() async {
    if (_catalogPreloaded) return;
    try {
      final snapshot = await _firestore.collection('products').limit(100).get();

      for (final doc in snapshot.docs) {
        final sku = ProductSku.fromJson({'id': doc.id, ...doc.data()});
        _cacheSku(sku);
      }
      _catalogPreloaded = true;
    } catch (_) {
      // Offline fallback
    }
  }

  _CandidateMatch? _findBestCandidate(String cleanPosLine) {
    final tokens = cleanPosLine
        .split(' ')
        .map((t) => t.trim())
        .where((t) => t.length >= 2)
        .toList();

    _CandidateMatch? best;

    for (final sku in _skuIdCache.values) {
      final brandUpper = sku.brand.toUpperCase();
      final nameUpper = sku.displayName.toUpperCase();

      int score = 0;
      for (final token in tokens) {
        if (brandUpper.contains(token)) score += 3;
        if (nameUpper.contains(token)) score += 2;
      }

      if (score >= 4) {
        final confidence = (score / (tokens.length * 3)).clamp(0.5, 0.95);
        if (best == null || confidence > best.confidence) {
          best = _CandidateMatch(sku: sku, confidence: confidence);
        }
      }
    }

    return best;
  }

  /// Normalizes store types to adhere to Firestore schema validation taxonomy.
  static String normalizeStoreType(String? raw) {
    if (raw == null) {
      return 'supermarket';
    }
    final s = raw.toLowerCase().trim().replaceAll(' ', '_');
    if (s.contains('traditional') || s.contains('pasar')) {
      return 'traditional_market';
    }
    if (s.contains('wholesale') || s.contains('grosir')) {
      return 'wholesale';
    }
    if (s.contains('specialty') || s.contains('spesialis')) {
      return 'specialty';
    }
    if (s.contains('online')) {
      return 'online';
    }
    return 'supermarket';
  }
}

class _CandidateMatch {
  _CandidateMatch({required this.sku, required this.confidence});
  final ProductSku sku;
  final double confidence;
}

final skuIntelligenceServiceProvider = Provider<SkuIntelligenceService>((ref) {
  final firestore = FirebaseFirestore.instance;
  final offService = ref.watch(openFoodFactsServiceProvider);
  final pantryIngredientService = ref.watch(pantryIngredientServiceProvider);

  return SkuIntelligenceService(
    firestore: firestore,
    openFoodFactsService: offService,
    pantryIngredientService: pantryIngredientService,
  );
});
