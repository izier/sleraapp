import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/shopping_list_tab_content.dart';

bool shoppingStandaloneUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class ShoppingPage extends ConsumerWidget {
  const ShoppingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final authState = ref.watch(authStateProvider);
    if (authState.value == null) {
      if (authState.isLoading) {
        return const Scaffold(body: AppleLoadingView());
      }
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
            ),
            AppEmptyState.empty(
              useSliver: true,
              isFullPage: true,
              iconPair: AppIcons.shopping,
              title: t.guestShoppingTitle,
              message: t.guestKitchenDescription,
              action: SleraButton.filled(
                label: t.guestSignInAction,
                onPressed: () => context.push(RouteNames.auth),
              ),
            ),
          ],
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final isMini = SleraBreakpoints.classifyWidth(width).isMini;
    final isBounded = shoppingStandaloneUsesBoundedContentForWidth(width);
    final inStoreMode = ref.watch(shoppingInStoreModeProvider);
    final actionSize = isMini
        ? SleraIconButtonSize.small
        : SleraIconButtonSize.medium;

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
              SleraIconButton.tonal(
                size: actionSize,
                appIcon: AppIcons.store,
                selected: inStoreMode,
                tooltip: t.shoppingInStoreMode,
                onPressed: () {
                  ref.read(shoppingInStoreModeProvider.notifier).state =
                      !inStoreMode;
                },
              ),
              SizedBox(width: isMini ? AppSpacing.xs : AppSpacing.xs6),
              SleraIconButton.tonal(
                size: actionSize,
                appIcon: AppIcons.add,
                tooltip: t.shoppingAddItem,
                onPressed: () =>
                    ShoppingListTabContent.showAddSheet(context, ref),
              ),
              if (isMini) const SizedBox(width: AppSpacing.xs),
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
