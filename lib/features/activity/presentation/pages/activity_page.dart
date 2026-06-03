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
import '../../../../shared/utils/culinary_quantity_formatter.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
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
              _MonthlyActivityStats(shopping: shopping, cooking: cooking),
              const SizedBox(height: AppSpacing.md),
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

class _MonthlyActivityStats extends ConsumerWidget {
  const _MonthlyActivityStats({required this.shopping, required this.cooking});

  final List<Map<String, dynamic>> shopping;
  final List<Map<String, dynamic>> cooking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final stats = _MonthlyActivityStatsData.fromHistory(
      shopping: shopping,
      cooking: cooking,
      fallbackCurrency: personalization.currency,
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.chart_bar,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                t.activityStatsThisMonth,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _ActivityStatPill(
                icon: CupertinoIcons.cart,
                label: t.activityStatsShoppingSpend,
                value: _formatHistoryCost(stats.shoppingSpend, stats.currency),
              ),
              _ActivityStatPill(
                icon: CupertinoIcons.flame,
                label: t.activityStatsCookingCost,
                value: _formatHistoryCost(stats.cookingCost, stats.currency),
              ),
              _ActivityStatPill(
                icon: CupertinoIcons.check_mark_circled,
                label: t.activityStatsCooked,
                value: t.activityStatsCookedCount(stats.cookingCount),
              ),
              _ActivityStatPill(
                icon: CupertinoIcons.person_2,
                label: t.activityStatsAverageServing,
                value: stats.averageCostPerServing > 0
                    ? _formatHistoryCost(
                        stats.averageCostPerServing,
                        stats.currency,
                      )
                    : t.activityStatsNoPriceData,
              ),
            ],
          ),
          if (stats.missingPriceCount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.activityStatsMissingPrices(stats.missingPriceCount),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivityStatPill extends StatelessWidget {
  const _ActivityStatPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      constraints: const BoxConstraints(minWidth: 148),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyActivityStatsData {
  const _MonthlyActivityStatsData({
    required this.shoppingSpend,
    required this.cookingCost,
    required this.cookingCount,
    required this.averageCostPerServing,
    required this.missingPriceCount,
    required this.currency,
  });

  factory _MonthlyActivityStatsData.fromHistory({
    required List<Map<String, dynamic>> shopping,
    required List<Map<String, dynamic>> cooking,
    required String fallbackCurrency,
  }) {
    final now = DateTime.now();
    var shoppingSpend = 0.0;
    var cookingCost = 0.0;
    var cookingCount = 0;
    var servingTotal = 0.0;
    var missingPriceCount = 0;
    var currency = fallbackCurrency.isEmpty ? 'IDR' : fallbackCurrency;

    for (final item in shopping) {
      if (!_isSameMonth(_historyDate(item['completedAt']), now)) continue;
      final total = _shoppingHistoryTotal(item);
      if (total > 0) {
        shoppingSpend += total;
        currency = item['costCurrency']?.toString() ?? currency;
      }
    }

    for (final item in cooking) {
      if (!_isSameMonth(_historyDate(item['completedAt']), now)) continue;
      cookingCount++;
      final total = (item['costTotal'] as num?)?.toDouble() ?? 0.0;
      final servings = (item['costServings'] as num?)?.toDouble() ?? 0.0;
      if (total > 0) {
        cookingCost += total;
        currency = item['costCurrency']?.toString() ?? currency;
      }
      if (servings > 0 && total > 0) {
        servingTotal += servings;
      }
      missingPriceCount +=
          (item['costMissingPriceCount'] as num?)?.toInt() ?? 0;
    }

    return _MonthlyActivityStatsData(
      shoppingSpend: shoppingSpend,
      cookingCost: cookingCost,
      cookingCount: cookingCount,
      averageCostPerServing: servingTotal > 0 ? cookingCost / servingTotal : 0,
      missingPriceCount: missingPriceCount,
      currency: currency,
    );
  }

  final double shoppingSpend;
  final double cookingCost;
  final int cookingCount;
  final double averageCostPerServing;
  final int missingPriceCount;
  final String currency;
}

DateTime? _historyDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

bool _isSameMonth(DateTime? value, DateTime now) {
  if (value == null) return false;
  return value.year == now.year && value.month == now.month;
}

double _shoppingHistoryTotal(Map<String, dynamic> item) {
  final snapshotTotal = (item['costTotal'] as num?)?.toDouble();
  if (snapshotTotal != null) return snapshotTotal;

  final items = item['items'];
  if (items is! List) return 0.0;
  var total = 0.0;
  for (final shopItem in items) {
    if (shopItem is Map) {
      total += (shopItem['price'] as num?)?.toDouble() ?? 0.0;
    }
  }
  return total;
}

class _ShoppingHistoryCard extends ConsumerWidget {
  const _ShoppingHistoryCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = (item['items'] as List?) ?? [];
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();

    final snapshotTotal = (item['costTotal'] as num?)?.toDouble();
    var total = snapshotTotal ?? 0.0;
    var currency = item['costCurrency']?.toString() ?? 'IDR';
    if (snapshotTotal == null) {
      for (final shopItem in items) {
        if (shopItem is Map) {
          total += (shopItem['price'] as num?)?.toDouble() ?? 0.0;
          currency = shopItem['currency']?.toString() ?? currency;
        }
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
            if (shopItem is Map)
              ListTile(
                dense: true,
                title: Text(shopItem['name']?.toString() ?? ''),
                trailing: Text(
                  _formatStoredQuantity(
                    shopItem['quantity']?.toString() ?? '',
                    personalization,
                  ),
                ),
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
    final deductions = (item['pantryDeductions'] as List?) ?? [];
    final costTotal = (item['costTotal'] as num?)?.toDouble() ?? 0.0;
    final costCurrency = item['costCurrency']?.toString() ?? 'IDR';
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(CupertinoIcons.flame),
            title: Text('${t.cookingHistory}: $title'),
            subtitle: Text(_formatDate(item['completedAt'])),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (costTotal > 0) ...[
                  Text(
                    _formatHistoryCost(costTotal, costCurrency),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                const Icon(CupertinoIcons.chevron_right, size: 16),
              ],
            ),
            onTap: () {
              if (recipeId != null) {
                context.push(RouteNames.recipeDetailPath(recipeId));
              }
            },
          ),
          if (deductions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl + 32,
                0,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                children: [
                  for (final deduction in deductions.take(4))
                    if (deduction is Map)
                      _HistoryQuantityRow(
                        name: deduction['displayName']?.toString() ?? '',
                        quantity: _formatHistoryAmount(
                          deduction['amount'],
                          deduction['unit']?.toString() ?? '',
                          personalization,
                        ),
                      ),
                ],
              ),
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

String _formatHistoryCost(double total, String currency) {
  return NumberFormat.currency(
    symbol: currency,
    decimalDigits: 0,
  ).format(total);
}

class _HistoryQuantityRow extends StatelessWidget {
  const _HistoryQuantityRow({required this.name, required this.quantity});

  final String name;
  final String quantity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (name.isEmpty && quantity.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
          if (quantity.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              quantity,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatStoredQuantity(
  String quantity,
  UserPersonalization personalization,
) {
  if (quantity.trim().isEmpty) return '';
  final formatted = CulinaryQuantityFormatter.displayStoredQuantity(
    quantity: quantity,
    isMetric: personalization.isMetric,
    region: personalization.region,
    style: personalization.quantityDisplayStyle,
  );
  return formatted.isEmpty ? quantity : formatted;
}

String _formatHistoryAmount(
  Object? amount,
  String unit,
  UserPersonalization personalization,
) {
  final value = amount is num
      ? amount.toDouble()
      : double.tryParse(amount?.toString() ?? '') ?? 0;
  final formatted = CulinaryQuantityFormatter.displayAmount(
    quantity: value,
    unit: unit,
    isMetric: personalization.isMetric,
    region: personalization.region,
    style: personalization.quantityDisplayStyle,
  );
  if (formatted.isNotEmpty) return formatted;
  return value > 0 ? '$value $unit'.trim() : '';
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
