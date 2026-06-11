import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/account_insights_cards.dart';

class AccountSettingsPage extends ConsumerWidget {
  const AccountSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final notifier = ref.read(authStateProvider.notifier);
    final theme = Theme.of(context);

    return SettingsDetailScaffold(
      title: t.accountSettingsTitle,
      children: [
        SettingsSurface(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: UserAvatar(url: user?.avatarUrl, radius: 24),
            title: Text(_displayName(t, user)),
            subtitle: Text(user?.email ?? t.notAuthenticated),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SettingsNavigationTile(
                icon: CupertinoIcons.pencil,
                title: t.editProfile,
                subtitle: user?.username.isNotEmpty == true
                    ? '@${user!.username}'
                    : null,
                enabled: user != null,
                onTap: () => context.push(RouteNames.editProfile),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: Icon(
                  user?.emailVerified == true
                      ? CupertinoIcons.checkmark_seal
                      : CupertinoIcons.exclamationmark_triangle,
                ),
                title: Text(user?.email ?? t.notAuthenticated),
                subtitle: Text(
                  user?.emailVerified == true
                      ? t.settingsEmailVerified
                      : t.verifyEmail,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.tonalIcon(
          onPressed: user == null
              ? null
              : () async {
                  await notifier.logout();
                  if (context.mounted) context.go(RouteNames.landing);
                },
          icon: const Icon(CupertinoIcons.square_arrow_right),
          label: Text(t.logout),
        ),
        const SizedBox(height: AppSpacing.base),
        TextButton.icon(
          onPressed: user == null
              ? null
              : () => _confirmDeleteAccount(context, notifier),
          icon: Icon(
            CupertinoIcons.person_badge_minus,
            color: theme.colorScheme.error,
          ),
          label: Text(
            t.deleteAccount,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    AuthNotifier notifier,
  ) async {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.deleteAccount),
        content: Text(t.deleteAccountConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            child: Text(t.delete),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await notifier.deleteAccount();
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.deleteAccountSuccess)));
      context.go(RouteNames.landing);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.errorSomethingWentWrong)));
    }
  }
}

