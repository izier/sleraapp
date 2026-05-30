import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/inputs/amount_adjuster.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/widgets/rating_sheet.dart';
import '../providers/cooking_provider.dart';
import '../widgets/deduction_review_sheet.dart';
import '../widgets/timer_widget.dart';

class CookingPage extends ConsumerStatefulWidget {
  const CookingPage({super.key, required this.recipe});
  final Recipe recipe;

  @override
  ConsumerState<CookingPage> createState() => _CookingPageState();
}

class _CookingPageState extends ConsumerState<CookingPage>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  final _sheetController = DraggableScrollableController();
  late final AnimationController _alarmController;
  late final StateController<bool> _activeStateNotifier;
  late final StateController<bool> _pipVisibleNotifier;

  @override
  void initState() {
    super.initState();
    final cookingState = ref.read(cookingProvider);
    final session = cookingState.sessions[widget.recipe.id];
    _pageController = PageController(
      initialPage: session?.currentStepIndex ?? 0,
    );

    _activeStateNotifier = ref.read(isCookingPageActiveProvider.notifier);
    _pipVisibleNotifier = ref.read(cookingPipVisibleProvider.notifier);

    _alarmController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(cookingProvider.notifier).startCooking(widget.recipe);
        _activeStateNotifier.state = true;
        _pipVisibleNotifier.state = true;
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _sheetController.dispose();
    _alarmController.dispose();

    // Use pre-saved notifiers to update state in dispose
    _activeStateNotifier.state = false;

    super.dispose();
  }

  void _minimizeSheet() {
    if (!mounted) return;
    if (_sheetController.isAttached && _sheetController.size > 0.15) {
      _sheetController.animateTo(
        0.15,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _showCancelDialog(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.cancelCooking),
        content: Text(t.cancelCookingProgressLost),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.back),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(cookingProvider.notifier)
                  .cancelCooking(widget.recipe.id);
              Navigator.pop(context);
              context.pop();
            },
            child: Text(
              t.confirm,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cookingProvider);
    final session = state.sessions[widget.recipe.id];
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    if (session == null) {
      return const Scaffold(body: Center(child: AppleLoadingIndicator()));
    }

    final isAlarmActive = session.alarmActive;
    final steps = session.recipe.steps;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          ref.read(isCookingPageActiveProvider.notifier).state = false;
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: isAlarmActive ? theme.colorScheme.error : null,
          leading: IconButton(
            icon: const Icon(CupertinoIcons.back),
            color: isAlarmActive ? AppColors.textOnPrimary : null,
            onPressed: () => context.pop(),
          ),
          title: Text(
            session.recipe.title,
            style: TextStyle(
              color: isAlarmActive ? AppColors.textOnPrimary : null,
            ),
          ),
          actions: [
            if (isAlarmActive)
              IconButton(
                icon: const Icon(CupertinoIcons.bell_slash_fill),
                onPressed: () => ref
                    .read(cookingProvider.notifier)
                    .dismissAlarm(widget.recipe.id),
                color: AppColors.textOnPrimary,
                tooltip: t.dismissAlarm,
              ),
            IconButton(
              icon: const Icon(CupertinoIcons.clear),
              color: isAlarmActive ? AppColors.textOnPrimary : null,
              tooltip: t.cancel,
              onPressed: () => _showCancelDialog(context, ref),
            ),
          ],
        ),
        body: Stack(
          children: [
            if (isAlarmActive)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _alarmController,
                  builder: (context, child) => Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: theme.colorScheme.error.withValues(
                          alpha: _alarmController.value,
                        ),
                        width: 8,
                      ),
                    ),
                  ),
                ),
              ),
            GestureDetector(
              onTap: _minimizeSheet,
              behavior: HitTestBehavior.opaque,
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: (session.currentStepIndex + 1) / steps.length,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) {
                        // Handle swipe sync
                      },
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: steps.length,
                      itemBuilder: (context, index) {
                        final step = steps[index];
                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (step.imageUrls.isNotEmpty) ...[
                                SizedBox(
                                  height: 240,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: step.imageUrls.length,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xl,
                                    ),
                                    itemBuilder: (context, i) => Padding(
                                      padding: const EdgeInsets.only(
                                        right: AppSpacing.md,
                                      ),
                                      child: RecipeImage(
                                        url: step.imageUrls[i],
                                        width:
                                            MediaQuery.of(context).size.width -
                                            AppSpacing.xxl * 2,
                                        height: 240,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.xl,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),
                              ],
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${index + 1}',
                                  style: theme.textTheme.displayMedium
                                      ?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxl),
                              Text(
                                step.instruction,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(
                                height: AppSpacing.huge * 2,
                              ), // Spacer for ingredient sheet and buttons
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  CookingTimer(recipeId: widget.recipe.id),
                  const SizedBox(height: AppSpacing.xl),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      0,
                      AppSpacing.xl,
                      AppSpacing.huge +
                          AppSpacing
                              .xxxl, // Sitting above the minimized sheet (~144dp)
                    ),
                    child: Row(
                      children: [
                        if (session.currentStepIndex > 0)
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.lg,
                                ),
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppRadius.buttonRadius,
                                ),
                                foregroundColor: isAlarmActive
                                    ? theme.colorScheme.error
                                    : null,
                                side: isAlarmActive
                                    ? BorderSide(color: theme.colorScheme.error)
                                    : null,
                              ),
                              onPressed: () {
                                ref
                                    .read(cookingProvider.notifier)
                                    .previousStep(widget.recipe.id);
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                              child: Text(t.back),
                            ),
                          ),
                        if (session.currentStepIndex > 0)
                          const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.lg,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.buttonRadius,
                              ),
                              backgroundColor: isAlarmActive
                                  ? theme.colorScheme.error
                                  : null,
                              foregroundColor: isAlarmActive
                                  ? AppColors.textOnPrimary
                                  : null,
                            ),
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final router = GoRouter.of(context);

                              if (session.currentStepIndex < steps.length - 1) {
                                ref
                                    .read(cookingProvider.notifier)
                                    .nextStep(widget.recipe.id);
                                _pageController.nextPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              } else {
                                final recipeId = widget.recipe.id;
                                final recipeTitle = widget.recipe.title;
                                final approvedAdjustments =
                                    await DeductionReviewSheet.show(
                                      context,
                                      session.recipe,
                                      {
                                        ...session.checkedIngredients,
                                        ...session.adjustedQuantities.keys,
                                      },
                                      session.adjustedQuantities,
                                    );

                                if (approvedAdjustments == null) return;

                                final completion = await ref
                                    .read(cookingProvider.notifier)
                                    .finishCooking(
                                      recipeId,
                                      adjustments: approvedAdjustments,
                                    );

                                if (context.mounted) {
                                  router.pop();
                                  messenger.hideCurrentSnackBar();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(t.cookingFinished),
                                      action: completion?.pantryChanged == true
                                          ? SnackBarAction(
                                              label: t.undo,
                                              onPressed: () async {
                                                final restored = await ref
                                                    .read(
                                                      cookingProvider.notifier,
                                                    )
                                                    .undoPantryDeductions(
                                                      completion!.historyId,
                                                    );
                                                if (!restored ||
                                                    !messenger.mounted) {
                                                  return;
                                                }
                                                messenger.showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      t.pantryChangesRestored,
                                                    ),
                                                  ),
                                                );
                                              },
                                            )
                                          : SnackBarAction(
                                              label: t.tapToView,
                                              onPressed: () => router.go(
                                                RouteNames.activity,
                                              ),
                                            ),
                                    ),
                                  );
                                  // Show rating sheet after a small delay
                                  Future.delayed(
                                    const Duration(milliseconds: 500),
                                    () {
                                      if (router
                                              .configuration
                                              .navigatorKey
                                              .currentContext !=
                                          null) {
                                        RatingSheet.show(
                                          router
                                              .configuration
                                              .navigatorKey
                                              .currentContext!,
                                          recipeId,
                                          recipeTitle,
                                        );
                                      }
                                    },
                                  );
                                }
                              }
                            },
                            child: Text(
                              session.currentStepIndex < steps.length - 1
                                  ? t.nextStep
                                  : t.finish,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: 0.12,
              minChildSize: 0.12,
              maxChildSize: 0.6,
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    boxShadow: AppShadows.modal,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppRadius.xxl),
                    ),
                  ),
                  child: Material(
                    color: theme.colorScheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.xxl),
                    ),
                    child: Column(
                      children: [
                        GestureDetector(
                          onVerticalDragUpdate: (details) {
                            final delta = details.primaryDelta ?? 0;
                            final currentSize = _sheetController.size;
                            final newSize =
                                (currentSize -
                                        delta /
                                            MediaQuery.of(context).size.height)
                                    .clamp(0.1, 0.6);
                            _sheetController.jumpTo(newSize);
                          },
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            children: [
                              Center(
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.md,
                                  ),
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.xs,
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xl,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      t.ingredients,
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        CupertinoIcons.chevron_down,
                                      ),
                                      onPressed: _minimizeSheet,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xl,
                            ),
                            itemCount: session.recipe.ingredients.length + 1,
                            itemBuilder: (context, index) {
                              if (index == session.recipe.ingredients.length) {
                                return const SizedBox(height: AppSpacing.xl);
                              }
                              final ingredient =
                                  session.recipe.ingredients[index];
                              final isChecked = session.checkedIngredients
                                  .contains(ingredient.id);
                              final adjustedQty =
                                  session.adjustedQuantities[ingredient.id] ??
                                  ingredient.quantity;

                              return CheckboxListTile(
                                value: isChecked,
                                onChanged: (_) {
                                  ref
                                      .read(cookingProvider.notifier)
                                      .toggleIngredient(
                                        widget.recipe.id,
                                        ingredient.id,
                                      );
                                },
                                title: Text(
                                  ingredient.formattedDisplayName,
                                  style: TextStyle(
                                    decoration: isChecked
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: isChecked
                                        ? theme.colorScheme.onSurfaceVariant
                                        : null,
                                  ),
                                ),
                                subtitle: isChecked
                                    ? Row(
                                        children: [
                                          Text(
                                            '${t.cookingDeductionUsed}: ',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                          AmountAdjuster(
                                            value: adjustedQty,
                                            unit: ingredient.unit,
                                            compact: true,
                                            onChanged: (val) => ref
                                                .read(cookingProvider.notifier)
                                                .adjustQuantity(
                                                  widget.recipe.id,
                                                  ingredient.id,
                                                  val,
                                                ),
                                          ),
                                        ],
                                      )
                                    : null,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
