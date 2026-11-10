import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/modals/app_paywall_sheet.dart';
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
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final theme = Theme.of(context);

    final name = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        backgroundColor: theme.colorScheme.surface,
        title: Text(
          t.createKitchen,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: t.createKitchenHint,
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(
                      color: theme.dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(
                      color: theme.colorScheme.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return t.createKitchenHint;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurfaceVariant,
            ),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
            ),
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.pop(dialogCtx, controller.text.trim());
              }
            },
            child: Text(t.createKitchen),
          ),
        ],
      ),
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
            FilledButton.tonalIcon(
              onPressed: _isCreating ? null : _showCreateDialog,
              icon: _isCreating
                  ? const AppleLoadingIndicator(size: 16)
                  : const Icon(CupertinoIcons.plus, size: 18),
              label: Text(t.createKitchen),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else if (!isPro) ...[
            // Pro Upgrade Card
            Container(
              padding: const EdgeInsets.all(AppSpacing.cardPadding),
              decoration: BoxDecoration(
                color: appTheme.cardColor,
                borderRadius: AppRadius.cardRadius,
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.sparkles,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          t.multiKitchenProTitle,
                          style: AppTypography.subheadlineEmphasized.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    t.multiKitchenProDescription,
                    style: AppTypography.caption1.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => AppPaywallSheet.show(
                        context,
                        reason: t.multiKitchenProDescription,
                      ),
                      icon: const Icon(CupertinoIcons.arrow_up_circle, size: 16),
                      label: Text(t.upgradeToPro),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          // Link to Manage Settings
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              context.push(RouteNames.householdSettings);
            },
            icon: const Icon(CupertinoIcons.settings, size: 16),
            label: Text(t.householdSettings),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            ),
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
                child: Icon(
                  isActive
                      ? CupertinoIcons.house_fill
                      : CupertinoIcons.house,
                  color: isActive
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                  size: 20,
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
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.full),
                            ),
                            child: Text(
                              t.activeKitchen,
                              style: AppTypography.caption2.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${isOwner ? t.owner : t.members} • ${household.memberCount} member(s)',
                      style: AppTypography.caption1.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSwitching)
                const AppleLoadingIndicator(size: 18)
              else if (isActive)
                Icon(
                  CupertinoIcons.checkmark_alt_circle_fill,
                  color: theme.colorScheme.primary,
                  size: 22,
                )
              else
                Icon(
                  CupertinoIcons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
