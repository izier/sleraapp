import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../pantry/presentation/widgets/pantry_list_content.dart';
import '../../../shopping/presentation/widgets/shopping_list_tab_content.dart';

class KitchenPage extends ConsumerStatefulWidget {
  const KitchenPage({super.key});

  @override
  ConsumerState<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends ConsumerState<KitchenPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChanged);
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChanged);
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleTabChanged() {
    if (!_tabController.indexIsChanging) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      body: NestedScrollView(
        controller: _scrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            title: Text(t.kitchen),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            actions: [
              IconButton(
                tooltip: _tabController.index == 0
                    ? t.pantryAddSheetTitle
                    : t.shoppingAddItem,
                icon: Icon(
                  _tabController.index == 0
                      ? Icons.inventory_2_outlined
                      : Icons.add_shopping_cart,
                ),
                onPressed: () {
                  if (_tabController.index == 0) {
                    PantryListContent.showAddSheet(context, ref);
                  } else {
                    ShoppingListTabContent.showAddSheet(context, ref);
                  }
                },
              ),
            ],
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: SliverTabBarDelegate(
              tabController: _tabController,
              tabs: [
                Tab(text: t.pantry),
                Tab(text: t.shopping),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: const [
            PantryListContent(
              topSpacerHeight: 0,
              showInlineActions: false,
            ),
            ShoppingListTabContent(),
          ],
        ),
      ),
    );
  }
}
