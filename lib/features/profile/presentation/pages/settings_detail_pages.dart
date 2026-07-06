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
import '../../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../activity/presentation/providers/notification_provider.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../../../cooking/presentation/widgets/cooking_voice_commands_help_sheet.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../widgets/account_insights_cards.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';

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
            title: Row(
              children: [
                Expanded(child: Text(_displayName(t, user))),
                if (user != null)
                  UserTierBadge(tier: user.subscriptionTier, size: 18),
              ],
            ),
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
    final settings = ref.watch(appSettingsProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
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
              Text(
                t.voiceGuideSettingsTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.voiceGuideSettingsSubtitle,
                style: AppTypography.footnote.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SettingsSwitchTile(
                icon: CupertinoIcons.speaker_2,
                title: t.voiceGuideEnabled,
                subtitle: t.voiceGuideEnabledSubtitle,
                value: settings.voiceGuideEnabled,
                onChanged: settingsNotifier.setVoiceGuideEnabled,
              ),
              const Divider(height: 1, indent: 56),
              _SettingsSwitchTile(
                icon: CupertinoIcons.text_quote,
                title: t.voiceAutoReadNextStep,
                subtitle: t.voiceAutoReadNextStepSubtitle,
                value: settings.voiceAutoReadNextStep,
                enabled: settings.voiceGuideEnabled,
                onChanged: settingsNotifier.setVoiceAutoReadNextStep,
              ),
              const Divider(height: 1, indent: 56),
              _SettingsSwitchTile(
                icon: CupertinoIcons.checkmark_alt_circle,
                title: t.voiceConfirmActions,
                subtitle: t.voiceConfirmActionsSubtitle,
                value: settings.voiceConfirmActions,
                enabled: settings.voiceGuideEnabled,
                onChanged: settingsNotifier.setVoiceConfirmActions,
              ),
              const Divider(height: 1, indent: 56),
              _SettingsSwitchTile(
                icon: CupertinoIcons.timer,
                title: t.voiceTimerAnnouncements,
                subtitle: t.voiceTimerAnnouncementsSubtitle,
                value: settings.voiceTimerAnnouncements,
                enabled: settings.voiceGuideEnabled,
                onChanged: settingsNotifier.setVoiceTimerAnnouncements,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(t.voiceGuideLanguage, style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              CupertinoSlidingSegmentedControl<String>(
                groupValue: settings.voiceLanguageCode,
                children: {
                  'app': Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(t.voiceGuideLanguageApp),
                  ),
                  'en': Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(t.english),
                  ),
                  'id': Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(t.indonesian),
                  ),
                },
                onValueChanged: (value) {
                  if (!settings.voiceGuideEnabled || value == null) return;
                  settingsNotifier.setVoiceLanguageCode(value);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.voiceGuideSpeechRate,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    t.voiceGuideSpeechRateValue(
                      settings.voiceSpeechRate.toStringAsFixed(1),
                    ),
                    style: AppTypography.footnoteEmphasized,
                  ),
                ],
              ),
              CupertinoSlider(
                value: settings.voiceSpeechRate,
                min: 0.6,
                max: 1.4,
                divisions: 8,
                onChanged: settings.voiceGuideEnabled
                    ? settingsNotifier.setVoiceSpeechRate
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              SettingsNavigationTile(
                icon: CupertinoIcons.question_circle,
                title: Localizations.localeOf(context).languageCode == 'id'
                    ? 'Panduan Perintah Suara'
                    : 'Voice Commands Guide',
                subtitle: Localizations.localeOf(context).languageCode == 'id'
                    ? 'Lihat daftar perintah suara untuk memasak'
                    : 'View supported kitchen voice commands',
                onTap: () {
                  CookingVoiceCommandsHelpSheet.show(
                    context,
                    settings.voiceLanguageCode,
                  );
                },
              ),
            ],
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

