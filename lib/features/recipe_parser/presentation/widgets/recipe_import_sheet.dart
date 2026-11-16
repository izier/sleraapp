import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_confirmation.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/smart_parser_field.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_cost_provider.dart';
import '../../../recipe/presentation/widgets/editor_list_items.dart';
import '../../../recipe/presentation/widgets/editor_section_header.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';
import '../../data/services/recipe_import_service.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../../domain/services/recipe_import_input.dart';
import '../providers/recipe_parser_provider.dart';

class RecipeImportSheet extends ConsumerStatefulWidget {
  const RecipeImportSheet({super.key, this.initialInput});

  final String? initialInput;

  static Future<void> show(BuildContext context, {String? initialInput}) {
    final container = ProviderScope.containerOf(context, listen: false);
    container.read(isImportSheetVisibleProvider.notifier).state = true;
    return AppBottomSheet.show<void>(
      context: context,
      title: AppLocalizations.of(context)!.recipeParser,
      useNavbarPadding: true,
      actions: [_ImportSheetActions()],
      child: RecipeImportSheet(initialInput: initialInput),
    ).then((_) {
      container.read(isImportSheetVisibleProvider.notifier).state = false;
    });
  }

  @override
  ConsumerState<RecipeImportSheet> createState() => _RecipeImportSheetState();
}

