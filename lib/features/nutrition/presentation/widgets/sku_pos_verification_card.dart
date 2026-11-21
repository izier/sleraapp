import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final chain = ProductSku.normalizeStoreChain(storeName);
    final chainLabel = chain.replaceAll('_', ' ').toUpperCase();

    return SleraCard.outlined(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      borderRadius: AppRadius.lg,
      color: ext.surfaceAltColor,
      borderColor: ext.tonalBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Chain badge & New Format Indicator
          Row(
            children: [
              SleraBadge(
                label: chainLabel,
                tone: SleraBadgeTone.primary,
                solid: true,
                compact: true,
              ),
              const SizedBox(width: AppSpacing.xs),
              SleraBadge(
                label: t.newStoreFormatBadge,
                tone: SleraBadgeTone.warning,
                compact: true,
              ),
              const Spacer(),
              if (observedPrice != null && observedPrice! > 0)
                Text(
                  '$currency ${observedPrice!.toInt()}',
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.priceColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Raw POS Line
          Text(
            '"$rawLine"',
            style: AppTypography.title3Emphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            t.confirmStoreFormatSubtitle,
            style: AppTypography.caption1.copyWith(
              color: ext.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Suggested SKU mapping target
          SleraCard.elevated(
            borderRadius: AppRadius.md,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.pantry,
                  selected: true,
                  size: AppIconSize.nav,
                  color: ext.primaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        suggestedSku.displayName,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      Text(
                        '${suggestedSku.brand} • ${suggestedSku.category}',
                        style: AppTypography.caption2.copyWith(
                          color: ext.textSecondary,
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
                child: SleraButton.filled(
                  onPressed: isSubmitting ? null : onConfirm,
                  isLoading: isSubmitting,
                  icon: const AppIcon(AppIcons.check, size: AppIconSize.inline),
                  label: observedPrice != null && observedPrice! > 0
                      ? t.confirmAndSavePrice
                      : t.confirmStoreFormat,
                  width: double.infinity,
                ),
              ),
              if (onReject != null) ...[
                const SizedBox(width: AppSpacing.sm),
                SleraIconButton.ghost(
                  onPressed: isSubmitting ? null : onReject,
                  appIcon: AppIcons.close,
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
