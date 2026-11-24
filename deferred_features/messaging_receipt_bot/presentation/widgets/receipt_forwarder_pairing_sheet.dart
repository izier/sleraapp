import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../../shared/utils/auth_action_guard.dart';
import '../../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../../shared/widgets/layout/slera_card.dart';
import '../../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../providers/pantry_providers.dart';
import '../../providers/receipt_inbox_provider.dart';

class ReceiptForwarderPairingSheet extends ConsumerStatefulWidget {
  const ReceiptForwarderPairingSheet({super.key});

  static Future<void> show(BuildContext context) {
    if (!requireSignedInContext(context)) return Future.value();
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
      final householdId = await ref.read(
        pantryHouseholdIdProvider((
          userId: user.id,
          currentHouseholdId: user.currentHouseholdId,
        )).future,
      );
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
    final ext = AppThemeExtension.of(context);

    if (_isLoading) {
      return const SizedBox(
        height: 200,
        child: Center(child: AppleLoadingIndicator()),
      );
    }

    final code = _pairingCode ?? 'SLR-DEMO';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          t.receiptForwarderSubtitle,
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),

        // Code Container
        SleraCard.filled(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          borderRadius: AppRadius.lg,
          borderColor: ext.borderHairline,
          child: Column(
            children: [
              Text(
                code,
                style: AppTypography.title1Emphasized.copyWith(
                  letterSpacing: 4,
                  color: ext.primaryText,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SleraButton.ghost(
                size: SleraButtonSize.small,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  SleraToast.success(context, t.receiptForwarderCodeCopied);
                },
                icon: const AppIcon(AppIcons.copy, size: AppIconSize.xs),
                label: t.receiptForwarderCopyCode,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Action Buttons: WhatsApp & Telegram
        Row(
          children: [
            Expanded(
              child: SleraButton.filled(
                width: double.infinity,
                size: SleraButtonSize.small,
                backgroundColor: AppColors.brandWhatsApp,
                foregroundColor: AppColors.textOnPrimary,
                icon: const AppIcon(
                  AppIcons.chat,
                  selected: true,
                  size: AppIconSize.inline,
                  color: AppColors.textOnPrimary,
                ),
                label: t.receiptForwarderOpenWhatsApp,
                onPressed: _openWhatsApp,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SleraButton.filled(
                width: double.infinity,
                size: SleraButtonSize.small,
                backgroundColor: AppColors.brandTelegram,
                foregroundColor: AppColors.textOnPrimary,
                icon: const AppIcon(
                  AppIcons.send,
                  selected: true,
                  size: AppIconSize.inline,
                  color: AppColors.textOnPrimary,
                ),
                label: t.receiptForwarderOpenTelegram,
                onPressed: _openTelegram,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Instructions Text
        SleraCard.filled(
          padding: const EdgeInsets.all(AppSpacing.sm),
          borderRadius: AppRadius.md,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                AppIcons.info,
                selected: true,
                size: AppIconSize.inline,
                color: ext.infoText,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  t.receiptForwarderInstructions,
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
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
