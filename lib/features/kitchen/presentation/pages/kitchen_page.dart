import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_capture_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../nutrition/presentation/widgets/open_food_facts_search_sheet.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/presentation/pages/pantry_page.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../pantry/presentation/widgets/pantry_chef_sheet.dart';
import '../../../pantry/presentation/widgets/pantry_list_content.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../shopping/presentation/widgets/shopping_list_tab_content.dart';
import '../widgets/kitchen_action_hub_sheet.dart';
import '../widgets/kitchen_tools_sheet.dart';
import '../widgets/kitchen_switcher_sheet.dart';
import '../widgets/pending_household_invite_banner.dart';
import '../../../profile/presentation/providers/household_invitation_provider.dart';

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = GoRouterState.of(context).uri.queryParameters['tab'];
    if (tab == 'shopping' && _tabController.index != 1) {
      _tabController.animateTo(1);
    } else if (tab == 'pantry' && _tabController.index != 0) {
      _tabController.animateTo(0);
    }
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

  bool _requireSignedInUser(BuildContext context) {
    if (ref.read(authStateProvider).value != null) return true;
    final t = AppLocalizations.of(context)!;
    SleraToast.info(context, t.guestActionRequiresSignIn);
    context.push(RouteNames.auth);
    return false;
  }

  Future<void> _scanReceipt(BuildContext context, WidgetRef ref) async {
    if (!_requireSignedInUser(context)) return;
    if (_isProcessingReceipt) return;
    if (!FeatureGate.checkOrPrompt(context, ref, AppFeature.aiReceiptOcr)) {
      return;
    }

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
      SleraToast.loading(
        context,
        message,
        duration: const Duration(milliseconds: 1200),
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
        SleraToast.error(context, t.receiptNoItemsFound);
        return;
      }

      final reviewedItems = await VoiceItemBatchReviewSheet.show(
        context: context,
        title: t.scanReceipt,
        items: receiptBatch.toReviewItems(),
        storeName: receiptBatch.storeName,
        source: 'receipt',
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
      if (!context.mounted) return;
      if (addedCount > 0) {
        SleraToast.success(
          context,
          t.receiptItemsAdded(addedCount),
          actionLabel: t.tapToView,
          onAction: () => _tabController.animateTo(1),
        );
      } else {
        SleraToast.error(context, t.receiptNoItemsFound);
      }
    } catch (e) {
      if (!mounted || !context.mounted) return;
      final message = e is AiCreditException
          ? _aiCreditMessage(t, e.reason)
          : t.receiptProcessingError(e.toString());
      SleraToast.error(context, message);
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
    final user = ref.watch(authStateProvider).value;
    final householdId = user?.currentHouseholdId ??
        (user != null ? 'private_${user.id}' : null);

    final titleWidget = householdId != null
        ? _KitchenHouseholdBadge(
            householdId: householdId,
            onTap: () => KitchenSwitcherSheet.show(context),
          )
        : Text(t.kitchen);

    if (useSplitWorkspace) {
      return Scaffold(
        appBar: AppBar(
          title: titleWidget,
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: AppColors.transparent,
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
            title: titleWidget,
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: AppColors.transparent,
            actions: _kitchenActions(context, t),
          ),
          const _PendingHouseholdInviteSliver(),
          SliverPersistentHeader(
            pinned: true,
            delegate: SliverSleraTabBarDelegate(
              tabController: _tabController,
              items: [
                SleraTabItem(
                  value: 0,
                  label: t.pantry,
                  iconPair: AppIcons.pantry,
                ),
                SleraTabItem(
                  value: 1,
                  label: t.shopping,
                  iconPair: AppIcons.shopping,
                ),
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

  void _showActionHub(BuildContext context) {
    KitchenActionHubSheet.show(
      context: context,
      onActionSelected: (action) {
        switch (action) {
          case KitchenActionType.scanReceipt:
            _scanReceipt(context, ref);
            break;
          case KitchenActionType.scanBarcode:
            if (!_requireSignedInUser(context)) return;
            const PantryPage().openScanner(context, ref);
            break;
          case KitchenActionType.voiceAdd:
            _startVoiceAdd(context);
            break;
          case KitchenActionType.manualAdd:
            if (!context.mounted) return;
            if (!_requireSignedInUser(context)) return;
            if (_tabController.index == 1) {
              ShoppingListTabContent.showAddSheet(context, ref);
            } else {
              PantryListContent.showAddSheet(context, ref);
            }
            break;
        }
      },
    );
  }

  Future<void> _startVoiceAdd(BuildContext context) async {
    if (!_requireSignedInUser(context)) return;
    if (!FeatureGate.checkOrPrompt(context, ref, AppFeature.voiceItemCapture)) {
      return;
    }
    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);

    final transcript = await VoiceItemCaptureSheet.show(
      context: context,
      languageCode: locale.languageCode,
    );
    if (!mounted || transcript == null || transcript.trim().isEmpty) return;

    final parsedBatch = UnitConverter.parseSmartBatch(transcript);
    final itemsToReview = parsedBatch.isNotEmpty
        ? parsedBatch
        : [UnitConverter.parseSmart(transcript)];

    final isShopping = _tabController.index == 1;

    if (!context.mounted) return;
    final reviewedItems = await VoiceItemBatchReviewSheet.show(
      context: context,
      title: isShopping ? t.shoppingAddItem : t.pantryAddSheetTitle,
      items: [
        for (final parsed in itemsToReview)
          UnifiedItemData(
            name: parsed.name,
            quantity: parsed.quantity,
            unit: parsed.unit,
            status: parsed.unit.isNotEmpty ? 1.0 : 0.5,
            price: parsed.price,
            isRemove: parsed.isRemove,
          ),
      ],
      source: 'voice',
    );
    if (!mounted || reviewedItems == null || reviewedItems.isEmpty) return;

    if (isShopping) {
      final shoppingCtrl = ref.read(shoppingListControllerProvider);
      int added = 0;
      for (final item in reviewedItems) {
        if (item.name.trim().isEmpty) continue;
        await shoppingCtrl.addItem(
          name: item.name.toLowerCase(),
          quantity: item.unit.isNotEmpty
              ? '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity} ${item.unit}'
              : '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity}',
        );
        added++;
      }
      if (mounted && context.mounted && added > 0) {
        SleraToast.success(
          context,
          t.shoppingRecipeIngredientsAdded(added),
          actionLabel: t.tapToView,
          onAction: () => _tabController.animateTo(1),
        );
      }
    } else {
      final user = ref.read(authStateProvider).value;
      if (user == null) {
        if (context.mounted) {
          SleraToast.error(context, t.notAuthenticated);
        }
        return;
      }
      try {
        final householdId = await resolvePantryHouseholdId(user);
        final pantryRepo = ref.read(pantryRepositoryProvider);
        int added = 0;
        for (final item in reviewedItems) {
          if (item.name.trim().isEmpty) continue;
          await pantryRepo.appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: item.name.toLowerCase(),
              amount: item.quantity,
              unit: item.unit,
              confidence: ConfidenceLevel.high,
            ),
          );
          added++;
        }
        if (mounted && context.mounted && added > 0) {
          SleraToast.success(
            context,
            t.pantryItemAdded,
            actionLabel: t.tapToView,
            onAction: () => _tabController.animateTo(0),
          );
        }
      } catch (_) {
        if (mounted && context.mounted) {
          SleraToast.error(context, t.errorSomethingWentWrong);
        }
      }
    }
  }

  List<Widget> _kitchenActions(
    BuildContext context,
    AppLocalizations t, {
    bool showAllActions = false,
  }) {
    return [
      SleraIconButton.ghost(
        tooltip: t.openFoodFactsSearch,
        appIcon: AppIcons.search,
        onPressed: () => OpenFoodFactsSearchSheet.show(context),
      ),
      if (_isProcessingReceipt)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Tooltip(
            message: _receiptStageMessage ?? t.receiptStageOptimizing,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: AppleLoadingIndicator(size: 18),
            ),
          ),
        )
      else
        SleraIconButton.ghost(
          tooltip: t.kitchenActionHubTitle,
          appIcon: AppIcons.addCircle,
          onPressed: () => _showActionHub(context),
        ),
      SleraIconButton.ghost(
        tooltip: t.cookWithAiChefTooltip,
        appIcon: AppIcons.aiSparkles,
        onPressed: () => PantryChefSheet.show(context),
      ),
      SleraIconButton.ghost(
        tooltip: t.kitchenToolsTitle,
        appIcon: AppIcons.more,
        onPressed: () => KitchenToolsSheet.show(context),
      ),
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

class _KitchenSplitWorkspace extends ConsumerWidget {
  const _KitchenSplitWorkspace({required this.sidePadding});

  final double sidePadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final dividerColor = Theme.of(context).dividerColor.withValues(alpha: 0.45);
    final invites =
        ref.watch(pendingHouseholdInvitationsProvider).value ?? const [];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        sidePadding,
        AppSpacing.md,
        sidePadding,
        AppSpacing.md,
      ),
      child: Column(
        children: [
          if (invites.isNotEmpty) ...[
            for (final invite in invites)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: PendingHouseholdInviteBanner(invite: invite),
              ),
          ],
          Expanded(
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.md),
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

class _KitchenHouseholdBadge extends StatelessWidget {
  const _KitchenHouseholdBadge({
    required this.householdId,
    required this.onTap,
  });

  final String? householdId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (householdId == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('households')
          .doc(householdId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final name = data?['name']?.toString() ?? 'My Kitchen';
        final memberCount = (data?['memberIds'] as List?)?.length ?? 1;

        return Material(
          color: AppColors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 4,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: appTheme.surfaceAltColor,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.15),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(
                      memberCount > 1 ? AppIcons.people : AppIcons.home,
                      selected: true,
                      size: AppIconSize.inline - 2,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs6),
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xxs * 2),
                    AppIcon(
                      AppIcons.chevronDown,
                      size: AppIconSize.inline - 4,
                      color: appTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PendingHouseholdInviteSliver extends ConsumerWidget {
  const _PendingHouseholdInviteSliver();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites =
        ref.watch(pendingHouseholdInvitationsProvider).value ?? const [];
    if (invites.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    final width = MediaQuery.sizeOf(context).width;
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      width,
      compactPadding: AppSpacing.screenPadding,
    );

    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          sidePadding,
          0,
          sidePadding,
          AppSpacing.sm,
        ),
        child: Column(
          children: [
            for (final invite in invites)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: PendingHouseholdInviteBanner(invite: invite),
              ),
          ],
        ),
      ),
    );
  }
}
