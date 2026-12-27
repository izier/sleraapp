import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flag/flag.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/firestore/users_public_sync.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_snapshot_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/audio/sound_service.dart';
import '../../../../services/billing/in_app_billing_service.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/utils/language_utils.dart';
import '../../../../shared/widgets/ads/earn_ai_credits_ad_button.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_paywall_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import '../../../activity/presentation/providers/notification_provider.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/widgets/guest_upgrade_modal.dart';
import '../../../auth/presentation/utils/auth_error_localizer.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../cooking/presentation/widgets/cooking_voice_commands_help_sheet.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import '../providers/social_provider.dart';
import '../widgets/account_insights_cards.dart';

class AccountSettingsPage extends ConsumerWidget {
  const AccountSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final notifier = ref.read(authStateProvider.notifier);

    return SettingsDetailScaffold(
      title: t.accountSettingsTitle,
      children: [
        SleraCard.elevated(
          child: Row(
            children: [
              UserAvatar(url: user?.avatarUrl, radius: 24),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _displayName(t, user),
                            style: AppTypography.headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (user != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          UserTierBadge(tier: user.subscriptionTier, size: 18),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      user?.email ?? t.notAuthenticated,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnote.copyWith(
                        color: AppThemeExtension.of(context).textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.edit,
              title: t.editProfile,
              subtitle: user?.username.isNotEmpty == true
                  ? '@${user!.username}'
                  : null,
              enabled: user != null,
              showChevron: true,
              onTap: () => context.push(RouteNames.editProfile),
            ),
            if (user?.isGuest == true)
              SleraListTile(
                leadingIcon: AppIcons.profile,
                title: t.guestAccountCardTitle,
                subtitle: t.guestAccountCardBody,
                showChevron: true,
                onTap: () => showGuestUpgradeModal(context, reason: 'banner'),
              )
            else
              SleraListTile(
                leadingIcon: user?.emailVerified == true
                    ? AppIcons.verifiedSeal
                    : AppIcons.warning,
                title: (user?.email.isNotEmpty == true)
                    ? user!.email
                    : t.notAuthenticated,
                subtitle: user?.emailVerified == true
                    ? t.settingsEmailVerified
                    : t.verifyEmail,
              ),
          ],
        ),
        if (user != null) ...[
          const SizedBox(height: AppSpacing.md),
          _LinkedAccountsSection(user: user, notifier: notifier),
        ],
        const SizedBox(height: AppSpacing.md),
        SleraButton.tonal(
          label: t.logout,
          width: double.infinity,
          icon: const AppIcon(AppIcons.logout, size: AppIconSize.control),
          onPressed: user == null
              ? null
              : () async {
                  if (user.isGuest) {
                    final confirmed = await AdaptiveDialog.showConfirmation(
                      context: context,
                      title: t.logout,
                      message: t.guestLogoutWarning,
                      confirmLabel: t.logout,
                      cancelLabel: t.cancel,
                      isDestructive: true,
                    );
                    if (confirmed != true) return;
                  }
                  await notifier.logout();
                  if (context.mounted) context.go(RouteNames.landing);
                },
        ),
        const SizedBox(height: AppSpacing.lg),
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.personRemove,
              title: t.deleteAccount,
              destructive: true,
              enabled: user != null,
              onTap: user == null
                  ? null
                  : () => _confirmDeleteAccount(context, notifier),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    AuthNotifier notifier,
  ) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.deleteAccount,
      message: t.deleteAccountConfirmation,
      confirmText: t.delete,
      isDestructive: true,
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await notifier.deleteAccount();
      if (!context.mounted) return;
      SleraToast.success(context, t.deleteAccountSuccess);
      context.go(RouteNames.landing);
    } catch (_) {
      if (!context.mounted) return;
      SleraToast.error(context, t.errorSomethingWentWrong);
    }
  }
}

class _LinkedAccountsSection extends StatefulWidget {
  const _LinkedAccountsSection({
    required this.user,
    required this.notifier,
  });

  final AppUser user;
  final AuthNotifier notifier;

