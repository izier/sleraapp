import 'package:flutter_riverpod/legacy.dart';

enum HomeFilter { all, recipes, posts, zeroSpend, pantryOnly }

enum HomeFeedTab { forYou, following }

final homeFilterProvider = StateProvider<HomeFilter>((ref) => HomeFilter.all);

final homeFeedTabProvider = StateProvider<HomeFeedTab>(
  (ref) => HomeFeedTab.forYou,
);
