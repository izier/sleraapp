import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(t.inviteAccepted(widget.invite.householdName)),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.inviteDeclined)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
        );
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

    return Container(
      decoration: BoxDecoration(
        color: appTheme.cardColor,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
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
                child: Icon(
                  CupertinoIcons.person_2_fill,
                  color: theme.colorScheme.primary,
                  size: 20,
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
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.kitchenInviteBannerBody(
                        widget.invite.inviterName,
                        widget.invite.householdName,
                      ),
                      style: AppTypography.footnote.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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
              TextButton(
                onPressed: _isProcessing ? null : _decline,
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.onSurfaceVariant,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                ),
                child: Text(t.declineInvite),
              ),
              const SizedBox(width: AppSpacing.xs),
              FilledButton.tonal(
                onPressed: _isProcessing ? null : _accept,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                ),
                child: Text(t.acceptInvite),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
