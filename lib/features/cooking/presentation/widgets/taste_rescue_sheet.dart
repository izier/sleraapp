import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/taste_rescue_ai_service.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../domain/entities/taste_rescue_item.dart';
import '../../domain/services/taste_rescue_catalog.dart';

class TasteRescueSheet extends ConsumerStatefulWidget {
  const TasteRescueSheet({
    super.key,
    required this.recipe,
    required this.currentStepIndex,
    this.initialProblem,
  });

  final Recipe recipe;
  final int currentStepIndex;
  final TasteRescueProblem? initialProblem;

  static Future<void> show(
    BuildContext context, {
    required Recipe recipe,
    required int currentStepIndex,
    TasteRescueProblem? initialProblem,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      title: AppLocalizations.of(context)!.tasteRescueSheetTitle,
      child: TasteRescueSheet(
        recipe: recipe,
        currentStepIndex: currentStepIndex,
        initialProblem: initialProblem,
      ),
    );
  }

  @override
  ConsumerState<TasteRescueSheet> createState() => _TasteRescueSheetState();
}

class _TasteRescueSheetState extends ConsumerState<TasteRescueSheet> {
  late TasteRescueProblem _selectedProblem;
  final _aiPromptController = TextEditingController();
  bool _isAiDiagnosing = false;
  TasteRescueAiResponse? _aiResponse;
  bool _showAiTab = false;
  int _selectedDishContext = 0; // 0: All, 1: Soup/Sauce, 2: Stir-fry/Dry

  @override
  void initState() {
    super.initState();
    _selectedProblem = widget.initialProblem ?? TasteRescueProblem.tooSalty;
  }

  @override
  void dispose() {
    _aiPromptController.dispose();
    super.dispose();
  }

