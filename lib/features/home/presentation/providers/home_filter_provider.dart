import 'package:flutter_riverpod/flutter_riverpod.dart';

enum HomeFilter {
  all,
  pantryOnly,
  zeroSpend,
}

final homeFilterProvider = StateProvider<HomeFilter>((ref) => HomeFilter.all);
