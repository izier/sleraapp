import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/ios_empty_state.dart';

class PantryPage extends StatelessWidget {
  const PantryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(t.pantry),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
          ),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: IosEmptyState(
              icon: CupertinoIcons.cube_box,
              title: 'Your Pantry is Empty',
              message: 'Add ingredients to keep track of what you have.',
            ),
          ),
        ],
      ),
    );
  }
}
