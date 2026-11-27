import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../profile/domain/services/kitchen_savings_calculator.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/presentation/providers/recipe_cost_provider.dart';
import '../../../shopping/presentation/widgets/subwidgets/shopping_summary_card.dart';
import '../../../home/presentation/widgets/recipe_card.dart'
    show recipeTotalDurationLabel;

/// Immutable in-memory payload for rendering a vertical 9:16 Slera Cook Card.
/// Never persisted to Firestore `posts/{id}` documents.
class SleraCookCardData {
  const SleraCookCardData({
    required this.title,
    this.photoUrl,
    this.cookTimeLabel,
    this.homeCostPerServing,
    this.estimatedSavingsVsTakeout,
    this.currency,
    this.rescuedIngredients = const [],
    this.rating,
    this.tweakNote,
    this.authorName,
    this.sharePlateId,
    this.shareCaption,
  });

  final String title;
  final String? photoUrl;
  final String? cookTimeLabel;
  final double? homeCostPerServing;
  final double? estimatedSavingsVsTakeout;
  final String? currency;
  final List<String> rescuedIngredients;
  final double? rating;
  final String? tweakNote;
  final String? authorName;
  final String? sharePlateId;
  final String? shareCaption;

  bool get hasCostData =>
      homeCostPerServing != null && homeCostPerServing! > 0;

  bool get hasSavingsEstimate =>
      hasCostData &&
      estimatedSavingsVsTakeout != null &&
      estimatedSavingsVsTakeout! > 0;

  bool get hasRating => rating != null && rating! >= 1.0;

  bool get hasTweakNote => tweakNote != null && tweakNote!.trim().isNotEmpty;
}

/// Resolves in-memory [SleraCookCardData] from an optional [Recipe], cost
/// snapshot, and household [PantryLine] rescue candidates.
SleraCookCardData buildInMemoryCookCardData({
  required AppLocalizations t,
  required String fallbackTitle,
  String? photoUrl,
  Recipe? recipe,
  RecipeCostState? recipeCost,
  List<PantryLine> pantryLines = const [],
  UserPersonalization? personalization,
  double? rating,
  String? tweakNote,
  String? authorName,
  String? sharePlateId,
  String? shareCaption,
}) {
  final resolvedTitle = recipe != null && recipe.title.trim().isNotEmpty
      ? recipe.title.trim()
      : (fallbackTitle.trim().isNotEmpty ? fallbackTitle.trim() : t.recipe);

  final resolvedPhoto = (photoUrl?.trim().isNotEmpty == true)
      ? photoUrl!.trim()
      : (recipe?.mainImageUrl ??
            recipe?.thumbnailUrl ??
            (recipe != null && recipe.imageUrls.isNotEmpty
                ? recipe.imageUrls.first
                : null));

  final cookTimeLabel =
      recipe != null ? recipeTotalDurationLabel(t, recipe) : null;

  double? costPerServing;
  double? estimatedSavings;
  String? resolvedCurrency;

  if (recipe != null && recipeCost != null && recipeCost.totalCost > 0) {
    final servings = recipe.servings <= 0 ? 1 : recipe.servings;
    final scope = resolveRecipeCostScope(
      region: personalization?.region,
      currency: recipeCost.currency.isNotEmpty
          ? recipeCost.currency
          : personalization?.currency,
    );
    resolvedCurrency = scope.currency;
    costPerServing = recipeCost.totalCost / servings;
    estimatedSavings = KitchenSavingsCalculator.calculateCookSavings(
      homeCostTotal: recipeCost.totalCost,
      servings: servings,
      currency: scope.currency,
    );
  }

  final rescued = _resolveRescuedIngredients(
    recipe: recipe,
    pantryLines: pantryLines,
  );

  return SleraCookCardData(
    title: resolvedTitle,
    photoUrl: resolvedPhoto,
    cookTimeLabel: cookTimeLabel,
    homeCostPerServing: costPerServing,
    estimatedSavingsVsTakeout: estimatedSavings,
    currency: resolvedCurrency,
    rescuedIngredients: rescued,
    rating: rating,
    tweakNote: tweakNote,
    authorName: authorName,
    sharePlateId: sharePlateId,
    shareCaption: shareCaption,
  );
}

