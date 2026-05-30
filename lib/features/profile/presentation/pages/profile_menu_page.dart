import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../app/router/route_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/account_insights_cards.dart';

class ProfileMenuPage extends ConsumerWidget {
  const ProfileMenuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final notifier = ref.read(authStateProvider.notifier);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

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
                Material(
                  color: appTheme.cardColor,
                  borderRadius: AppRadius.cardRadius,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: UserAvatar(url: user?.avatarUrl, radius: 24),
                    title: Text(
                      (user?.displayName != null &&
                              user!.displayName.isNotEmpty)
                          ? user.displayName
                          : (user?.username ?? t.notAuthenticated),
                    ),
                    subtitle: Text(t.profile),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const AiCreditMeterCard(),
                const SizedBox(height: AppSpacing.md),
                const RewardSummaryCard(),
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: appTheme.cardColor,
                  borderRadius: AppRadius.cardRadius,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(CupertinoIcons.pencil),
                    title: Text(t.editProfile),
                    trailing: const Icon(
                      CupertinoIcons.chevron_forward,
                      size: 18,
                    ),
                    onTap: user == null
                        ? null
                        : () => context.push(RouteNames.editProfile),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: appTheme.cardColor,
                  borderRadius: AppRadius.cardRadius,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(CupertinoIcons.house),
                    title: Text(t.householdSettings),
                    trailing: const Icon(
                      CupertinoIcons.chevron_forward,
                      size: 18,
                    ),
                    onTap: user == null
                        ? null
                        : () => context.push(RouteNames.householdSettings),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: appTheme.cardColor,
                  borderRadius: AppRadius.cardRadius,
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(CupertinoIcons.slider_horizontal_3),
                    title: Text(t.personalization),
                    subtitle: Text(t.personalizationSubtitle),
                    trailing: const Icon(
                      CupertinoIcons.chevron_forward,
                      size: 18,
                    ),
                    onTap: user == null
                        ? null
                        : () => context.push(
                            '${RouteNames.personalization}?source=settings',
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingsSection(
                  title: t.language,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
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
                          ref
                              .read(appSettingsProvider.notifier)
                              .setLocale(value);
                        },
                        items: [
                          DropdownMenuItem(
                            value: const Locale('en'),
                            child: Row(
                              children: [
                                const Text(
                                  '🇺🇸',
                                  style: TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  t.english,
                                  style: AppTypography.subheadline,
                                ),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: const Locale('id'),
                            child: Row(
                              children: [
                                const Text(
                                  '🇮🇩',
                                  style: TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  t.indonesian,
                                  style: AppTypography.subheadline,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingsSection(
                  title: t.theme,
                  child: CupertinoSlidingSegmentedControl<ThemeMode>(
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
                      ref
                          .read(appSettingsProvider.notifier)
                          .setThemeMode(value);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await notifier.logout();
                    if (context.mounted) context.go('/');
                  },
                  icon: const Icon(CupertinoIcons.square_arrow_right),
                  label: Text(t.logout),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                TextButton.icon(
                  onPressed: () async {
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

                    if (confirmed != true) return;
                    if (!context.mounted) return;

                    try {
                      await notifier.deleteAccount();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t.deleteAccountSuccess)),
                        );
                        context.go('/');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t.errorSomethingWentWrong)),
                        );
                      }
                    }
                  },
                  icon: Icon(
                    CupertinoIcons.person_badge_minus,
                    color: theme.colorScheme.error,
                  ),
                  label: Text(
                    t.deleteAccount,
                    style: TextStyle(color: theme.colorScheme.error),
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

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appTheme = theme.extension<AppThemeExtension>()!;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,
        color: appTheme.cardColor,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            Center(child: child),
          ],
        ),
      ),
    );
  }
}
