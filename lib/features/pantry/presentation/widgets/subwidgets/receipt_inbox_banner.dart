import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../app/router/route_names.dart';
import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../../shared/widgets/layout/slera_card.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../domain/entities/receipt_intake_item.dart';
import '../../providers/receipt_inbox_provider.dart';

class ReceiptInboxBanner extends ConsumerWidget {
  const ReceiptInboxBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inboxAsync = ref.watch(receiptInboxProvider);

    return inboxAsync.when(
      data: (batches) {
        if (batches.isEmpty) return const SizedBox.shrink();
        final batch = batches.first;
        return _ReceiptInboxBatchCard(batch: batch);
      },
      loading: () => const SizedBox.shrink(),
      error: (e, s) => const SizedBox.shrink(),
    );
  }
}

class _ReceiptInboxBatchCard extends ConsumerWidget {
  const _ReceiptInboxBatchCard({required this.batch});

  final ReceiptIntakeBatch batch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final personalization =
        ref.watch(personalizationProvider).asData?.value ??
        UserPersonalization.empty();
    final formatter = personalization.currencyFormat;

    final channelName = switch (batch.channel.toLowerCase()) {
      'whatsapp' => 'WhatsApp',
      'telegram' => 'Telegram',
      _ => 'Forwarder',
    };

    final channelColor = switch (batch.channel.toLowerCase()) {
      'whatsapp' => AppColors.brandWhatsApp,
      'telegram' => AppColors.brandTelegram,
      _ => AppColors.info,
    };

    return SleraCard.elevated(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: channelColor.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: channelColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  CupertinoIcons.tray_arrow_down_fill,
                  size: 16,
                  color: channelColor,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: channelColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            channelName,
                            style: AppTypography.caption2.copyWith(
                              color: channelColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 9,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          batch.storeName,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${batch.itemCount} ${t.pantryAssetItemsCount(batch.itemCount)}'
                      '${batch.total > 0 ? ' • ${formatter.format(batch.total)}' : ''}',
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    CupertinoIcons.xmark,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  tooltip: t.receiptInboxDismiss,
                  onPressed: () {
                  ref
                      .read(receiptInboxControllerProvider)
                      .dismissBatch(
                        householdId: batch.householdId,
                        batchId: batch.id,
                      );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SleraButton.filled(
            label: t.receiptInboxReviewAction,
            icon: const Icon(CupertinoIcons.checkmark_alt, size: 16),
            width: double.infinity,
            backgroundColor: channelColor,
            onPressed: () async {
              await ref
                  .read(receiptInboxControllerProvider)
                  .applyBatchToShopping(batch);
              if (context.mounted) {
                SleraToast.success(
                  context,
                  t.receiptInboxAppliedToast(batch.itemCount, batch.storeName),
                  actionLabel: t.tapToView,
                  openRoute: '${RouteNames.kitchen}?tab=shopping',
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
