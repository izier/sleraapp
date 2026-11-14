import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/household_invitation.dart';
import '../../../profile/presentation/providers/household_invitation_provider.dart';

class PendingHouseholdInviteBanner extends ConsumerStatefulWidget {
  const PendingHouseholdInviteBanner({
    super.key,
    required this.invite,
  });

  final HouseholdInvitation invite;

  @override
  ConsumerState<PendingHouseholdInviteBanner> createState() =>
      _PendingHouseholdInviteBannerState();
}

class _PendingHouseholdInviteBannerState
    extends ConsumerState<PendingHouseholdInviteBanner> {
  bool _isProcessing = false;

  Future<void> _accept() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    final t = AppLocalizations.of(context)!;

    try {
      await ref
          .read(householdInvitationServiceProvider)
          .acceptInvite(widget.invite.id);
      await ref.read(authStateProvider.notifier).refreshProfile();
      if (mounted) {
        SleraToast.success(
          context,
          t.inviteAccepted(widget.invite.householdName),
          actionLabel: t.tapToView,
          openRoute: RouteNames.householdSettings,
        );
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _decline() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    final t = AppLocalizations.of(context)!;

    try {
      await ref
          .read(householdInvitationServiceProvider)
          .declineInvite(widget.invite.id);
      if (mounted) {
        SleraToast.info(context, t.inviteDeclined);
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final t = AppLocalizations.of(context)!;

    return SleraCard.outlined(
      borderColor: theme.colorScheme.primary.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.people,
                    selected: true,
                    color: theme.colorScheme.primary,
                    size: AppIconSize.control,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.kitchenInviteBannerTitle,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: appTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      t.kitchenInviteBannerBody(
                        widget.invite.inviterName,
                        widget.invite.householdName,
                      ),
                      style: AppTypography.footnote.copyWith(
                        color: appTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isProcessing)
                const Padding(
                  padding: EdgeInsets.only(left: AppSpacing.xs),
                  child: AppleLoadingIndicator(size: 16),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SleraButton.ghost(
                size: SleraButtonSize.small,
                label: t.declineInvite,
                foregroundColor: appTheme.textSecondary,
                onPressed: _isProcessing ? null : _decline,
              ),
              const SizedBox(width: AppSpacing.xs),
              SleraButton.tonal(
                size: SleraButtonSize.small,
                label: t.acceptInvite,
                onPressed: _isProcessing ? null : _accept,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
