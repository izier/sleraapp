import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show Clipboard;
import 'package:image_picker/image_picker.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/buttons/slera_filter_chip.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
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
import '../../../../services/ai/ai_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/ads/earn_ai_credits_ad_button.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/smart_parser_field.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_cost_provider.dart';
import '../../../recipe/presentation/widgets/editor_list_items.dart';
import '../../../recipe/presentation/widgets/editor_section_header.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';
import '../../data/services/paprika_import_service.dart';
import '../../data/services/recipe_import_service.dart';
import '../../../../core/utils/logger.dart';
import '../../../../services/analytics/kitchen_metrics_tracker.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../../domain/services/recipe_import_input.dart';
import '../providers/recipe_parser_provider.dart';

class RecipeImportSheet extends ConsumerStatefulWidget {
  const RecipeImportSheet({super.key, this.initialInput});

  final String? initialInput;

  static Future<void> show(BuildContext context, {String? initialInput}) {
    if (!requireSignedInContext(context)) return Future.value();
    final container = ProviderScope.containerOf(context, listen: false);
    // Clear stale failed/fallback import states when reopening cleanly so users
    // never see an old error banner on a fresh import sheet.
    final activeJob = container.read(recipeParserControllerProvider).asData?.value;
    if (activeJob != null &&
        !activeJob.isBusy &&
        (activeJob.status == RecipeImportStatus.needsMoreContent ||
            activeJob.status == RecipeImportStatus.error ||
            activeJob.status == RecipeImportStatus.importError)) {
      container.read(recipeParserControllerProvider.notifier).reset();
    }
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
  var _selectedMultiIndex = 0;
  String? _lastJobId;
  final Map<int, String> _savedMultiRecipeIds = {};
  final Set<String> _trackedFallbackJobIds = {};
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void dispose() {
    _inputController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final t = AppLocalizations.of(context)!;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pasted = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (pasted.isEmpty) {
      SleraToast.info(context, t.clipboardEmpty);
      return;
    }
    _inputController
      ..text = pasted
      ..selection = TextSelection.collapsed(offset: pasted.length);
    _inputFocusNode.requestFocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startedInitialInput) return;

    final input = widget.initialInput?.trim();
    if (input == null || input.isEmpty) return;

    _startedInitialInput = true;
    _inputController
      ..text = input
      ..selection = TextSelection.collapsed(offset: input.length);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _parseWithSpendConfirmation(input);
    });
  }

  bool _ensureSignedIn(AppLocalizations t) {
    return requireSignedInUser(context, ref, popCurrentSheet: true);
  }

  Future<void> _parseWithSpendConfirmation(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final t = AppLocalizations.of(context)!;
    if (!_ensureSignedIn(t)) return;

    final backupPath = recipeImportBackupFilePathFromInput(trimmed);
    if (backupPath != null ||
        PaprikaImportService.looksLikeStructuredBackupJson(trimmed)) {
      await ref
          .read(recipeParserControllerProvider.notifier)
          .parse(trimmed, locale: Localizations.localeOf(context).languageCode);
      return;
    }

    final localMedia = recipeImportLocalMediaFromInput(trimmed);
    if (localMedia != null) {
      await _parseLocalFilePathWithConfirmation(
        localMedia.path,
        localMedia.kind,
      );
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

    final snapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final skipPromptForPossibleSchemaZeroCost =
        sourceUrl != null &&
        !isVideoUrl &&
        (snapshot?.totalAvailableCredits ?? 1) <= 0;
    if (!skipPromptForPossibleSchemaZeroCost) {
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
        currentTier: snapshot?.tier,
        remainingSparks: snapshot?.totalAvailableCredits,
      );
      if (!confirmed || !mounted) return;
    }

    await ref
        .read(recipeParserControllerProvider.notifier)
        .parse(trimmed, locale: Localizations.localeOf(context).languageCode);
  }

  Future<void> _pickAndImportBackupFile() async {
    final t = AppLocalizations.of(context)!;
    if (!_ensureSignedIn(t)) return;

    try {
      final pickedFiles = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['paprikarecipes', 'paprikarecipe', 'json'],
      );
      if (pickedFiles.isEmpty || !mounted) return;
      final picked = pickedFiles.first;
      final bytes = await picked.xFile.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        SleraToast.error(context, t.importBackupEmptyError);
        return;
      }
      final count = await ref
          .read(recipeParserControllerProvider.notifier)
          .parsePaprikaOrJsonBytes(
            bytes: bytes,
            fileName: picked.name,
            locale: Localizations.localeOf(context).languageCode,
          );
      if (!mounted) return;
      if (count > 0) {
        SleraToast.success(context, t.importBackupSuccess(count));
      } else {
        SleraToast.error(context, t.importBackupEmptyError);
      }
    } catch (e, st) {
      Logger.error('Backup file import failed', e, st);
      if (mounted) {
        SleraToast.error(context, t.importBackupEmptyError);
      }
    }
  }

  Future<void> _parseLocalFilePathWithConfirmation(
    String filePath,
    RecipeLocalMediaKind kind,
  ) async {
    final t = AppLocalizations.of(context)!;
    final isVideo = kind == RecipeLocalMediaKind.video;
    final requiredFeature = isVideo
        ? AppFeature.aiRecipeParserVideo
        : AppFeature.aiRecipeParserWeb;
    if (!FeatureGate.checkOrPrompt(context, ref, requiredFeature)) {
      return;
    }
    final creditAction = isVideo
        ? AiCreditAction.recipeVideoImport
        : AiCreditAction.recipeTextImport;
    final cost = AiCreditPolicy.costFor(creditAction);
    final snapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.recipeParser,
      cost: cost,
      detail: t.recipeImportCreditHint(cost),
      currentTier: snapshot?.tier,
      remainingSparks: snapshot?.totalAvailableCredits,
    );
    if (!confirmed || !mounted) return;

    await ref
        .read(recipeParserControllerProvider.notifier)
        .parseLocalFilePath(
          filePath,
          locale: Localizations.localeOf(context).languageCode,
        );
  }

  Future<void> _pickAndParseVideo() async {
    final t = AppLocalizations.of(context)!;
    if (!_ensureSignedIn(t)) return;
    if (!FeatureGate.checkOrPrompt(
      context,
      ref,
      AppFeature.aiRecipeParserVideo,
    )) {
      return;
    }

    XFile? picked;
    try {
      picked = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 3),
      );
    } catch (e, st) {
      Logger.warn('RecipeImportSheet: pickVideo failed: $e\n$st');
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
      return;
    }
    if (picked == null || !mounted) return;

    final fileSize = await picked.length();
    if (!mounted) return;
    if (fileSize > RecipeParserController.maxLocalVideoBytes) {
      SleraToast.error(
        context,
        t.recipeImportVideoTooLarge(
          RecipeParserController.maxLocalVideoBytes ~/ (1024 * 1024),
        ),
      );
      return;
    }

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    if (bytes.length > RecipeParserController.maxLocalVideoBytes) {
      SleraToast.error(
        context,
        t.recipeImportVideoTooLarge(
          RecipeParserController.maxLocalVideoBytes ~/ (1024 * 1024),
        ),
      );
      return;
    }

    final cost = AiCreditPolicy.costFor(AiCreditAction.recipeVideoImport);
    final snapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.recipeParser,
      cost: cost,
      detail: t.recipeImportCreditHint(cost),
      currentTier: snapshot?.tier,
      remainingSparks: snapshot?.totalAvailableCredits,
    );
    if (!confirmed || !mounted) return;

    final mimeType = recipeImportMimeTypeForPath(
      picked.name.isNotEmpty ? picked.name : picked.path,
      kind: RecipeLocalMediaKind.video,
    );
    await ref
        .read(recipeParserControllerProvider.notifier)
        .parseLocalVideo(
          bytes: bytes,
          fileName: picked.name,
          mimeType: mimeType,
          locale: Localizations.localeOf(context).languageCode,
        );
  }

  Future<void> _pickAndParsePhotos({required ImageSource source}) async {
    final t = AppLocalizations.of(context)!;
    if (!_ensureSignedIn(t)) return;
    if (!FeatureGate.checkOrPrompt(
      context,
      ref,
      AppFeature.aiRecipeParserWeb,
    )) {
      return;
    }

    final files = <XFile>[];
    try {
      if (source == ImageSource.gallery) {
        final pickedList = await _imagePicker.pickMultiImage(limit: 6);
        files.addAll(pickedList);
      } else {
        final captured = await _imagePicker.pickImage(source: source);
        if (captured != null) files.add(captured);
      }
    } catch (e, st) {
      Logger.warn('RecipeImportSheet: pickImage failed: $e\n$st');
      return;
    }
    if (files.isEmpty || !mounted) return;

    final parts = <RecipeMediaPart>[];
    for (final file in files.take(6)) {
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) continue;
      final mimeType = recipeImportMimeTypeForPath(
        file.name.isNotEmpty ? file.name : file.path,
        kind: RecipeLocalMediaKind.image,
      );
      parts.add(RecipeMediaPart(bytes: bytes, mimeType: mimeType));
    }
    if (parts.isEmpty || !mounted) return;

    final cost = AiCreditPolicy.costFor(AiCreditAction.recipeTextImport);
    final snapshot = ref.read(aiCreditSnapshotProvider).asData?.value;
    final confirmed = await confirmAiCreditSpend(
      context,
      t: t,
      action: t.recipeParser,
      cost: cost,
      detail: t.recipeImportCreditHint(cost),
      currentTier: snapshot?.tier,
      remainingSparks: snapshot?.totalAvailableCredits,
    );
    if (!confirmed || !mounted) return;

    await ref
        .read(recipeParserControllerProvider.notifier)
        .parseLocalImages(
          images: parts,
          locale: Localizations.localeOf(context).languageCode,
        );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final state = ref.watch(recipeParserControllerProvider);
    final creditSnapshot = ref.watch(aiCreditSnapshotProvider).asData?.value;

    ref.listen<AsyncValue<RecipeImportJob?>>(recipeParserControllerProvider, (
      _,
      next,
    ) {
      final job = next.asData?.value;
      if (job != null &&
          job.status == RecipeImportStatus.needsMoreContent &&
          _trackedFallbackJobIds.add(job.id)) {
        final lower = _inputController.text.toLowerCase();
        final platform = lower.contains('tiktok')
            ? 'tiktok'
            : (lower.contains('instagram')
                  ? 'instagram'
                  : (lower.contains('youtu') ? 'youtube' : 'other'));
        try {
          ref
              .read(kitchenMetricsTrackerProvider)
              .trackImportFallbackShown(
                platform: platform,
                reason: 'needs_more_content',
              );
        } catch (_) {}
      }
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (creditSnapshot != null) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SleraBadge(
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
                const EarnAiCreditsAdButton(compact: true),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        SmartParserField(
          controller: _inputController,
          focusNode: _inputFocusNode,
          hintText: t.pasteLinkOrText,
          isProcessing: state.maybeWhen(
            data: (job) => job?.isBusy ?? false,
            orElse: () => false,
          ),
          keyboardType: TextInputType.multiline,
          minLines: 1,
          maxLines: 5,
          textInputAction: TextInputAction.go,
          onParsed: (input) {
            _parseWithSpendConfirmation(input);
          },
        ),
        if (!state.maybeWhen(
          data: (job) => job?.isBusy ?? false,
          orElse: () => false,
        )) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                SleraButton.tonal(
                  size: SleraButtonSize.small,
                  icon: const AppIcon(
                    AppIcons.copy,
                    size: AppIconSize.inline,
                  ),
                  label: t.pasteLink,
                  onPressed: _pasteFromClipboard,
                ),
                SleraButton.tonal(
                  size: SleraButtonSize.small,
                  icon: const AppIcon(
                    AppIcons.camera,
                    size: AppIconSize.inline,
                  ),
                  label: t.importFromPhoto,
                  onPressed: () async {
                    if (kIsWeb) {
                      await _pickAndParsePhotos(source: ImageSource.gallery);
                      return;
                    }
                    final source = await AppBottomSheet.showImageSourcePicker(
                      context,
                      title: t.importFromPhoto,
                    );
                    if (source == null || !mounted) return;
                    await _pickAndParsePhotos(source: source);
                  },
                ),
                SleraButton.tonal(
                  size: SleraButtonSize.small,
                  icon: const AppIcon(
                    AppIcons.docText,
                    size: AppIconSize.inline,
                  ),
                  label: t.importBackupButton,
                  onPressed: _pickAndImportBackupFile,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        state.when(
          data: (job) => _ImportStatus(
            job: job,
            t: t,
            onUploadVideo: _pickAndParseVideo,
            onUploadPhotos: () =>
                _pickAndParsePhotos(source: ImageSource.gallery),
            onPasteCaption: _pasteFromClipboard,
            onDismissFallback: () =>
                ref.read(recipeParserControllerProvider.notifier).reset(),
          ),
          loading: () => Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: _StatusRow(text: t.parsingInBackground),
          ),
          error: (err, _) => Text(
            err.toString(),
            style: AppTypography.footnote.copyWith(color: ext.errorText),
          ),
        ),
        state.maybeWhen(
          data: (job) {
            if (job == null) return const SizedBox.shrink();
            if (_lastJobId != job.id) {
              _lastJobId = job.id;
              _selectedMultiIndex = 0;
              _savedMultiRecipeIds.clear();
            }
            final recipes = job.allParsedRecipes;
            if (recipes.isEmpty) return const SizedBox.shrink();
            final safeIndex = _selectedMultiIndex.clamp(0, recipes.length - 1);
            final selectedRecipe = recipes[safeIndex];
            final importedIds = job.allImportedRecipeIds;
            final selectedImportedId = (safeIndex < importedIds.length
                    ? importedIds[safeIndex]
                    : (safeIndex == 0 ? job.importedRecipeId : null)) ??
                _savedMultiRecipeIds[safeIndex];

            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (recipes.length > 1) ...[
                    Row(
                      children: [
                        SleraBadge(
                          icon: AppIcons.aiSparkles,
                          label: t.multiRecipeFoundCount(recipes.length),
                          tone: SleraBadgeTone.ai,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          for (var i = 0; i < recipes.length; i++) ...[
                            if (i > 0) const SizedBox(width: AppSpacing.xs),
                            SleraFilterChip(
                              selected: i == safeIndex,
                              label: '${i + 1}. ${recipes[i].title}',
                              onSelected: () {
                                setState(() => _selectedMultiIndex = i);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  _ParsedRecipePreview(
                    recipe: selectedRecipe,
                    reusedExistingRecipe: job.reusedExistingRecipe,
                    sourceJobId: job.id,
                    status: job.status,
                    importedRecipeId: selectedImportedId,
                    totalRecipes: recipes.length,
                    onRecipeSaved: (id) {
                      setState(() => _savedMultiRecipeIds[safeIndex] = id);
                    },
                    nationalPriceEstimates: safeIndex == 0
                        ? job.nationalPriceEstimates
                        : const [],
                  ),
                ],
              ),
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _LastSucceededImportCard extends ConsumerWidget {
  const _LastSucceededImportCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(lastSucceededImportProvider);
    if (last == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: SleraCard.outlined(
        borderColor: ext.successText.withValues(alpha: 0.4),
        color: ext.successBg,
        borderRadius: AppRadius.md,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            if (last.imageUrl != null && last.imageUrl!.trim().isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: RecipeImage(
                  url: last.imageUrl!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ] else ...[
              AppIcon(
                AppIcons.checkCircle,
                selected: true,
                color: ext.successText,
                size: AppIconSize.control,
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Localizations.localeOf(context).languageCode.startsWith('id')
                        ? 'Terakhir diimpor'
                        : 'Last imported',
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: ext.successText,
                    ),
                  ),
                  Text(
                    last.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            SleraButton.filled(
              size: SleraButtonSize.small,
              label: t.openRecipe,
              onPressed: () {
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push(RouteNames.recipeDetailPath(last.id));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ImportSheetActions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recipeParserControllerProvider);
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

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
                  foregroundColor: ext.errorText,
                  size: SleraButtonSize.small,
                ),
                const SizedBox(width: AppSpacing.xs),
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
  const _ImportStatus({
    required this.job,
    required this.t,
    this.onUploadVideo,
    this.onUploadPhotos,
    this.onPasteCaption,
    this.onDismissFallback,
  });

  final RecipeImportJob? job;
  final AppLocalizations t;
  final VoidCallback? onUploadVideo;
  final VoidCallback? onUploadPhotos;
  final VoidCallback? onPasteCaption;
  final VoidCallback? onDismissFallback;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    if (job == null || job!.status == RecipeImportStatus.idle) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _LastSucceededImportCard(),
          Text(
            t.recipeImportHint,
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            t.importBackupHint,
            style: AppTypography.caption1.copyWith(color: ext.textTertiary),
          ),
        ],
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

    if (job!.status == RecipeImportStatus.needsMoreContent) {
      return SleraCard.tonal(
        borderRadius: AppRadius.card,
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(
                  AppIcons.video,
                  color: ext.primaryText,
                  size: AppIconSize.control,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    t.recipeImportSocialFallbackTitle,
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
                if (onDismissFallback != null)
                  SleraIconButton.ghost(
                    appIcon: AppIcons.close,
                    size: SleraIconButtonSize.small,
                    onPressed: onDismissFallback,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.recipeImportSocialFallbackBody,
              style: AppTypography.caption1.copyWith(
                color: ext.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (onUploadVideo != null)
                  SleraButton.filled(
                    size: SleraButtonSize.small,
                    icon: const AppIcon(
                      AppIcons.video,
                      size: AppIconSize.inline,
                    ),
                    label: t.recipeImportUploadVideoAction,
                    onPressed: onUploadVideo,
                  ),
                if (onUploadPhotos != null)
                  SleraButton.tonal(
                    size: SleraButtonSize.small,
                    icon: const AppIcon(
                      AppIcons.gallery,
                      size: AppIconSize.inline,
                    ),
                    label: t.recipeImportUploadScreenshotsAction,
                    onPressed: onUploadPhotos,
                  ),
                if (onPasteCaption != null)
                  SleraButton.tonal(
                    size: SleraButtonSize.small,
                    icon: const AppIcon(
                      AppIcons.copy,
                      size: AppIconSize.inline,
                    ),
                    label: t.recipeImportPasteCaptionAction,
                    onPressed: onPasteCaption,
                  ),
              ],
            ),
          ],
        ),
      );
    }

    if (job!.status == RecipeImportStatus.error ||
        job!.status == RecipeImportStatus.importError) {
      final rawError = job!.error ?? t.failedToParse;
      final isGuestLimit = rawError.contains('GUEST_AI_LIMIT_REACHED');
      final isGuestDisabled = rawError.contains('GUEST_AI_DISABLED');
      final displayError = isGuestLimit
          ? t.guestUpgradeBodyLimit
          : (isGuestDisabled ? t.guestUpgradeBodyDisabled : rawError);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                AppIcons.error,
                color: ext.errorText,
                size: AppIconSize.inline,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  displayError,
                  style: AppTypography.footnote.copyWith(color: ext.errorText),
                ),
              ),
            ],
          ),
          if (isGuestLimit || isGuestDisabled) ...[
            const SizedBox(height: AppSpacing.sm),
            SleraButton.filled(
              label: t.guestSaveProgressCta,
              size: SleraButtonSize.small,
              onPressed: () {
                final router = GoRouter.maybeOf(context);
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                final reason = isGuestLimit ? 'limit' : 'disabled';
                router?.push('${RouteNames.auth}?mode=register&reason=$reason');
              },
            ),
          ],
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
    final ext = AppThemeExtension.of(context);

    return Row(
      children: [
        const AppleLoadingIndicator.small(),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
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
    this.totalRecipes = 1,
    this.onRecipeSaved,
  });

  final Recipe recipe;
  final bool reusedExistingRecipe;
  final String sourceJobId;
  final RecipeImportStatus status;
  final String? importedRecipeId;
  final List<GeneratedIngredientPriceEstimate> nationalPriceEstimates;
  final int totalRecipes;
  final ValueChanged<String>? onRecipeSaved;

  @override
  ConsumerState<_ParsedRecipePreview> createState() =>
      _ParsedRecipePreviewState();
}

class _ParsedRecipePreviewState extends ConsumerState<_ParsedRecipePreview> {
  var _isImporting = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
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
                color: ext.primaryText,
                size: AppIconSize.control,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  reusedExistingRecipe
                      ? t.existingRecipeFound
                      : t.aiParsedResult,
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.primaryText,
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
          Text(
            recipe.title,
            style: AppTypography.title2Emphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
          if (recipe.sourceAuthor != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.byAuthor(recipe.sourceAuthor!),
              style: AppTypography.subheadline.copyWith(
                color: ext.primaryText,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            recipe.description,
            style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
          ),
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
                return SleraBadge(
                  label: capitalized,
                  tone: SleraBadgeTone.neutral,
                  compact: true,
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
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: recipe.hardware
                  .map(
                    (h) => SleraBadge(
                      label: h,
                      icon: AppIcons.cook,
                      tone: SleraBadgeTone.neutral,
                      compact: true,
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

                      final isPublicUrlImport =
                          (recipe.sourceUrl?.trim().isNotEmpty ?? false);
                      if (widget.totalRecipes > 1) {
                        widget.onRecipeSaved?.call(id);
                        setState(() => _isImporting = false);
                        SleraToast.success(
                          context,
                          isPublicUrlImport
                              ? t.recipeImported
                              : t.recipeSavedPrivately,
                          actionLabel: t.openRecipe,
                          openRoute: RouteNames.recipeDetailPath(id),
                        );
                        return;
                      }

                      // Record last succeeded import, reset job state to 0, and
                      // keep the user right where they are (no forced auto-nav).
                      ref.read(lastSucceededImportProvider.notifier).state = (
                        id: id,
                        title: recipe.title,
                        imageUrl: recipe.imageUrls.isNotEmpty
                            ? recipe.imageUrls.first
                            : null,
                        importedAt: DateTime.now(),
                      );
                      await controller.reset();
                      if (!context.mounted) return;

                      SleraToast.success(
                        context,
                        isPublicUrlImport
                            ? t.recipeImported
                            : t.recipeSavedPrivately,
                        actionLabel: t.openRecipe,
                        openRoute: RouteNames.recipeDetailPath(id),
                      );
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
                  : ((recipe.sourceUrl?.trim().isNotEmpty ?? false)
                        ? t.importToCommunity
                        : t.saveToMyRecipes),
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(
          AppIcons.tag,
          size: AppIconSize.inline,
          color: ext.primaryText,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.recipeImportPriceCoverageTitle,
                style: AppTypography.footnoteEmphasized.copyWith(
                  color: ext.primaryText,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.recipeImportPriceCoverageSummary(
                  formatAmount(coverage.subtotal),
                  coverage.pricedCount,
                  coverage.ingredientCount,
                ),
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              if (coverage.pricePerServing > 0)
                Text(
                  t.recipeCostPerServing(
                    formatAmount(coverage.pricePerServing),
                  ),
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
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