List<String> _resolveRescuedIngredients({
  Recipe? recipe,
  required List<PantryLine> pantryLines,
}) {
  if (pantryLines.isEmpty) return const [];
  final recipeIngredientIds = <String>{};
  if (recipe != null) {
    for (final ing in recipe.ingredients) {
      final canonical = (ing.ingredientId?.trim().isNotEmpty == true)
          ? ing.ingredientId!.trim().toLowerCase()
          : PantryIngredientIds.localFromDisplayName(ing.name).toLowerCase();
      if (canonical.isNotEmpty) {
        recipeIngredientIds.add(canonical);
      }
    }
  }

  final now = DateTime.now();
  final candidates = <String>[];
  final seen = <String>{};

  for (final line in pantryLines) {
    if (line.quantityValue <= 0) continue;
    final name = line.displayName.trim();
    if (name.isEmpty) continue;
    final idLower = line.ingredientId.trim().toLowerCase();
    final isLeftover =
        line.category == 'Leftovers' || idLower.startsWith('leftover_');
    final isExpiringSoon =
        line.expirationExpected != null &&
        line.expirationExpected!.difference(now).inDays <= 3 &&
        line.expirationExpected!.difference(now).inDays >= 0;

    final matchesRecipe =
        recipeIngredientIds.isEmpty || recipeIngredientIds.contains(idLower);

    if (matchesRecipe && (isLeftover || isExpiringSoon || recipe != null)) {
      final normalized = name.toLowerCase();
      if (seen.add(normalized)) {
        candidates.add(name);
      }
    }
    if (candidates.length >= 4) break;
  }

  return List.unmodifiable(candidates);
}

/// Vertical 9:16 Slera Cook Card canvas designed at `360 x 640` logical dp
/// (which captures to crisp `1080 x 1920` PNG at `pixelRatio: 3.0`).
class SleraCookCardCanvas extends StatelessWidget {
  const SleraCookCardCanvas({
    super.key,
    required this.data,
    this.personalization,
  });

  static const Size logicalSize = Size(360, 640);

  final SleraCookCardData data;
  final UserPersonalization? personalization;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final userPers = personalization ?? UserPersonalization.empty();

    final String? perServingLabel = data.hasCostData
        ? t.cookCardPerServingCost(
            formatShoppingCurrency(
              data.homeCostPerServing!,
              data.currency ?? userPers.currency,
              userPers,
            ),
          )
        : null;

    final String? savingsLabel = data.hasSavingsEstimate
        ? t.cookCardSavingsEstimate(
            formatShoppingCurrency(
              data.estimatedSavingsVsTakeout!,
              data.currency ?? userPers.currency,
              userPers,
            ),
          )
        : null;

