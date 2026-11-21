import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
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
    final ext = AppThemeExtension.of(context);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.large(
            leadingWidth: SleraBackButton.appBarLeadingWidth,
            leading: Navigator.of(context).canPop()
                ? const SleraBackButton()
                : null,
            title: Text(t.shopping),
            backgroundColor: ext.bgColor,
            surfaceTintColor: AppColors.transparent,
            scrolledUnderElevation: 0,
            actions: [
              if (ref.watch(
                isFeatureGloballyEnabledProvider(AppFeature.marketRadarTrends),
              )) ...[
                SleraIconButton.tonal(
                  appIcon: AppIcons.chartBar,
                  tooltip: t.marketRadarBannerTitle,
                  onPressed: () => SleraMarketRadarSheet.show(context),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              SleraIconButton.tonal(
                appIcon: AppIcons.add,
                tooltip: t.shoppingAddItem,
                onPressed: () =>
                    ShoppingListTabContent.showAddSheet(context, ref),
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
