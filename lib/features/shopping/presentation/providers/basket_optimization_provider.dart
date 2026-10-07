import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../domain/entities/basket_optimization_result.dart';
import '../../domain/services/basket_optimization_service.dart';
import 'shopping_list_provider.dart';

/// Provider for the BasketOptimizationService instance.
final basketOptimizationServiceProvider = Provider<BasketOptimizationService>((ref) {
  return const BasketOptimizationService();
});

/// UI state whether "Smart Brand Mode" (Brand Alternatives & Trade-Down) is actively toggled.
final smartBrandModeProvider = StateProvider.autoDispose<bool>((ref) => false);

/// Computes the multi-store and brand basket optimization for active shopping items.
final activeBasketOptimizationProvider =
    FutureProvider.autoDispose<BasketOptimizationResult>((ref) async {
      final items = await ref.watch(shoppingListProvider.future);
      final personalization =
          ref.watch(personalizationProvider).value ??
          UserPersonalization.empty();
      final user = ref.watch(authStateProvider).value;
      final service = ref.watch(basketOptimizationServiceProvider);

      final isPlusUser = user != null && user.subscriptionTier != SubscriptionTier.free;
      final region = personalization.region.trim().isNotEmpty
          ? personalization.region.trim()
          : 'id_dki_jakarta';
      final currency = personalization.currency.isNotEmpty
          ? personalization.currency
          : 'IDR';

      return service.optimizeBasket(
        items: items,
        region: region,
        currency: currency,
        isPlusUser: isPlusUser,
      );
    });
