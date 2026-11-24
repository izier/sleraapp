import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/monetization/ai_credit_policy.dart';
import '../../core/utils/logger.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

const String _defineRcAndroidKey = String.fromEnvironment(
  'REVENUECAT_ANDROID_API_KEY',
);
const String _defineRcIosKey = String.fromEnvironment(
  'REVENUECAT_IOS_API_KEY',
);

final inAppBillingServiceProvider = Provider<InAppBillingService>((ref) {
  final service = InAppBillingService(ref);
  ref.onDispose(service.dispose);
  return service;
});

final billingOfferingsProvider = StreamProvider<BillingOfferingsState>((ref) {
  final billing = ref.watch(inAppBillingServiceProvider);
  return billing.offeringsStreamWithInitial;
});

enum BillingPurchaseOutcome {
  pending,
  purchased,
  restored,
  canceled,
  error,
}

class BillingPurchaseUpdate {
  const BillingPurchaseUpdate({
    required this.outcome,
    this.productId,
    this.tier,
    this.creditsGranted = 0,
    this.errorMessage,
  });

  final BillingPurchaseOutcome outcome;
  final String? productId;
  final SubscriptionTier? tier;
  final int creditsGranted;
  final String? errorMessage;
}

class StoreOfferProduct {
  const StoreOfferProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.priceString,
    required this.priceAmount,
    required this.currencyCode,
    this.isAnnual = false,
    this.isConsumable = false,
    this.creditGrant = 0,
    this.hasFreeTrial = false,
    this.freeTrialLabel,
    this.tier,
    this.rawPackage,
    this.rawStoreProduct,
  });

  final String id;
  final String title;
  final String description;
  final String priceString;
  final double priceAmount;
  final String currencyCode;
  final bool isAnnual;
  final bool isConsumable;
  final int creditGrant;
  final bool hasFreeTrial;
  final String? freeTrialLabel;
  final SubscriptionTier? tier;
  final Object? rawPackage;
  final Object? rawStoreProduct;
}

class BillingOfferingsState {
  const BillingOfferingsState({
    required this.isAvailable,
    required this.isLoading,
    required this.products,
    this.errorMessage,
  });

  const BillingOfferingsState.initial()
      : isAvailable = false,
        isLoading = false,
        products = const [],
        errorMessage = null;

  final bool isAvailable;
  final bool isLoading;
  final List<StoreOfferProduct> products;
  final String? errorMessage;

  List<StoreOfferProduct> get creditPackProducts =>
      products.where((p) => p.isConsumable && p.creditGrant > 0).toList()
        ..sort((a, b) => a.creditGrant.compareTo(b.creditGrant));

  StoreOfferProduct? productForTier(
    SubscriptionTier tier, {
    required bool isAnnual,
  }) {
    for (final product in products) {
      if (!product.isConsumable &&
          product.tier == tier &&
          product.isAnnual == isAnnual) {
        return product;
      }
    }
    return null;
  }

  StoreOfferProduct? getById(String sku) {
    for (final product in products) {
      if (product.id == sku) return product;
    }
    return null;
  }

