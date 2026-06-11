import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/inputs/amount_adjuster.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/presentation/widgets/rating_sheet.dart';
import '../providers/cooking_provider.dart';
import '../widgets/deduction_review_sheet.dart';
import '../widgets/timer_widget.dart';
import '../widgets/step_video_sync.dart';
import '../widgets/voice_control.dart';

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
  ScrollController? _activeScrollController;
  final Map<int, ScrollController> _stepScrollControllers = {};
  final _stepMediaKey = GlobalKey<StepVideoSyncState>();

  ScrollController _getScrollController(int index) {
    return _stepScrollControllers.putIfAbsent(index, () => ScrollController());
  }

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
    for (final controller in _stepScrollControllers.values) {
      controller.dispose();
    }
    _stepScrollControllers.clear();

    // Use pre-saved notifiers to update state in dispose
    _activeStateNotifier.state = false;

    super.dispose();
  }

  void _minimizeSheet() {
    if (!mounted) return;
    if (_sheetController.isAttached && _sheetController.size > 0.12) {
      _sheetController.animateTo(
        0.12,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _expandIngredientsSheet() {
    if (!mounted) return;
    if (_sheetController.isAttached) {
      _sheetController.animateTo(
        0.6,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollIngredientsDown() {
    final controller = _activeScrollController;
    if (controller != null && controller.hasClients) {
      final nextOffset = (controller.offset + 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollIngredientsUp() {
    final controller = _activeScrollController;
    if (controller != null && controller.hasClients) {
      final nextOffset = (controller.offset - 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollStepDown() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null) return;
    final controller = _getScrollController(session.currentStepIndex);
    if (controller.hasClients) {
      final nextOffset = (controller.offset + 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollStepUp() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null) return;
    final controller = _getScrollController(session.currentStepIndex);
    if (controller.hasClients) {
      final nextOffset = (controller.offset - 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _nextMedia() {
    _stepMediaKey.currentState?.nextMedia();
  }

  void _previousMedia() {
    _stepMediaKey.currentState?.previousMedia();
  }

  void _playVideo() {
    _stepMediaKey.currentState?.playVideo();
  }

  void _pauseVideo() {
    _stepMediaKey.currentState?.pauseVideo();
  }

  void _goPreviousStep(String recipeId) {
    ref.read(cookingProvider.notifier).previousStep(recipeId);
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _goNextStep(String recipeId) {
    ref.read(cookingProvider.notifier).nextStep(recipeId);
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _finishCooking(RecipeCookingState session, List<dynamic> steps) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final t = AppLocalizations.of(context)!;
    final recipeId = widget.recipe.id;
    final recipeTitle = widget.recipe.title;

    final approvedAdjustments = await DeductionReviewSheet.show(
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

    final completionResult = completion;

    if (completionResult != null && mounted) {
      final leftoverServings = await _showLeftoverServingsDialog(
        context,
        session.recipe.servings,
      );
      if (leftoverServings != null && leftoverServings > 0) {
        try {
          await ref
              .read(cookingProvider.notifier)
              .recordLeftovers(
                historyId: completionResult.historyId,
                recipeId: recipeId,
                recipeTitle: recipeTitle,
                servings: leftoverServings.toDouble(),
              );
        } catch (_) {
          if (mounted) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(t.leftoversSaveFailed),
              ),
            );
          }
        }
      }
    }

    if (mounted) {
      router.pop();
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(t.cookingFinished),
          action: completionResult?.pantryChanged == true
              ? SnackBarAction(
                  label: t.undo,
                  onPressed: () async {
                    if (completionResult == null) return;
                    final restored = await ref
                        .read(cookingProvider.notifier)
                        .undoPantryDeductions(completionResult.historyId);
                    if (!restored || !messenger.mounted) {
                      return;
                    }
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(t.pantryChangesRestored),
                      ),
                    );
                  },
                )
              : SnackBarAction(
                  label: t.tapToView,
                  onPressed: () => router.go(RouteNames.activity),
                ),
        ),
      );
      // Show rating sheet after a small delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (router.configuration.navigatorKey.currentContext != null) {
          RatingSheet.show(
            router.configuration.navigatorKey.currentContext!,
            recipeId,
            recipeTitle,
          );
        }
      });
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
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final languageCode = Localizations.localeOf(context).languageCode;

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
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                session.recipe.title,
                style: TextStyle(
                  color: isAlarmActive ? AppColors.textOnPrimary : null,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                t.onboardingStepProgress(session.currentStepIndex + 1, steps.length),
                style: TextStyle(
                  color: isAlarmActive
                      ? AppColors.textOnPrimary.withValues(alpha: 0.8)
                      : theme.colorScheme.onSurfaceVariant,
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(
                session.largeTypeMode ? Icons.format_size : Icons.text_fields,
              ),
              color: isAlarmActive ? AppColors.textOnPrimary : null,
              tooltip: t.cookingLargeTypeMode,
              onPressed: () => ref
                  .read(cookingProvider.notifier)
                  .toggleLargeTypeMode(widget.recipe.id),
            ),
            IconButton(
              icon: Icon(
                session.handsFreeMode
                    ? Icons.touch_app
                    : Icons.touch_app_outlined,
              ),
              color: isAlarmActive ? AppColors.textOnPrimary : null,
              tooltip: t.cookingHandsFreeMode,
              onPressed: () => ref
                  .read(cookingProvider.notifier)
                  .toggleHandsFreeMode(widget.recipe.id),
            ),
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
                        final isCurrentStep = index == session.currentStepIndex;
                        final stepLabel = languageCode.startsWith('id') ? 'LANGKAH' : 'STEP';

                        return SingleChildScrollView(
                          controller: _getScrollController(index),
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              StepVideoSync(
                                key: isCurrentStep ? _stepMediaKey : null,
                                imageUrls: step.imageUrls,
                                videoUrls: step.videoUrls,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                '$stepLabel ${index + 1}'.toUpperCase(),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.0,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                step.instruction,
                                textAlign: TextAlign.center,
                                style:
                                    (session.largeTypeMode
                                            ? theme.textTheme.displaySmall
                                            : theme.textTheme.headlineSmall)
                                        ?.copyWith(
                                          height: session.largeTypeMode
                                              ? 1.35
                                              : 1.5,
                                          fontWeight: session.largeTypeMode
                                              ? FontWeight.w700
                                              : null,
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
                  if (session.timers.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    CookingTimer(recipeId: widget.recipe.id),
                  ],
                  if (session.handsFreeMode) ...[
                    // When hands-free mode is active, hide all buttons except the timer
                    const SizedBox(height: AppSpacing.huge + AppSpacing.xxxl),
                  ] else ...[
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
                                  _goPreviousStep(widget.recipe.id);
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
                              onPressed: session.currentStepIndex < steps.length - 1
                                  ? () => _goNextStep(widget.recipe.id)
                                  : () => _finishCooking(session, steps),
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
                ],
              ),
            ),
            if (session.handsFreeMode)
              VoiceControl(
                onNextStep: () => _goNextStep(widget.recipe.id),
                onPreviousStep: () => _goPreviousStep(widget.recipe.id),
                onOpenIngredients: _expandIngredientsSheet,
                onCloseIngredients: _minimizeSheet,
                onScrollIngredientsDown: _scrollIngredientsDown,
                onScrollIngredientsUp: _scrollIngredientsUp,
                onStartTimer: () {
                  final state = ref.read(cookingProvider);
                  final session = state.sessions[widget.recipe.id];
                  if (session == null || session.timers.isEmpty) return;
                  final firstInactive = session.timers.firstWhere(
                    (t) => !t.isRunning && t.currentRemaining > 0,
                    orElse: () => session.timers.firstWhere(
                      (t) => !t.isRunning,
                      orElse: () => session.timers.first,
                    ),
                  );
                  ref.read(cookingProvider.notifier).toggleTimer(widget.recipe.id, firstInactive.id);
                },
                onPauseTimer: () {
                  ref.read(cookingProvider.notifier).pauseAllTimers(widget.recipe.id);
                },
                onResumeTimer: () {
                  final state = ref.read(cookingProvider);
                  final session = state.sessions[widget.recipe.id];
                  if (session == null || session.timers.isEmpty) return;
                  final firstInactive = session.timers.firstWhere(
                    (t) => !t.isRunning && t.currentRemaining > 0,
                    orElse: () => session.timers.firstWhere(
                      (t) => !t.isRunning,
                      orElse: () => session.timers.first,
                    ),
                  );
                  ref.read(cookingProvider.notifier).toggleTimer(widget.recipe.id, firstInactive.id);
                },
                onRestartTimer: () {
                  ref.read(cookingProvider.notifier).restartTimers(widget.recipe.id);
                },
                onScrollStepDown: _scrollStepDown,
                onScrollStepUp: _scrollStepUp,
                onNextMedia: _nextMedia,
                onPreviousMedia: _previousMedia,
                onPlayVideo: _playVideo,
                onPauseVideo: _pauseVideo,
                languageCode: languageCode,
              ),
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
            DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: 0.12,
              minChildSize: 0.12,
              maxChildSize: 0.6,
              builder: (context, scrollController) {
                _activeScrollController = scrollController;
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
                                  ingredient.localizedDisplayName(
                                    personalization.isMetric,
                                    region: personalization.region,
                                    languageCode: languageCode,
                                    style: personalization.quantityDisplayStyle,
                                  ),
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



Future<int?> _showLeftoverServingsDialog(
  BuildContext context,
  int defaultServings,
) {
  return showDialog<int>(
    context: context,
    builder: (context) => _LeftoverServingsDialog(
      initialServings: defaultServings > 1 ? 1 : defaultServings,
    ),
  );
}

class _LeftoverServingsDialog extends StatefulWidget {
  const _LeftoverServingsDialog({required this.initialServings});

  final int initialServings;

  @override
  State<_LeftoverServingsDialog> createState() =>
      _LeftoverServingsDialogState();
}

class _LeftoverServingsDialogState extends State<_LeftoverServingsDialog> {
  late int _servings;

  @override
  void initState() {
    super.initState();
    _servings = widget.initialServings.clamp(1, 12).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(t.leftoversSaveTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.leftoversSaveMessage, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: Text(t.servings)),
              IconButton(
                onPressed: _servings > 1
                    ? () => setState(() => _servings--)
                    : null,
                icon: const Icon(CupertinoIcons.minus_circle),
              ),
              Text(
                '$_servings',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                onPressed: _servings < 12
                    ? () => setState(() => _servings++)
                    : null,
                icon: const Icon(CupertinoIcons.plus_circle),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(0),
          child: Text(t.leftoversNone),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(t.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_servings),
          child: Text(t.save),
        ),
      ],
    );
  }
}
