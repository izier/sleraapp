import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/widgets/rating_sheet.dart';
import '../providers/cooking_provider.dart';
import '../widgets/timer_widget.dart';

class CookingPage extends ConsumerStatefulWidget {
  const CookingPage({super.key, required this.recipe});
  final Recipe recipe;

  @override
  ConsumerState<CookingPage> createState() => _CookingPageState();
}

class _CookingPageState extends ConsumerState<CookingPage> {
  late final PageController _pageController;
  final _sheetController = DraggableScrollableController();

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cookingProvider.notifier).startCooking(widget.recipe);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _sheetController.dispose();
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
        title: Text(t.deleteRecipeConfirmation.contains('delete') ? 'Cancel Cooking?' : 'Cancel Cooking?'), // Fallback if l10n missing
        content: const Text('Your current progress will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.back),
          ),
          TextButton(
            onPressed: () {
              ref.read(cookingProvider.notifier).cancelCooking();
              Navigator.pop(context);
              context.pop();
            },
            child: Text(
              t.save.length > 5 ? 'Confirm' : t.save,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sync the active state with the provider while built
    // This is safe because it only runs when the widget is mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(isCookingPageActiveProvider.notifier).state = true;
        ref.read(cookingPipVisibleProvider.notifier).state = true;
      }
    });

    final state = ref.watch(cookingProvider);
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    if (state.recipe == null) {
      return const Scaffold(body: Center(child: AppleLoadingIndicator()));
    }

    final steps = state.recipe!.steps;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.xmark),
          onPressed: () => context.pop(),
        ),
        title: Text(state.recipe!.title),
        actions: [
          IconButton(
            icon: Icon(CupertinoIcons.stop_circle, color: Theme.of(context).colorScheme.error),
            tooltip: t.cancel,
            onPressed: () => _showCancelDialog(context, ref),
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.speaker_2_fill),
            onPressed: () {
              // TODO: Voice Control placeholder
            },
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
                  value: (state.currentStepIndex + 1) / steps.length,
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
                              RecipeImage(
                                url: step.imageUrls.first,
                                width: double.infinity,
                                height: 240,
                                borderRadius: BorderRadius.circular(AppRadius.xl),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                            ],
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${index + 1}',
                                style: theme.textTheme.displayMedium?.copyWith(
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
                            const SizedBox(height: 160), // Spacer for ingredient sheet and buttons
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const CookingTimer(),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    140, // Sitting above the minimized sheet
                  ),
                  child: Row(
                    children: [
                      if (state.currentStepIndex > 0)
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                              shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
                            ),
                            onPressed: () {
                              ref.read(cookingProvider.notifier).previousStep();
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: Text(t.back),
                          ),
                        ),
                      if (state.currentStepIndex > 0) const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                            shape: const RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
                          ),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            final router = GoRouter.of(context);
                            
                            if (state.currentStepIndex < steps.length - 1) {
                              ref.read(cookingProvider.notifier).nextStep();
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            } else {
                              final recipeId = widget.recipe.id;
                              final recipeTitle = widget.recipe.title;
                              await ref.read(cookingProvider.notifier).finishCooking();
                              
                              if (context.mounted) {
                                router.pop();
                                messenger.hideCurrentSnackBar();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(t.cookingFinished),
                                    action: SnackBarAction(
                                      label: t.tapToView,
                                      onPressed: () => router.go(RouteNames.activity),
                                    ),
                                  ),
                                );
                                // Show rating sheet after a small delay
                                Future.delayed(const Duration(milliseconds: 500), () {
                                  // Use the saved router context if available or check mounted
                                  // Since we popped, we might need to use the root context if necessary
                                  // but RatingSheet.show takes a BuildContext.
                                  // If we are on the activity page now, we can use that context.
                                  // However, simplest is to use root navigator or just check mounted.
                                  if (router.configuration.navigatorKey.currentContext != null) {
                                    RatingSheet.show(router.configuration.navigatorKey.currentContext!, recipeId, recipeTitle);
                                  }
                                });
                              }
                            }
                          },
                          child: Text(
                            state.currentStepIndex < steps.length - 1 ? t.nextStep : t.finish,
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
            initialChildSize: 0.15,
            minChildSize: 0.1,
            maxChildSize: 0.6,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
                  boxShadow: AppShadows.modal,
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      onVerticalDragUpdate: (details) {
                        final delta = details.primaryDelta ?? 0;
                        final currentSize = _sheetController.size;
                        final newSize = (currentSize - delta / MediaQuery.of(context).size.height).clamp(0.1, 0.6);
                        _sheetController.jumpTo(newSize);
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        children: [
                          Center(
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(AppRadius.xs),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  t.ingredients,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(CupertinoIcons.chevron_down),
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
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                        itemCount: state.recipe!.ingredients.length + 1,
                        itemBuilder: (context, index) {
                          if (index == state.recipe!.ingredients.length) {
                            return const SizedBox(height: AppSpacing.xl);
                          }
                          final ingredient = state.recipe!.ingredients[index];
                          final isChecked = state.checkedIngredients.contains(ingredient.id);
                          return CheckboxListTile(
                            value: isChecked,
                            onChanged: (_) {
                              ref.read(cookingProvider.notifier).toggleIngredient(ingredient.id);
                            },
                            title: Text(
                              ingredient.displayName,
                              style: TextStyle(
                                decoration: isChecked ? TextDecoration.lineThrough : null,
                                color: isChecked ? theme.colorScheme.onSurfaceVariant : null,
                              ),
                            ),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
