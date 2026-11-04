import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../domain/entities/pantry_line.dart';
import '../providers/pantry_chef_provider.dart';
import '../providers/pantry_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/audio/sound_service.dart';

class PantryChefSheet extends ConsumerStatefulWidget {
  const PantryChefSheet({super.key});

  static Future<void> show(BuildContext context) async {
    if (!FeatureGate.checkContextOrPrompt(
      context,
      AppFeature.aiMealSuggestions,
    )) {
      return;
    }
    final t = AppLocalizations.of(context);
    await AppBottomSheet.show<void>(
      context: context,
      title: t?.pantryChefCreatorTitle ?? 'Chef Slera — Pantry Recipe Creator',
      child: const PantryChefSheet(),
    );
  }

  @override
  ConsumerState<PantryChefSheet> createState() => _PantryChefSheetState();
}

class _PantryChefSheetState extends ConsumerState<PantryChefSheet> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  bool _showIngredientsDrawer = false;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage([String? text]) {
    final prompt = text ?? _inputController.text.trim();
    if (prompt.isEmpty) return;

    _inputController.clear();
    ref.read(soundServiceProvider).play(
          SleraSound.actionPop,
          haptic: SleraHaptic.light,
        );
    ref.read(pantryChefNotifierProvider.notifier).sendMessage(prompt);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final chefState = ref.watch(pantryChefNotifierProvider);

    ref.listen(pantryChefNotifierProvider, (previous, next) {
      if (next.messages.length > (previous?.messages.length ?? 0)) {
        final lastMsg = next.messages.last;
        if (lastMsg.recipeCandidate != null) {
          ref.read(soundServiceProvider).play(
                SleraSound.aiMagicRecipe,
                haptic: SleraHaptic.medium,
              );
        }
      }
    });