  BillingOfferingsState copyWith({
    bool? isAvailable,
    bool? isLoading,
    List<StoreOfferProduct>? products,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BillingOfferingsState(
      isAvailable: isAvailable ?? this.isAvailable,
      isLoading: isLoading ?? this.isLoading,
      products: products ?? this.products,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

abstract class RevenueCatGateway {
  Future<void> configure({required String apiKey, String? appUserId});
  Future<void> logIn(String appUserId);
  Future<void> logOut();
  Future<List<StoreOfferProduct>> fetchOfferingsAndProducts(
    Set<String> subscriptionSkus,
    Set<String> packSkus,
  );
  Future<BillingPurchaseUpdate> purchaseProduct(StoreOfferProduct product);
  Future<BillingPurchaseUpdate> restorePurchases();
  void addCustomerInfoListener(void Function() onUpdated);
  void dispose();
}

class _PurchasesFlutterGateway implements RevenueCatGateway {
  void Function(CustomerInfo)? _rcListener;
  final List<void Function()> _callbacks = [];

  @override
  Future<void> configure({required String apiKey, String? appUserId}) async {
    final alreadyConfigured = await Purchases.isConfigured;
    if (!alreadyConfigured) {
      final config = PurchasesConfiguration(apiKey);
      if (appUserId != null && appUserId.isNotEmpty) {
        config.appUserID = appUserId;
      }
      await Purchases.configure(config);
    }
    if (_rcListener == null) {
      _rcListener = (_) {
        for (final cb in List<void Function()>.from(_callbacks)) {
          cb();
        }
      };
      Purchases.addCustomerInfoUpdateListener(_rcListener!);
    }
  }

  @override
  Future<void> logIn(String appUserId) async {
    await Purchases.logIn(appUserId);
  }

  @override
  Future<void> logOut() async {
    final isAnonymous = await Purchases.isAnonymous;
    if (!isAnonymous) {
      await Purchases.logOut();
    }
  }

  @override
  Future<List<StoreOfferProduct>> fetchOfferingsAndProducts(
    Set<String> subscriptionSkus,
    Set<String> packSkus,
  ) async {
    final result = <String, StoreOfferProduct>{};

    final offerings = await Purchases.getOfferings();
    final packages = <Package>[];
    final current = offerings.current;
    if (current != null) {
      packages.addAll(current.availablePackages);
    }
    for (final offering in offerings.all.values) {
      if (offering.identifier != current?.identifier) {
        packages.addAll(offering.availablePackages);
      }
    }

    for (final pkg in packages) {
      final mapped = _mapStoreProduct(
        pkg.storeProduct,
        rawPackage: pkg,
        isAnnualHint: pkg.packageType == PackageType.annual,
      );
      if (mapped != null) {
        result[mapped.id] = mapped;
      }
    }

    final missingSubSkus =
        subscriptionSkus.where((sku) => !result.containsKey(sku)).toList();
    if (missingSubSkus.isNotEmpty) {
      try {
        final subProducts = await Purchases.getProducts(
          missingSubSkus,
          productCategory: ProductCategory.subscription,
        );
        for (final storeProduct in subProducts) {
          final mapped = _mapStoreProduct(storeProduct);
          if (mapped != null) {
            result[mapped.id] = mapped;
          }
        }
      } catch (e) {
        Logger.warn('[IAP] Direct subscription product fetch failed: $e');
      }
    }

    final missingPackSkus =
        packSkus.where((sku) => !result.containsKey(sku)).toList();
    if (missingPackSkus.isNotEmpty) {
      try {
        final packProducts = await Purchases.getProducts(
          missingPackSkus,
          productCategory: ProductCategory.nonSubscription,
        );
        for (final storeProduct in packProducts) {
          final mapped = _mapStoreProduct(storeProduct);
          if (mapped != null) {
            result[mapped.id] = mapped;
          }
        }
      } catch (e) {
        Logger.warn('[IAP] Direct credit pack product fetch failed: $e');
      }
    }

    return result.values.toList();
  }

  @override
  Future<BillingPurchaseUpdate> purchaseProduct(
    StoreOfferProduct product,
  ) async {
    try {
      final PurchaseResult purchaseResult;
      if (product.rawPackage is Package) {
        purchaseResult = await Purchases.purchase(
          PurchaseParams.package(product.rawPackage! as Package),
        );
      } else if (product.rawStoreProduct is StoreProduct) {
        purchaseResult = await Purchases.purchase(
          PurchaseParams.storeProduct(product.rawStoreProduct! as StoreProduct),
        );
      } else {
        return const BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.error,
          errorMessage: 'missing_store_product',
        );
      }

      if (product.isConsumable) {
        return BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.purchased,
          productId: product.id,
          creditsGranted: product.creditGrant,
        );
      }

      final tier = _tierFromCustomerInfo(purchaseResult.customerInfo) ??
          product.tier;
      return BillingPurchaseUpdate(
        outcome: BillingPurchaseOutcome.purchased,
        productId: product.id,
        tier: tier,
      );
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        return BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.canceled,
          productId: product.id,
        );
      }
      return BillingPurchaseUpdate(
        outcome: BillingPurchaseOutcome.error,
        productId: product.id,
        errorMessage: e.message ?? errorCode.name,
      );
    }
  }

