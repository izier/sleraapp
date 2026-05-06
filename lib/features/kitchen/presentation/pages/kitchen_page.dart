import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/domain/entities/pantry_item.dart';

class KitchenPage extends StatelessWidget {
  const KitchenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    // Mock data for illustration
    final items = [
      PantryItem(
        id: '1',
        name: 'Eggs',
        amount: 6,
        unit: t.unitPiece,
        updatedAt: DateTime.now(),
      ),
      PantryItem(
        id: '2',
        name: 'Milk',
        amount: 1,
        unit: t.unitLiter,
        updatedAt: DateTime.now(),
      ),
      PantryItem(
        id: '3',
        name: 'Flour',
        amount: 500,
        unit: t.unitGram,
        updatedAt: DateTime.now(),
        confidence: ConfidenceLevel.medium,
      ),
    ];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(t.kitchen),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            actions: [
              IconButton(
                icon: const Icon(CupertinoIcons.barcode_viewfinder),
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(CupertinoIcons.plus),
                onPressed: () {},
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.pantry,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Manage your ingredients and track what you have in stock.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = items[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            theme.colorScheme.primary.withValues(alpha: 0.1),
                        child: Icon(
                          CupertinoIcons.cube_box,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      title: Text(item.name),
                      subtitle: Text('${item.amount} ${item.unit}'),
                      trailing: item.confidence == ConfidenceLevel.medium
                          ? Icon(
                              CupertinoIcons.question_circle,
                              color: theme.colorScheme.tertiary,
                              size: 20,
                            )
                          : null,
                    ),
                  );
                },
                childCount: items.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.shopping,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: ListTile(
                      leading: const Icon(CupertinoIcons.cart),
                      title: const Text('Weekly Groceries'),
                      subtitle: const Text('12 items to buy'),
                      trailing: const Icon(CupertinoIcons.chevron_forward),
                      onTap: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
