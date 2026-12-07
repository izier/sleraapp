import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../profile/presentation/providers/household_provider.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/tabs/sliver_tab_bar_delegate.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../nutrition/presentation/widgets/open_food_facts_search_sheet.dart';
import '../../../pantry/presentation/pages/pantry_page.dart';
import '../../../pantry/presentation/widgets/pantry_chef_sheet.dart';
import '../../../pantry/presentation/widgets/pantry_list_content.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../../shopping/presentation/widgets/shopping_list_tab_content.dart';
import '../utils/kitchen_voice_add_helper.dart';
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
  String? _lastSyncedTabParam;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncTabFromRoute();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTabFromRoute();
  }

  @override
  void didUpdateWidget(KitchenPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTabFromRoute();
  }

  void _syncTabFromRoute() {
    if (!mounted || !context.mounted) return;
    final String? tab;
    try {
      tab = GoRouterState.of(context).uri.queryParameters['tab'];
    } catch (_) {
      return;
    }
    if (tab == _lastSyncedTabParam) return;
    _lastSyncedTabParam = tab;
    if (tab == 'shopping' && _tabController.index != 1) {
      _tabController.animateTo(1);
    } else if (tab == 'pantry' && _tabController.index != 0) {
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
    return requireSignedInUser(context, ref);
  }

  Future<void> _scanReceipt(BuildContext context, WidgetRef ref) async {
    if (!_requireSignedInUser(context)) return;
    if (_isProcessingReceipt) return;
    if (!FeatureGate.checkOrPrompt(context, ref, AppFeature.aiReceiptOcr)) {
      return;
    }

    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final selectedSource = await AppBottomSheet.show<ImageSource>(
      context: context,
      title: t.receiptSourceSheetTitle,
      scrollable: false,
      child: Builder(
        builder: (sheetContext) => SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.camera,
              leadingTone: ext.primaryText,
              title: t.receiptSourceCameraTitle,
              subtitle: t.receiptSourceCameraSubtitle,
              showChevron: true,
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            SleraListTile(
              leadingIcon: AppIcons.gallery,
              leadingTone: ext.primaryText,
              title: t.receiptSourceGalleryTitle,
              subtitle: t.receiptSourceGallerySubtitle,
              showChevron: true,
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (selectedSource == null || !mounted) return;

    final picker = ImagePicker();
    final image = await picker.pickImage(source: selectedSource);
    if (image == null || !context.mounted) return;

    final shoppingController = ref.read(shoppingListControllerProvider);
    final creditSnapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.scanReceipt,
      cost: AiCreditPolicy.costFor(AiCreditAction.receiptOcr),
      currentTier: creditSnapshot?.tier,
      remainingSparks: creditSnapshot?.totalAvailableCredits,
    );
    if (!confirmed || !context.mounted) return;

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
    final authState = ref.watch(authStateProvider);
    if (authState.value == null) {
      if (authState.isLoading) {
        return const Scaffold(body: AppleLoadingView());
      }
      final ext = AppThemeExtension.of(context);
      final width = MediaQuery.sizeOf(context).width;
      final isDesktop = SleraBreakpoints.isDesktop(width);
      final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
        width,
        compactPadding: AppSpacing.screenPadding,
      );
      return Scaffold(
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            if (isDesktop)
              SliverAppBar(
                pinned: true,
                automaticallyImplyLeading: false,
                title: Text(t.kitchen),
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: AppColors.transparent,
                scrolledUnderElevation: 0,
              )
            else
              SliverAppBar.large(
                leadingWidth: SleraBackButton.appBarLeadingWidth,
                title: Text(t.kitchen),
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: AppColors.transparent,
                scrolledUnderElevation: 0,
              ),
            SliverToBoxAdapter(
              child: AdaptiveContentWidth(
                maxWidth: isDesktop ? SleraBreakpoints.searchBarMaxWidth : null,
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  isDesktop ? AppSpacing.lg : AppSpacing.sm,
                  sidePadding,
                  isDesktop ? AppSpacing.xxl : FloatingNavBar.totalHeight(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SleraCard.tonal(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppIcon(
                            AppIcons.kitchen,
                            selected: true,
                            size: AppIconSize.feature,
                            color: ext.primaryText,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            t.guestKitchenHeroTitle,
                            style: AppTypography.title3Emphasized.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            t.guestKitchenDescription,
                            style: AppTypography.subheadline.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              SleraBadge(
                                label: t.pantry,
                                tone: SleraBadgeTone.primary,
                                icon: AppIcons.pantry,
                                compact: true,
                              ),
                              SleraBadge(
                                label: t.shopping,
                                tone: SleraBadgeTone.success,
                                icon: AppIcons.shopping,
                                compact: true,
                              ),
                              SleraBadge(
                                label: t.scanReceipt,
                                tone: SleraBadgeTone.info,
                                icon: AppIcons.camera,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SleraButton.filled(
                            label: t.guestSignInAction,
                            width: isDesktop ? null : double.infinity,
                            onPressed: () => context.push(RouteNames.auth),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SleraGroupedSection(
                      children: [
                        SleraListTile(
                          leadingIcon: AppIcons.pantry,
                          leadingTone: ext.primaryText,
                          title: t.guestKitchenFeaturePantryTitle,
                          subtitle: t.guestKitchenFeaturePantryDesc,
                        ),
                        SleraListTile(
                          leadingIcon: AppIcons.shopping,
                          leadingTone: ext.successText,
                          title: t.guestKitchenFeatureShoppingTitle,
                          subtitle: t.guestKitchenFeatureShoppingDesc,
                        ),
                        SleraListTile(
                          leadingIcon: AppIcons.camera,
                          leadingTone: ext.infoText,
                          title: t.guestKitchenFeatureReceiptTitle,
                          subtitle: t.guestKitchenFeatureReceiptDesc,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final useSplitWorkspace = kitchenUsesSplitWorkspaceForWidth(width);
    final householdKey = ref.watch(currentUserHouseholdKeyProvider);
    final householdId = householdKey == null
        ? null
        : (householdKey.currentHouseholdId ?? 'private_${householdKey.userId}');

    final titleWidget = householdId != null
        ? _KitchenHouseholdBadge(
            householdId: householdId,
            onTap: () => KitchenSwitcherSheet.show(context),
          )
        : Text(t.kitchen);

    if (useSplitWorkspace) {
      final canPop = Navigator.of(context).canPop();
      return Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: canPop,
          leadingWidth: canPop ? SleraBackButton.appBarLeadingWidth : null,
          title: titleWidget,
          backgroundColor: theme.scaffoldBackgroundColor,
          surfaceTintColor: AppColors.transparent,
          scrolledUnderElevation: 0,
          actionsPadding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
          actions: _kitchenDesktopActions(context, t),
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
            leadingWidth: SleraBackButton.appBarLeadingWidth,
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
          case KitchenActionType.textBatchAdd:
            _startTextBatchAdd(context);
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
    final isShopping = _tabController.index == 1;
    await runKitchenVoiceAddFlow(
      context,
      ref,
      isShopping: isShopping,
      onViewList: () => _tabController.animateTo(isShopping ? 1 : 0),
    );
  }

  Future<void> _startTextBatchAdd(BuildContext context) async {
    if (!_requireSignedInUser(context)) return;
    final isShopping = _tabController.index == 1;
    await runKitchenTextBatchAddFlow(
      context,
      ref,
      isShopping: isShopping,
      onViewList: () => _tabController.animateTo(isShopping ? 1 : 0),
    );
  }

  List<Widget> _kitchenDesktopActions(
    BuildContext context,
    AppLocalizations t,
  ) {
    return [
      Tooltip(
        message: t.openFoodFactsSearch,
        child: SleraButton.tonal(
          size: SleraButtonSize.small,
          icon: const AppIcon(AppIcons.search, size: AppIconSize.inline),
          label: t.kitchenSearchShort,
          onPressed: () => OpenFoodFactsSearchSheet.show(context),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      if (_isProcessingReceipt)
        Tooltip(
          message: _receiptStageMessage ?? t.receiptStageOptimizing,
          child: SleraButton.tonal(
            size: SleraButtonSize.small,
            isLoading: true,
            label: t.kitchenAddShort,
            onPressed: null,
          ),
        )
      else
        Tooltip(
          message: t.kitchenActionHubTitle,
          child: SleraButton.tonal(
            size: SleraButtonSize.small,
            icon: const AppIcon(AppIcons.addCircle, size: AppIconSize.inline),
            label: t.kitchenAddShort,
            onPressed: () => _showActionHub(context),
          ),
        ),
      const SizedBox(width: AppSpacing.sm),
      Tooltip(
        message: t.cookWithAiChefTooltip,
        child: SleraButton.tonal(
          size: SleraButtonSize.small,
          icon: const AppIcon(AppIcons.aiSparkles, size: AppIconSize.inline),
          label: t.kitchenAiChefShort,
          onPressed: () => PantryChefSheet.show(context),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Tooltip(
        message: t.kitchenToolsTitle,
        child: SleraButton.tonal(
          size: SleraButtonSize.small,
          icon: const AppIcon(AppIcons.more, size: AppIconSize.inline),
          label: t.kitchenToolsShort,
          onPressed: () => KitchenToolsSheet.show(context),
        ),
      ),
    ];
  }

  List<Widget> _kitchenActions(
    BuildContext context,
    AppLocalizations t,
  ) {
    final isMini = SleraBreakpoints.of(context).isMini;
    final buttonSize = isMini
        ? SleraIconButtonSize.small
        : SleraIconButtonSize.medium;
    final gap = isMini ? AppSpacing.xs : AppSpacing.sm;
    final loaderDim = buttonSize.dimension;

    return [
      SleraIconButton.tonal(
        size: buttonSize,
        tooltip: t.openFoodFactsSearch,
        appIcon: AppIcons.search,
        onPressed: () => OpenFoodFactsSearchSheet.show(context),
      ),
      SizedBox(width: gap),
      if (_isProcessingReceipt)
        SizedBox(
          width: loaderDim,
          height: loaderDim,
          child: Center(
            child: Tooltip(
              message: _receiptStageMessage ?? t.receiptStageOptimizing,
              child: const AppleLoadingIndicator.small(),
            ),
          ),
        )
      else
        SleraIconButton.tonal(
          size: buttonSize,
          tooltip: t.kitchenActionHubTitle,
          appIcon: AppIcons.addCircle,
          onPressed: () => _showActionHub(context),
        ),
      SizedBox(width: gap),
      SleraIconButton.tonal(
        size: buttonSize,
        tooltip: t.cookWithAiChefTooltip,
        appIcon: AppIcons.aiSparkles,
        onPressed: () => PantryChefSheet.show(context),
      ),
      SizedBox(width: gap),
      SleraIconButton.tonal(
        size: buttonSize,
        tooltip: t.kitchenToolsTitle,
        appIcon: AppIcons.more,
        onPressed: () => KitchenToolsSheet.show(context),
      ),
      if (isMini) const SizedBox(width: AppSpacing.xs),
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
    final invites =
        ref.watch(pendingHouseholdInvitationsProvider).value ?? const [];

    return AdaptiveContentWidth(
      maxWidth: SleraBreakpoints.workspaceMaxWidth,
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
                    iconPair: AppIcons.pantry,
                    child: const PantryListContent(
                      topSpacerHeight: 0,
                      showInlineActions: false,
                      primary: false,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: _KitchenWorkspacePane(
                    title: t.shopping,
                    iconPair: AppIcons.shopping,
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
  const _KitchenWorkspacePane({
    required this.title,
    required this.iconPair,
    required this.child,
  });

  final String title;
  final AppIconPair iconPair;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 4,
            ),
            child: Row(
              children: [
                AppIcon(
                  iconPair,
                  selected: true,
                  size: AppIconSize.control,
                  color: ext.primaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title3Emphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 0.5, color: ext.borderHairline),
          Expanded(child: ClipRect(child: child)),
        ],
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

class _KitchenHouseholdBadge extends ConsumerWidget {
  const _KitchenHouseholdBadge({
    required this.householdId,
    required this.onTap,
  });

  final String? householdId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (householdId == null) return const SizedBox.shrink();

    final appTheme = AppThemeExtension.of(context);
    final householdSummary = ref.watch(
      userHouseholdsProvider.select((asyncHouseholds) {
        final list = asyncHouseholds.asData?.value;
        if (list == null) return null;
        for (final h in list) {
          if (h.id == householdId) {
            return (name: h.name, memberCount: h.memberIds.length);
          }
        }
        return null;
      }),
    );

    final name = householdSummary?.name ?? 'My Kitchen';
    final memberCount = householdSummary?.memberCount ?? 1;

    final isMini = SleraBreakpoints.of(context).isMini;
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMini ? AppSpacing.sm : AppSpacing.sm + 4,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: appTheme.surfaceAltColor,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: appTheme.borderHairline,
            ),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isMini ? 132 : 240),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppIcon(
                  memberCount > 1 ? AppIcons.people : AppIcons.home,
                  selected: true,
                  size: AppIconSize.inline - 2,
                  color: appTheme.primaryText,
                ),
                const SizedBox(width: AppSpacing.xs6),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: appTheme.textPrimary,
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
      child: AdaptiveContentWidth(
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