class SleraPointsSettingsPage extends StatelessWidget {
  const SleraPointsSettingsPage({super.key});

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
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};

    return SettingsDetailScaffold(
      title: t.privacySafetySettingsTitle,
      children: [
        SettingsSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SettingsNavigationTile(
                icon: CupertinoIcons.eye_slash,
                title: t.blockedUsers,
                subtitle: settingsBlockedUsersSubtitle(t, blockedUsers.length),
                onTap: () => context.push('/profile/blocked-users'),
              ),
              const Divider(height: 1, indent: 56),
              SettingsNavigationTile(
                icon: CupertinoIcons.flag,
                title: t.reports,
                subtitle: t.reportsSubtitle,
                onTap: () => context.push('/profile/reports'),
              ),
              const Divider(height: 1, indent: 56),
              SettingsNavigationTile(
                icon: CupertinoIcons.doc_text,
                title: t.privacyPolicy,
                subtitle: t.privacyPolicySubtitle,
                onTap: () => context.push('/profile/privacy-policy'),
              ),
              const Divider(height: 1, indent: 56),
              SettingsNavigationTile(
                icon: CupertinoIcons.person_crop_circle,
                title: t.settingsOpenAccountControls,
                subtitle: user?.email,
                enabled: user != null,
                onTap: () => context.push(RouteNames.accountSettings),
              ),
              const Divider(height: 1, indent: 56),
              SettingsNavigationTile(
                icon: CupertinoIcons.person_2,
                title: t.settingsOpenPublicProfile,
                subtitle: user?.username.isNotEmpty == true
                    ? '@${user!.username}'
                    : null,
                enabled: user != null,
                onTap: () {
                  if (user == null) return;
                  context.push(RouteNames.userProfilePath(user.id));
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.settingsDataBoundaries, style: AppTypography.headline),
              const SizedBox(height: AppSpacing.sm),
              _SettingsBullet(text: t.settingsPublicProfileBoundary),
              _SettingsBullet(text: t.settingsPrivateKitchenBoundary),
              _SettingsBullet(text: t.settingsHouseholdBoundary),
              const SizedBox(height: AppSpacing.sm),
              Text(
                user == null ? t.notAuthenticated : t.privacyRulesSummary,
                style: AppTypography.footnote,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class NotificationSettingsPage extends ConsumerWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final activityUnread = ref.watch(unreadNotificationsCountProvider);
    final chatUnread = ref.watch(unreadChatsCountProvider);
    final controller = ref.read(notificationControllerProvider);
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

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
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _SettingsMetricPill(
                icon: CupertinoIcons.bell,
                label: t.notificationActivityUnread(activityUnread),
              ),
              _SettingsMetricPill(
                icon: CupertinoIcons.chat_bubble_2,
                label: t.notificationChatUnread(chatUnread),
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
                icon: CupertinoIcons.checkmark_circle,
                title: t.notificationMarkActivityRead,
                subtitle: t.markAllNotificationsRead,
                enabled: activityUnread > 0,
                onTap: () => controller.markAllAsRead(),
              ),
              const Divider(height: 1, indent: 56),
              SettingsNavigationTile(
                icon: CupertinoIcons.chat_bubble_text,
                title: t.notificationMarkChatRead,
                subtitle: t.markAllNotificationsRead,
                enabled: chatUnread > 0,
                onTap: () => controller.markAllChatAsRead(),
              ),
              const Divider(height: 1, indent: 56),
              SettingsNavigationTile(
                icon: CupertinoIcons.trash,
                title: t.notificationClearActivity,
                subtitle: t.clearAllNotificationsBody,
                onTap: () => _confirmClearActivity(context, controller),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(t.notificationPreferences, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        SettingsSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingsSwitchTile(
                icon: CupertinoIcons.sparkles,
                title: t.notificationRecommendations,
                subtitle: t.notificationRecommendationsSubtitle,
                value: settings.notifyRecommendations,
                onChanged: settingsNotifier.setNotifyRecommendations,
              ),
              const Divider(height: 1, indent: 56),
              _SettingsSwitchTile(
                icon: CupertinoIcons.archivebox,
                title: t.notificationPantry,
                subtitle: t.notificationPantrySubtitle,
                value: settings.notifyPantryExpiry,
                onChanged: settingsNotifier.setNotifyPantryExpiry,
              ),
              const Divider(height: 1, indent: 56),
              _SettingsSwitchTile(
                icon: CupertinoIcons.person_2,
                title: t.notificationSocial,
                subtitle: t.notificationSocialSubtitle,
                value: settings.notifySocial,
                onChanged: settingsNotifier.setNotifySocial,
              ),
              const Divider(height: 1, indent: 56),
              _SettingsSwitchTile(
                icon: CupertinoIcons.timer,
                title: t.notificationTimers,
                subtitle: t.notificationTimersSubtitle,
                value: settings.notifyCookingTimers,
                onChanged: settingsNotifier.setNotifyCookingTimers,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClearActivity(
    BuildContext context,
    NotificationController controller,
  ) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.clearAllNotificationsTitle),
        content: Text(t.clearAllNotificationsBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.clearAll),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.clearAll();
    }
  }
}

class BillingPlansSettingsPage extends ConsumerWidget {
  const BillingPlansSettingsPage({super.key});

  Future<void> _changeTier(
    BuildContext context,
    WidgetRef ref,
    SubscriptionTier tier,
  ) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Subscription Plan'),
        content: Text(
          'Are you sure you want to switch your plan to ${tier.name.toUpperCase()}?',
        ),
        actions: [
          TextButton(
            child: Text(t.cancel),
            onPressed: () => Navigator.pop(context, false),
          ),
          TextButton(
            child: const Text('Confirm'),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!context.mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const PopScope(
          canPop: false,
          child: Center(child: AppleLoadingIndicator(size: 32.0)),
        ),
      );

      try {
        await ref.read(authStateProvider.notifier).updateSubscriptionTier(tier);
        if (context.mounted) {
          Navigator.pop(context); // pop loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Plan successfully updated to ${tier.name.toUpperCase()}!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.pop(context); // pop loading
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Error'),
              content: Text('Failed to update subscription plan: $e'),
              actions: [
                TextButton(
                  child: const Text('OK'),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final snapshot = ref.watch(aiCreditSnapshotProvider).value;
    final currentTier = snapshot?.tier ?? SubscriptionTier.free;

    return SettingsDetailScaffold(
      title: t.billingPlansSettingsTitle,
      children: [
        SettingsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.billingCurrentPlan, style: AppTypography.headline),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.subscriptionTierLabel(settingsTierLabel(t, currentTier)),
                style: AppTypography.footnoteEmphasized,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                snapshot?.isPooled == true ? t.aiCreditPooled : t.aiCreditSolo,
                style: AppTypography.footnote,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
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
              Text(t.billingPlanComparison, style: AppTypography.headline),
              const SizedBox(height: AppSpacing.sm),
              ...SubscriptionTier.values.map(
                (tier) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _SettingsPlanCard(
                    tier: tier,
                    isCurrent: tier == currentTier,
                    onTap: tier == currentTier
                        ? null
                        : () => _changeTier(context, ref, tier),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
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

class _SettingsMetricPill extends StatelessWidget {
  const _SettingsMetricPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.base,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Text(label, style: AppTypography.caption1Emphasized),
          ],
        ),
      ),
    );
  }
}

class _SettingsPlanCard extends StatelessWidget {
  const _SettingsPlanCard({
    required this.tier,
    required this.isCurrent,
    this.onTap,
  });

  final SubscriptionTier tier;
  final bool isCurrent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final entitlement = AiCreditPolicy.entitlementFor(tier);

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: isCurrent
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.22)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isCurrent
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    settingsTierLabel(t, tier),
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: isCurrent
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (isCurrent)
                  Text(
                    t.billingPlanIncluded,
                    style: AppTypography.caption2Emphasized.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _tierPromise(t, tier),
              style: AppTypography.footnote.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _SettingsTinyFact(
                  label: t.planOptionCredits(entitlement.monthlyCredits),
                ),
                _SettingsTinyFact(
                  label: t.planOptionDaily(entitlement.dailyGuardrail),
                ),
                _SettingsTinyFact(
                  label: t.planOptionAccounts(entitlement.maxAccounts),
                ),
                _SettingsTinyFact(
                  label: t.planOptionKitchens(entitlement.maxKitchens),
                ),
                _SettingsTinyFact(
                  label: entitlement.isPooled
                      ? t.planOptionPooled
                      : t.planOptionSolo,
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardRadius,
        child: card,
      );
    }
    return card;
  }
}

class _SettingsTinyFact extends StatelessWidget {
  const _SettingsTinyFact({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Text(
      label,
      style: AppTypography.caption2.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _SettingsBullet extends StatelessWidget {
  const _SettingsBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.circle_fill,
            size: 6,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: AppTypography.footnote)),
        ],
      ),
    );
  }
}

String _tierPromise(AppLocalizations t, SubscriptionTier tier) {
  return switch (tier) {
    SubscriptionTier.free => t.billingFreePromise,
    SubscriptionTier.plus => t.billingPlusPromise,
    SubscriptionTier.pro => t.billingProPromise,
  };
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
    final isEmbedded = SettingsDetailPaneScope.isEmbedded(context);
    final width = MediaQuery.sizeOf(context).width;

    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      width,
      compactPadding: AppSpacing.screenPadding,
    );

    final body = CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        if (isEmbedded)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.xl,
                sidePadding,
                AppSpacing.sm,
              ),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          )
        else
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
            sidePadding,
            AppSpacing.base,
            sidePadding,
            (isEmbedded ? AppSpacing.xl : AppSpacing.huge) +
                MediaQuery.of(context).padding.bottom,
          ),
          sliver: SliverList(delegate: SliverChildListDelegate(children)),
        ),
      ],
    );

    if (isEmbedded) return body;
    return Scaffold(
      body: Center(child: AdaptiveContentWidth(child: body)),
    );
  }
}

