import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../providers/activity_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import 'package:go_router/go_router.dart';

class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({super.key});

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            title: Text(t.activity),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: SliverTabBarDelegate(
              tabController: _tabController,
              tabs: [
                Tab(text: t.cooking),
                Tab(text: t.shopping),
                Tab(text: t.social),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: const [
            _CookingActivityList(),
            _ShoppingHistoryList(),
            _SocialActivityList(),
          ],
        ),
      ),
    );
  }
}

class _CookingActivityList extends ConsumerWidget {
  const _CookingActivityList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(cookingPlansProvider);
    final t = AppLocalizations.of(context)!;

    return plansAsync.when(
      data: (recipes) {
        if (recipes.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.flame, size: 64, color: Theme.of(context).colorScheme.outlineVariant),
                  const SizedBox(height: AppSpacing.md),
                  Text(t.cookingPlans, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  const Text('Recipes you plan to cook will appear here.', textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: recipes.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            final recipe = recipes[index];
            return RecipeCard(
              recipe: recipe,
              onTap: () => context.push(RouteNames.recipeDetailPath(recipe.id)),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }
}

class _SocialActivityList extends ConsumerWidget {
  const _SocialActivityList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesAsync = ref.watch(activityProvider);
    final theme = Theme.of(context);

    return activitiesAsync.when(
      data: (activities) {
        final social = activities.where((a) => a.type == ActivityType.social).toList();
        if (social.isEmpty) {
          return const Center(child: Text('No new alerts.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: social.length,
          itemBuilder: (context, index) {
            final item = social[index];
            return ListTile(
              leading: const CircleAvatar(child: Icon(CupertinoIcons.bell)),
              title: Text(item.title),
              subtitle: Text(item.subtitle),
              trailing: Text(
                _formatDate(item.timestamp),
                style: theme.textTheme.labelSmall,
              ),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}';
  }
}

class _ShoppingHistoryList extends ConsumerWidget {
  const _ShoppingHistoryList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(shoppingHistoryProvider);

    return historyAsync.when(
      data: (history) {
        if (history.isEmpty) {
          return const Center(child: Text('No shopping history yet.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: history.length,
          itemBuilder: (context, index) {
            final item = history[index];
            final items = (item['items'] as List?) ?? [];
            return Card(
              child: ListTile(
                title: Text('Grocery Run - ${_formatDate(item['completedAt'])}'),
                subtitle: Text('${items.length} items'),
                trailing: IconButton(
                  icon: const Icon(CupertinoIcons.arrow_counterclockwise),
                  onPressed: () {
                    // TODO: Re-add items to shopping list
                  },
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }

  String _formatDate(dynamic dt) {
    if (dt is Timestamp) {
      final d = dt.toDate();
      return '${d.day}/${d.month}';
    }
    return '';
  }
}
