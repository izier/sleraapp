import 'package:flutter/cupertino.dart';

import '../../../../shared/widgets/layout/ios_empty_state.dart';

/// Shopping list body for the Kitchen tabs (tabs label already shows "Shopping").
class ShoppingListTabContent extends StatelessWidget {
  const ShoppingListTabContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: SizedBox(height: 8)),
        SliverFillRemaining(
          hasScrollBody: false,
          child: IosEmptyState(
            icon: CupertinoIcons.cart,
            title: 'No Shopping Lists',
            message: 'Create a list to plan your next grocery trip.',
          ),
        ),
      ],
    );
  }
}
