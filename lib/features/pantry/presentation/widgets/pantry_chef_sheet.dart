import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/audio/sound_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/ads/earn_ai_credits_ad_button.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/modals/app_paywall_sheet.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/services/recipe_pantry_matcher.dart';
import '../../domain/entities/pantry_line.dart';
import '../providers/pantry_chef_provider.dart';
import '../providers/pantry_providers.dart';

class PantryChefSheet extends ConsumerStatefulWidget {
  const PantryChefSheet({super.key, this.initialPrompt});

  final String? initialPrompt;

  static Future<void> show(BuildContext context, {String? initialPrompt}) async {
    if (!requireSignedInContext(context)) return;
    if (!FeatureGate.checkContextOrPrompt(
      context,
      AppFeature.aiMealSuggestions,
    )) {
      return;
    }
    final t = AppLocalizations.of(context)!;
    await AppBottomSheet.show<void>(
      context: context,
      title: t.pantryChefCreatorTitle,
      scrollable: false,
      maxHeightFactor: 0.9,
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        0,
        AppSpacing.screenPadding,
        AppSpacing.sm,
      ),
      actions: [
        Consumer(
          builder: (context, ref, _) {
            final isGenerating = ref.watch(
              pantryChefNotifierProvider.select((s) => s.isGenerating),
            );
            return SleraIconButton.ghost(
              tooltip: t.pantryChefNewChat,
              onPressed: isGenerating
                  ? null
                  : () {
                      ref
                          .read(pantryChefNotifierProvider.notifier)
                          .resetChat(
                            localizedGreeting: t.pantryChefWelcomeGreeting,
                          );
                    },
              appIcon: AppIcons.refresh,
              iconColor: AppThemeExtension.of(context).textSecondary,
            );
          },
        ),
      ],
      child: PantryChefSheet(initialPrompt: initialPrompt),
    );
  }

  @override
  ConsumerState<PantryChefSheet> createState() => _PantryChefSheetState();
}

