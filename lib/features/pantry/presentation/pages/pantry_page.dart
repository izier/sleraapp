import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_app_bar.dart';
import '../../../../shared/widgets/layout/app_scaffold.dart';
import '../widgets/pantry_list_content.dart';

/// Standalone pantry route with overlay app bar. Prefer [KitchenPage] for the main flow.
class PantryPage extends ConsumerWidget {
  const PantryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;

    return AppScaffold(
      appBar: AdaptiveAppBar(
        title: t.pantry,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(t.pantryScanComingSoon)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => PantryListContent.showAddSheet(context, ref),
          ),
        ],
      ),
      body: const PantryListContent(
        topSpacerHeight: 80,
        showInlineActions: false,
      ),
    );
  }
}
