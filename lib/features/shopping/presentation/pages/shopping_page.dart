import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../widgets/shopping_list_tab_content.dart';
import '../widgets/subwidgets/slera_market_radar_sheet.dart';

bool shoppingStandaloneUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class ShoppingPage extends ConsumerWidget {
  const ShoppingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = shoppingStandaloneUsesBoundedContentForWidth(width);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.large(
            title: Text(t.shopping),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            actions: [
              IconButton(
                icon: const Icon(CupertinoIcons.chart_bar_alt_fill),
                tooltip: t.marketRadarBannerTitle,
                onPressed: () => SleraMarketRadarSheet.show(context),
              ),
              IconButton(
                icon: const Icon(CupertinoIcons.plus),
                tooltip: t.shoppingAddItem,
                onPressed: () => ShoppingListTabContent.showAddSheet(context, ref),
              ),
            ],
          ),
          SliverFillRemaining(
            child: AdaptiveContentWidth(
              maxWidth: isBounded ? null : double.infinity,
              child: const ShoppingListTabContent(),
            ),
          ),
        ],
      ),
    );
  }
}
