import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../social/presentation/providers/cooking_plans_provider.dart';
import '../providers/activity_provider.dart';
import '../../../home/presentation/widgets/recipe_card.dart';
import 'package:go_router/go_router.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';

class ActivityPage extends ConsumerStatefulWidget {
  const ActivityPage({super.key});

  @override
  ConsumerState<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends ConsumerState<ActivityPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
                Tab(text: t.plan),
                Tab(text: t.history),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: const [_CookingActivityList(), _HistoryList()],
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
      data: (plans) {
        if (plans.isEmpty) {
          return AppEmptyState(
            icon: CupertinoIcons.calendar,
            title: t.noPlansYet,
            message: t.noPlansYetMessage,
            isFullPage: true,
          );
        }

        final grouped = {
          'cooking': plans.where((p) => p.type == 'cooking').toList(),
          'active': plans.where((p) => p.type == 'active').toList(),
          'asap': plans.where((p) => p.type == 'asap').toList(),
          'planned': plans.where((p) => p.type == 'planned').toList(),
        };

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            if (grouped['cooking']!.isNotEmpty)
              ..._buildSection(
                context,
                ref,
                t.activeCooking,
                grouped['cooking']!,
              ),
            if (grouped['active']!.isNotEmpty)
              ..._buildSection(
                context,
                ref,
                t.activeCooking,
                grouped['active']!,
              ),
            if (grouped['asap']!.isNotEmpty)
              ..._buildSection(context, ref, t.cookAsap, grouped['asap']!),
            if (grouped['planned']!.isNotEmpty)
              ..._buildSection(context, ref, t.planned, grouped['planned']!),
          ],
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }

  List<Widget> _buildSection(
    BuildContext context,
    WidgetRef ref,
    String title,
    List<PlannedRecipe> plans,
  ) {
    final theme = Theme.of(context);
    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      ...plans.map(
        (p) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: RecipeCard(
            recipe: p.recipe,
            onTap: () {
              if (p.type == 'cooking') {
                context.push(RouteNames.cooking, extra: p.recipe);
              } else {
                context.push(RouteNames.recipeDetailPath(p.recipe.id));
              }
            },
            trailing: _PlanMenuButton(p: p),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
    ];
  }
}

class _PlanMenuButton extends ConsumerWidget {
  const _PlanMenuButton({required this.p});
  final PlannedRecipe p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final social = ref.read(socialActionsProvider.notifier);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return PopupMenuButton<String>(
      icon: Icon(
        CupertinoIcons.ellipsis_vertical,
        color: theme.colorScheme.onSurfaceVariant,
        size: 20,
      ),
      onSelected: (value) {
        if (value == 'remove') {
          social.togglePlan(p.recipe.id, true);
        } else {
          social.togglePlan(p.recipe.id, false, type: value);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'cooking', child: Text(t.activeCooking)),
        PopupMenuItem(value: 'asap', child: Text(t.cookAsap)),
        PopupMenuItem(value: 'planned', child: Text(t.planned)),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'remove',
          child: Text(t.remove, style: const TextStyle(color: AppColors.error)),
        ),
      ],
    );
  }
}

class _HistoryList extends ConsumerWidget {
  const _HistoryList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shoppingAsync = ref.watch(shoppingHistoryProvider);
    final cookingAsync = ref.watch(cookingHistoryProvider);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return shoppingAsync.when(
      data: (shopping) => cookingAsync.when(
        data: (cooking) {
          if (shopping.isEmpty && cooking.isEmpty) {
            return AppEmptyState(
              icon: CupertinoIcons.time,
              title: t.noHistoryYet,
              message: t.noHistoryYetMessage,
              isFullPage: true,
            );
          }

          final allHistory = [
            ...shopping.map(
              (item) => {
                'item': item,
                'type': 'shopping',
                'date': (item['completedAt'] is Timestamp)
                    ? (item['completedAt'] as Timestamp).toDate()
                    : DateTime.now(),
              },
            ),
            ...cooking.map(
              (item) => {
                'item': item,
                'type': 'cooking',
                'date': (item['completedAt'] is Timestamp)
                    ? (item['completedAt'] as Timestamp).toDate()
                    : DateTime.now(),
              },
            ),
          ];
          allHistory.sort(
            (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime),
          );

          final groupedHistory = <String, List<Map<String, dynamic>>>{};
          for (final entry in allHistory) {
            final label = _getDateLabel(entry['date'] as DateTime, t);
            groupedHistory.putIfAbsent(label, () => []).add(entry);
          }

          final sections = [t.today, t.yesterday, t.lastWeek, t.longTimeAgo];

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              for (final section in sections)
                if (groupedHistory.containsKey(section)) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(
                      section,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  ...groupedHistory[section]!.map((entry) {
                    final type = entry['type'] as String;
                    final item = entry['item'] as Map<String, dynamic>;
                    if (type == 'shopping') {
                      return _ShoppingHistoryCard(item: item);
                    } else {
                      return _CookingHistoryCard(item: item);
                    }
                  }),
                  const SizedBox(height: AppSpacing.md),
                ],
            ],
          );
        },
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
      ),
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }

  String _getDateLabel(DateTime date, AppLocalizations t) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final lastWeek = today.subtract(const Duration(days: 7));

    final compareDate = DateTime(date.year, date.month, date.day);

    if (compareDate == today) return t.today;
    if (compareDate == yesterday) return t.yesterday;
    if (compareDate.isAfter(lastWeek)) return t.lastWeek;
    return t.longTimeAgo;
  }
}

