import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../pantry/presentation/widgets/pantry_list_content.dart';
import '../../../shopping/presentation/widgets/shopping_list_tab_content.dart';
import '../../../pantry/presentation/pages/pantry_page.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';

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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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
    setState(() => _isProcessingReceipt = true);

    try {
      messenger.showSnackBar(SnackBar(content: Text(t.analyzingReceiptWithAi)));
      final bytes = await image.readAsBytes();
      final addedCount = await shoppingController.processReceiptImage(bytes);
      if (!mounted) return;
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
      if (mounted) setState(() => _isProcessingReceipt = false);
    }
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
              if (_tabController.index == 0) ...[
                IconButton(
                  tooltip: t.scanBarcode,
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: () =>
                      (const PantryPage()).openScanner(context, ref),
                ),
                IconButton(
                  tooltip: t.pantryAddSheetTitle,
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => PantryListContent.showAddSheet(context, ref),
                ),
              ] else ...[
                IconButton(
                  tooltip: t.scanReceipt,
                  icon: _isProcessingReceipt
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(CupertinoIcons.doc_text_viewfinder),
                  onPressed: () => _scanReceipt(context, ref),
                ),
                IconButton(
                  tooltip: t.shoppingAddItem,
                  icon: const Icon(Icons.add_shopping_cart),
                  onPressed: () =>
                      ShoppingListTabContent.showAddSheet(context, ref),
                ),
              ],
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
            PantryListContent(topSpacerHeight: 0, showInlineActions: false),
            ShoppingListTabContent(),
          ],
        ),
      ),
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
