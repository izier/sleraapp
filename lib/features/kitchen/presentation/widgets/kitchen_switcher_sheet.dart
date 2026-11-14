import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/modals/app_paywall_sheet.dart';
import '../../../../shared/widgets/modals/slera_text_input_dialog.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../profile/domain/entities/household.dart';
import '../../../profile/presentation/providers/household_provider.dart';

class KitchenSwitcherSheet extends ConsumerStatefulWidget {
  const KitchenSwitcherSheet({super.key});

  static Future<void> show(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<void>(
      context: context,
      title: t.switchKitchen,
      child: const KitchenSwitcherSheet(),
    );
  }

  @override
  ConsumerState<KitchenSwitcherSheet> createState() =>
      _KitchenSwitcherSheetState();
}

class _KitchenSwitcherSheetState extends ConsumerState<KitchenSwitcherSheet> {
  String? _switchingId;
  bool _isCreating = false;

  Future<void> _switchKitchen(String householdId) async {
    if (_switchingId != null) return;
    setState(() => _switchingId = householdId);

    try {
      HapticFeedback.selectionClick();
      await ref
          .read(householdServiceProvider)
          .switchHousehold(householdId);
      await ref.read(authStateProvider.notifier).refreshProfile();
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } finally {
      if (mounted) setState(() => _switchingId = null);
    }
  }

  Future<void> _showCreateDialog() async {
    final t = AppLocalizations.of(context)!;
    final name = await showSleraTextInputDialog(
      context,
      title: t.createKitchen,
      hintText: t.createKitchenHint,
      cancelLabel: t.cancel,
      confirmLabel: t.createKitchen,
      textCapitalization: TextCapitalization.words,
    );

    if (name != null && name.isNotEmpty && mounted) {
      setState(() => _isCreating = true);
      try {
        await ref
            .read(householdServiceProvider)
            .createHousehold(name);
        await ref.read(authStateProvider.notifier).refreshProfile();
        if (mounted) {
          SleraToast.success(
            context,
            t.createKitchenSuccess,
            actionLabel: t.tapToView,
            openRoute: RouteNames.householdSettings,
          );
          Navigator.pop(context);
        }
      } catch (_) {
        if (mounted) {
          SleraToast.error(context, t.errorSomethingWentWrong);
        }
      } finally {
        if (mounted) setState(() => _isCreating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final user = ref.watch(authStateProvider).value;

    if (user == null) {
      return const Center(child: AppleLoadingIndicator());
    }

    final householdsAsync = ref.watch(userHouseholdsProvider);
    final households = householdsAsync.value ?? const [];
    final entitlement = AiCreditPolicy.entitlementFor(user.subscriptionTier);
    final ownedCount = households.where((h) => h.isOwner(user.id)).length;
    final canCreateMore = ownedCount < entitlement.maxKitchens;
    final isPro = user.subscriptionTier == SubscriptionTier.pro;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (households.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Center(
                child: Text(
                  t.householdNoHousehold,
                  style: AppTypography.subheadline.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else ...[
            Text(
              t.yourKitchens,
              style: AppTypography.footnoteEmphasized.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final household in households) ...[
              _KitchenTile(
                household: household,
                isActive: household.id == user.currentHouseholdId,
                isSwitching: _switchingId == household.id,
                currentUserId: user.id,
                onTap: () => _switchKitchen(household.id),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          ],
          const SizedBox(height: AppSpacing.sm),

          // Create Kitchen Action
          if (canCreateMore) ...[
            SleraButton.tonal(
              width: double.infinity,
              isLoading: _isCreating,
              icon: const AppIcon(AppIcons.add, size: AppIconSize.inline),
              label: t.createKitchen,
              onPressed: _isCreating ? null : _showCreateDialog,
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else if (!isPro) ...[
            // Pro Upgrade Card
            SleraCard.outlined(
              borderColor: theme.colorScheme.primary.withValues(alpha: 0.25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppIcon(
                        AppIcons.aiSparkles,
                        color: theme.colorScheme.primary,
                        size: AppIconSize.control,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          t.multiKitchenProTitle,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: appTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    t.multiKitchenProDescription,
                    style: AppTypography.caption1.copyWith(
                      color: appTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SleraButton.filled(
                    width: double.infinity,
                    icon: const AppIcon(
                      AppIcons.arrowUp,
                      size: AppIconSize.inline,
                      color: AppColors.textOnPrimary,
                    ),
                    label: t.upgradeToPro,
                    onPressed: () => AppPaywallSheet.show(
                      context,
                      reason: t.multiKitchenProDescription,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Link to Manage Settings
          SleraButton.outlined(
            width: double.infinity,
            icon: AppIcon(
              AppIcons.settings,
              size: AppIconSize.inline,
              color: theme.colorScheme.primary,
            ),
            label: t.householdSettings,
            onPressed: () {
              Navigator.pop(context);
              context.push(RouteNames.householdSettings);
            },
          ),
          SizedBox(
            height: MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
          ),
        ],
      ),
    );
  }
}

class _KitchenTile extends StatelessWidget {
  const _KitchenTile({
    required this.household,
    required this.isActive,
    required this.isSwitching,
    required this.currentUserId,
    required this.onTap,
  });

  final Household household;
  final bool isActive;
  final bool isSwitching;
  final String currentUserId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final t = AppLocalizations.of(context)!;
    final isOwner = household.isOwner(currentUserId);

    return Material(
      color: isActive
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
          : appTheme.cardColor,
      borderRadius: AppRadius.cardRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isActive || isSwitching ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardRadius,
            border: Border.all(
              color: isActive
                  ? theme.colorScheme.primary.withValues(alpha: 0.45)
                  : theme.dividerColor.withValues(alpha: 0.15),
              width: isActive ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isActive
                      ? theme.colorScheme.primary.withValues(alpha: 0.15)
                      : theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: AppIcon(
                  AppIcons.home,
                  selected: isActive,
                  color: isActive
                      ? theme.colorScheme.primary
                      : appTheme.textSecondary,
                  size: AppIconSize.control,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            household.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.subheadlineEmphasized.copyWith(
                              color: appTheme.textPrimary,
                            ),
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(width: AppSpacing.xs),
                          SleraBadge(
                            label: t.activeKitchen,
                            tone: SleraBadgeTone.primary,
                            compact: true,
                            solid: true,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${isOwner ? t.owner : t.members} • ${household.memberCount} member(s)',
                      style: AppTypography.caption1.copyWith(
                        color: appTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSwitching)
                const AppleLoadingIndicator(size: 18)
              else if (isActive)
                AppIcon(
                  AppIcons.checkCircle,
                  selected: true,
                  color: theme.colorScheme.primary,
                  size: AppIconSize.nav - 2,
                )
              else
                AppIcon(
                  AppIcons.forward,
                  color: appTheme.textSecondary,
                  size: AppIconSize.inline,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
