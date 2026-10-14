import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firestore/firestore_permission_logger.dart';

/// Brand basket occurrence and market penetration telemetry.
class BrandBasketTelemetry {
  const BrandBasketTelemetry({
    required this.brandName,
    required this.category,
    required this.occurrenceCount,
    required this.totalCategoryBaskets,
    required this.averagePrice,
    required this.marketSharePercent,
    required this.isPrivateLabelOrSubsidized,
  });

  final String brandName;
  final String category;
  final int occurrenceCount;
  final int totalCategoryBaskets;
  final double averagePrice;
  final double marketSharePercent;
  final bool isPrivateLabelOrSubsidized;

  double get penetrationPercent => totalCategoryBaskets > 0
      ? (occurrenceCount / totalCategoryBaskets) * 100
      : 0.0;
}

/// Substitution event telemetry when consumers trade down or switch brands.
class BrandSubstitutionEvent {
  const BrandSubstitutionEvent({
    required this.category,
    required this.originalBrand,
    required this.originalPrice,
    required this.substitutedBrand,
    required this.substitutedPrice,
    required this.savingsPercent,
  });

  final String category;
  final String originalBrand;
  final double originalPrice;
  final String substitutedBrand;
  final double substitutedPrice;
  final double savingsPercent;
}

/// Telemetry record of user purchase / brand choice enriched with real behavior.
class UserBrandPurchaseTelemetry {
  const UserBrandPurchaseTelemetry({
    required this.brandName,
    required this.category,
    required this.price,
    this.userId,
    this.storeName,
    this.timestamp,
  });

  final String brandName;
  final String category;
  final double price;
  final String? userId;
  final String? storeName;
  final DateTime? timestamp;

  Map<String, dynamic> toMap() => {
        'brandName': brandName,
        'category': category,
        'price': price,
        if (userId != null) 'userId': userId,
        if (storeName != null) 'storeName': storeName,
        'timestamp': timestamp != null
            ? Timestamp.fromDate(timestamp!)
            : FieldValue.serverTimestamp(),
      };
}

/// Service providing brand penetration, market share telemetry, and consumer price elasticity
/// insights for FMCG brands and modern trade retailers.
class FmcgBrandIntelligenceService {
  const FmcgBrandIntelligenceService({FirebaseFirestore? firestore})
      : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  /// Dynamic cached brand dictionary synced from Firestore system_taxonomies/fmcg_brands.
  static Map<String, List<String>> _cachedBrandDictionary =
      Map.from(baselineBrandDictionary);

  /// Test and cold-start fallback baseline
  static const Map<String, List<String>> baselineBrandDictionary = {
    'cooking_oil': [
      'Bimoli',
      'SunCo',
      'Filma',
      'Tropical',
      'Sania',
      'Fortune',
      'Kunci Mas',
      'Minyakita', // Subsidized
    ],
    'instant_noodles': ['Indomie', 'Mie Sedaap', 'Sarimi', 'Supermi', 'Gaga'],
    'sweet_soy_sauce': ['Bango', 'ABC', 'Sedap', 'National'],
    'wheat_flour': [
      'Segitiga Biru',
      'Cakra Kembar',
      'Kunci Biru',
      'Kompas',
      'Mila',
    ],
    'sugar': ['Gulaku', 'Rose Brand', 'GMP', 'PSM'],
    'dairy_milk': ['Ultra Milk', 'Indomilk', 'Frisian Flag', 'Greenfields'],
  };

  /// Backwards-compatible alias for existing callers
  static Map<String, List<String>> get stapleBrandDictionary =>
      _cachedBrandDictionary;

  /// Updates or resets the cached brand dictionary
  static void setCachedBrandDictionary(Map<String, List<String>> dictionary) {
    _cachedBrandDictionary = Map.from(dictionary);
  }

