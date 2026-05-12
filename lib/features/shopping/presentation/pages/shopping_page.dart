import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../widgets/shopping_list_tab_content.dart';

class ShoppingPage extends StatelessWidget {
  const ShoppingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(t.shopping),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
          ),
          const SliverFillRemaining(child: ShoppingListTabContent()),
        ],
      ),
    );
  }
}
