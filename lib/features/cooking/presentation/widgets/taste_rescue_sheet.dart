import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/taste_rescue_ai_service.dart';
import '../../../../shared/widgets/ads/earn_ai_credits_ad_button.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/modals/app_paywall_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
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
      scrollable: false,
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
  String? _aiErrorMessage;
  AiCreditDenialReason? _aiDenialReason;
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

    final t = AppLocalizations.of(context);
    final user = ref.read(authStateProvider).asData?.value;
    if (user == null) {
      setState(() {
        _aiErrorMessage = t?.notAuthenticated ?? 'Sign in first to ask AI Chef.';
        _aiDenialReason = AiCreditDenialReason.unauthenticated;
      });
      return;
    }

    setState(() {
      _isAiDiagnosing = true;
      _aiErrorMessage = null;
      _aiDenialReason = null;
    });

    final creditResult = await ref.read(aiCreditServiceProvider).spend(
          user: user,
          action: AiCreditAction.tasteRescueAi,
          sourceId: widget.recipe.id,
        );
    if (!creditResult.allowed) {
      if (mounted) {
        final reason = creditResult.reason ?? AiCreditDenialReason.unavailable;
        final msg = switch (reason) {
          AiCreditDenialReason.insufficientCredits =>
            t?.aiCreditsInsufficient ?? 'Not enough AI credits for this action.',
          AiCreditDenialReason.dailyGuardrail =>
            t?.aiCreditsDailyGuardrail ??
                "Today's AI safety limit has been reached. Try again tomorrow.",
          AiCreditDenialReason.unauthenticated =>
            t?.notAuthenticated ?? 'Sign in first to ask AI Chef.',
          _ =>
            t?.aiCreditsUnavailable ??
                'AI credits are temporarily unavailable. Please try again soon.',
        };
        setState(() {
          _isAiDiagnosing = false;
          _aiErrorMessage = msg;
          _aiDenialReason = reason;
        });
      }
      return;
    }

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
      if (response.isFallback) {
        await ref.read(aiCreditServiceProvider).refund(creditResult.spend);
      }
      if (mounted) {
        setState(() {
          _aiResponse = response;
          _isAiDiagnosing = false;
        });
      }
    } catch (_) {
      await ref.read(aiCreditServiceProvider).refund(creditResult.spend);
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final isIndonesian = locale.languageCode.toLowerCase().startsWith('id');

    final pantryLinesAsync = ref.watch(pantryLinesProvider);
    final pantryLines = pantryLinesAsync.value ?? [];

    final categories = TasteRescueCatalog.getCategories(
      isIndonesian: isIndonesian,
    );
    final activeCategory = TasteRescueCatalog.getCategoryForProblem(
      _selectedProblem,
      isIndonesian: isIndonesian,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Mode Switch (Instant Catalog vs Custom AI Chef)
          SleraTabBar<bool>(
            padding: EdgeInsets.zero,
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
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.hardEdge,
                padding: EdgeInsets.zero,
                itemCount: categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  final isSelected = cat.problem == _selectedProblem;
                  return SleraFilterChip(
                    leading: AppIcon(
                      AppIcons.aiSparkles,
                      size: AppIconSize.inline,
                      color: isSelected ? AppColors.white : ext.textSecondary,
                    ),
                    label: cat.label,
                    selected: isSelected,
                    onSelected: () {
                      setState(() => _selectedProblem = cat.problem);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Problem Subtitle Info
            if (activeCategory != null)
              SleraCard.filled(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                borderRadius: AppRadius.md,
                child: Row(
                  children: [
                    AppIcon(
                      AppIcons.info,
                      selected: true,
                      size: AppIconSize.xs,
                      color: ext.primaryText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        activeCategory.subtitle,
                        style: AppTypography.footnote.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.xs),

            // Quick Dish Type Filter
            Row(
              children: [
                Text(
                  t.dishStyle,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        SleraFilterChip(
                          label: t.dishStyleAll,
                          selected: _selectedDishContext == 0,
                          onSelected: () =>
                              setState(() => _selectedDishContext = 0),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        SleraFilterChip(
                          label: t.dishStyleSoups,
                          selected: _selectedDishContext == 1,
                          onSelected: () =>
                              setState(() => _selectedDishContext = 1),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        SleraFilterChip(
                          label: t.dishStyleStirFry,
                          selected: _selectedDishContext == 2,
                          onSelected: () =>
                              setState(() => _selectedDishContext = 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Solutions List (Prioritizing Instant Templates & Pantry Matches)
            Expanded(
              child: Builder(
                builder: (context) {
                  final allSolutions =
                      activeCategory?.solutions ??
                      const <TasteRescueSolution>[];
                  final filteredSolutions = allSolutions.where((sol) {
                    if (_selectedDishContext == 1) {
                      final text =
                          '${sol.title} ${sol.mechanism} ${sol.badgeText ?? ''}'
                              .toLowerCase();
                      return text.contains('soup') ||
                          text.contains('stew') ||
                          text.contains('kuah') ||
                          text.contains('curry') ||
                          text.contains('gulai') ||
                          text.contains('dilution');
                    } else if (_selectedDishContext == 2) {
                      final text =
                          '${sol.title} ${sol.mechanism} ${sol.badgeText ?? ''}'
                              .toLowerCase();
                      return !text.contains('chunk') &&
                          !text.contains('sponge');
                    }
                    return true;
                  }).toList();

                  final displaySolutions = filteredSolutions.isNotEmpty
                      ? filteredSolutions
                      : allSolutions;

                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    itemCount: displaySolutions.length + 1,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      // Escalation card at bottom
                      if (index == displaySolutions.length) {
                        return SleraCard.filled(
                          margin: const EdgeInsets.only(top: AppSpacing.xs),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          borderRadius: AppRadius.lg,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  AppIcon(
                                    AppIcons.aiSparkles,
                                    selected: true,
                                    size: AppIconSize.inline,
                                    color: ext.primaryText,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      t.tasteTroubleshootingPrompt,
                                      style: AppTypography.footnoteEmphasized
                                          .copyWith(color: ext.textPrimary),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                t.tasteTroubleshootingDesc,
                                style: AppTypography.caption1.copyWith(
                                  color: ext.textSecondary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              SleraButton.outlined(
                                size: SleraButtonSize.small,
                                icon: const AppIcon(
                                  AppIcons.magicWand,
                                  size: AppIconSize.xs,
                                ),
                                label: t.consultAiChef,
                                onPressed: () {
                                  setState(() {
                                    _showAiTab = true;
                                    if (_aiPromptController.text.isEmpty &&
                                        activeCategory != null) {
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
                      final matchedPantryItem = _findMatchingPantryItemName(
                        solution,
                        pantryLines,
                      );

                      return SleraCard.outlined(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        borderRadius: AppRadius.lg,
                        color: matchedPantryItem != null
                            ? ext.successBg
                            : ext.cardColor,
                        borderColor: matchedPantryItem != null
                            ? ext.successText.withValues(alpha: 0.5)
                            : ext.borderHairline,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    solution.title,
                                    style: AppTypography.subheadlineEmphasized
                                        .copyWith(color: ext.textPrimary),
                                  ),
                                ),
                                if (solution.badgeText != null) ...[
                                  const SizedBox(width: AppSpacing.xs),
                                  SleraBadge(
                                    label: solution.badgeText!,
                                    tone: SleraBadgeTone.primary,
                                    compact: true,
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
                              style: AppTypography.subheadlineEmphasized
                                  .copyWith(color: ext.textPrimary),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '💡 ${solution.mechanism}',
                              style: AppTypography.footnote.copyWith(
                                color: ext.textSecondary,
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
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isIndonesian
                          ? 'Jelaskan masalah masakan Anda, AI Chef akan mencari solusi berdasarkan bumbu & stok dapur Anda.'
                          : 'Describe what went wrong, and the AI Chef will diagnose a rescue step tailored to your recipe and available pantry stock.',
                      style: AppTypography.footnote.copyWith(
                        color: ext.textSecondary,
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
                            : () => _submitAiDiagnosis(
                                pantryLines,
                                isIndonesian,
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SleraButton.filled(
                      width: double.infinity,
                      isLoading: _isAiDiagnosing,
                      icon: const AppIcon(
                        AppIcons.magicWand,
                        size: AppIconSize.inline,
                      ),
                      label: _isAiDiagnosing
                          ? (isIndonesian ? 'Mendiagnosis...' : 'Diagnosing...')
                          : (isIndonesian
                                ? 'Dapatkan Solusi AI'
                                : 'Get AI Rescue Solution'),
                      onPressed: _isAiDiagnosing
                          ? null
                          : () => _submitAiDiagnosis(pantryLines, isIndonesian),
                    ),
                    if (_aiErrorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      SleraCard.outlined(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        borderColor: ext.errorText.withValues(alpha: 0.4),
                        color: ext.errorBg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _aiErrorMessage!,
                              style: AppTypography.footnote.copyWith(
                                color: ext.errorText,
                              ),
                            ),
                            if (_aiDenialReason ==
                                    AiCreditDenialReason.insufficientCredits ||
                                _aiDenialReason ==
                                    AiCreditDenialReason.dailyGuardrail) ...[
                              const SizedBox(height: AppSpacing.sm),
                              SleraButton.filled(
                                size: SleraButtonSize.small,
                                label: t.aiCreditUpgradeCta,
                                onPressed: () => AppPaywallSheet.show(
                                  context,
                                  reason: _aiErrorMessage,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              const EarnAiCreditsAdButton(compact: true),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),

                    if (_aiResponse != null)
                      SleraCard.tonal(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        borderRadius: AppRadius.lg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AppIcon(
                                  AppIcons.aiSparkles,
                                  selected: true,
                                  color: ext.starColor,
                                  size: AppIconSize.inline,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  t.aiChefDiagnosis,
                                  style: AppTypography.subheadlineEmphasized
                                      .copyWith(color: ext.textPrimary),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _aiResponse!.summary,
                              style: AppTypography.headline.copyWith(
                                color: ext.textPrimary,
                              ),
                            ),
                            Divider(
                              height: AppSpacing.lg,
                              thickness: 0.5,
                              color: ext.dividerColor,
                            ),
                            Text(
                              t.actionSteps,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: ext.primaryText,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            for (
                              var i = 0;
                              i < _aiResponse!.actionSteps.length;
                              i++
                            )
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.xs6,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${i + 1}. ',
                                      style: AppTypography.bodyEmphasized
                                          .tabularFigures()
                                          .copyWith(color: ext.primaryText),
                                    ),
                                    Expanded(
                                      child: Text(
                                        _aiResponse!.actionSteps[i],
                                        style: AppTypography.subheadline
                                            .copyWith(color: ext.textPrimary),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_aiResponse!.pantryRemedyUsed != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              SleraBadge(
                                label: t.utilizingPantryStock(
                                  _aiResponse!.pantryRemedyUsed!,
                                ),
                                tone: SleraBadgeTone.success,
                                icon: AppIcons.verifiedSeal,
                                compact: true,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '💡 ${_aiResponse!.culinaryReasoning}',
                              style: AppTypography.footnote.copyWith(
                                color: ext.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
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