class _ShoppingHistoryCard extends ConsumerWidget {
  const _ShoppingHistoryCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = (item['items'] as List?) ?? [];
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    double total = 0;
    String currency = 'IDR';
    for (final shopItem in items) {
      if (shopItem is Map) {
        total += (shopItem['price'] as num?)?.toDouble() ?? 0.0;
        currency = shopItem['currency']?.toString() ?? currency;
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ExpansionTile(
        leading: const Icon(CupertinoIcons.cart),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t.shoppingHistory),
            if (total > 0)
              Text(
                NumberFormat.currency(
                  symbol: currency,
                  decimalDigits: 0,
                ).format(total),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        subtitle: Text(_formatDate(item['completedAt'])),
        trailing: IconButton(
          icon: const Icon(CupertinoIcons.refresh_thick),
          onPressed: () => _redoList(context, ref, items),
        ),
        children: [
          for (final shopItem in items)
            ListTile(
              dense: true,
              title: Text(shopItem['name'] ?? ''),
              trailing: Text(shopItem['quantity'] ?? ''),
            ),
        ],
      ),
    );
  }

  Future<void> _redoList(
    BuildContext context,
    WidgetRef ref,
    List items,
  ) async {
    final controller = ref.read(shoppingListControllerProvider);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context)!;

    try {
      for (final item in items) {
        await controller.addItem(
          name: item['name'] ?? '',
          quantity: item['quantity'] ?? '',
        );
      }
      messenger.showSnackBar(
        SnackBar(content: Text(t.shoppingRecipeIngredientsAdded(items.length))),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(t.errorSomethingWentWrong)),
      );
    }
  }

  String _formatDate(dynamic dt) {
    if (dt is Timestamp) {
      final d = dt.toDate();
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} • $h:$m';
    }
    return '';
  }
}

class _CookingHistoryCard extends ConsumerWidget {
  const _CookingHistoryCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final title = item['recipeTitle'] ?? t.recipe;
    final recipeId = item['recipeId'];

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(CupertinoIcons.flame),
            title: Text('${t.cookingHistory}: $title'),
            subtitle: Text(_formatDate(item['completedAt'])),
            trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
            onTap: () {
              if (recipeId != null) {
                context.push(RouteNames.recipeDetailPath(recipeId));
              }
            },
          ),
          if (recipeId != null) _LatestNoteView(recipeId: recipeId),
        ],
      ),
    );
  }

  String _formatDate(dynamic dt) {
    if (dt is Timestamp) {
      final d = dt.toDate();
      final h = d.hour.toString().padLeft(2, '0');
      final m = d.minute.toString().padLeft(2, '0');
      return '${d.day}/${d.month}/${d.year} • $h:$m';
    }
    return '';
  }
}

class _LatestNoteView extends ConsumerWidget {
  const _LatestNoteView({required this.recipeId});
  final String recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('recipe_ratings')
          .where('recipeId', isEqualTo: recipeId)
          .where('userId', isEqualTo: user.id)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();

        final notes = docs.first.data()['notes'] as String?;
        if (notes == null || notes.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl + 32,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.3,
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  CupertinoIcons.pencil_outline,
                  size: 12,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