  @override
  Future<BillingPurchaseUpdate> restorePurchases() async {
    try {
      final customerInfo = await Purchases.restorePurchases();
      final tier = _tierFromCustomerInfo(customerInfo);
      if (tier != null && tier != SubscriptionTier.free) {
        return BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.restored,
          tier: tier,
        );
      }
      return const BillingPurchaseUpdate(
        outcome: BillingPurchaseOutcome.restored,
        tier: SubscriptionTier.free,
      );
    } catch (e) {
      return BillingPurchaseUpdate(
        outcome: BillingPurchaseOutcome.error,
        errorMessage: e.toString(),
      );
    }
  }

  @override
  void addCustomerInfoListener(void Function() onUpdated) {
    _callbacks.add(onUpdated);
  }

  @override
  void dispose() {
    if (_rcListener != null) {
      Purchases.removeCustomerInfoUpdateListener(_rcListener!);
      _rcListener = null;
    }
    _callbacks.clear();
  }

  StoreOfferProduct? _mapStoreProduct(
    StoreProduct storeProduct, {
    Package? rawPackage,
    bool isAnnualHint = false,
  }) {
    final id = storeProduct.identifier.trim();
    if (id.isEmpty) return null;

    final creditGrant = InAppBillingService.creditGrantForSku(id);
    final isConsumable = creditGrant > 0;
    final tier = isConsumable ? null : InAppBillingService.tierForSku(id);
    final isAnnual = !isConsumable &&
        (isAnnualHint ||
            id == InAppBillingService.plusAnnualSku ||
            id == InAppBillingService.proAnnualSku ||
            id.toLowerCase().contains('annual'));

    final intro = storeProduct.introductoryPrice;
    final hasFreeTrial = !isConsumable && intro != null && intro.price == 0;
    final freeTrialLabel = hasFreeTrial
        ? _formatTrialDuration(intro.periodNumberOfUnits, intro.periodUnit)
        : null;

    return StoreOfferProduct(
      id: id,
      title: storeProduct.title,
      description: storeProduct.description,
      priceString: storeProduct.priceString,
      priceAmount: storeProduct.price,
      currencyCode: storeProduct.currencyCode,
      isAnnual: isAnnual,
      isConsumable: isConsumable,
      creditGrant: creditGrant,
      hasFreeTrial: hasFreeTrial,
      freeTrialLabel: freeTrialLabel,
      tier: tier,
      rawPackage: rawPackage,
      rawStoreProduct: storeProduct,
    );
  }

  String _formatTrialDuration(int units, PeriodUnit unit) {
    if (units <= 0) return '7-Day';
    final label = switch (unit) {
      PeriodUnit.day => units == 1 ? '1-Day' : '$units-Day',
      PeriodUnit.week => units == 1 ? '7-Day' : '$units-Week',
      PeriodUnit.month => units == 1 ? '1-Month' : '$units-Month',
      PeriodUnit.year => units == 1 ? '1-Year' : '$units-Year',
      PeriodUnit.unknown => '$units-Day',
    };
    return label;
  }

  SubscriptionTier? _tierFromCustomerInfo(CustomerInfo info) {
    final active = info.entitlements.active;
    if (active.containsKey('pro') || active.containsKey('slera_pro')) {
      return SubscriptionTier.pro;
    }
    if (active.containsKey('plus') || active.containsKey('slera_plus')) {
      return SubscriptionTier.plus;
    }
    return null;
  }
}

class InAppBillingService {
  InAppBillingService(
    this._ref, {
    RevenueCatGateway? gateway,
    String? androidApiKey,
    String? iosApiKey,
    TargetPlatform? platformOverride,
    bool? isWebOverride,
  })  : _gateway = gateway ?? _PurchasesFlutterGateway(),
        _ownsGateway = gateway == null,
        _androidApiKeyOverride = androidApiKey,
        _iosApiKeyOverride = iosApiKey,
        _platformOverride = platformOverride,
        _isWebOverride = isWebOverride;

  final Ref _ref;
  final RevenueCatGateway _gateway;
  final bool _ownsGateway;
  final String? _androidApiKeyOverride;
  final String? _iosApiKeyOverride;
  final TargetPlatform? _platformOverride;
  final bool? _isWebOverride;

  final StreamController<BillingPurchaseUpdate> _purchaseStatusController =
      StreamController<BillingPurchaseUpdate>.broadcast();
  final StreamController<BillingOfferingsState> _offeringsController =
      StreamController<BillingOfferingsState>.broadcast();

