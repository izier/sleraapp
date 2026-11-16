import 'dart:async';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/config/cloud_functions_config.dart';
import '../../core/monetization/ai_credit_policy.dart';
import '../../core/network/dio_client.dart';
import '../../core/utils/logger.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

typedef PurchaseVerifier = Future<SubscriptionTier?> Function({
  required String platform,
  required String productId,
  required String verificationData,
  String? purchaseId,
});

final inAppBillingServiceProvider = Provider<InAppBillingService>((ref) {
  final service = InAppBillingService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});

class InAppBillingService {
  InAppBillingService(
    this._ref, {
    PurchaseVerifier? purchaseVerifier,
  }) : _purchaseVerifierOverride = purchaseVerifier {
    _init();
  }

  final Ref _ref;
  final PurchaseVerifier? _purchaseVerifierOverride;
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
          unawaited(_handleSuccessfulPurchase(purchaseDetails));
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

  Future<void> _handleSuccessfulPurchase(PurchaseDetails purchaseDetails) async {
    final productId = purchaseDetails.productID;
    SubscriptionTier expectedTier = SubscriptionTier.free;

    if (productId == plusMonthlySku || productId == plusAnnualSku) {
      expectedTier = SubscriptionTier.plus;
    } else if (productId == proMonthlySku || productId == proAnnualSku) {
      expectedTier = SubscriptionTier.pro;
    }

    if (expectedTier == SubscriptionTier.free) {
      return;
    }

    final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
    final verificationData =
        purchaseDetails.verificationData.serverVerificationData.isNotEmpty
            ? purchaseDetails.verificationData.serverVerificationData
            : purchaseDetails.verificationData.localVerificationData;

    final verifiedTier = await verifyAndPersistPurchase(
      platform: platform,
      productId: productId,
      verificationData: verificationData,
      purchaseId: purchaseDetails.purchaseID,
    );

    if (verifiedTier == null || verifiedTier == SubscriptionTier.free) {
      Logger.warn('[IAP] Server purchase verification failed for $productId');
      return;
    }

    try {
      await _ref.read(authStateProvider.notifier).refreshProfile();
    } catch (e) {
      Logger.warn('[IAP] Profile refresh after purchase failed: $e');
    }

    if (purchaseDetails.pendingCompletePurchase) {
      await _iap.completePurchase(purchaseDetails);
    }
  }

  /// Sends the store receipt/token to Cloud Functions to verify and persist tier.
  @visibleForTesting
  Future<SubscriptionTier?> verifyAndPersistPurchase({
    required String platform,
    required String productId,
    required String verificationData,
    String? purchaseId,
  }) async {
    if (_purchaseVerifierOverride != null) {
      return _purchaseVerifierOverride(
        platform: platform,
        productId: productId,
        verificationData: verificationData,
        purchaseId: purchaseId,
      );
    }

    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        return null;
      }

      String? appCheckToken;
      try {
        appCheckToken = await FirebaseAppCheck.instance.getToken();
      } catch (_) {}

      final headers = <String, dynamic>{
        'Authorization': 'Bearer $idToken',
      };
      if (appCheckToken != null && appCheckToken.isNotEmpty) {
        headers['X-Firebase-AppCheck'] = appCheckToken;
      }

      final dio = DioClient.createDio();
      final response = await dio.post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('verifysubscriptionpurchase'),
        data: {
          'platform': platform,
          'productId': productId,
          'verificationData': verificationData,
          if (purchaseId != null && purchaseId.isNotEmpty)
            'purchaseId': purchaseId,
        },
        options: Options(headers: headers),
      );

      final data = response.data;
      if (data == null || data['verified'] != true) {
        return null;
      }

      return SubscriptionTier.fromId(data['subscriptionTier']?.toString());
    } catch (e, st) {
      Logger.error('[IAP] Purchase verification request failed', e, st);
      return null;
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
