import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/legal/legal_documents.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/text/markdown_content_view.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../settings/profile_settings_page_factory.dart';
import '../settings/profile_settings_registry.dart';
import 'settings_detail_pages.dart';

bool profileSettingsUsesSplitPaneForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

class ProfileMenuPage extends ConsumerStatefulWidget {
  const ProfileMenuPage({super.key});

  @override
  ConsumerState<ProfileMenuPage> createState() => _ProfileMenuPageState();
}

class _ProfileMenuPageState extends ConsumerState<ProfileMenuPage> {
  ProfileSettingsPane _selectedPane = ProfileSettingsPane.account;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final useSplitPane = profileSettingsUsesSplitPaneForWidth(width);

    if (useSplitPane) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              SizedBox(
                width: width >= 1100 ? 380 : 340,
                child: _SettingsMenuScroll(
                  user: user,
                  selectedPane: _selectedPane,
                  onSelectPane: _selectPane,
                  useSplitPane: true,
                ),
              ),
              VerticalDivider(
                width: 1,
                color: theme.dividerColor.withValues(alpha: 0.45),
              ),
              Expanded(
                child: SettingsEmbeddedDetailPane(child: _selectedPanePage()),
              ),
            ],
          ),
        ),
      );
    }

    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      width,
      compactPadding: AppSpacing.screenPadding,
    );

    return Scaffold(
      body: Center(
        child: AdaptiveContentWidth(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverAppBar.large(
                backgroundColor: theme.scaffoldBackgroundColor,
                surfaceTintColor: theme.colorScheme.surface,
                scrolledUnderElevation: 3.0,
                leading: Center(
                  child: SleraIconButton.ghost(
                    appIcon: AppIcons.back,
                    tooltip: t.back,
                    onPressed: () => context.pop(),
                  ),
                ),
                title: Text(t.settings),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  sidePadding,
                  AppSpacing.base,
                  sidePadding,
                  AppSpacing.huge + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(
                    _settingsMenuChildren(
                      context,
                      user,
                      selectedPane: _selectedPane,
                      onSelectPane: _selectPane,
                      useSplitPane: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectPane(ProfileSettingsPane pane) {
    setState(() => _selectedPane = pane);
  }

  Widget _selectedPanePage() {
    return profileSettingsPageForPane(_selectedPane);
  }
}

class _SettingsMenuScroll extends StatelessWidget {
  const _SettingsMenuScroll({
    required this.user,
    required this.selectedPane,
    required this.onSelectPane,
    required this.useSplitPane,
  });

  final AppUser? user;
  final ProfileSettingsPane selectedPane;
  final ValueChanged<ProfileSettingsPane> onSelectPane;
  final bool useSplitPane;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.xl,
              AppSpacing.screenPadding,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                SleraIconButton.ghost(
                  appIcon: AppIcons.back,
                  tooltip: t.back,
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    t.settings,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.base,
            AppSpacing.screenPadding,
            AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate(
              _settingsMenuChildren(
                context,
                user,
                selectedPane: selectedPane,
                onSelectPane: onSelectPane,
                useSplitPane: useSplitPane,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

List<Widget> _settingsMenuChildren(
  BuildContext context,
  AppUser? user, {
  required ProfileSettingsPane selectedPane,
  required ValueChanged<ProfileSettingsPane> onSelectPane,
  required bool useSplitPane,
}) {
  final t = AppLocalizations.of(context)!;

  VoidCallback actionFor(ProfileSettingsDestination destination) {
    return () {
      if (useSplitPane) {
        onSelectPane(destination.pane);
      } else {
        context.push(destination.route);
      }
    };
  }

  final aiCredits = profileSettingsDestinationFor(
    ProfileSettingsPane.aiCredits,
  );
  final sleraPoints = profileSettingsDestinationFor(
    ProfileSettingsPane.sleraPoints,
  );

  return [
    _ProfileSummaryCard(user: user),
    const SizedBox(height: AppSpacing.md),
    Row(
      children: [
        Expanded(
          child: _CompactSettingCard(
            icon: aiCredits.icon,
            title: aiCredits.title(t),
            value: user == null
                ? t.notAuthenticated
                : settingsTierLabel(t, user.subscriptionTier),
            selected: useSplitPane && selectedPane == aiCredits.pane,
            onTap: actionFor(aiCredits),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _CompactSettingCard(
            icon: sleraPoints.icon,
            title: sleraPoints.title(t),
            value: user == null ? '-' : '${user.points}',
            selected: useSplitPane && selectedPane == sleraPoints.pane,
            onTap: actionFor(sleraPoints),
          ),
        ),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    SleraGroupedSection(
      children: _settingsDestinationTiles(
        context,
        t,
        user,
        profileSettingsDestinationsForSection(
          ProfileSettingsSection.accountKitchen,
        ),
        selectedPane: selectedPane,
        useSplitPane: useSplitPane,
        actionFor: actionFor,
      ),
    ),
    const SizedBox(height: AppSpacing.md),
    SleraGroupedSection(
      children: _settingsDestinationTiles(
        context,
        t,
        user,
        profileSettingsDestinationsForSection(ProfileSettingsSection.trustPlan),
        selectedPane: selectedPane,
        useSplitPane: useSplitPane,
        actionFor: actionFor,
      ),
    ),
    const SizedBox(height: AppSpacing.md),
    SleraGroupedSection(
      children: [
        SleraListTile(
          leadingIcon: AppIcons.shieldCheck,
          title: t.privacyPolicy,
          showChevron: true,
          onTap: () {
            final locale = Localizations.localeOf(context);
            AppBottomSheet.show(
              context: context,
              title: LegalDocuments.getPrivacyPolicyTitle(locale),
              child: MarkdownContentView(
                data: _stripLeadingMarkdownHeading(
                  LegalDocuments.getPrivacyPolicy(locale),
                ),
              ),
            );
          },
        ),
        SleraListTile(
          leadingIcon: AppIcons.docText,
          title: t.termsOfService,
          showChevron: true,
          onTap: () {
            final locale = Localizations.localeOf(context);
            AppBottomSheet.show(
              context: context,
              title: LegalDocuments.getTermsOfServiceTitle(locale),
              child: MarkdownContentView(
                data: _stripLeadingMarkdownHeading(
                  LegalDocuments.getTermsOfService(locale),
                ),
              ),
            );
          },
        ),
      ],
    ),
    if (user != null) ...[
      const SizedBox(height: AppSpacing.lg),
      SleraGroupedSection(
        children: [
          SleraListTile(
            leadingIcon: AppIcons.logout,
            title: t.logOut,
            destructive: true,
            onTap: () => _confirmSignOut(context, t),
          ),
        ],
      ),
    ],
  ];
}

Future<void> _confirmSignOut(BuildContext context, AppLocalizations t) async {
  final confirmed = await AdaptiveDialog.showConfirmation(
    context: context,
    title: t.logOut,
    message: t.logOutConfirmation,
    confirmText: t.logOut,
    isDestructive: true,
  );

  if (confirmed == true && context.mounted) {
    final container = ProviderScope.containerOf(context);
    await container.read(authStateProvider.notifier).logout();
    if (context.mounted) {
      context.go(RouteNames.auth);
    }
  }
}

List<Widget> _settingsDestinationTiles(
  BuildContext context,
  AppLocalizations t,
  AppUser? user,
  List<ProfileSettingsDestination> destinations, {
  required ProfileSettingsPane selectedPane,
  required bool useSplitPane,
  required VoidCallback Function(ProfileSettingsDestination destination)
  actionFor,
}) {
  final primary = Theme.of(context).colorScheme.primary;
  return [
    for (final destination in destinations)
      Builder(
        builder: (context) {
          final isSelected = useSplitPane && selectedPane == destination.pane;
          return ColoredBox(
            color: isSelected
                ? primary.withValues(alpha: 0.08)
                : AppColors.transparent,
            child: SleraListTile(
              leadingIcon: destination.icon,
              leadingTone: isSelected ? primary : null,
              title: destination.title(t),
              subtitle: destination.subtitle(t, user),
              enabled: !destination.requiresUser || user != null,
              showChevron: !useSplitPane,
              onTap: actionFor(destination),
            ),
          );
        },
      ),
  ];
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final user = this.user;
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return SleraCard.elevated(
      child: Row(
        children: [
          UserAvatar(url: user?.avatarUrl, radius: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _displayName(t, user),
                        style: AppTypography.headline.copyWith(
                          color: ext.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (user != null)
                      UserTierBadge(tier: user.subscriptionTier, size: 18),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  user?.username.isNotEmpty == true
                      ? '@${user!.username}'
                      : t.profile,
                  style: AppTypography.footnote.copyWith(
                    color: ext.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (user != null)
            SleraIconButton.tonal(
              appIcon: AppIcons.edit,
              tooltip: t.editProfile,
              onPressed: () => context.push(RouteNames.editProfile),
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
    this.selected = false,
  });

  final AppIconPair icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);

    return SleraCard(
      variant: selected ? SleraCardVariant.tonal : SleraCardVariant.elevated,
      borderColor: selected ? theme.colorScheme.primary : null,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            icon,
            color: theme.colorScheme.primary,
            size: AppIconSize.nav,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.headline.copyWith(color: ext.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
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

String _stripLeadingMarkdownHeading(String markdown) {
  return markdown.replaceFirst(RegExp(r'^#\s+[^\r\n]+\r?\n+'), '');
}