  @override
  State<_LinkedAccountsSection> createState() => _LinkedAccountsSectionState();
}

class _LinkedAccountsSectionState extends State<_LinkedAccountsSection> {
  bool _busy = false;

  Future<void> _linkGoogle(bool isId, AppLocalizations t) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.notifier.linkGoogleAccount();
      if (!mounted) return;
      SleraToast.success(
        context,
        isId ? 'Akun Google berhasil dihubungkan.' : 'Google account linked.',
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      SleraToast.error(context, localizeAuthError(e, t));
    } catch (_) {
      if (!mounted) return;
      SleraToast.error(context, t.errorSomethingWentWrong);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showLinkEmailDialog(bool isId, AppLocalizations t) async {
    if (_busy) return;
    final linked = await showDialog<bool>(
      context: context,
      builder: (_) => _LinkEmailDialog(
        initialEmail: widget.user.email,
        isId: isId,
        notifier: widget.notifier,
      ),
    );
    if (linked == true && mounted) {
      setState(() {});
      SleraToast.success(
        context,
        isId
            ? 'Email & kata sandi berhasil dihubungkan.'
            : 'Email & password linked.',
      );
    }
  }

  Future<void> _unlink(String providerId, String label, bool isId, AppLocalizations t) async {
    if (_busy) return;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: isId ? 'Putuskan $label?' : 'Disconnect $label?',
      message: isId
          ? 'Kamu tetap bisa masuk dengan metode lain yang terhubung.'
          : 'You can still sign in with your other linked method.',
      confirmText: isId ? 'Putuskan' : 'Disconnect',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.notifier.unlinkProvider(providerId);
      if (!mounted) return;
      SleraToast.success(
        context,
        isId ? 'Tautan $label diputuskan.' : '$label disconnected.',
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      SleraToast.error(context, localizeAuthError(e, t));
    } catch (_) {
      if (!mounted) return;
      SleraToast.error(context, t.errorSomethingWentWrong);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final isId = Localizations.localeOf(context).languageCode == 'id';
    final providers = widget.notifier.linkedProviderIds;
    final hasPassword = providers.contains('password');
    final hasGoogle = providers.contains('google.com');
    final canUnlink = providers.length > 1;
    final ext = AppThemeExtension.of(context);

    return SleraGroupedSection(
      header: isId ? 'Akun terhubung' : 'Linked accounts',
      children: [
        SleraListTile(
          leadingIcon: AppIcons.mail,
          title: isId ? 'Email & Kata Sandi' : 'Email & Password',
          subtitle: hasPassword
              ? (widget.user.email.isNotEmpty
                    ? widget.user.email
                    : (isId ? 'Terhubung' : 'Connected'))
              : (isId ? 'Belum terhubung' : 'Not connected'),
          trailing: hasPassword
              ? (canUnlink
                    ? SleraButton.ghost(
                        label: isId ? 'Putuskan' : 'Unlink',
                        foregroundColor: ext.errorText,
                        onPressed: _busy
                            ? null
                            : () => _unlink(
                                'password',
                                isId ? 'Email & Kata Sandi' : 'Email & Password',
                                isId,
                                t,
                              ),
                      )
                    : Text(
                        isId ? 'Terhubung' : 'Connected',
                        style: AppTypography.caption1.copyWith(
                          color: ext.successText,
                          fontWeight: FontWeight.w600,
                        ),
                      ))
              : SleraButton.tonal(
                  label: isId ? 'Tautkan' : 'Link',
                  onPressed: _busy ? null : () => _showLinkEmailDialog(isId, t),
                ),
        ),
        SleraListTile(
          leadingIcon: AppIcons.globe,
          title: t.brandGoogle,
          subtitle: hasGoogle
              ? (isId ? 'Terhubung' : 'Connected')
              : (isId ? 'Belum terhubung' : 'Not connected'),
          trailing: hasGoogle
              ? (canUnlink
                    ? SleraButton.ghost(
                        label: isId ? 'Putuskan' : 'Unlink',
                        foregroundColor: ext.errorText,
                        onPressed: _busy
                            ? null
                            : () => _unlink('google.com', t.brandGoogle, isId, t),
                      )
                    : Text(
                        isId ? 'Terhubung' : 'Connected',
                        style: AppTypography.caption1.copyWith(
                          color: ext.successText,
                          fontWeight: FontWeight.w600,
                        ),
                      ))
              : SleraButton.tonal(
                  label: isId ? 'Tautkan' : 'Link',
                  onPressed: _busy ? null : () => _linkGoogle(isId, t),
                ),
        ),
      ],
    );
  }
}

class _LinkEmailDialog extends StatefulWidget {
  const _LinkEmailDialog({
    required this.initialEmail,
    required this.isId,
    required this.notifier,
  });

  final String initialEmail;
  final bool isId;
  final AuthNotifier notifier;

  @override
  State<_LinkEmailDialog> createState() => _LinkEmailDialogState();
}

class _LinkEmailDialogState extends State<_LinkEmailDialog> {
  late final _emailCtrl = TextEditingController(text: widget.initialEmail);
  final _passwordCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final t = AppLocalizations.of(context)!;
    try {
      await widget.notifier.linkEmailPassword(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = localizeAuthError(e, t);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = t.errorSomethingWentWrong;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isId = widget.isId;
    return AlertDialog(
      title: Text(isId ? 'Tautkan Email & Kata Sandi' : 'Link Email & Password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordCtrl,
            obscureText: true,
            decoration: InputDecoration(
              labelText: isId ? 'Kata sandi baru' : 'New password',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(isId ? 'Batal' : 'Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(isId ? 'Simpan' : 'Link'),
        ),
      ],
    );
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
    final ext = AppThemeExtension.of(context);

    return SettingsDetailScaffold(
      title: t.preferencesSettingsTitle,
      children: [
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.settings,
              title: t.personalization,
              subtitle: t.personalizationSubtitle,
              showChevron: true,
              onTap: () =>
                  context.push('${RouteNames.personalization}?source=settings'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SleraCard.elevated(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.voiceGuideSettingsTitle,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.voiceGuideSettingsSubtitle,
                style: AppTypography.footnote.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SleraListTile(
                leadingIcon: AppIcons.volumeOn,
                title: t.voiceGuideEnabled,
                subtitle: t.voiceGuideEnabledSubtitle,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                trailing: Switch(
                  value: settings.voiceGuideEnabled,
                  onChanged: settingsNotifier.setVoiceGuideEnabled,
                ),
              ),
              Divider(
                height: 0.5,
                indent: AppSpacing.xxl + AppSpacing.md,
                color: ext.dividerColor,
              ),
              SleraListTile(
                leadingIcon: AppIcons.docText,
                title: t.voiceAutoReadNextStep,
                subtitle: t.voiceAutoReadNextStepSubtitle,
                enabled: settings.voiceGuideEnabled,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                trailing: Switch(
                  value: settings.voiceAutoReadNextStep,
                  onChanged: settings.voiceGuideEnabled
                      ? settingsNotifier.setVoiceAutoReadNextStep
                      : null,
                ),
              ),
              Divider(
                height: 0.5,
                indent: AppSpacing.xxl + AppSpacing.md,
                color: ext.dividerColor,
              ),
              SleraListTile(
                leadingIcon: AppIcons.checkCircle,
                title: t.voiceConfirmActions,
                subtitle: t.voiceConfirmActionsSubtitle,
                enabled: settings.voiceGuideEnabled,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                trailing: Switch(
                  value: settings.voiceConfirmActions,
                  onChanged: settings.voiceGuideEnabled
                      ? settingsNotifier.setVoiceConfirmActions
                      : null,
                ),
              ),
              Divider(
                height: 0.5,
                indent: AppSpacing.xxl + AppSpacing.md,
                color: ext.dividerColor,
              ),
              SleraListTile(
                leadingIcon: AppIcons.timer,
                title: t.voiceTimerAnnouncements,
                subtitle: t.voiceTimerAnnouncementsSubtitle,
                enabled: settings.voiceGuideEnabled,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                trailing: Switch(
                  value: settings.voiceTimerAnnouncements,
                  onChanged: settings.voiceGuideEnabled
                      ? settingsNotifier.setVoiceTimerAnnouncements
                      : null,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                t.voiceGuideLanguage,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.base,
                ),
                decoration: BoxDecoration(
                  color: ext.surfaceAltColor,
                  borderRadius: AppRadius.inputRadius,
                  border: Border.all(
                    color: ext.borderHairline.withValues(
                      alpha: settings.voiceGuideEnabled ? 1.0 : 0.5,
                    ),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value:
                        (settings.voiceLanguageCode == 'app' ||
                            AppLocalizations.supportedLocales.any(
                              (loc) =>
                                  loc.languageCode ==
                                  settings.voiceLanguageCode,
                            ))
                        ? settings.voiceLanguageCode
                        : 'app',
                    isExpanded: true,
                    borderRadius: AppRadius.lgRadius,
                    dropdownColor: ext.surfaceElevatedColor,
                    icon: AppIcon(
                      AppIcons.chevronDown,
                      size: AppIconSize.inline,
                      color: ext.textSecondary,
                    ),
                    onChanged: settings.voiceGuideEnabled
                        ? (value) {
                            if (value == null) return;
                            settingsNotifier.setVoiceLanguageCode(value);
                          }
                        : null,
                    selectedItemBuilder: (context) {
                      return [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              AppIcons.globe,
                              size: AppIconSize.control,
                              color: settings.voiceGuideEnabled
                                  ? ext.textSecondary
                                  : ext.textTertiary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                t.voiceGuideLanguageApp,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadline.copyWith(
                                  color: settings.voiceGuideEnabled
                                      ? ext.textPrimary
                                      : ext.textTertiary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        ...AppLocalizations.supportedLocales.map((loc) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: AppRadius.xsRadius,
                                child: Flag.fromCode(
                                  flagForLocale(loc),
                                  height: 14,
                                  width: 20,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  nameForLocale(loc, t),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.subheadline.copyWith(
                                    color: settings.voiceGuideEnabled
                                        ? ext.textPrimary
                                        : ext.textTertiary,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ];
                    },
                    items: [
                      DropdownMenuItem<String>(
                        value: 'app',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              AppIcons.globe,
                              size: AppIconSize.control,
                              color: ext.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                t.voiceGuideLanguageApp,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadline.copyWith(
                                  color: ext.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...AppLocalizations.supportedLocales.map((loc) {
                        return DropdownMenuItem<String>(
                          value: loc.languageCode,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: AppRadius.xsRadius,
                                child: Flag.fromCode(
                                  flagForLocale(loc),
                                  height: 14,
                                  width: 20,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  nameForLocale(loc, t),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.subheadline.copyWith(
                                    color: ext.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.voiceGuideSpeechRate,
                      style: AppTypography.subheadlineEmphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    t.voiceGuideSpeechRateValue(
                      settings.voiceSpeechRate.toStringAsFixed(1),
                    ),
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                ],
              ),
              Slider(
                value: settings.voiceSpeechRate,
                min: 0.6,
                max: 1.4,
                divisions: 8,
                onChanged: settings.voiceGuideEnabled
                    ? settingsNotifier.setVoiceSpeechRate
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              SleraListTile(
                leadingIcon: AppIcons.help,
                title: t.settingsVoiceCommandsTitle,
                subtitle: t.settingsVoiceCommandsSubtitle,
                showChevron: true,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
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
        SleraCard.elevated(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.language,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.base,
                ),
                decoration: BoxDecoration(
                  color: ext.surfaceAltColor,
                  borderRadius: AppRadius.inputRadius,
                  border: Border.all(color: ext.borderHairline),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Locale>(
                    value: AppLocalizations.supportedLocales.contains(locale)
                        ? locale
                        : AppLocalizations.supportedLocales.first,
                    isExpanded: true,
                    borderRadius: AppRadius.lgRadius,
                    dropdownColor: ext.surfaceElevatedColor,
                    icon: AppIcon(
                      AppIcons.chevronDown,
                      size: AppIconSize.inline,
                      color: ext.textSecondary,
                    ),
                    onChanged: (value) {
                      if (value == null) return;
                      ref.read(appSettingsProvider.notifier).setLocale(value);
                    },
                    selectedItemBuilder: (context) {
                      return AppLocalizations.supportedLocales.map((loc) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: AppRadius.xsRadius,
                              child: Flag.fromCode(
                                flagForLocale(loc),
                                height: 14,
                                width: 20,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                nameForLocale(loc, t),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadline.copyWith(
                                  color: ext.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList();
                    },
                    items: AppLocalizations.supportedLocales.map((loc) {
                      return DropdownMenuItem<Locale>(
                        value: loc,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: AppRadius.xsRadius,
                              child: Flag.fromCode(
                                flagForLocale(loc),
                                height: 14,
                                width: 20,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: Text(
                                nameForLocale(loc, t),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadline.copyWith(
                                  color: ext.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraCard.elevated(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.theme,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SleraTabBar<ThemeMode>(
                selectedValue: themeMode,
                onChanged: (mode) {
                  ref.read(appSettingsProvider.notifier).setThemeMode(mode);
                },
                items: [
                  SleraTabItem(value: ThemeMode.system, label: t.systemTheme),
                  SleraTabItem(value: ThemeMode.light, label: t.lightTheme),
                  SleraTabItem(value: ThemeMode.dark, label: t.darkTheme),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraCard.elevated(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.soundAndHaptics,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.soundHapticsSubtitle,
                style: AppTypography.footnote.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SleraListTile(
                leadingIcon: AppIcons.volumeOn,
                title: t.soundEffectsTitle,
                subtitle: t.soundEffectsSubtitle,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                trailing: Switch(
                  value: settings.soundEffectsEnabled,
                  onChanged: (val) {
                    settingsNotifier.setSoundEffectsEnabled(val);
                    if (val) {
                      ref
                          .read(soundServiceProvider)
                          .play(
                            SleraSound.actionPop,
                            haptic: SleraHaptic.selection,
                          );
                    }
                  },
                ),
              ),
              Divider(
                height: 0.5,
                indent: AppSpacing.xxl + AppSpacing.md,
                color: ext.dividerColor,
              ),
              SleraListTile(
                leadingIcon: AppIcons.waveform,
                title: t.hapticFeedbackTitle,
                subtitle: t.hapticFeedbackSubtitle,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                trailing: Switch(
                  value: settings.hapticsEnabled,
                  onChanged: (val) {
                    settingsNotifier.setHapticsEnabled(val);
                    if (val) {
                      ref
                          .read(soundServiceProvider)
                          .play(
                            SleraSound.actionPop,
                            haptic: SleraHaptic.medium,
                          );
                    }
                  },
                ),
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
    final ext = AppThemeExtension.of(context);
    final user = ref.watch(authStateProvider).value;
    final blockedUsers = ref.watch(blockedUsersProvider).value ?? const {};
    final profileAsync = user != null
        ? ref.watch(userProfileProvider(user.id))
        : null;
    final allowChatFrom = profileAsync?.value?.allowChatFrom ?? 'anyone';

    return SettingsDetailScaffold(
      title: t.privacySafetySettingsTitle,
      children: [
        SleraCard.elevated(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.settingsWhoCanMessageTitle,
                style: AppTypography.subheadlineEmphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.settingsWhoCanMessageSubtitle,
                style: AppTypography.footnote.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SleraTabBar<String>(
                selectedValue: allowChatFrom,
                onChanged: (val) async {
                  if (user == null) return;
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.id)
                      .set({'allowChatFrom': val}, SetOptions(merge: true));
                  await UsersPublicSync.mergeFields(
                    uid: user.id,
                    username: user.username,
                    displayName: user.displayName,
                    allowChatFrom: val,
                  );
                },
                items: [
                  SleraTabItem(
                    value: 'anyone',
                    label: t.privacyAudienceEveryone,
                  ),
                  SleraTabItem(
                    value: 'followed',
                    label: t.privacyAudienceFollowers,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.eyeSlash,
              title: t.blockedUsers,
              subtitle: settingsBlockedUsersSubtitle(t, blockedUsers.length),
              showChevron: true,
              onTap: () => context.push('/profile/blocked-users'),
            ),
            SleraListTile(
              leadingIcon: AppIcons.flag,
              title: t.reports,
              subtitle: t.reportsSubtitle,
              showChevron: true,
              onTap: () => context.push('/profile/reports'),
            ),
            SleraListTile(
              leadingIcon: AppIcons.docText,
              title: t.privacyPolicy,
              subtitle: t.privacyPolicySubtitle,
              showChevron: true,
              onTap: () => context.push('/profile/privacy-policy'),
            ),
            SleraListTile(
              leadingIcon: AppIcons.profile,
              title: t.settingsOpenAccountControls,
              subtitle: user?.email,
              enabled: user != null,
              showChevron: true,
              onTap: () => context.push(RouteNames.accountSettings),
            ),
            SleraListTile(
              leadingIcon: AppIcons.people,
              title: t.settingsOpenPublicProfile,
              subtitle: user?.username.isNotEmpty == true
                  ? '@${user!.username}'
                  : null,
              enabled: user != null,
              showChevron: true,
              onTap: () {
                if (user == null) return;
                context.push(RouteNames.userProfilePath(user.id));
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SleraCard.elevated(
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
                style: AppTypography.footnote.copyWith(
                  color: AppThemeExtension.of(context).textSecondary,
                ),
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
    final activityUnread = ref.watch(unreadNotificationsCountProvider);
    final chatUnread = ref.watch(unreadChatsCountProvider);
    final controller = ref.read(notificationControllerProvider);
    final settings = ref.watch(appSettingsProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);

    return SettingsDetailScaffold(
      title: t.notifications,
      children: [
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.bell,
              title: t.notifications,
              subtitle: t.notificationSettingsSubtitle,
              showChevron: true,
              onTap: () => context.push(RouteNames.notifications),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SleraCard.elevated(
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              SleraBadge(
                icon: AppIcons.bell,
                label: t.notificationActivityUnread(activityUnread),
              ),
              SleraBadge(
                icon: AppIcons.chat,
                label: t.notificationChatUnread(chatUnread),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.checkCircle,
              title: t.notificationMarkActivityRead,
              subtitle: t.markAllNotificationsRead,
              enabled: activityUnread > 0,
              onTap: () => controller.markAllAsRead(),
            ),
            SleraListTile(
              leadingIcon: AppIcons.chat,
              title: t.notificationMarkChatRead,
              subtitle: t.markAllNotificationsRead,
              enabled: chatUnread > 0,
              onTap: () => controller.markAllChatAsRead(),
            ),
            SleraListTile(
              leadingIcon: AppIcons.delete,
              title: t.notificationClearActivity,
              subtitle: t.clearAllNotificationsBody,
              destructive: true,
              onTap: () => _confirmClearActivity(context, controller),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SleraGroupedSection(
          header: t.notificationPreferences,
          children: [
            SleraListTile(
              leadingIcon: AppIcons.aiSparkles,
              title: t.notificationRecommendations,
              subtitle: t.notificationRecommendationsSubtitle,
              trailing: Switch(
                value: settings.notifyRecommendations,
                onChanged: settingsNotifier.setNotifyRecommendations,
              ),
            ),
            SleraListTile(
              leadingIcon: AppIcons.pantry,
              title: t.notificationPantry,
              subtitle: t.notificationPantrySubtitle,
              trailing: Switch(
                value: settings.notifyPantryExpiry,
                onChanged: settingsNotifier.setNotifyPantryExpiry,
              ),
            ),
            SleraListTile(
              leadingIcon: AppIcons.people,
              title: t.notificationSocial,
              subtitle: t.notificationSocialSubtitle,
              trailing: Switch(
                value: settings.notifySocial,
                onChanged: settingsNotifier.setNotifySocial,
              ),
            ),
            SleraListTile(
              leadingIcon: AppIcons.timer,
              title: t.notificationTimers,
              subtitle: t.notificationTimersSubtitle,
              trailing: Switch(
                value: settings.notifyCookingTimers,
                onChanged: settingsNotifier.setNotifyCookingTimers,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmClearActivity(
    BuildContext context,
    NotificationController controller,
  ) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.clearAllNotificationsTitle,
      message: t.clearAllNotificationsBody,
      confirmText: t.clearAll,
      isDestructive: true,
    );
    if (confirmed == true) {
      await controller.clearAll();
    }
  }
}

class BillingPlansSettingsPage extends ConsumerWidget {
  const BillingPlansSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final snapshot = ref.watch(aiCreditSnapshotProvider).value;
    final currentTier =
        user?.effectiveSubscriptionTier() ??
        snapshot?.tier ??
        SubscriptionTier.free;
    final statusLabel = _billingStatusText(context, t, user);

    return SettingsDetailScaffold(
      title: t.billingPlansSettingsTitle,
      children: [
        SleraCard.elevated(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.billingCurrentPlan, style: AppTypography.headline),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    t.subscriptionTierLabel(settingsTierLabel(t, currentTier)),
                    style: AppTypography.footnoteEmphasized,
                  ),
                  if (user?.isReverseTrial == true)
                    SleraBadge(
                      label: t.trialDaysRemainingBadge(
                        user?.trialDaysRemaining() ?? 0,
                      ),
                      tone: SleraBadgeTone.ai,
                      compact: true,
                    ),
                ],
              ),
              if (statusLabel != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  statusLabel,
                  style: AppTypography.caption1.copyWith(
                    color: user?.subscriptionStatus.isInGrace == true
                        ? AppThemeExtension.of(context).warningText
                        : AppThemeExtension.of(context).textSecondary,
                  ),
                ),
              ],
              if ((snapshot?.bonusCredits ?? 0) > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                SleraBadge(
                  icon: AppIcons.aiSparkles,
                  tone: SleraBadgeTone.success,
                  label: t.aiCreditBonusRemaining(snapshot!.bonusCredits),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                snapshot?.isPooled == true ? t.aiCreditPooled : t.aiCreditSolo,
                style: AppTypography.footnote.copyWith(
                  color: AppThemeExtension.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SleraButton.outlined(
                label: t.billingBuyCreditPacksCta,
                icon: const AppIcon(
                  AppIcons.aiSparkles,
                  size: AppIconSize.inline,
                ),
                onPressed: () =>
                    AppPaywallSheet.show(context, focusCreditPacks: true),
              ),
              const SizedBox(height: AppSpacing.sm),
              const EarnAiCreditsAdButton(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SleraGroupedSection(
          children: [
            SleraListTile(
              leadingIcon: AppIcons.aiSparkles,
              title: t.aiCreditMeterTitle,
              subtitle: t.aiCreditMeterSubtitle,
              showChevron: true,
              onTap: () => context.push(RouteNames.aiCreditsSettings),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SleraCard.elevated(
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
                    isCurrent:
                        tier == currentTier &&
                        !(user?.isReverseTrial == true &&
                            tier == SubscriptionTier.plus),
                    onTap:
                        (tier == currentTier &&
                                !(user?.isReverseTrial == true &&
                                    tier == SubscriptionTier.plus)) ||
                            tier == SubscriptionTier.free
                        ? null
                        : () => AppPaywallSheet.show(context, initialTier: tier),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: SleraButton.outlined(
                  label: t.restorePurchasesAction,
                  icon: const AppIcon(
                    AppIcons.refresh,
                    size: AppIconSize.inline,
                  ),
                  onPressed: () async {
                    final billing = ref.read(inAppBillingServiceProvider);
                    if (billing.isAvailable) {
                      await billing.restorePurchases();
                      if (context.mounted) {
                        SleraToast.info(context, t.restoringPurchasesWait);
                      }
                    } else {
                      if (context.mounted) {
                        SleraToast.warning(context, t.storeBillingNotAvailable);
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ],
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
    final ext = AppThemeExtension.of(context);
    final entitlement = AiCreditPolicy.entitlementFor(tier);

    return SleraCard(
      variant: isCurrent ? SleraCardVariant.tonal : SleraCardVariant.outlined,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.sm),
      borderColor: isCurrent ? ext.tonalBorder : ext.borderHairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  settingsTierLabel(t, tier),
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: isCurrent ? ext.primaryText : ext.textPrimary,
                  ),
                ),
              ),
              if (isCurrent) ...[
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  flex: 0,
                  child: SleraBadge(
                    label: t.billingPlanIncluded,
                    tone: SleraBadgeTone.primary,
                    compact: true,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _tierPromise(t, tier),
            style: AppTypography.footnote.copyWith(color: ext.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (tier == SubscriptionTier.plus || tier == SubscriptionTier.pro)
                SleraBadge(
                  label: tier == SubscriptionTier.plus
                      ? t.planHighlightPlusCredits
                      : t.planHighlightProCredits,
                  tone: SleraBadgeTone.ai,
                  compact: true,
                ),
              SleraBadge(
                label: t.planOptionCredits(entitlement.monthlyCredits),
                compact: true,
              ),
              SleraBadge(
                label: t.planOptionDaily(entitlement.dailyGuardrail),
                compact: true,
              ),
              SleraBadge(
                label: t.planOptionAccounts(entitlement.maxAccounts),
                compact: true,
              ),
              SleraBadge(
                label: t.planOptionKitchens(entitlement.maxKitchens),
                compact: true,
              ),
              SleraBadge(
                label: entitlement.isPooled
                    ? t.planOptionPooled
                    : t.planOptionSolo,
                compact: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsBullet extends StatelessWidget {
  const _SettingsBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs6),
            child: Container(
              width: AppSpacing.xs6,
              height: AppSpacing.xs6,
              decoration: BoxDecoration(
                color: ext.primaryText,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.footnote.copyWith(color: ext.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

String? _billingStatusText(
  BuildContext context,
  AppLocalizations t,
  AppUser? user,
) {
  if (user == null) return null;
  final status = user.subscriptionStatus;
  final expiresAt = user.subscriptionExpiresAt;
  final localeTag = Localizations.localeOf(context).toLanguageTag();
  final formattedDate = expiresAt != null
      ? DateFormat.yMMMd(localeTag).format(expiresAt.toLocal())
      : '';
  return switch (status) {
    SubscriptionStatus.active => t.subscriptionStatusActive,
    SubscriptionStatus.trialing => (expiresAt != null && expiresAt.isBefore(DateTime.now()))
        ? t.subscriptionStatusExpired
        : (formattedDate.isNotEmpty
            ? '${t.subscriptionStatusTrialing} · ${t.trialDaysRemainingBadge(user.trialDaysRemaining() ?? 0)} ($formattedDate)'
            : t.subscriptionStatusTrialing),
    SubscriptionStatus.canceled => t.subscriptionStatusCanceled(formattedDate),
    SubscriptionStatus.gracePeriod ||
    SubscriptionStatus.billingRetry => t.subscriptionStatusGracePeriod,
    SubscriptionStatus.expired => t.subscriptionStatusExpired,
    SubscriptionStatus.revoked => t.subscriptionStatusRevoked,
    SubscriptionStatus.none => null,
  };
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
    this.actions,
    this.onBackPressed,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;
  final VoidCallback? onBackPressed;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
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
            child: AdaptiveContentWidth(
              maxWidth: 680,
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                AppSpacing.xl,
                sidePadding,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title1Emphasized.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                  ),
                  ...?actions,
                ],
              ),
            ),
          )
        else if (width >= 840)
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: AdaptiveContentWidth(
                maxWidth: 680,
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  AppSpacing.lg,
                  sidePadding,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    SleraBackButton(onPressed: onBackPressed),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title1Emphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                    ),
                    ...?actions,
                  ],
                ),
              ),
            ),
          )
        else
          SleraSliverAppBar(
            leading: SleraBackButton(onPressed: onBackPressed),
            title: title,
            actions: actions,
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            sidePadding,
            AppSpacing.base,
            sidePadding,
            (isEmbedded ? AppSpacing.xl : AppSpacing.huge) +
                MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => AdaptiveContentWidth(
                maxWidth: 680,
                child: children[index],
              ),
              childCount: children.length,
            ),
          ),
        ),
      ],
    );

    if (isEmbedded) return body;
    return Scaffold(body: body);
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
