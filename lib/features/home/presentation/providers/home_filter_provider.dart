import 'package:flutter_riverpod/legacy.dart';

enum HomeFilter {
  all,
  pantryOnly,
  zeroSpend,
}

final homeFilterProvider = StateProvider<HomeFilter>((ref) => HomeFilter.all);