class _PantryChefSheetState extends ConsumerState<PantryChefSheet> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  bool _showIngredientsDrawer = false;
  bool _didSendInitialPrompt = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final t = AppLocalizations.of(context);
      if (t != null) {
        ref
            .read(pantryChefNotifierProvider.notifier)
            .ensureGreeting(t.pantryChefWelcomeGreeting);
      }
      final initial = widget.initialPrompt?.trim();
      if (!_didSendInitialPrompt && initial != null && initial.isNotEmpty) {
        _didSendInitialPrompt = true;
        _sendMessage(initial);
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage([String? text]) {
    final prompt = (text ?? _inputController.text).trim();
    if (prompt.isEmpty) return;

    if (text == null) {
      _inputController.clear();
    }

    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;

    ref.read(soundServiceProvider).play(
          SleraSound.actionPop,
          haptic: SleraHaptic.light,
        );
    ref.read(pantryChefNotifierProvider.notifier).sendMessage(
          prompt,
          locale: locale,
          errorFallbackText: t.pantryChefErrorMessage,
          unauthenticatedErrorText: t.notAuthenticated,
          insufficientCreditsText: t.aiCreditsInsufficient,
          dailyGuardrailText: t.aiCreditsDailyGuardrail,
          creditsUnavailableText: t.aiCreditsUnavailable,
        );

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + AppSpacing.huge,
          duration: AppAnimations.medium,
          curve: AppAnimations.decelerate,
        );
      }
    });
  }

  List<PantryLine> _sortInStock(List<PantryLine> lines) {
    final now = DateTime.now();
    final copy = List<PantryLine>.from(lines);
    copy.sort((a, b) {
      final aExp = a.expirationExpected;
      final bExp = b.expirationExpected;
      final aSoon = aExp != null && aExp.difference(now).inDays <= 3;
      final bSoon = bExp != null && bExp.difference(now).inDays <= 3;
      if (aSoon != bSoon) return aSoon ? -1 : 1;
      if (aExp != null && bExp != null) return aExp.compareTo(bExp);
      if (aExp != null) return -1;
      if (bExp != null) return 1;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });
    return copy;
  }

  String _personalizationSummary(
    AppLocalizations t,
    UserPersonalization? p,
  ) {
    if (p == null) return '';
    final parts = <String>[];
    if (p.allergies.isNotEmpty) {
      parts.add(p.allergies.take(2).join(', '));
    }
    if (p.dietaryPreferences.isNotEmpty) {
      parts.add(p.dietaryPreferences.take(2).join(', '));
    }
    if (p.householdSize > 0) {
      parts.add(t.pantryChefPersonalizationServings(p.householdSize));
    }
    if (p.appliances.isNotEmpty) {
      parts.add(p.appliances.take(2).join(', '));
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final chefState = ref.watch(pantryChefNotifierProvider);
    final personalization = ref.watch(personalizationProvider).asData?.value;

    ref.listen(pantryChefNotifierProvider, (previous, next) {
      if (next.messages.length > (previous?.messages.length ?? 0)) {
        final lastMsg = next.messages.last;
        if (lastMsg.recipeCandidate != null) {
          ref.read(soundServiceProvider).play(
                SleraSound.aiMagicRecipe,
                haptic: SleraHaptic.medium,
              );
        }
        _scrollToBottom();
      }
    });

    final pantryLines = ref.watch(pantryLinesProvider).value ?? const [];
    final inStockLines = _sortInStock(
      pantryLines.where((line) => line.effectiveConfidence >= 0.5).toList(),
    );
    final activeLines = chefState.resolveActiveIngredients(inStockLines);
    final activeCount = activeLines.length;
    final profileSummary = _personalizationSummary(t, personalization);
    final now = DateTime.now();

    return Column(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Mode Switcher (Strict Pantry-Only vs Flexible Extras) ──────────
        SleraTabBar<bool>(
          selectedValue: chefState.isStrict,
          onChanged: (strict) =>
              ref.read(pantryChefNotifierProvider.notifier).toggleMode(strict),
          items: [
            SleraTabItem<bool>(
              value: true,
              label: t.pantryFilterStrict,
              svgAsset: SleraIcons.lock_shieldFill,
            ),
            SleraTabItem<bool>(
              value: false,
              label: t.pantryFilterFlexible,
              svgAsset: SleraIcons.sparklesFill,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),

        // ── Context Controls: Pantry Count & Personalization Pill ──────────
        Row(
          children: [
            Expanded(
              child: _ContextPillButton(
                onTap: () {
                  setState(() {
                    _showIngredientsDrawer = !_showIngredientsDrawer;
                  });
                },
                leading: AppIcon(
                  AppIcons.pantry,
                  selected: true,
                  size: AppIconSize.inline,
                  color: ext.primaryText,
                ),
                label: t.pantryContextCount(activeCount),
                trailing: AppIcon.svg(
                  _showIngredientsDrawer
                      ? SleraIcons.chevron_up
                      : SleraIcons.chevron_down,
                  size: AppIconSize.inline,
                  color: ext.textSecondary,
                ),
                isHighlighted: _showIngredientsDrawer,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _ContextPillButton(
              onTap: () {
                ref
                    .read(pantryChefNotifierProvider.notifier)
                    .togglePersonalization(!chefState.usePersonalization);
              },
              leading: AppIcon(
                AppIcons.profile,
                selected: chefState.usePersonalization,
                size: AppIconSize.inline,
                color: chefState.usePersonalization
                    ? ext.primaryText
                    : ext.textSecondary,
              ),
              label: chefState.usePersonalization
                  ? t.pantryChefPersonalizationOn
                  : t.pantryChefPersonalizationOff,
              isHighlighted: chefState.usePersonalization,
            ),
          ],
        ),

        // ── Active Personalization Summary Strip ───────────────────────────
        if (chefState.usePersonalization && profileSummary.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: ext.warningBg,
              borderRadius: AppRadius.smRadius,
            ),
            child: Row(
              children: [
                AppIcon.svg(
                  SleraIcons.chef_tip,
                  size: AppIconSize.inline,
                  color: ext.warningText,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.pantryChefPersonalizationSummary(profileSummary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption2.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // ── Expandable Ingredient Scope Drawer ─────────────────────────────
        if (_showIngredientsDrawer) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            constraints: const BoxConstraints(maxHeight: 168),
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: ext.surfaceAltColor,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: ext.borderHairline),
            ),
            child: inStockLines.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Text(
                      chefState.isStrict
                          ? t.pantryChefEmptyPantryStrictHint
                          : t.noPantryItemsInStock,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption1.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            t.pantryChefSelectedCount(
                              activeCount,
                              inStockLines.length,
                            ),
                            style: AppTypography.caption1Emphasized.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          _MiniTextAction(
                            label: t.pantryChefSelectAll(inStockLines.length),
                            onTap: () => ref
                                .read(pantryChefNotifierProvider.notifier)
                                .selectAllPantryItems(),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _MiniTextAction(
                            label: t.clearAll,
                            onTap: () => ref
                                .read(pantryChefNotifierProvider.notifier)
                                .clearPantrySelection(),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: inStockLines.map((line) {
                              final isSelected = chefState.isLineSelected(line.id);
                              final isExpiring = line.expirationExpected != null &&
                                  line.expirationExpected!
                                          .difference(now)
                                          .inDays <=
                                      3;
                              final qtyLabel = _formatQuantity(line.quantityValue);
                              final unitLabel = line.quantityUnit.trim();
                              final qtySuffix = unitLabel.isEmpty
                                  ? qtyLabel
                                  : '$qtyLabel $unitLabel';

                              return SleraFilterChip(
                                label: '${line.displayName} ($qtySuffix)',
                                selected: isSelected,
                                badge: isExpiring
                                    ? Container(
                                        width: AppSpacing.xs6,
                                        height: AppSpacing.xs6,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppColors.textOnPrimary
                                              : ext.warningText,
                                          shape: BoxShape.circle,
                                        ),
                                      )
                                    : null,
                                onSelected: () {
                                  ref
                                      .read(pantryChefNotifierProvider.notifier)
                                      .togglePantryItem(line.id, inStockLines);
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],

        const SizedBox(height: AppSpacing.sm),
        Divider(height: 1, color: ext.dividerColor),

        // ── Conversation Stream ────────────────────────────────────────────
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            itemCount:
                chefState.messages.length + (chefState.isGenerating ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == chefState.messages.length) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      const _ChefAvatar(),
                      const SizedBox(width: AppSpacing.xs),
                      const AppleLoadingIndicator.small(),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        t.pantryChefCrafting,
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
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
                      const _ChefAvatar(),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Flexible(
                      child: Column(
                        crossAxisAlignment: isChef
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.base,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: msg.isError
                                  ? ext.errorBg
                                  : isChef
                                      ? ext.surfaceAltColor
                                      : AppColors.primary,
                              borderRadius: AppRadius.lgRadius,
                              border: msg.isError
                                  ? Border.all(
                                      color: ext.errorText.withValues(alpha: 0.35),
                                    )
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  msg.text,
                                  style: AppTypography.subheadline.copyWith(
                                    color: msg.isError
                                        ? ext.errorText
                                        : isChef
                                            ? ext.textPrimary
                                            : AppColors.textOnPrimary,
                                  ),
                                ),
                                if (msg.isError &&
                                    (msg.creditDenialReason ==
                                            AiCreditDenialReason
                                                .insufficientCredits ||
                                        msg.creditDenialReason ==
                                            AiCreditDenialReason
                                                .dailyGuardrail)) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  SleraButton.filled(
                                    size: SleraButtonSize.small,
                                    label: t.aiCreditUpgradeCta,
                                    icon: const AppIcon(
                                      AppIcons.aiSparkles,
                                      size: AppIconSize.inline,
                                    ),
                                    onPressed: () => AppPaywallSheet.show(
                                      context,
                                      reason: msg.text,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  const EarnAiCreditsAdButton(compact: true),
                                ],
                                if (msg.isError && msg.retryPrompt != null) ...[
                                  const SizedBox(height: AppSpacing.sm),
                                  SleraButton.tonal(
                                    size: SleraButtonSize.small,
                                    label: t.retry,
                                    icon: const AppIcon(
                                      AppIcons.refresh,
                                      size: AppIconSize.inline,
                                    ),
                                    onPressed: chefState.isGenerating
                                        ? null
                                        : () => _sendMessage(msg.retryPrompt),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (msg.recipeCandidate != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _RecipeCandidateCard(
                              recipe: msg.recipeCandidate!,
                              inStockPantry: inStockLines,
                              savedRecipe: chefState.savedRecipesByCandidateId[
                                  msg.recipeCandidate!.id],
                              isSaving: chefState.savingCandidateIds
                                  .contains(msg.recipeCandidate!.id),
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

        // ── Quick Inspiration or Tweak Chips ───────────────────────────────
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Row(
            children: chefState.activeDraftRecipe == null
                ? [
                    _QuickChip(
                      svgIcon: SleraIcons.lightning_bolt,
                      label: t.pantryChefQuickQuickLabel,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefQuickQuickPrompt),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _QuickChip(
                      svgIcon: SleraIcons.meal_dinner,
                      label: t.pantryChefQuickComfortLabel,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefQuickComfortPrompt),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _QuickChip(
                      svgIcon: SleraIcons.goal_build_muscle,
                      label: t.pantryChefQuickProteinLabel,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefQuickProteinPrompt),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _QuickChip(
                      svgIcon: SleraIcons.meal_breakfast,
                      label: t.pantryChefQuickBreakfastLabel,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefQuickBreakfastPrompt),
                    ),
                  ]
                : [
                    _QuickChip(
                      svgIcon: SleraIcons.goal_save_time,
                      label: t.pantryChefTweakFaster,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefTweakFasterPrompt),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _QuickChip(
                      svgIcon: SleraIcons.goal_healthy_living,
                      label: t.pantryChefTweakHealthier,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefTweakHealthierPrompt),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _QuickChip(
                      svgIcon: SleraIcons.flame,
                      label: t.pantryChefTweakSpicier,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefTweakSpicierPrompt),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _QuickChip(
                      svgIcon: SleraIcons.magic_wand,
                      label: t.pantryChefTweakSimpler,
                      onTap: chefState.isGenerating
                          ? null
                          : () => _sendMessage(t.pantryChefTweakSimplerPrompt),
                    ),
                  ],
          ),
        ),

        // ── Composer Bar ───────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: ext.dividerColor)),
          ),
          child: Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _inputController,
                  hintText: chefState.activeDraftRecipe != null
                      ? t.pantryChefReplyToTweakHint
                      : chefState.isStrict
                          ? t.pantryChefIdeasPantryOnly
                          : t.pantryChefIdeasExtras,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              SleraIconButton.filled(
                appIcon: AppIcons.send,
                selected: true,
                tooltip: t.askAiChef,
                onPressed: chefState.isGenerating ? null : () => _sendMessage(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _formatQuantity(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1);
  }
}

class _ChefAvatar extends StatelessWidget {
  const _ChefAvatar();

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Container(
      width: AppSpacing.xl,
      height: AppSpacing.xl,
      decoration: BoxDecoration(
        color: ext.aiBg,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: AppIcon(
          AppIcons.aiSparkles,
          selected: true,
          size: AppIconSize.inline,
          color: ext.aiText,
        ),
      ),
    );
  }
}

class _ContextPillButton extends StatelessWidget {
  const _ContextPillButton({
    required this.onTap,
    required this.leading,
    required this.label,
    required this.isHighlighted,
    this.trailing,
  });

  final VoidCallback onTap;
  final Widget leading;
  final String label;
  final bool isHighlighted;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    final bg = isHighlighted ? ext.tonalBg : ext.surfaceAltColor;
    final border = isHighlighted ? ext.tonalBorder : ext.borderHairline;
    final textColor = isHighlighted ? ext.primaryText : ext.textPrimary;

    return Material(
      color: bg,
      borderRadius: AppRadius.chipRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.chipRadius,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.chipRadius,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: textColor,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.xs),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniTextAction extends StatelessWidget {
  const _MiniTextAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.chipRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: AppTypography.caption1Emphasized.copyWith(
            color: ext.primaryText,
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.svgIcon,
    required this.label,
    required this.onTap,
  });

  final String svgIcon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return Material(
      color: ext.surfaceAltColor,
      borderRadius: AppRadius.chipRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.chipRadius,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.base,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.chipRadius,
            border: Border.all(color: ext.borderHairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon.svg(
                svgIcon,
                size: AppIconSize.inline,
                color: ext.primaryText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: AppTypography.caption1Emphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeCandidateCard extends ConsumerWidget {
  const _RecipeCandidateCard({
    required this.recipe,
    required this.inStockPantry,
    required this.savedRecipe,
    required this.isSaving,
  });

  final Recipe recipe;
  final List<PantryLine> inStockPantry;
  final Recipe? savedRecipe;
  final bool isSaving;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    const matcher = RecipePantryMatcher();

    final isSaved = savedRecipe != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: SleraCard.elevated(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Card Header
            Container(
              padding: const EdgeInsets.all(AppSpacing.base),
              color: ext.tonalBg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSaved) ...[
                    SleraBadge(
                      label: t.pantryChefSavedPersonalBadge,
                      tone: SleraBadgeTone.success,
                      icon: AppIcons.check,
                      compact: true,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  Text(
                    recipe.title,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    t.recipeServingsAndIngredients(
                      recipe.servings,
                      recipe.ingredients.length,
                    ),
                    style: AppTypography.caption2.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                  if (recipe.hardware.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      recipe.hardware.take(3).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption2Emphasized.copyWith(
                        color: ext.primaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Ingredients Preview & Actions
            Padding(
              padding: const EdgeInsets.all(AppSpacing.base),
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
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xxs,
                      ),
                      child: Row(
                        children: [
                          AppIcon(
                            isOwned ? AppIcons.check : AppIcons.shopping,
                            selected: true,
                            size: AppIconSize.inline,
                            color: isOwned ? ext.successText : ext.warningText,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              ing.displayName.isNotEmpty
                                  ? ing.displayName
                                  : ing.name,
                              style: AppTypography.caption1.copyWith(
                                color: ext.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (recipe.ingredients.length > 4) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      t.recipeMoreItemsCount(recipe.ingredients.length - 4),
                      style: AppTypography.caption2.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.base),

                  if (!isSaved)
                    SleraButton.filled(
                      width: double.infinity,
                      size: SleraButtonSize.small,
                      isLoading: isSaving,
                      icon: const AppIcon(
                        AppIcons.bookmark,
                        selected: true,
                        size: AppIconSize.inline,
                      ),
                      label: t.pantryChefConfirmAndSave,
                      onPressed: isSaving
                          ? null
                          : () async {
                              final locale =
                                  Localizations.localeOf(context).languageCode;
                              final confirmed = await ref
                                  .read(pantryChefNotifierProvider.notifier)
                                  .confirmAndSaveRecipe(
                                    recipe,
                                    locale: locale,
                                  );

                              if (!context.mounted) return;
                              if (confirmed != null) {
                                SleraToast.success(context, t.recipeSaved);
                              } else {
                                SleraToast.error(
                                  context,
                                  t.errorSomethingWentWrong,
                                );
                              }
                            },
                    )
                  else ...[
                    Text(
                      t.pantryChefSavedPersonalHint,
                      style: AppTypography.caption2.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: SleraButton.outlined(
                            width: double.infinity,
                            size: SleraButtonSize.small,
                            icon: const AppIcon(
                              AppIcons.edit,
                              size: AppIconSize.inline,
                            ),
                            label: t.editRecipe,
                            onPressed: () {
                              Navigator.pop(context);
                              context.push(
                                RouteNames.recipeEditor,
                                extra: savedRecipe,
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: SleraButton.filled(
                            width: double.infinity,
                            size: SleraButtonSize.small,
                            icon: const AppIcon(
                              AppIcons.cook,
                              selected: true,
                              size: AppIconSize.inline,
                            ),
                            label: t.cookAction,
                            onPressed: () {
                              Navigator.pop(context);
                              context.push(
                                RouteNames.recipeDetailPath(savedRecipe!.id),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
