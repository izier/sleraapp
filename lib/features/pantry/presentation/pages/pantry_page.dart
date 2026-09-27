import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../shared/widgets/layout/adaptive_app_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_scaffold.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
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
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = pantryStandaloneUsesBoundedContentForWidth(width);
    final t = AppLocalizations.of(context)!;

    return AppScaffold(
      appBar: AdaptiveAppBar(
        title: t.pantry,
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.search),
            tooltip: t.openFoodFactsSearch,
            onPressed: () => OpenFoodFactsSearchSheet.show(context),
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.sparkles),
            tooltip: t.cookWithAiChefTooltip,
            onPressed: () => PantryChefSheet.show(context),
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.repeat),
            tooltip: t.autoReplenishStaplesTooltip,
            onPressed: () => AutoReplenishStaplesSheet.show(context),
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.barcode_viewfinder),
            tooltip: t.scanBarcode,
            onPressed: () => _scanBarcode(context, ref),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: ZeroWasteExpiryBanner(
              onGenerateZeroWasteRecipe: () => PantryChefSheet.show(context),
            ),
          ),
          SliverToBoxAdapter(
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

  static void openScannerStatic(BuildContext context, WidgetRef ref) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BarcodeScannerView(
          onBarcodeDetected: (barcode) => _handleBarcodeStatic(context, ref, barcode),
        ),
      ),
    );
  }

  void _scanBarcode(BuildContext context, WidgetRef ref) {
    openScannerStatic(context, ref);
  }

  static void _handleBarcodeStatic(
    BuildContext context,
    WidgetRef ref,
    String barcode,
  ) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final off = ref.read(openFoodFactsServiceProvider);
    final user = ref.read(authStateProvider).value;

    if (user == null) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(t.lookingUpProduct(barcode)),
        duration: const Duration(seconds: 1),
      ),
    );

    final product = await off.lookupBarcode(barcode);

    if (product != null) {
      if (!context.mounted) return;
      ScannedProductModal.show(context, product);
    } else {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.productNotFoundTryManual),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: t.shoppingAddItem,
            onPressed: () {
              PantryListContent.showAddSheet(
                context,
                ref,
                initialBarcode: barcode,
              );
            },
          ),
        ),
      );
    }
  }
}