  BillingOfferingsState _offeringsState = const BillingOfferingsState.initial();
  bool _isConfigured = false;
  bool _isInitializing = false;
  String? _lastSyncedUid;
  bool _disposed = false;

  Stream<BillingPurchaseUpdate> get purchaseStatusStream =>
      _purchaseStatusController.stream;

  BillingOfferingsState get offeringsState => _offeringsState;

  Stream<BillingOfferingsState> get offeringsStreamWithInitial {
    late StreamController<BillingOfferingsState> controller;
    StreamSubscription<BillingOfferingsState>? sub;
    controller = StreamController<BillingOfferingsState>(
      onListen: () {
        sub = _offeringsController.stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
        controller.add(_offeringsState);
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  bool get isAvailable => _offeringsState.isAvailable;
  List<StoreOfferProduct> get products => _offeringsState.products;
  bool get isQuerying => _offeringsState.isLoading;

  static String get plusMonthlySku =>
      _envLookup('IAP_SLERA_PLUS_MONTHLY') ?? 'slera_plus_monthly';
  static String get plusAnnualSku =>
      _envLookup('IAP_SLERA_PLUS_ANNUAL') ?? 'slera_plus_annual';
  static String get proMonthlySku =>
      _envLookup('IAP_SLERA_PRO_MONTHLY') ?? 'slera_pro_monthly';
  static String get proAnnualSku =>
      _envLookup('IAP_SLERA_PRO_ANNUAL') ?? 'slera_pro_annual';
  static String get credits25Sku =>
      _envLookup('IAP_SLERA_CREDITS_25') ?? 'slera_credits_25';
  static String get credits75Sku =>
      _envLookup('IAP_SLERA_CREDITS_75') ?? 'slera_credits_75';

  static Set<String> get allSubscriptionSkus => {
        plusMonthlySku,
        plusAnnualSku,
        proMonthlySku,
        proAnnualSku,
      };

  static Set<String> get allCreditPackSkus => {
        credits25Sku,
        credits75Sku,
      };

  static Set<String> get allSkus => {
        ...allSubscriptionSkus,
        ...allCreditPackSkus,
      };

  static SubscriptionTier? tierForSku(String sku) {
    if (sku == plusMonthlySku || sku == plusAnnualSku) {
      return SubscriptionTier.plus;
    }
    if (sku == proMonthlySku || sku == proAnnualSku) {
      return SubscriptionTier.pro;
    }
    return null;
  }

  static int creditGrantForSku(String sku) {
    if (sku == credits25Sku || sku == 'slera_credits_25') return 25;
    if (sku == credits75Sku || sku == 'slera_credits_75') return 75;
    return AiCreditPolicy.creditsForPackId(sku);
  }

  static String? _envLookup(String key) {
    try {
      final raw = dotenv.env[key]?.trim();
      return (raw != null && raw.isNotEmpty) ? raw : null;
    } catch (_) {
      return null;
    }
  }

  String? _resolveApiKey() {
    final isWeb = _isWebOverride ?? kIsWeb;
    if (isWeb) return null;
    final platform = _platformOverride ?? defaultTargetPlatform;

    if (platform == TargetPlatform.android) {
      final override = _androidApiKeyOverride?.trim();
      if (override != null && override.isNotEmpty) return override;
      if (_defineRcAndroidKey.trim().isNotEmpty) {
        return _defineRcAndroidKey.trim();
      }
      return _envLookup('REVENUECAT_ANDROID_API_KEY');
    }

    if (platform == TargetPlatform.iOS) {
      final override = _iosApiKeyOverride?.trim();
      if (override != null && override.isNotEmpty) return override;
      if (_defineRcIosKey.trim().isNotEmpty) {
        return _defineRcIosKey.trim();
      }
      return _envLookup('REVENUECAT_IOS_API_KEY');
    }

    return null;
  }

  void _updateOfferings(BillingOfferingsState next) {
    if (_disposed) return;
    _offeringsState = next;
    if (!_offeringsController.isClosed) {
      _offeringsController.add(next);
    }
  }

  void _emitPurchaseUpdate(BillingPurchaseUpdate update) {
    if (!_purchaseStatusController.isClosed) {
      _purchaseStatusController.add(update);
    }
  }

  /// Configures RevenueCat when supported and syncs the Firebase Auth UID.
  Future<void> syncAuthUser(String? uid) async {
    final normalizedUid = uid?.trim();
    final apiKey = _resolveApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      _updateOfferings(
        _offeringsState.copyWith(isAvailable: false, isLoading: false),
      );
      return;
    }

    if (!_isConfigured && !_isInitializing) {
      _isInitializing = true;
      try {
        await _gateway.configure(
          apiKey: apiKey,
          appUserId: (normalizedUid != null && normalizedUid.isNotEmpty)
              ? normalizedUid
              : null,
        );
        _isConfigured = true;
        _lastSyncedUid =
            (normalizedUid != null && normalizedUid.isNotEmpty)
                ? normalizedUid
                : null;
        _gateway.addCustomerInfoListener(() {
          unawaited(_refreshAuthProfileQuietly());
        });
        _updateOfferings(_offeringsState.copyWith(isAvailable: true));
        await loadProducts();
      } catch (e, st) {
        Logger.error('[IAP] RevenueCat configure failed', e, st);
        _updateOfferings(
          _offeringsState.copyWith(
            isAvailable: false,
            isLoading: false,
            errorMessage: e.toString(),
          ),
        );
      } finally {
        _isInitializing = false;
      }
      return;
    }

    if (!_isConfigured) return;

    try {
      if (normalizedUid == null || normalizedUid.isEmpty) {
        if (_lastSyncedUid != null) {
          _lastSyncedUid = null;
          await _gateway.logOut();
        }
      } else if (_lastSyncedUid != normalizedUid) {
        _lastSyncedUid = normalizedUid;
        await _gateway.logIn(normalizedUid);
      }
    } catch (e) {
      Logger.warn('[IAP] RevenueCat auth sync failed: $e');
    }
  }

  /// Loads offerings and credit-pack SKUs from App Store / Google Play via RevenueCat.
  Future<void> loadProducts() async {
    if (!_isConfigured) {
      final apiKey = _resolveApiKey();
      if (apiKey != null && apiKey.isNotEmpty) {
        await syncAuthUser(_lastSyncedUid);
        return;
      }
      _updateOfferings(
        _offeringsState.copyWith(isAvailable: false, isLoading: false),
      );
      return;
    }

    _updateOfferings(
      _offeringsState.copyWith(isLoading: true, clearError: true),
    );
    try {
      final fetched = await _gateway.fetchOfferingsAndProducts(
        allSubscriptionSkus,
        allCreditPackSkus,
      );
      _updateOfferings(
        BillingOfferingsState(
          isAvailable: true,
          isLoading: false,
          products: List.unmodifiable(fetched),
        ),
      );
    } catch (e) {
      Logger.warn('[IAP] Failed loading RevenueCat offerings: $e');
      _updateOfferings(
        _offeringsState.copyWith(
          isLoading: false,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  StoreOfferProduct? getProductBySku(String sku) =>
      _offeringsState.getById(sku);

  Future<bool> buyProduct(StoreOfferProduct product) async {
    if (!isAvailable) {
      _emitPurchaseUpdate(
        const BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.error,
          errorMessage: 'billing_unavailable',
        ),
      );
      return false;
    }

    final update = await _gateway.purchaseProduct(product);
    if (update.outcome == BillingPurchaseOutcome.purchased) {
      await _refreshAuthProfileQuietly();
    }
    _emitPurchaseUpdate(update);
    return update.outcome == BillingPurchaseOutcome.purchased;
  }

  Future<void> restorePurchases() async {
    if (!isAvailable) {
      _emitPurchaseUpdate(
        const BillingPurchaseUpdate(
          outcome: BillingPurchaseOutcome.error,
          errorMessage: 'billing_unavailable',
        ),
      );
      return;
    }

    final update = await _gateway.restorePurchases();
    if (update.outcome == BillingPurchaseOutcome.restored) {
      await _refreshAuthProfileQuietly();
    }
    _emitPurchaseUpdate(update);
  }

  Future<void> _refreshAuthProfileQuietly() async {
    try {
      await _ref.read(authStateProvider.notifier).refreshProfile();
    } catch (e) {
      Logger.warn('[IAP] Profile refresh after purchase failed: $e');
    }
  }

  void dispose() {
    _disposed = true;
    if (_ownsGateway) {
      _gateway.dispose();
    }
    unawaited(_purchaseStatusController.close());
    unawaited(_offeringsController.close());
  }
}