    return SizedBox(
      width: logicalSize.width,
      height: logicalSize.height,
      child: AspectRatio(
        aspectRatio: 9 / 16,
        child: Container(
          color: ext.bgColor,
          padding: const EdgeInsets.all(AppSpacing.md20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Hero Dish Photo (9:16 top visual anchor) ────────────────
              Expanded(
                flex: 11,
                child: ClipRRect(
                  borderRadius: AppRadius.cardRadius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RecipeImage(
                        url: data.photoUrl,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        borderRadius: AppRadius.cardRadius,
                        memCacheWidthOverride: 1080,
                        usePlatformViewOnWeb: false,
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.transparent,
                                AppColors.overlayDark.withValues(alpha: 0.72),
                              ],
                              stops: const [0.55, 1.0],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.sm,
                        right: AppSpacing.sm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: ext.cardColor.withValues(alpha: 0.92),
                            borderRadius: AppRadius.pillRadius,
                            border: Border.all(color: ext.borderHairline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(
                                AppIcons.cook,
                                selected: true,
                                size: AppIconSize.xs,
                                color: ext.primaryText,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                'slera.app',
                                style: AppTypography.caption1Emphasized
                                    .copyWith(color: ext.primaryText),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (data.hasRating)
                        Positioned(
                          bottom: AppSpacing.sm,
                          left: AppSpacing.sm,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.overlayDark,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 1; i <= 5; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 2),
                                    child: AppIcon(
                                      AppIcons.star,
                                      selected: i <= data.rating!.round(),
                                      size: AppIconSize.xs,
                                      color: i <= data.rating!.round()
                                          ? ext.starColor
                                          : AppColors.textOnDark.withValues(
                                              alpha: 0.35,
                                            ),
                                    ),
                                  ),
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  data.rating!.toStringAsFixed(1),
                                  style: AppTypography.caption1Emphasized
                                      .copyWith(color: AppColors.textOnDark),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Dish Details Card ────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: ShapeDecoration(
                  color: ext.cardColor,
                  shape: SleraShapes.card(
                    side: BorderSide(color: ext.borderHairline),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      data.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title2Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    if (data.authorName != null &&
                        data.authorName!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        t.byAuthor(data.authorName!.trim()),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                    if ((data.cookTimeLabel != null &&
                            data.cookTimeLabel!.isNotEmpty) ||
                        perServingLabel != null ||
                        savingsLabel != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs6,
                        runSpacing: AppSpacing.xs6,
                        children: [
                          if (data.cookTimeLabel != null &&
                              data.cookTimeLabel!.isNotEmpty)
                            SleraBadge(
                              label: data.cookTimeLabel!,
                              tone: SleraBadgeTone.neutral,
                              icon: AppIcons.timer,
                              compact: true,
                            ),
                          if (perServingLabel != null)
                            SleraBadge(
                              label: perServingLabel,
                              tone: SleraBadgeTone.primary,
                              icon: AppIcons.tag,
                              compact: true,
                            ),
                          if (savingsLabel != null)
                            SleraBadge(
                              label: savingsLabel,
                              tone: SleraBadgeTone.success,
                              icon: AppIcons.tasteRescue,
                              compact: true,
                            ),
                        ],
                      ),
                    ],
                    if (data.rescuedIngredients.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        t.cookCardRescuedIngredients,
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final item in data.rescuedIngredients.take(4))
                            SleraBadge(
                              label: item,
                              tone: SleraBadgeTone.success,
                              compact: true,
                            ),
                        ],
                      ),
                    ],
                    if (data.hasTweakNote) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs6,
                        ),
                        decoration: BoxDecoration(
                          color: ext.tonalBg,
                          borderRadius: AppRadius.smRadius,
                          border: Border.all(color: ext.tonalBorder),
                        ),
                        child: Text(
                          '${t.plateTweakPrefix}: ${data.tweakNote!.trim()}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption1.copyWith(
                            color: ext.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // ── Footer Brand Strip ───────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.cookCardFooterTagline,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.textSecondary,
                    ),
                  ),
                  Text(
                    'slera.app',
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive preview & PNG Story export modal sheet for [SleraCookCardCanvas].
class SleraCookCardPreviewSheet extends ConsumerStatefulWidget {
  const SleraCookCardPreviewSheet({
    super.key,
    required this.data,
  });

  final SleraCookCardData data;

  static Future<void> show(
    BuildContext context, {
    required SleraCookCardData data,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<void>(
      context: context,
      title: t.cookCardPreviewTitle,
      useNavbarPadding: true,
      child: SleraCookCardPreviewSheet(data: data),
    );
  }

  @override
  ConsumerState<SleraCookCardPreviewSheet> createState() =>
      _SleraCookCardPreviewSheetState();
}

class _SleraCookCardPreviewSheetState
    extends ConsumerState<SleraCookCardPreviewSheet> {
  final GlobalKey _repaintKey = GlobalKey();
  bool _isExporting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ShareCardService.preloadImageIfPresent(context, widget.data.photoUrl);
  }

  Future<void> _exportStory() async {
    if (_isExporting) return;
    final t = AppLocalizations.of(context)!;
    setState(() => _isExporting = true);

    try {
      final bytes = await ShareCardService.captureCookCardPng(
        context: context,
        repaintKey: _repaintKey,
        photoUrl: widget.data.photoUrl,
      );
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        SleraToast.error(context, t.cookCardExportFailed);
        return;
      }
      final shared = await ShareCardService.shareStoryImage(
        context,
        imageBytes: bytes,
        title: widget.data.title,
        caption: widget.data.shareCaption ?? widget.data.title,
      );
      if (!mounted) return;
      if (!shared) {
        SleraToast.error(context, t.cookCardExportFailed);
      } else if (kIsWeb) {
        SleraToast.success(context, t.cookCardDownloaded);
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.cookCardExportFailed);
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final personalization = ref.watch(personalizationProvider).asData?.value;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: ClipRRect(
              borderRadius: AppRadius.cardRadius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: ext.borderHairline),
                  borderRadius: AppRadius.cardRadius,
                ),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: RepaintBoundary(
                    key: _repaintKey,
                    child: SleraCookCardCanvas(
                      data: widget.data,
                      personalization: personalization,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SleraButton.filled(
          label: t.cookCardShareStoryAction,
          icon: const AppIcon(AppIcons.share, size: AppIconSize.inline),
          isLoading: _isExporting,
          width: double.infinity,
          onPressed: _isExporting ? null : _exportStory,
        ),
        if (widget.data.sharePlateId != null &&
            widget.data.sharePlateId!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          SleraButton.outlined(
            label: t.cookCardShareLinkAction,
            icon: const AppIcon(AppIcons.link, size: AppIconSize.inline),
            width: double.infinity,
            onPressed: _isExporting
                ? null
                : () => ShareCardService.sharePlate(
                    context,
                    plateId: widget.data.sharePlateId!,
                    recipeTitle: widget.data.title,
                    authorName: widget.data.authorName ?? 'Chef',
                    caption: widget.data.shareCaption,
                  ),
          ),
        ],
      ],
    );
  }
}
