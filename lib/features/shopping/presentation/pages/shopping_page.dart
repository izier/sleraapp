import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/ios_empty_state.dart';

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
          const SliverFillRemaining(
            hasScrollBody: false,
            child: IosEmptyState(
              icon: CupertinoIcons.cart,
              title: 'No Shopping Lists',
              message: 'Create a list to plan your next grocery trip.',
            ),
          ),
        ],
      ),
    );
  }
}
