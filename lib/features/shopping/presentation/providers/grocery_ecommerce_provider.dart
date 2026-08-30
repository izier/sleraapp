import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/grocery/grocery_ecommerce_service.dart';

final groceryEcommerceServiceProvider = Provider((ref) {
  return const GroceryEcommerceService();
});