    final pantryLinesAsync = ref.watch(pantryLinesProvider);
    final pantryLines = pantryLinesAsync.value ?? [];
    final inStockLines = pantryLines
        .where((line) => line.effectiveConfidence >= 0.5)
        .toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Column(
        children: [
          // Mode Toggle Header (Strict vs Flexible)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        icon: const Icon(CupertinoIcons.lock_shield_fill, size: 14),
                        label: Text(t.pantryFilterStrict, style: const TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: false,
                        icon: const Icon(CupertinoIcons.sparkles, size: 14),
                        label: Text(t.pantryFilterFlexible, style: const TextStyle(fontSize: 12)),
                      ),
                    ],
                    selected: {chefState.isStrict},
                    onSelectionChanged: (selected) {
                      ref
                          .read(pantryChefNotifierProvider.notifier)
                          .toggleMode(selected.first);
                    },
                    style: const ButtonStyle(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Pantry Ingredients Filter Header Toggle
          InkWell(
            onTap: () {
              setState(() {
                _showIngredientsDrawer = !_showIngredientsDrawer;
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.square_stack_3d_up_fill,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    t.pantryContextCount(chefState.selectedPantryItemIds.isEmpty ? inStockLines.length : chefState.selectedPantryItemIds.length),
                    style: AppTypography.caption1.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _showIngredientsDrawer
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),

          // Expandable Ingredients Drawer
          if (_showIngredientsDrawer)
            Container(
              constraints: const BoxConstraints(maxHeight: 140),
              margin: const EdgeInsets.only(bottom: AppSpacing.xs),
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: inStockLines.isEmpty
                  ? Center(
                      child: Text(
                        t.noPantryItemsInStock,
                        style: AppTypography.caption2,
                      ),
                    )
                  : SingleChildScrollView(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: inStockLines.map((line) {
                          final isSelected = chefState.selectedPantryItemIds.isEmpty ||
                              chefState.selectedPantryItemIds.contains(line.id);

                          return FilterChip(
                            label: Text(
                              '${line.displayName} (${line.quantityValue} ${line.quantityUnit})',
                              style: TextStyle(
                                fontSize: 11,
                                color: isSelected
                                    ? theme.colorScheme.onPrimaryContainer
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            selected: isSelected,
                            onSelected: (_) {
                              ref
                                  .read(pantryChefNotifierProvider.notifier)
                                  .togglePantryItem(line.id);
                            },
                            visualDensity: VisualDensity.compact,
                          );
                        }).toList(),
                      ),
                    ),
            ),

          const Divider(height: 1),

          // Chat Message History
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: chefState.messages.length + (chefState.isGenerating ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == chefState.messages.length) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 16,
                          child: Icon(CupertinoIcons.sparkles, size: 16),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        const AppleLoadingIndicator(size: 16),
                        const SizedBox(width: AppSpacing.xs),
                        Text(t.pantryChefCrafting, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  );
                }

                final msg = chefState.messages[index];
                final isChef = msg.sender == 'chef';

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Row(
                    mainAxisAlignment:
                        isChef ? MainAxisAlignment.start : MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isChef) ...[
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            CupertinoIcons.sparkles,
                            size: 16,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Flexible(
                        child: Column(
                          crossAxisAlignment: isChef
                              ? CrossAxisAlignment.start
                              : CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: isChef
                                    ? theme.colorScheme.surfaceContainerHighest
                                    : theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: Text(
                                msg.text,
                                style: AppTypography.body.copyWith(
                                  fontSize: 14,
                                  color: isChef
                                      ? theme.colorScheme.onSurface
                                      : theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),

                            // Embedded Generated Recipe Card
                            if (msg.recipeCandidate != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              _RecipeCandidateCard(
                                recipe: msg.recipeCandidate!,
                                inStockPantry: inStockLines,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Suggestion Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
            child: Row(
              children: [
                _SuggestionChip(
                  label: '⚡ Quick < 15 mins',
                  onTap: () => _sendMessage('Suggest a fast dinner under 15 minutes.'),
                ),
                const SizedBox(width: 6),
                _SuggestionChip(
                  label: '🍲 Comfort Food',
                  onTap: () => _sendMessage('Make a cozy, satisfying comfort meal.'),
                ),
                const SizedBox(width: 6),
                _SuggestionChip(
                  label: '💪 High Protein',
                  onTap: () => _sendMessage('Create a high-protein recipe.'),
                ),
                const SizedBox(width: 6),
                _SuggestionChip(
                  label: '🍳 Simple Breakfast',
                  onTap: () => _sendMessage('Suggest a simple breakfast using my pantry.'),
                ),
              ],
            ),
          ),

          // Prompt Input Bar
          Container(
            padding: EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: AppSpacing.xs,
              bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _inputController,
                    hintText: chefState.isStrict
                        ? t.pantryChefIdeasPantryOnly
                        : t.pantryChefIdeasExtras,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton.filled(
                  icon: const Icon(CupertinoIcons.arrow_up),
                  onPressed: chefState.isGenerating ? null : () => _sendMessage(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ActionChip(
      label: Text(label, style: AppTypography.labelSmall),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillRadius),
      backgroundColor: theme.colorScheme.surfaceContainerHigh,
    );
  }
}

class _RecipeCandidateCard extends ConsumerWidget {
  const _RecipeCandidateCard({
    required this.recipe,
    required this.inStockPantry,
  });

  final Recipe recipe;
  final List<PantryLine> inStockPantry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    const matcher = RecipePantryMatcher();

    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title & Header
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  style: AppTypography.subheadline.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.recipeServingsAndIngredients(
                    recipe.servings,
                    recipe.ingredients.length,
                  ),
                  style: AppTypography.caption2.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          // Ingredients Breakdown
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...recipe.ingredients.take(4).map((ing) {
                  final isOwned = matcher.countMissing(
                        recipe.copyWith(ingredients: [ing]),
                        inStockPantry,
                      ) ==
                      0;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Icon(
                          isOwned
                              ? CupertinoIcons.checkmark_circle_fill
                              : CupertinoIcons.cart_fill,
                          size: 12,
                          color: isOwned
                              ? AppColors.success
                              : theme.colorScheme.tertiary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            ing.displayName.isNotEmpty ? ing.displayName : ing.name,
                            style: AppTypography.caption1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                if (recipe.ingredients.length > 4)
                  Text(
                    t.recipeMoreItemsCount(recipe.ingredients.length - 4),
                    style: AppTypography.caption2.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),

                // CTA Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(CupertinoIcons.bookmark, size: 12),
                        label: Text(t.save, style: AppTypography.labelSmall),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () async {
                          final success = await ref
                              .read(pantryChefNotifierProvider.notifier)
                              .saveRecipeToLibrary(recipe);

                          if (context.mounted) {
                            if (success) {
                              SleraToast.success(
                                context,
                                t.recipeSaved,
                                actionLabel: t.tapToView,
                                openRoute: RouteNames.saved,
                              );
                            } else {
                              SleraToast.error(
                                context,
                                t.errorSomethingWentWrong,
                              );
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(CupertinoIcons.flame_fill, size: 12),
                        label: Text(t.cookAction, style: AppTypography.labelSmall),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                          context.push(RouteNames.recipeDetailPath(recipe.id));
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
