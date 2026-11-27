import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/feature_flags/app_features.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../services/grocery/grocery_ecommerce_service.dart';

final instacartRecipeLinkAdapterProvider = Provider<InstacartRecipeLinkAdapter>((
  ref,
) {
  return HttpInstacartRecipeLinkAdapter();
});

final groceryEcommerceServiceProvider = Provider<GroceryEcommerceService>((
  ref,
) {
  final adapter = ref.watch(instacartRecipeLinkAdapterProvider);
  final idpEnabled = ref.watch(
    isFeatureEnabledProvider(AppFeature.instacartIdp),
  );
  return GroceryEcommerceService(
    instacartAdapter: adapter,
    isInstacartIdpEnabled: () => idpEnabled,
  );
});
