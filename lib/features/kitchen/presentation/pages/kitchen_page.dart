import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../nutrition/presentation/widgets/open_food_facts_search_sheet.dart';
import '../../../pantry/presentation/pages/pantry_page.dart';
import '../../../pantry/presentation/widgets/pantry_list_content.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../shopping/presentation/widgets/shopping_list_tab_content.dart';

bool kitchenUsesSplitWorkspaceForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

class KitchenPage extends ConsumerStatefulWidget {
  const KitchenPage({super.key});

  @override
  ConsumerState<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends ConsumerState<KitchenPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _scrollController = ScrollController();
  bool _isProcessingReceipt = false;
  String? _receiptStageMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.mounted) return;
      final uri = GoRouterState.of(context).uri;
      final tab = uri.queryParameters['tab'];
      if (tab == 'shopping') {
        _tabController.animateTo(1);
      } else if (tab == 'pantry') {
        _tabController.animateTo(0);
      }
    });
  }

  @override
  void didUpdateWidget(KitchenPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tab = GoRouterState.of(context).uri.queryParameters['tab'];
    if (tab == 'shopping') {
      _tabController.animateTo(1);
    } else if (tab == 'pantry') {
      _tabController.animateTo(0);
    }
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

  Future<void> _scanReceipt(BuildContext context, WidgetRef ref) async {
    if (_isProcessingReceipt) return;

    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context)!;
    final shoppingController = ref.read(shoppingListControllerProvider);
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.scanReceipt,
      cost: AiCreditPolicy.costFor(AiCreditAction.receiptOcr),
    );
    if (!confirmed || !mounted) return;

    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera);
    if (image == null) return;

    if (!mounted) return;
    setState(() {
      _isProcessingReceipt = true;
      _receiptStageMessage = t.receiptStageOptimizing;
    });

    void showStage(ReceiptProcessingStage stage) {
      if (!mounted || !context.mounted) return;
      final message = _receiptStageLabel(t, stage);
      setState(() => _receiptStageMessage = message);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1200),
        ),
      );
    }

    try {
      final bytes = await image.readAsBytes();
      final receiptBatch = await shoppingController.prepareReceiptImage(
        bytes,
        onStage: showStage,
      );
      if (!context.mounted) return;
      if (receiptBatch == null || receiptBatch.drafts.isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.receiptNoItemsFound),
            backgroundColor: Colors.deepOrange,
          ),
        );
        return;
      }

      final reviewedItems = await VoiceItemBatchReviewSheet.show(
        context: context,
        title: t.scanReceipt,
        items: receiptBatch.toReviewItems(),
      );
      if (!mounted) {
        await shoppingController.refundReceiptBatch(receiptBatch);
        return;
      }
      if (reviewedItems == null) {
        await shoppingController.refundReceiptBatch(receiptBatch);
        return;
      }

      showStage(ReceiptProcessingStage.adding);
      final addedCount = await shoppingController.commitReviewedReceiptBatch(
        receiptBatch,
        reviewedItems,
      );
      if (addedCount > 0) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.receiptItemsAdded(addedCount))),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.receiptNoItemsFound),
            backgroundColor: Colors.deepOrange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final message = e is AiCreditException
          ? _aiCreditMessage(t, e.reason)
          : t.receiptProcessingError(e.toString());
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingReceipt = false;
          _receiptStageMessage = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final useSplitWorkspace = kitchenUsesSplitWorkspaceForWidth(width);

    if (useSplitWorkspace) {
      return Scaffold(
        appBar: AppBar(
          title: Text(t.kitchen),
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: Colors.transparent,
          actions: _kitchenActions(context, t, showAllActions: true),
        ),
        body: SafeArea(
          top: false,
          child: _KitchenSplitWorkspace(
            sidePadding: SleraBreakpoints.contentSidePaddingForWidth(width),
          ),
        ),
      );
    }

    return Scaffold(
      body: NestedScrollView(
        controller: _scrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            title: Text(t.kitchen),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: Colors.transparent,
            actions: _kitchenActions(context, t),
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
            PantryListContent(topSpacerHeight: 0, showInlineActions: false),
            ShoppingListTabContent(),
          ],
        ),
      ),
    );
  }

  List<Widget> _kitchenActions(
    BuildContext context,
    AppLocalizations t, {
    bool showAllActions = false,
  }) {
    final showPantryActions = showAllActions || _tabController.index == 0;
    final showShoppingActions = showAllActions || _tabController.index == 1;

    return [
      IconButton(
        tooltip: t.openFoodFactsSearch,
        icon: const Icon(CupertinoIcons.search),
        onPressed: () => OpenFoodFactsSearchSheet.show(context),
      ),
      if (showPantryActions) ...[
        IconButton(
          tooltip: t.scanBarcode,
          icon: const Icon(CupertinoIcons.barcode_viewfinder),
          onPressed: () => (const PantryPage()).openScanner(context, ref),
        ),
        IconButton(
          tooltip: t.pantryAddSheetTitle,
          icon: const Icon(CupertinoIcons.add_circled),
          onPressed: () => PantryListContent.showAddSheet(context, ref),
        ),
      ],
      if (showAllActions && showShoppingActions)
        const SizedBox(width: AppSpacing.sm),
      if (showShoppingActions) ...[
        IconButton(
          tooltip: _receiptStageMessage ?? t.scanReceipt,
          icon: _isProcessingReceipt
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CupertinoActivityIndicator(),
                )
              : const Icon(CupertinoIcons.doc_text_viewfinder),
          onPressed: () => _scanReceipt(context, ref),
        ),
        IconButton(
          tooltip: t.shoppingAddItem,
          icon: const Icon(CupertinoIcons.cart_badge_plus),
          onPressed: () => ShoppingListTabContent.showAddSheet(context, ref),
        ),
      ],
    ];
  }
}

String _receiptStageLabel(AppLocalizations t, ReceiptProcessingStage stage) {
  return switch (stage) {
    ReceiptProcessingStage.optimizing => t.receiptStageOptimizing,
    ReceiptProcessingStage.charging => t.receiptStageCharging,
    ReceiptProcessingStage.reading => t.receiptStageReading,
    ReceiptProcessingStage.reviewing => t.receiptStageReviewing,
    ReceiptProcessingStage.adding => t.receiptStageAdding,
  };
}

class _KitchenSplitWorkspace extends StatelessWidget {
  const _KitchenSplitWorkspace({required this.sidePadding});

  final double sidePadding;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.45);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        sidePadding,
        AppSpacing.md,
        sidePadding,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _KitchenWorkspacePane(
              title: t.pantry,
              child: const PantryListContent(
                topSpacerHeight: 0,
                showInlineActions: false,
                primary: false,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: VerticalDivider(width: 1, color: dividerColor),
          ),
          Expanded(
            child: _KitchenWorkspacePane(
              title: t.shopping,
              child: const ShoppingListTabContent(primary: false),
            ),
          ),
        ],
      ),
    );
  }
}

class _KitchenWorkspacePane extends StatelessWidget {
  const _KitchenWorkspacePane({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Expanded(child: ClipRect(child: child)),
      ],
    );
  }
}

String _aiCreditMessage(AppLocalizations t, AiCreditDenialReason reason) {
  return switch (reason) {
    AiCreditDenialReason.dailyGuardrail => t.aiCreditsDailyGuardrail,
    AiCreditDenialReason.unauthenticated => t.notAuthenticated,
    AiCreditDenialReason.unavailable => t.aiCreditsUnavailable,
    _ => t.aiCreditsInsufficient,
  };
}
