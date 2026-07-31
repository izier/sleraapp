import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/monetization/ai_credit_policy.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

final inAppBillingServiceProvider = Provider<InAppBillingService>((ref) {
  final service = InAppBillingService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});

class InAppBillingService {
  InAppBillingService(this._ref) {
    _init();
  }

  final Ref _ref;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;

  List<ProductDetails> _products = [];
  List<ProductDetails> get products => List.unmodifiable(_products);

  bool _isQuerying = false;
  bool get isQuerying => _isQuerying;

  /// Default Product SKU IDs
  static String get plusMonthlySku =>
      dotenv.env['IAP_SLERA_PLUS_MONTHLY'] ?? 'slera_plus_monthly';
  static String get plusAnnualSku =>
      dotenv.env['IAP_SLERA_PLUS_ANNUAL'] ?? 'slera_plus_annual';
  static String get proMonthlySku =>
      dotenv.env['IAP_SLERA_PRO_MONTHLY'] ?? 'slera_pro_monthly';
  static String get proAnnualSku =>
      dotenv.env['IAP_SLERA_PRO_ANNUAL'] ?? 'slera_pro_annual';

  static Set<String> get allSkus => {
        plusMonthlySku,
        plusAnnualSku,
        proMonthlySku,
        proAnnualSku,
      };

  void _init() {
    if (kIsWeb) return;

    final purchaseUpdated = _iap.purchaseStream;
    _subscription = purchaseUpdated.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (Object error) {
        debugPrint('[IAP] Purchase stream error: $error');
      },
    );

    unawaited(loadProducts());
  }

  /// Loads product details from App Store & Google Play Store
  Future<void> loadProducts() async {
    if (kIsWeb) return;

    try {
      _isAvailable = await _iap.isAvailable();
      if (!_isAvailable) return;

      _isQuerying = true;
      final ProductDetailsResponse response =
          await _iap.queryProductDetails(allSkus);

      if (response.notFoundIDs.isNotEmpty) {
        debugPrint('[IAP] Products not found in store: ${response.notFoundIDs}');
      }

      _products = response.productDetails;
      _isQuerying = false;
    } catch (e) {
      _isQuerying = false;
      debugPrint('[IAP] Error querying products: $e');
    }
  }

  /// Finds product details by SKU ID
  ProductDetails? getProductBySku(String sku) {
    try {
      return _products.firstWhere((p) => p.id == sku);
    } catch (_) {
      return null;
    }
  }

  /// Initiates subscription purchase for specified ProductDetails
  Future<bool> buyProduct(ProductDetails product) async {
    if (!_isAvailable) return false;

    final PurchaseParam purchaseParam = PurchaseParam(productDetails: product);
    try {
      return await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      debugPrint('[IAP] Error buying product ${product.id}: $e');
      return false;
    }
  }

  /// Restores previous purchases for App Store / Google Play account
  Future<void> restorePurchases() async {
    if (!_isAvailable) return;

    try {
      await _iap.restorePurchases();
    } catch (e) {
      debugPrint('[IAP] Error restoring purchases: $e');
    }
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (final purchaseDetails in purchaseDetailsList) {
      switch (purchaseDetails.status) {
        case PurchaseStatus.pending:
          debugPrint('[IAP] Purchase pending for ${purchaseDetails.productID}');
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _handleSuccessfulPurchase(purchaseDetails);
          break;
        case PurchaseStatus.error:
          debugPrint('[IAP] Purchase error: ${purchaseDetails.error}');
          if (purchaseDetails.pendingCompletePurchase) {
            _iap.completePurchase(purchaseDetails);
          }
          break;
        case PurchaseStatus.canceled:
          if (purchaseDetails.pendingCompletePurchase) {
            _iap.completePurchase(purchaseDetails);
          }
          break;
      }
    }
  }

  void _handleSuccessfulPurchase(PurchaseDetails purchaseDetails) {
    final productId = purchaseDetails.productID;
    SubscriptionTier tier = SubscriptionTier.free;

    if (productId == plusMonthlySku || productId == plusAnnualSku) {
      tier = SubscriptionTier.plus;
    } else if (productId == proMonthlySku || productId == proAnnualSku) {
      tier = SubscriptionTier.pro;
    }

    if (tier != SubscriptionTier.free) {
      final user = _ref.read(authStateProvider).value;
      if (user != null) {
        final updatedUser = user.copyWith(subscriptionTier: tier);
        final notifier = _ref.read(authStateProvider.notifier);
        try {
          (notifier as dynamic).state = AsyncValue.data(updatedUser);
        } catch (_) {}
      }
    }

    if (purchaseDetails.pendingCompletePurchase) {
      _iap.completePurchase(purchaseDetails);
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