  Future<void> _submitAiDiagnosis(List<PantryLine> pantryLines, bool isIndonesian) async {
    final query = _aiPromptController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isAiDiagnosing = true;
    });

    final currentStep = widget.currentStepIndex < widget.recipe.steps.length
        ? widget.recipe.steps[widget.currentStepIndex]
        : null;

    final request = TasteRescueAiRequest(
      problemDescription: query,
      recipeTitle: widget.recipe.title,
      currentStepInstruction: currentStep?.instruction ?? 'Cooking in progress',
      currentStepNumber: widget.currentStepIndex + 1,
      totalSteps: widget.recipe.steps.isNotEmpty ? widget.recipe.steps.length : 1,
      recipeIngredients: widget.recipe.ingredients.map((i) => i.displayName).toList(),
      availablePantryIngredients: pantryLines.map((l) => l.displayName).toList(),
      languageCode: isIndonesian ? 'id' : 'en',
    );

    try {
      final aiService = ref.read(tasteRescueAiServiceProvider);
      final response = await aiService.diagnoseAndRescue(request);
      if (mounted) {
        setState(() {
          _aiResponse = response;
          _isAiDiagnosing = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _aiResponse = TasteRescueAiResponse.fallback(isIndonesian: isIndonesian);
          _isAiDiagnosing = false;
        });
      }
    }
  }

  String? _findMatchingPantryItemName(
    TasteRescueSolution solution,
    List<PantryLine> pantryLines,
  ) {
    if (solution.requiredPantrySlugs.isEmpty) return null;

    for (final slug in solution.requiredPantrySlugs) {
      final cleanSlug = slug.toLowerCase().replaceAll('_', ' ');
      for (final line in pantryLines) {
        if (line.effectiveConfidence >= 0.4) {
          final lineName = line.displayName.toLowerCase();
          final lineId = line.ingredientId.toLowerCase();
          if (lineName.contains(cleanSlug) ||
              cleanSlug.contains(lineName) ||
              lineId.contains(slug.toLowerCase())) {
            return line.displayName;
          }
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final isIndonesian = locale.languageCode.toLowerCase().startsWith('id');

    final pantryLinesAsync = ref.watch(pantryLinesProvider);
    final pantryLines = pantryLinesAsync.value ?? [];

    final categories = TasteRescueCatalog.getCategories(isIndonesian: isIndonesian);
    final activeCategory = TasteRescueCatalog.getCategoryForProblem(
      _selectedProblem,
      isIndonesian: isIndonesian,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Mode Switch (Instant Catalog vs Custom AI Chef)
          SleraTabBar<bool>(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            selectedValue: _showAiTab,
            onChanged: (val) => setState(() => _showAiTab = val),
            items: [
              SleraTabItem(
                value: false,
                label: t.instantFixes,
                iconPair: AppIcons.tasteRescue,
              ),
              SleraTabItem(
                value: true,
                label: t.askAiChef,
                iconPair: AppIcons.aiSparkles,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (!_showAiTab) ...[
            // Problem Horizontal Category Chips
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  final isSelected = cat.problem == _selectedProblem;
                  return ChoiceChip(
                    avatar: Text(cat.emoji, style: AppTypography.subheadline),
                    label: Text(
                      cat.label,
                      style: AppTypography.caption1.copyWith(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary,
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pillRadius.topLeft.x),
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedProblem = cat.problem);
                      }
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Problem Subtitle Info
            if (activeCategory != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.info,
                        selected: true,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          activeCategory.subtitle,
                          style: AppTypography.footnote.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.xs),

            // Quick Dish Type Filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Text(
                    t.dishStyle,
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(
                              t.dishStyleAll,
                              style: AppTypography.caption2,
                            ),
                            selected: _selectedDishContext == 0,
                            onSelected: (val) {
                              if (val) setState(() => _selectedDishContext = 0);
                            },
                          ),
                          const SizedBox(width: 4),
                          ChoiceChip(
                            label: Text(
                              t.dishStyleSoups,
                              style: AppTypography.caption2,
                            ),
                            selected: _selectedDishContext == 1,
                            onSelected: (val) {
                              if (val) setState(() => _selectedDishContext = 1);
                            },
                          ),
                          const SizedBox(width: 4),
                          ChoiceChip(
                            label: Text(
                              t.dishStyleStirFry,
                              style: AppTypography.caption2,
                            ),
                            selected: _selectedDishContext == 2,
                            onSelected: (val) {
                              if (val) setState(() => _selectedDishContext = 2);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Solutions List (Prioritizing Instant Templates & Pantry Matches)
            Expanded(
              child: Builder(
                builder: (context) {
                  final allSolutions = activeCategory?.solutions ?? const <TasteRescueSolution>[];
                  final filteredSolutions = allSolutions.where((sol) {
                    if (_selectedDishContext == 1) {
                      // Soup / Stew preferred
                      final text = '${sol.title} ${sol.mechanism} ${sol.badgeText ?? ''}'.toLowerCase();
                      return text.contains('soup') ||
                          text.contains('stew') ||
                          text.contains('kuah') ||
                          text.contains('curry') ||
                          text.contains('gulai') ||
                          text.contains('dilution');
                    } else if (_selectedDishContext == 2) {
                      // Stir-fry / dry preferred
                      final text = '${sol.title} ${sol.mechanism} ${sol.badgeText ?? ''}'.toLowerCase();
                      return !text.contains('chunk') && !text.contains('sponge');
                    }
                    return true;
                  }).toList();

                  final displaySolutions = filteredSolutions.isNotEmpty ? filteredSolutions : allSolutions;

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xl,
                    ),
                    itemCount: displaySolutions.length + 1, // +1 for the Postpone AI escalation card
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      // Escalation card at bottom
                      if (index == displaySolutions.length) {
                        return Container(
                          margin: const EdgeInsets.only(top: AppSpacing.xs),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            border: Border.all(color: theme.colorScheme.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  AppIcon(
                                    AppIcons.aiSparkles,
                                    selected: true,
                                    size: AppIconSize.inline,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      t.tasteTroubleshootingPrompt,
                                      style: AppTypography.footnote.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                t.tasteTroubleshootingDesc,
                                style: AppTypography.caption1.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              SleraButton.outlined(
                                size: SleraButtonSize.small,
                                icon: const AppIcon(
                                  AppIcons.magicWand,
                                  size: 14,
                                ),
                                label: t.consultAiChef,
                                onPressed: () {
                                  setState(() {
                                    _showAiTab = true;
                                    if (_aiPromptController.text.isEmpty && activeCategory != null) {
                                      _aiPromptController.text = isIndonesian
                                          ? 'Masakan ${widget.recipe.title} mengalami masalah ${activeCategory.label.toLowerCase()}'
                                          : 'Cooking ${widget.recipe.title} and encountered ${activeCategory.label.toLowerCase()}';
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                        );
                      }

                      final solution = displaySolutions[index];
                      final matchedPantryItem = _findMatchingPantryItemName(solution, pantryLines);

                  return Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: matchedPantryItem != null
                          ? AppColors.success.withValues(alpha: 0.08)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(
                        color: matchedPantryItem != null
                            ? AppColors.success.withValues(alpha: 0.5)
                            : theme.colorScheme.outlineVariant,
                        width: matchedPantryItem != null ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                solution.title,
                                style: AppTypography.subheadlineEmphasized,
                              ),
                            ),
                            if (solution.badgeText != null) ...[
                              const SizedBox(width: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  solution.badgeText!,
                                  style: AppTypography.caption2.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (matchedPantryItem != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          SleraBadge(
                            label: t.inYourPantryItem(matchedPantryItem),
                            tone: SleraBadgeTone.success,
                            icon: AppIcons.verifiedSeal,
                            compact: true,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          solution.actionInstruction,
                          style: AppTypography.subheadline.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '💡 ${solution.mechanism}',
                          style: AppTypography.footnote.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                },
                  );
                },
              ),
            ),
          ] else ...[
            // AI Custom Emergency Diagnosis Tab
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isIndonesian
                          ? 'Jelaskan masalah masakan Anda, AI Chef akan mencari solusi berdasarkan bumbu & stok dapur Anda.'
                          : 'Describe what went wrong, and the AI Chef will diagnose a rescue step tailored to your recipe and available pantry stock.',
                      style: AppTypography.footnote.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _aiPromptController,
                      maxLines: 3,
                      hintText: isIndonesian
                          ? 'Contoh: "Kuah gulai saya kemanisan dan kecapnya kebanyakan..."'
                          : 'e.g. "I added too much soy sauce and now the soup is too salty and dark..."',
                      suffixWidget: SleraIconButton.ghost(
                        size: SleraIconButtonSize.small,
                        appIcon: AppIcons.aiSparkles,
                        onPressed: _isAiDiagnosing
                            ? null
                            : () => _submitAiDiagnosis(pantryLines, isIndonesian),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SleraButton.filled(
                      width: double.infinity,
                      isLoading: _isAiDiagnosing,
                      icon: const AppIcon(AppIcons.magicWand, size: 16),
                      label: _isAiDiagnosing
                          ? (isIndonesian ? 'Mendiagnosis...' : 'Diagnosing...')
                          : (isIndonesian ? 'Dapatkan Solusi AI' : 'Get AI Rescue Solution'),
                      onPressed: _isAiDiagnosing
                          ? null
                          : () => _submitAiDiagnosis(pantryLines, isIndonesian),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (_aiResponse != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(color: theme.colorScheme.primary),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const AppIcon(
                                  AppIcons.aiSparkles,
                                  selected: true,
                                  color: AppColors.star,
                                  size: 18,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  t.aiChefDiagnosis,
                                  style: AppTypography.subheadlineEmphasized,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _aiResponse!.summary,
                              style: AppTypography.headline.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Divider(height: 24),
                            Text(
                              t.actionSteps,
                              style: AppTypography.caption1.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (var i = 0; i < _aiResponse!.actionSteps.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${i + 1}. ',
                                      style: AppTypography.body.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                    Expanded(
                                      child: Text(
                                        _aiResponse!.actionSteps[i],
                                        style: AppTypography.subheadline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_aiResponse!.pantryRemedyUsed != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  t.utilizingPantryStock(_aiResponse!.pantryRemedyUsed!),
                                  style: AppTypography.caption2.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '💡 ${_aiResponse!.culinaryReasoning}',
                              style: AppTypography.footnote.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