class SettingsDetailPaneScope extends InheritedWidget {
  const SettingsDetailPaneScope({
    required this.embedded,
    required super.child,
    super.key,
  });

  final bool embedded;

  static bool isEmbedded(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<SettingsDetailPaneScope>()
            ?.embedded ??
        false;
  }

  @override
  bool updateShouldNotify(SettingsDetailPaneScope oldWidget) {
    return embedded != oldWidget.embedded;
  }
}

class SettingsEmbeddedDetailPane extends StatelessWidget {
  const SettingsEmbeddedDetailPane({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SettingsDetailPaneScope(
      embedded: true,
      child: ClipRect(child: child),
    );
  }
}

class SettingsPaneEmptyState extends StatelessWidget {
  const SettingsPaneEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: theme.colorScheme.primary),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.headline.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.footnote.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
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
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool enabled;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      enabled: enabled,
      selected: selected,
      leading: Icon(icon),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(CupertinoIcons.chevron_forward, size: 18),
      selectedTileColor: theme.colorScheme.primaryContainer.withValues(
        alpha: 0.18,
      ),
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
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  const _SettingsSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      leading: Icon(icon),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: CupertinoSwitch(
        value: value,
        onChanged: enabled ? onChanged : null,
      ),
      onTap: enabled ? () => onChanged(!value) : null,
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

String settingsBlockedUsersSubtitle(AppLocalizations t, int count) {
  return '${t.blockedUsersCount(count)} - ${t.blockedUsersSubtitle}';
}
