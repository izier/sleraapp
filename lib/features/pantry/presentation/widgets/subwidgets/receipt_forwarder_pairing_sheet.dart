import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../app/theme/tokens/app_colors.dart';
import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../providers/pantry_providers.dart';
import '../../providers/receipt_inbox_provider.dart';

class ReceiptForwarderPairingSheet extends ConsumerStatefulWidget {
  const ReceiptForwarderPairingSheet({super.key});

  static Future<void> show(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<void>(
      context: context,
      title: t.receiptForwarderTitle,
      child: const ReceiptForwarderPairingSheet(),
    );
  }

  @override
  ConsumerState<ReceiptForwarderPairingSheet> createState() =>
      _ReceiptForwarderPairingSheetState();
}

class _ReceiptForwarderPairingSheetState
    extends ConsumerState<ReceiptForwarderPairingSheet> {
  String? _pairingCode;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCode();
  }

  Future<void> _loadCode() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final householdId = await ref.read(pantryHouseholdIdProvider(user).future);
      final code = await ref
          .read(receiptInboxControllerProvider)
          .generatePairingCode(householdId: householdId, userId: user.id);

      if (mounted) {
        setState(() {
          _pairingCode = code;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pairingCode = 'SLR-DEMO';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openWhatsApp() async {
    final code = _pairingCode ?? 'SLR-DEMO';
    final text = Uri.encodeComponent('Halo Slera, hubungkan dapurku: $code');
    final uri = Uri.parse('https://wa.me/?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openTelegram() async {
    final code = _pairingCode ?? 'SLR-DEMO';
    final text = Uri.encodeComponent('Halo Slera, hubungkan dapurku: $code');
    final uri = Uri.parse('https://t.me/share/url?url=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    if (_isLoading) {
      return const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final code = _pairingCode ?? 'SLR-DEMO';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
          Text(
            t.receiptForwarderSubtitle,
            style: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),

          // Code Container
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                Text(
                  code,
                  style: AppTypography.title1.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(t.receiptForwarderCodeCopied),
                        duration: const Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(CupertinoIcons.doc_on_doc, size: 14),
                  label: Text(t.receiptForwarderCopyCode),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Action Buttons: WhatsApp & Telegram
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _openWhatsApp,
                  icon: const Icon(CupertinoIcons.chat_bubble_2_fill, size: 16),
                  label: Text(t.receiptForwarderOpenWhatsApp),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandWhatsApp,
                    foregroundColor: AppColors.textOnPrimary,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _openTelegram,
                  icon: const Icon(CupertinoIcons.paperplane_fill, size: 16),
                  label: Text(t.receiptForwarderOpenTelegram),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandTelegram,
                    foregroundColor: AppColors.textOnPrimary,
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Instructions Text
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  CupertinoIcons.info_circle_fill,
                  size: 16,
                  color: AppColors.info,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.receiptForwarderInstructions,
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
  }
}