  /// Syncs brand taxonomy from Firebase Firestore (`system_taxonomies/fmcg_brands`).
  /// If offline or unavailable, gracefully falls back to cached snapshot or baseline.
  Future<Map<String, List<String>>> syncBrandDictionary({
    bool forceServer = false,
  }) async {
    final db = _firestore ?? FirebaseFirestore.instance;
    try {
      final docRef = db.collection('system_taxonomies').doc('fmcg_brands');
      DocumentSnapshot<Map<String, dynamic>> snapshot;
      try {
        snapshot = await docRef.get(
          GetOptions(
            source: forceServer ? Source.server : Source.serverAndCache,
          ),
        );
      } catch (_) {
        snapshot = await docRef.get(const GetOptions(source: Source.cache));
      }

      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;
        final newDict = <String, List<String>>{};
        data.forEach((category, brandsRaw) {
          if (brandsRaw is List) {
            newDict[category] = brandsRaw.map((b) => b.toString()).toList();
          }
        });
        if (newDict.isNotEmpty) {
          _cachedBrandDictionary = newDict;
        }
      }

      // Also ingest FMCG brands from canonical products collection
      try {
        final productsSnap = await db
            .collection('products')
            .limit(100)
            .get(const GetOptions(source: Source.serverAndCache));
        for (final doc in productsSnap.docs) {
          final data = doc.data();
          final brand = data['brand']?.toString();
          final ingredientId = data['ingredientId']?.toString() ?? 'packaged';
          if (brand != null && brand.trim().isNotEmpty) {
            final list = _cachedBrandDictionary.putIfAbsent(ingredientId, () => []);
            if (!list.contains(brand.trim())) {
              list.add(brand.trim());
            }
          }
        }
      } catch (err) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'BrandIntelligence',
          operation: 'syncProducts',
          path: 'products',
          error: err,
        );
      }
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'BrandIntelligence',
        operation: 'syncBrandDictionary',
        path: 'system_taxonomies/fmcg_brands',
        error: e,
      );
      developer.log(
        'Failed to sync FMCG brand dictionary from Firestore, using cache: $e',
      );
    }
    return _cachedBrandDictionary;
  }

  /// Enriches brand intelligence with real user behavior / purchase telemetry.
  Future<void> recordBrandPurchase(UserBrandPurchaseTelemetry telemetry) async {
    final db = _firestore ?? FirebaseFirestore.instance;
    try {
      await db.collection('fmcg_brand_telemetry').add(telemetry.toMap());
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'BrandIntelligence',
        operation: 'recordBrandPurchase',
        path: 'fmcg_brand_telemetry',
        error: e,
      );
      developer.log('Failed to log FMCG brand telemetry to Firestore: $e');
    }
  }

  /// Extracts identified staple brands from receipt line descriptions.
  static String? detectBrand(
    String rawText,
    String category, {
    Map<String, List<String>>? customDictionary,
  }) {
    final lower = rawText.toLowerCase();
    final dict = customDictionary ?? _cachedBrandDictionary;
    final brands = dict[category] ?? const [];
    for (final brand in brands) {
      if (lower.contains(brand.toLowerCase())) {
        return brand;
      }
    }
    return null;
  }

  /// Calculates brand market shares and penetration across scanned receipt lines.
  static List<BrandBasketTelemetry> calculateBrandShares({
    required String category,
    required List<Map<String, dynamic>> rawPurchases,
    Map<String, List<String>>? customDictionary,
  }) {
    final occurrences = <String, int>{};
    final prices = <String, List<double>>{};
    int totalCategoryCount = 0;

    for (final p in rawPurchases) {
      final name = p['name']?.toString() ?? '';
      final price = (p['price'] as num?)?.toDouble() ?? 0.0;
      final brand = detectBrand(
            name,
            category,
            customDictionary: customDictionary,
          ) ??
          'Lainnya / Curah';

      occurrences[brand] = (occurrences[brand] ?? 0) + 1;
      if (price > 0) {
        prices.putIfAbsent(brand, () => []).add(price);
      }
      totalCategoryCount++;
    }

    if (totalCategoryCount == 0) return const [];

    final result = <BrandBasketTelemetry>[];
    for (final entry in occurrences.entries) {
      final brand = entry.key;
      final count = entry.value;
      final priceList = prices[brand] ?? const [];
      final avgPrice = priceList.isNotEmpty
          ? priceList.reduce((a, b) => a + b) / priceList.length
          : 0.0;
      final marketShare = (count / totalCategoryCount) * 100.0;
      final isSubsidized =
          brand.toLowerCase().contains('minyakita') ||
          brand.toLowerCase().contains('curah');

      result.add(
        BrandBasketTelemetry(
          brandName: brand,
          category: category,
          occurrenceCount: count,
          totalCategoryBaskets: totalCategoryCount,
          averagePrice: avgPrice,
          marketSharePercent: marketShare,
          isPrivateLabelOrSubsidized: isSubsidized,
        ),
      );
    }

    // Sort descending by market share
    result.sort((a, b) => b.marketSharePercent.compareTo(a.marketSharePercent));
    return result;
  }

  /// Evaluates trade-down substitution savings between premium and value brand.
  static BrandSubstitutionEvent evaluateSubstitution({
    required String category,
    required String originalBrand,
    required double originalPrice,
    required String substitutedBrand,
    required double substitutedPrice,
  }) {
    final diff = originalPrice - substitutedPrice;
    final savingsPct = originalPrice > 0 ? (diff / originalPrice) * 100 : 0.0;

    return BrandSubstitutionEvent(
      category: category,
      originalBrand: originalBrand,
      originalPrice: originalPrice,
      substitutedBrand: substitutedBrand,
      substitutedPrice: substitutedPrice,
      savingsPercent: savingsPct > 0 ? savingsPct : 0.0,
    );
  }
}