class PreferencesSettingsPage extends ConsumerWidget {
  const PreferencesSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);

    return SettingsDetailScaffold(
      title: t.preferencesSettingsTitle,
      children: [
        SettingsSurface(
          padding: EdgeInsets.zero,
          child: SettingsNavigationTile(
            icon: CupertinoIcons.slider_horizontal_3,
            title: t.personalization,
            subtitle: t.personalizationSubtitle,
            onTap: () =>
                context.push('${RouteNames.personalization}?source=settings'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t.language, style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Locale>(
                    value: locale,
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    dropdownColor: theme.colorScheme.surface,
                    icon: const Icon(CupertinoIcons.chevron_down, size: 16),
                    onChanged: (value) {
                      if (value == null) return;
                      ref.read(appSettingsProvider.notifier).setLocale(value);
                    },
                    items: [
                      DropdownMenuItem(
                        value: const Locale('en'),
                        child: Text(
                          t.english,
                          style: AppTypography.subheadline,
                        ),
                      ),
                      DropdownMenuItem(
                        value: const Locale('id'),
                        child: Text(
                          t.indonesian,
                          style: AppTypography.subheadline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t.theme, style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              CupertinoSlidingSegmentedControl<ThemeMode>(
                groupValue: themeMode,
                children: {
                  ThemeMode.system: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(t.systemTheme),
                  ),
                  ThemeMode.light: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(t.lightTheme),
                  ),
                  ThemeMode.dark: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(t.darkTheme),
                  ),
                },
                onValueChanged: (value) {
                  if (value == null) return;
                  ref.read(appSettingsProvider.notifier).setThemeMode(value);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AiCreditsSettingsPage extends StatelessWidget {
  const AiCreditsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SettingsDetailScaffold(
      title: t.aiCreditMeterTitle,
      children: const [AiCreditMeterCard()],
    );
  }
}

class BumbuPointsSettingsPage extends StatelessWidget {
  const BumbuPointsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return SettingsDetailScaffold(
      title: t.rewardsTitle,
      children: const [RewardSummaryCard()],
    );
  }
}

class PrivacySafetySettingsPage extends ConsumerWidget {
  const PrivacySafetySettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;

    return SettingsDetailScaffold(
      title: t.privacySafetySettingsTitle,
      children: [
        SettingsSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SettingsInfoTile(
                icon: CupertinoIcons.eye_slash,
                title: t.blockedUsers,
                subtitle: t.blockedUsersSubtitle,
              ),
              const Divider(height: 1, indent: 56),
              SettingsInfoTile(
                icon: CupertinoIcons.flag,
                title: t.reports,
                subtitle: t.reportsSubtitle,
              ),
              const Divider(height: 1, indent: 56),
              SettingsInfoTile(
                icon: CupertinoIcons.doc_text,
                title: t.privacyPolicy,
                subtitle: t.privacyPolicySubtitle,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsSurface(
          child: Text(
            user == null ? t.notAuthenticated : t.privacyRulesSummary,
            style: AppTypography.footnote,
          ),
        ),
      ],
    );
  }
}

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return SettingsDetailScaffold(
      title: t.notifications,
      children: [
        SettingsSurface(
          padding: EdgeInsets.zero,
          child: SettingsNavigationTile(
            icon: CupertinoIcons.bell,
            title: t.notifications,
            subtitle: t.notificationSettingsSubtitle,
            onTap: () => context.push(RouteNames.notifications),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsSurface(
          child: Text(
            t.notificationSettingsFutureControls,
            style: AppTypography.footnote,
          ),
        ),
      ],
    );
  }
}

class BillingPlansSettingsPage extends StatelessWidget {
  const BillingPlansSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return SettingsDetailScaffold(
      title: t.billingPlansSettingsTitle,
      children: [
        SettingsSurface(
          padding: EdgeInsets.zero,
          child: SettingsNavigationTile(
            icon: CupertinoIcons.sparkles,
            title: t.aiCreditMeterTitle,
            subtitle: t.aiCreditMeterSubtitle,
            onTap: () => context.push(RouteNames.aiCreditsSettings),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.billingPlanStatus, style: AppTypography.headline),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.billingProviderNotConfigured,
                style: AppTypography.footnote,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SettingsDetailScaffold extends StatelessWidget {
  const SettingsDetailScaffold({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.large(
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            leading: IconButton(
              icon: const Icon(CupertinoIcons.back),
              onPressed: () => context.pop(),
            ),
            title: Text(title),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.base,
              AppSpacing.screenPadding,
              AppSpacing.huge + MediaQuery.of(context).padding.bottom,
            ),
            sliver: SliverList(delegate: SliverChildListDelegate(children)),
          ),
        ],
      ),
    );
  }
}

class SettingsSurface extends StatelessWidget {
  const SettingsSurface({required this.child, this.padding, super.key});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final appTheme = Theme.of(context).extension<AppThemeExtension>()!;

    return Material(
      color: appTheme.cardColor,
      borderRadius: AppRadius.cardRadius,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppSpacing.cardPadding),
        child: child,
      ),
    );
  }
}

class SettingsNavigationTile extends StatelessWidget {
  const SettingsNavigationTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.enabled = true,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(CupertinoIcons.chevron_forward, size: 18),
      onTap: enabled ? onTap : null,
    );
  }
}

class SettingsInfoTile extends StatelessWidget {
  const SettingsInfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
    );
  }
}

String _displayName(AppLocalizations t, AppUser? user) {
  if (user == null) return t.notAuthenticated;
  if (user.displayName.trim().isNotEmpty) return user.displayName.trim();
  if (user.username.trim().isNotEmpty) return user.username.trim();
  return user.email;
}

String settingsTierLabel(AppLocalizations t, SubscriptionTier tier) {
  return switch (tier) {
    SubscriptionTier.free => t.subscriptionFree,
    SubscriptionTier.plus => t.subscriptionPlus,
    SubscriptionTier.pro => t.subscriptionPro,
  };
}
