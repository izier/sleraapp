import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'settings_detail_pages.dart';

class ProfileMenuPage extends ConsumerWidget {
  const ProfileMenuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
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
            title: Text(t.settings),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.base,
              AppSpacing.screenPadding,
              AppSpacing.huge + MediaQuery.of(context).padding.bottom,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _ProfileSummaryCard(user: user),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _CompactSettingCard(
                        icon: CupertinoIcons.sparkles,
                        title: t.aiCreditMeterTitle,
                        value: user == null
                            ? t.notAuthenticated
                            : settingsTierLabel(t, user.subscriptionTier),
                        onTap: () => context.push(RouteNames.aiCreditsSettings),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _CompactSettingCard(
                        icon: CupertinoIcons.gift,
                        title: t.rewardsTitle,
                        value: user == null ? '-' : '${user.points}',
                        onTap: () =>
                            context.push(RouteNames.bumbuPointsSettings),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SettingsSurface(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SettingsNavigationTile(
                        icon: CupertinoIcons.person_crop_circle,
                        title: t.accountSettingsTitle,
                        subtitle: user?.email,
                        enabled: user != null,
                        onTap: () => context.push(RouteNames.accountSettings),
                      ),
                      const Divider(height: 1, indent: 56),
                      SettingsNavigationTile(
                        icon: CupertinoIcons.house,
                        title: t.householdSettings,
                        subtitle: user?.currentHouseholdId == null
                            ? t.householdNoHousehold
                            : t.settingsSharedKitchen,
                        enabled: user != null,
                        onTap: () => context.push(RouteNames.householdSettings),
                      ),
                      const Divider(height: 1, indent: 56),
                      SettingsNavigationTile(
                        icon: CupertinoIcons.slider_horizontal_3,
                        title: t.preferencesSettingsTitle,
                        subtitle: t.personalizationSubtitle,
                        enabled: user != null,
                        onTap: () =>
                            context.push(RouteNames.preferencesSettings),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SettingsSurface(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SettingsNavigationTile(
                        icon: CupertinoIcons.bell,
                        title: t.notifications,
                        subtitle: t.settingsNotificationSubtitle,
                        onTap: () =>
                            context.push(RouteNames.notificationSettings),
                      ),
                      const Divider(height: 1, indent: 56),
                      SettingsNavigationTile(
                        icon: CupertinoIcons.lock_shield,
                        title: t.privacySafetySettingsTitle,
                        subtitle: t.settingsPrivacySubtitle,
                        onTap: () =>
                            context.push(RouteNames.privacySafetySettings),
                      ),
                      const Divider(height: 1, indent: 56),
                      SettingsNavigationTile(
                        icon: CupertinoIcons.creditcard,
                        title: t.billingPlansSettingsTitle,
                        subtitle: t.settingsBillingSubtitle,
                        onTap: () =>
                            context.push(RouteNames.billingPlansSettings),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return SettingsSurface(
      child: Row(
        children: [
          UserAvatar(url: user?.avatarUrl, radius: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _displayName(t, user),
                  style: AppTypography.headline.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  user?.username.isNotEmpty == true
                      ? '@${user!.username}'
                      : t.profile,
                  style: AppTypography.footnote.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: t.editProfile,
            onPressed: user == null
                ? null
                : () => context.push(RouteNames.editProfile),
            icon: const Icon(CupertinoIcons.pencil),
          ),
        ],
      ),
    );
  }
}

class _CompactSettingCard extends StatelessWidget {
  const _CompactSettingCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SettingsSurface(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                style: AppTypography.caption1.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                value,
                style: AppTypography.headline.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _displayName(AppLocalizations t, AppUser? user) {
  if (user == null) return t.notAuthenticated;
  if (user.displayName.trim().isNotEmpty) return user.displayName.trim();
  if (user.username.trim().isNotEmpty) return user.username.trim();
  return user.email;
}
