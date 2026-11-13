import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../domain/entities/product_sku.dart';

/// Card presented to users for Option B: Assisted Store POS Format Verification.
/// Allows the user to confirm that an abbreviated receipt line corresponds
/// to a canonical FMCG product SKU, immediately registering the format and price telemetry.
class SkuPosVerificationCard extends StatelessWidget {
  const SkuPosVerificationCard({
    super.key,
    required this.rawLine,
    required this.storeName,
    required this.suggestedSku,
    this.observedPrice,
    this.currency = 'IDR',
    this.confidence = 0.85,
    this.isSubmitting = false,
    required this.onConfirm,
    this.onReject,
  });

  final String rawLine;
  final String storeName;
  final ProductSku suggestedSku;
  final double? observedPrice;
  final String currency;
  final double confidence;
  final bool isSubmitting;
  final VoidCallback onConfirm;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final chain = ProductSku.normalizeStoreChain(storeName);
    final chainLabel = chain.replaceAll('_', ' ').toUpperCase();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Chain badge & New Format Indicator
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs / 2,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  chainLabel,
                  style: AppTypography.caption2.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs / 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  t.newStoreFormatBadge,
                  style: AppTypography.caption2.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              if (observedPrice != null && observedPrice! > 0)
                Text(
                  '$currency ${observedPrice!.toInt()}',
                  style: AppTypography.labelMedium.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Raw POS Line
          Text(
            '"$rawLine"',
            style: AppTypography.title3.copyWith(
              letterSpacing: 0.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            t.confirmStoreFormatSubtitle,
            style: AppTypography.caption1.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Suggested SKU mapping target
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.cube_box_fill,
                  size: 24,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        suggestedSku.displayName,
                        style: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${suggestedSku.brand} • ${suggestedSku.category}',
                        style: AppTypography.caption2.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isSubmitting ? null : onConfirm,
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: AppleLoadingIndicator(),
                        )
                      : const Icon(CupertinoIcons.checkmark_alt, size: 18),
                  label: Text(
                    observedPrice != null && observedPrice! > 0
                        ? t.confirmAndSavePrice
                        : t.confirmStoreFormat,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ),
              if (onReject != null) ...[
                const SizedBox(width: AppSpacing.sm),
                IconButton(
                  onPressed: isSubmitting ? null : onReject,
                  icon: const Icon(CupertinoIcons.xmark, size: 18),
                  tooltip: t.cancel,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
