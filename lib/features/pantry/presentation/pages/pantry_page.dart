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
import '../../domain/entities/confidence_level.dart';
import '../providers/pantry_providers.dart';
import '../widgets/pantry_chef_sheet.dart';
import '../widgets/pantry_list_content.dart';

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
            icon: const Icon(CupertinoIcons.sparkles),
            tooltip: 'Cook with AI Chef',
            onPressed: () => PantryChefSheet.show(context),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => openScanner(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => PantryListContent.showAddSheet(context, ref),
          ),
        ],
      ),
      body: AdaptiveContentWidth(
        maxWidth: isBounded ? null : double.infinity,
        child: const PantryListContent(
          topSpacerHeight: 80,
          showInlineActions: false,
        ),
      ),
    );
  }

  void openScanner(BuildContext context, WidgetRef ref) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BarcodeScannerView(
          onBarcodeDetected: (barcode) => _handleBarcode(context, ref, barcode),
        ),
      ),
    );
  }

  void _handleBarcode(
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
      SnackBar(content: Text(t.lookingUpProduct(barcode))),
    );

    final product = await off.lookupBarcode(barcode);

    if (product != null) {
      final householdId = await resolvePantryHouseholdId(user);
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: product.displayName,
              amount: 1.0, // Default to 1 pack/unit
              unit: 'pcs',
              confidence: ConfidenceLevel.high,
            ),
          );
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.addedProductToPantry(product.displayName))),
      );
    } else {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(t.productNotFoundTryManual)),
      );
    }
  }
}
