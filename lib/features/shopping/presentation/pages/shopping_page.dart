import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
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
              if (ref.watch(
                isFeatureGloballyEnabledProvider(AppFeature.marketRadarTrends),
              )) ...[
                SleraIconButton.ghost(
                  appIcon: AppIcons.chartBar,
                  tooltip: t.marketRadarBannerTitle,
                  onPressed: () => SleraMarketRadarSheet.show(context),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              SleraIconButton.ghost(
                appIcon: AppIcons.add,
                tooltip: t.shoppingAddItem,
                onPressed: () =>
                    ShoppingListTabContent.showAddSheet(context, ref),
              ),
              const SizedBox(width: AppSpacing.xs),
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
