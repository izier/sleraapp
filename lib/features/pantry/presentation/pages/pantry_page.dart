import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/layout/adaptive_app_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/app_scaffold.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/barcode_scanner_view.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../nutrition/presentation/widgets/open_food_facts_search_sheet.dart';
import '../../../nutrition/presentation/widgets/scanned_product_modal.dart';
import '../widgets/auto_replenish_staples_sheet.dart';
import '../widgets/pantry_chef_sheet.dart';
import '../widgets/pantry_list_content.dart';
import '../widgets/zero_waste_expiry_banner.dart';

bool pantryStandaloneUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

/// Standalone pantry route with overlay app bar. Prefer [KitchenPage] for the main flow.
class PantryPage extends ConsumerWidget {
  const PantryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final authState = ref.watch(authStateProvider);
    if (authState.value == null) {
      if (authState.isLoading) {
        return const Scaffold(body: AppleLoadingView());
      }
      final ext = AppThemeExtension.of(context);
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              title: Text(t.pantry),
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
            ),
            AppEmptyState.empty(
              useSliver: true,
              isFullPage: true,
              iconPair: AppIcons.pantry,
              title: t.guestPantryTitle,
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
    final isBounded = pantryStandaloneUsesBoundedContentForWidth(width);

    return AppScaffold(
      appBar: AdaptiveAppBar(
        title: t.pantry,
        actions: [
          SleraIconButton.tonal(
            appIcon: AppIcons.search,
            tooltip: t.openFoodFactsSearch,
            onPressed: () => OpenFoodFactsSearchSheet.show(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          SleraIconButton.tonal(
            appIcon: AppIcons.aiSparkles,
            tooltip: t.cookWithAiChefTooltip,
            onPressed: () => PantryChefSheet.show(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          SleraIconButton.tonal(
            appIcon: AppIcons.refresh,
            tooltip: t.autoReplenishStaplesTooltip,
            onPressed: () => AutoReplenishStaplesSheet.show(context),
          ),
          if (ref.watch(
            isFeatureGloballyEnabledProvider(AppFeature.barcodeScanner),
          )) ...[
            const SizedBox(width: AppSpacing.sm),
            SleraIconButton.tonal(
              appIcon: AppIcons.barcode,
              tooltip: t.scanBarcode,
              onPressed: () => _scanBarcode(context, ref),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          ZeroWasteExpiryBanner(
            onGenerateZeroWasteRecipe: () => PantryChefSheet.show(context),
          ),
          Expanded(
            child: AdaptiveContentWidth(
              maxWidth: isBounded ? null : double.infinity,
              child: PantryListContent(
                onScanBarcode: () => openScannerStatic(context, ref),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void openScanner(BuildContext context, WidgetRef ref) => _scanBarcode(context, ref);

  static Future<void> openScannerStatic(BuildContext context, WidgetRef ref) async {
    if (!FeatureGate.checkOrPrompt(context, ref, AppFeature.barcodeScanner)) {
      return;
    }
    if (!requireSignedInUser(context, ref)) {
      return;
    }
    final barcode = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (context) => const BarcodeScannerView(),
      ),
    );
    if (barcode == null || barcode.trim().isEmpty || !context.mounted) return;
    await _handleBarcodeStatic(context, ref, barcode.trim());
  }

  void _scanBarcode(BuildContext context, WidgetRef ref) {
    openScannerStatic(context, ref);
  }

  static Future<void> _handleBarcodeStatic(
    BuildContext context,
    WidgetRef ref,
    String barcode,
  ) async {
    final t = AppLocalizations.of(context)!;
    final off = ref.read(openFoodFactsServiceProvider);

    SleraToast.loading(
      context,
      t.lookingUpProduct(barcode),
      duration: const Duration(seconds: 2),
    );

    try {
      final product = await off.lookupBarcode(barcode);
      SleraToast.dismiss();

      if (product != null) {
        if (!context.mounted) return;
        await ScannedProductModal.show(context, product);
        return;
      }
      if (!context.mounted) return;
      SleraToast.warning(
        context,
        t.productNotFoundTryManual,
        duration: const Duration(seconds: 6),
        actionLabel: t.shoppingAddItem,
        onAction: () {
          PantryListContent.showAddSheet(
            context,
            ref,
            initialBarcode: barcode,
          );
        },
      );
    } catch (_) {
      SleraToast.dismiss();
      if (!context.mounted) return;
      SleraToast.error(context, t.errorSomethingWentWrong);
    }
  }
}