class _RecipeImportSheetState extends ConsumerState<RecipeImportSheet> {
  var _startedInitialInput = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startedInitialInput) return;

    final input = widget.initialInput?.trim();
    if (input == null || input.isEmpty) return;

    _startedInitialInput = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _parseWithSpendConfirmation(input);
    });
  }

  Future<void> _parseWithSpendConfirmation(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final t = AppLocalizations.of(context)!;
    if (ref.read(authStateProvider).value == null) {
      final router = GoRouter.of(context);
      SleraToast.info(context, t.guestActionRequiresSignIn);
      if (mounted) Navigator.of(context).pop();
      router.push(RouteNames.auth);
      return;
    }
    final sourceUrl = recipeImportUrlFromInput(trimmed);
    final isVideoUrl = sourceUrl != null && isVideoRecipeSourceUrl(sourceUrl);
    final requiredFeature = isVideoUrl
        ? AppFeature.aiRecipeParserVideo
        : AppFeature.aiRecipeParserWeb;
    if (!FeatureGate.checkOrPrompt(context, ref, requiredFeature)) {
      return;
    }

    final creditAction = sourceUrl == null
        ? AiCreditAction.recipeTextImport
        : (isVideoUrl
              ? AiCreditAction.recipeVideoImport
              : AiCreditAction.recipeWebImport);
    final cost = AiCreditPolicy.costFor(creditAction);
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.recipeParser,
      cost: cost,
      detail: t.recipeImportCreditHint(cost),
    );
    if (!confirmed || !mounted) return;

    await ref
        .read(recipeParserControllerProvider.notifier)
        .parse(trimmed, locale: Localizations.localeOf(context).languageCode);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final state = ref.watch(recipeParserControllerProvider);
    final creditSnapshot = ref.watch(aiCreditSnapshotProvider).asData?.value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (creditSnapshot != null) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SleraBadge(
              icon: AppIcons.aiSparkles,
              label: t.aiCreditMonthlyRemaining(
                creditSnapshot.monthlyRemaining,
                creditSnapshot.monthlyGranted,
              ),
              tone: creditSnapshot.monthlyRemaining > 0
                  ? SleraBadgeTone.ai
                  : SleraBadgeTone.warning,
              compact: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        SmartParserField(
          hintText: t.pasteLinkOrText,
          isProcessing: state.maybeWhen(
            data: (job) => job?.isBusy ?? false,
            orElse: () => false,
          ),
          keyboardType: TextInputType.url,
          maxLines: 1,
          textInputAction: TextInputAction.go,
          onParsed: (input) {
            _parseWithSpendConfirmation(input);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        state.when(
          data: (job) => _ImportStatus(job: job, t: t),
          loading: () => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: _StatusRow(text: t.parsingInBackground),
          ),
          error: (err, _) => Text(
            err.toString(),
            style: AppTypography.footnote.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ),
        state.maybeWhen(
          data: (job) => job?.parsedRecipe != null
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: _ParsedRecipePreview(
                    recipe: job!.parsedRecipe!,
                    reusedExistingRecipe: job.reusedExistingRecipe,
                    sourceJobId: job.id,
                    status: job.status,
                    importedRecipeId: job.importedRecipeId,
                    nationalPriceEstimates: job.nationalPriceEstimates,
                  ),
                )
              : const SizedBox.shrink(),
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _ImportSheetActions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recipeParserControllerProvider);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return state.maybeWhen(
      data: (job) => job != null && job.isBusy
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SleraButton.ghost(
                  onPressed: () {
                    ref.read(recipeParserControllerProvider.notifier).stop();
                  },
                  label: t.cancel,
                  foregroundColor: theme.colorScheme.error,
                  size: SleraButtonSize.small,
                ),
                SleraButton.ghost(
                  onPressed: () => Navigator.of(context).pop(),
                  label: t.minimize,
                  size: SleraButtonSize.small,
                ),
              ],
            )
          : const SizedBox.shrink(),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _ImportStatus extends StatelessWidget {
  const _ImportStatus({required this.job, required this.t});

  final RecipeImportJob? job;
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (job == null || job!.status == RecipeImportStatus.idle) {
      return Text(
        t.recipeImportHint,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    if (job!.status == RecipeImportStatus.checkingDuplicate) {
      return _StatusRow(text: t.checkingExistingRecipe);
    }

    if (job!.status == RecipeImportStatus.processing) {
      return _StatusRow(text: t.parsingInBackground);
    }

    if (job!.status == RecipeImportStatus.importing) {
      return _StatusRow(text: t.parsingInBackground);
    }

    if (job!.status == RecipeImportStatus.error ||
        job!.status == RecipeImportStatus.needsMoreContent ||
        job!.status == RecipeImportStatus.importError) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            AppIcons.error,
            color: theme.colorScheme.error,
            size: AppIconSize.inline,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              job!.error ?? t.failedToParse,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        const AppleLoadingIndicator(size: 18, strokeWidth: 2),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _ParsedRecipePreview extends ConsumerStatefulWidget {
  const _ParsedRecipePreview({
    required this.recipe,
    required this.reusedExistingRecipe,
    required this.sourceJobId,
    required this.status,
    required this.importedRecipeId,
    required this.nationalPriceEstimates,
  });

  final Recipe recipe;
  final bool reusedExistingRecipe;
  final String sourceJobId;
  final RecipeImportStatus status;
  final String? importedRecipeId;
  final List<GeneratedIngredientPriceEstimate> nationalPriceEstimates;

  @override
  ConsumerState<_ParsedRecipePreview> createState() =>
      _ParsedRecipePreviewState();
}

class _ParsedRecipePreviewState extends ConsumerState<_ParsedRecipePreview> {
  var _isImporting = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final recipe = widget.recipe;
    final reusedExistingRecipe = widget.reusedExistingRecipe;
    final importedRecipeId = widget.importedRecipeId;
    final isImported = importedRecipeId != null && importedRecipeId.isNotEmpty;
    final isSaving =
        _isImporting || widget.status == RecipeImportStatus.importing;
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final languageCode = Localizations.localeOf(context).languageCode;
    final costRequest = RecipeCostRequest.forRecipe(
      recipe,
      region: personalization.region,
      currency: personalization.currency,
    );
    final costState = ref.watch(recipeCostProvider(costRequest));
    final priceCoverage = costState.priceCount > 0
        ? _ImportPriceCoverage.fromCostState(
            costState: costState,
            ingredientCount: recipe.ingredients.length,
            servings: recipe.servings,
          )
        : _ImportPriceCoverage.fromEstimates(
            estimates: widget.nationalPriceEstimates,
            ingredientCount: recipe.ingredients.length,
            servings: recipe.servings,
          );
    final displayCurrency = costState.priceCount > 0
        ? costState.currency
        : (widget.nationalPriceEstimates.firstOrNull?.currency ?? '');

    return SleraCard.filled(
      borderRadius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(
                AppIcons.aiSparkles,
                color: theme.colorScheme.primary,
                size: AppIconSize.control,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  reusedExistingRecipe
                      ? t.existingRecipeFound
                      : t.aiParsedResult,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
            const SizedBox(height: AppSpacing.sm),
            if (recipe.mainImageUrl != null || recipe.imageUrls.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: RecipeImage(
                  url: recipe.mainImageUrl ?? recipe.imageUrls.first,
                  width: double.infinity,
                  height: 180,
                  borderRadius: AppRadius.cardRadius,
                ),
              ),
            Text(recipe.title, style: theme.textTheme.headlineSmall),
            if (recipe.sourceAuthor != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.byAuthor(recipe.sourceAuthor!),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(recipe.description),
            if (priceCoverage.hasPrices) ...[
              const SizedBox(height: AppSpacing.md),
              _ImportPriceCoverageRow(
                coverage: priceCoverage,
                formatAmount: (amount) => _formatImportCurrency(
                  amount,
                  displayCurrency,
                  personalization,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (recipe.tags.isNotEmpty) ...[
              EditorSectionHeader(
                title: t.tagsAndCategories,
                count: recipe.tags.length,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: recipe.tags.map((tag) {
                  final capitalized = tag.isEmpty
                      ? tag
                      : tag[0].toUpperCase() + tag.substring(1);
                  return Chip(
                    label: Text(capitalized, style: AppTypography.caption1),
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (recipe.hardware.isNotEmpty) ...[
              EditorSectionHeader(
                title: t.requiredHardware,
                count: recipe.hardware.length,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: recipe.hardware
                    .map(
                      (h) => Chip(
                        label: Text(h, style: AppTypography.caption1),
                        avatar: const AppIcon(
                          AppIcons.cook,
                          size: AppIconSize.inline - 4,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            EditorSectionHeader(
              title: t.ingredients,
              count: recipe.ingredients.length,
            ),
            ListTileTheme(
              data: const ListTileThemeData(
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding: EdgeInsets.zero,
                minVerticalPadding: 0,
              ),
              child: Column(
                children: buildIngredientTiles(
                  context: context,
                  t: t,
                  ingredients: recipe.ingredients,
                  onRemove: (_) {},
                  onEdit: (_) {},
                  showRemoveButton: false,
                  isMetric: personalization.isMetric,
                  region: personalization.region,
                  languageCode: languageCode,
                  style: personalization.quantityDisplayStyle,
                ).map((e) => IgnorePointer(child: e)).toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            EditorSectionHeader(title: t.steps, count: recipe.steps.length),
            ...buildStepTiles(
              context: context,
              t: t,
              steps: recipe.steps,
              onRemove: (_) {},
              onEdit: (_) {},
              showRemoveButton: false,
            ).map((tile) {
              // Add extra padding or logic if needed
              return IgnorePointer(child: tile);
            }),
            const SizedBox(height: AppSpacing.xl),
            SleraButton.filled(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (reusedExistingRecipe || isImported) {
                        final router = GoRouter.of(context);
                        Navigator.of(context).pop();
                        router.push(
                          RouteNames.recipeDetailPath(
                            importedRecipeId ?? recipe.id,
                          ),
                        );
                        return;
                      }

                      final controller = ref.read(
                        recipeParserControllerProvider.notifier,
                      );

                      setState(() => _isImporting = true);
                      final String id;
                      try {
                        final personalization =
                            ref.read(personalizationProvider).asData?.value ??
                            UserPersonalization.empty();
                        id = await ref
                            .read(recipeImportServiceProvider)
                            .importParsedRecipe(
                              recipe,
                              nationalPriceEstimates:
                                  widget.nationalPriceEstimates,
                              sourceJobId: widget.sourceJobId,
                              region: personalization.region,
                              currency: personalization.currency,
                            );
                      } catch (e, st) {
                        Logger.error('Manual recipe import failed', e, st);
                        if (!context.mounted) return;
                        SleraToast.error(context, t.errorSomethingWentWrong);
                        setState(() => _isImporting = false);
                        return;
                      }
                      if (!context.mounted) return;

                      await controller.reset();
                      if (!context.mounted) return;

                      final router = GoRouter.of(context);
                      SleraToast.success(
                        context,
                        t.recipeImported,
                        actionLabel: t.openRecipe,
                        openRoute: RouteNames.recipeDetailPath(id),
                      );
                      Navigator.of(context).pop();
                      router.push(RouteNames.recipeDetailPath(id));
                    },
              isLoading: isSaving,
              icon: AppIcon(
                reusedExistingRecipe
                    ? AppIcons.forward
                    : AppIcons.cloudDownload,
                size: AppIconSize.inline,
              ),
              label: isImported || reusedExistingRecipe
                  ? t.openRecipe
                  : t.importToCommunity,
              width: double.infinity,
            ),
          ],
        ),
    );
  }
}

class _ImportPriceCoverageRow extends StatelessWidget {
  const _ImportPriceCoverageRow({
    required this.coverage,
    required this.formatAmount,
  });

  final _ImportPriceCoverage coverage;
  final String Function(num) formatAmount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(
          AppIcons.tag,
          size: AppIconSize.inline,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.recipeImportPriceCoverageTitle,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.recipeImportPriceCoverageSummary(
                  coverage.pricedCount,
                  coverage.ingredientCount,
                  formatAmount(coverage.subtotal),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (coverage.pricePerServing > 0)
                Text(
                  t.recipeCostPerServing(
                    formatAmount(coverage.pricePerServing),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ImportPriceCoverage {
  const _ImportPriceCoverage({
    required this.pricedCount,
    required this.ingredientCount,
    required this.subtotal,
    required this.pricePerServing,
  });

  factory _ImportPriceCoverage.fromCostState({
    required RecipeCostState costState,
    required int ingredientCount,
    required int servings,
  }) {
    final safeServings = servings <= 0 ? 1 : servings;
    return _ImportPriceCoverage(
      pricedCount: costState.priceCount,
      ingredientCount: ingredientCount,
      subtotal: costState.totalCost,
      pricePerServing: costState.totalCost > 0
          ? costState.totalCost / safeServings
          : 0,
    );
  }

  factory _ImportPriceCoverage.fromEstimates({
    required List<GeneratedIngredientPriceEstimate> estimates,
    required int ingredientCount,
    required int servings,
  }) {
    final subtotal = estimates.fold<double>(
      0,
      (total, estimate) => total + estimate.estimatedPrice,
    );
    final safeServings = servings <= 0 ? 1 : servings;

    return _ImportPriceCoverage(
      pricedCount: estimates.length,
      ingredientCount: ingredientCount,
      subtotal: subtotal,
      pricePerServing: subtotal > 0 ? subtotal / safeServings : 0,
    );
  }

  final int pricedCount;
  final int ingredientCount;
  final double subtotal;
  final double pricePerServing;

  bool get hasPrices => pricedCount > 0 && subtotal > 0;
}

String _formatImportCurrency(
  num amount,
  String currency,
  UserPersonalization personalization,
) {
  final resolvedCurrency = currency.trim().isNotEmpty
      ? currency.trim().toUpperCase()
      : personalization.currency.trim().toUpperCase();
  final userCurrency = personalization.currency.trim().toUpperCase();
  if (resolvedCurrency.isEmpty || resolvedCurrency == userCurrency) {
    return personalization.currencyFormat.format(amount);
  }
  final symbol = resolvedCurrency == 'IDR'
      ? 'Rp'
      : (resolvedCurrency == 'USD' ? '\$' : resolvedCurrency);
  return NumberFormat.currency(
    symbol: symbol == resolvedCurrency ? '$symbol ' : symbol,
    decimalDigits: amount % 1 == 0 ? 0 : 2,
    locale: resolvedCurrency == 'IDR' ? 'id_ID' : 'en_US',
  ).format(amount);
}
