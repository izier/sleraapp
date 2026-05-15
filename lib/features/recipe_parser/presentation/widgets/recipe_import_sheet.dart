import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/smart_parser_field.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_provider.dart';
import '../../../recipe/presentation/widgets/editor_list_items.dart';
import '../../../recipe/presentation/widgets/editor_section_header.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../providers/recipe_parser_provider.dart';

class RecipeImportSheet extends ConsumerStatefulWidget {
  const RecipeImportSheet({super.key, this.initialInput});

  final String? initialInput;

  static Future<void> show(BuildContext context, {String? initialInput}) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => RecipeImportSheet(initialInput: initialInput),
    );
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
      ref
          .read(recipeParserControllerProvider.notifier)
          .parse(input, locale: Localizations.localeOf(context).languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final state = ref.watch(recipeParserControllerProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                0,
                AppSpacing.screenPadding,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t.recipeParser,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  state.when(
                    data: (job) => job != null && job.isBusy
                        ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () {
                            ref
                                .read(
                              recipeParserControllerProvider.notifier,
                            )
                                .stop();
                          },
                          child: Text(
                            t.cancel,
                            style: TextStyle(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(t.minimize),
                        ),
                      ],
                    )
                        : const SizedBox.shrink(),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                  IconButton(
                    tooltip: t.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(CupertinoIcons.xmark),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  0,
                  AppSpacing.screenPadding,
                  AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
                ),
                shrinkWrap: true,
                children: [
                  SmartParserField(
                    hintText: t.pasteLinkOrText,
                    isProcessing: state.maybeWhen(
                      data: (job) => job?.isBusy ?? false,
                      orElse: () => false,
                    ),
                    onParsed: (input) {
                      ref
                          .read(recipeParserControllerProvider.notifier)
                          .parse(
                        input,
                        locale: Localizations.localeOf(
                          context,
                        ).languageCode,
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  state.when(
                    data: (job) => _ImportStatus(job: job, t: t),
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: _StatusRow(text: 'Loading import status...'),
                    ),
                    error: (err, _) => Text(
                      err.toString(),
                      style: theme.textTheme.bodySmall?.copyWith(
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
                      ),
                    )
                        : const SizedBox.shrink(),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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

    if (job!.status == RecipeImportStatus.error ||
        job!.status == RecipeImportStatus.needsMoreContent) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.exclamationmark_circle,
            color: theme.colorScheme.error,
            size: 16,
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

    if (job!.reusedExistingRecipe) {
      return Text(
        t.existingRecipeFound,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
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

class _ParsedRecipePreview extends ConsumerWidget {
  const _ParsedRecipePreview({
    required this.recipe,
    required this.reusedExistingRecipe,
  });

  final Recipe recipe;
  final bool reusedExistingRecipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;
    final isSaving = ref.watch(
      recipeControllerProvider.select((state) => state.isLoading),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  CupertinoIcons.sparkles,
                  color: Colors.orange,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    reusedExistingRecipe
                        ? t.existingRecipeFound
                        : t.aiParsedResult,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.orange,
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
            const SizedBox(height: AppSpacing.lg),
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
            FilledButton.icon(
              onPressed: isSaving
                  ? null
                  : () async {
                if (reusedExistingRecipe) {
                  Navigator.of(context).pop();
                  context.push(RouteNames.recipeDetailPath(recipe.id));
                  return;
                }

                final id = await ref
                    .read(recipeControllerProvider.notifier)
                    .create(recipe);
                if (!context.mounted) return;
                if (id == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.errorSomethingWentWrong)),
                  );
                  return;
                }

                await ref.read(recipeParserControllerProvider.notifier).reset();
                if (!context.mounted) return;

                Navigator.of(context).pop();
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(t.recipeImported)));
                context.push(RouteNames.recipeDetailPath(id));
              },
              icon: isSaving
                  ? const AppleLoadingIndicator(size: 18, strokeWidth: 2)
                  : Icon(
                reusedExistingRecipe
                    ? CupertinoIcons.arrow_right_circle
                    : CupertinoIcons.cloud_download,
              ),
              label: Text(
                reusedExistingRecipe ? t.openRecipe : t.importToCommunity,
              ),
            ),
          ],
        ),
      ),
    );
  }
}