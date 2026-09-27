import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'settings_detail_pages.dart';

bool householdSettingsUsesSplitPaneForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

class HouseholdSettingsPage extends ConsumerStatefulWidget {
  const HouseholdSettingsPage({super.key});

  @override
  ConsumerState<HouseholdSettingsPage> createState() =>
      _HouseholdSettingsPageState();
}

class _HouseholdSettingsPageState extends ConsumerState<HouseholdSettingsPage> {
  final _inviteController = TextEditingController();
  bool _isInviting = false;

  @override
  void dispose() {
    _inviteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final t = AppLocalizations.of(context)!;
    final isEmbedded = SettingsDetailPaneScope.isEmbedded(context);

    if (user == null) {
      return _HouseholdSettingsShell(
        title: t.householdSettings,
        embedded: isEmbedded,
        child: const Center(child: AppleLoadingIndicator()),
      );
    }

    if (user.currentHouseholdId == null) {
      return _HouseholdSettingsShell(
        title: t.householdSettings,
        embedded: isEmbedded,
        child: Center(
          child: isEmbedded
              ? SettingsPaneEmptyState(
                  icon: CupertinoIcons.house,
                  title: t.householdNoHousehold,
                  message: t.householdNoHouseholdMessage,
                )
              : AppEmptyState(
                  icon: CupertinoIcons.house,
                  title: t.householdNoHousehold,
                  message: t.householdNoHouseholdMessage,
                ),
        ),
      );
    }

    return _HouseholdSettingsShell(
      title: t.householdSettings,
      embedded: isEmbedded,
      standaloneAppBar: false,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('households')
            .doc(user.currentHouseholdId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: AppleLoadingIndicator());
          }

          final data = snapshot.data!.data() ?? {};
          final memberIds = List<String>.from(data['memberIds'] ?? []);
          final householdName = data['name']?.toString() ?? t.storageOther;
          final ownerId = data['ownerId']?.toString();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              if (!isEmbedded)
                SliverAppBar.large(
                  backgroundColor: theme.scaffoldBackgroundColor,
                  surfaceTintColor: theme.colorScheme.surface,
                  scrolledUnderElevation: 3.0,
                  leading: IconButton(
                    icon: const Icon(CupertinoIcons.back),
                    onPressed: () => context.pop(),
                  ),
                  title: Text(t.householdSettings),
                ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  AppSpacing.base,
                  SleraBreakpoints.contentSidePaddingForWidth(
                    MediaQuery.sizeOf(context).width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  (isEmbedded ? AppSpacing.xl : AppSpacing.huge) +
                      MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Household Info Card
                    _SettingsCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.householdName,
                            style: AppTypography.footnote.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            householdName,
                            style: AppTypography.headline.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Members Section
                    Text(t.members, style: AppTypography.title3Emphasized),
                    const SizedBox(height: AppSpacing.sm),
                    _SettingsCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < memberIds.length; i++) ...[
                            _MemberTile(
                              memberId: memberIds[i],
                              isOwner: memberIds[i] == ownerId,
                              currentUserId: user.id,
                              canRemove:
                                  user.id == ownerId && memberIds[i] != ownerId,
                              onRemove: () => _removeMember(
                                user.currentHouseholdId!,
                                memberIds[i],
                              ),
                            ),
                            if (i < memberIds.length - 1)
                              const Divider(height: 1, indent: 56),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Invite Section (Owner Only)
                    if (user.id == ownerId) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        t.inviteMember,
                        style: AppTypography.title3Emphasized,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _SettingsCard(
                        child: Column(
                          children: [
                            TextField(
                              controller: _inviteController,
                              style: AppTypography.subheadline,
                              decoration: InputDecoration(
                                hintText: t.inviteHint,
                                isDense: true,
                                filled: true,
                                fillColor: theme
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _isInviting
                                    ? null
                                    : () => _inviteMember(
                                        user.currentHouseholdId!,
                                        memberIds,
                                        user.subscriptionTier,
                                      ),
                                icon: _isInviting
                                    ? const AppleLoadingIndicator(size: 16)
                                    : const Icon(
                                        CupertinoIcons.person_add,
                                        size: 18,
                                      ),
                                label: Text(t.invite),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        ShareCardService.shareHouseholdInvite(
                                      context,
                                      householdId: user.currentHouseholdId!,
                                      householdName: householdName,
                                    ),
                                    icon: const Icon(
                                      CupertinoIcons.share,
                                      size: 16,
                                    ),
                                    label: Text(t.shareInviteLink),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                IconButton.outlined(
                                  tooltip: t.copyInviteCode,
                                  icon: const Icon(
                                    CupertinoIcons.doc_on_doc,
                                    size: 16,
                                  ),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: user.currentHouseholdId!,
                                      ),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Household code copied to clipboard',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _inviteMember(
    String householdId,
    List<String> memberIds,
    SubscriptionTier tier,
  ) async {
    final input = _inviteController.text.trim();
    final t = AppLocalizations.of(context)!;

    if (input.isEmpty) return;

    setState(() => _isInviting = true);
    try {
      final entitlement = AiCreditPolicy.entitlementFor(tier);
      final userQuery = await FirebaseFirestore.instance
          .collection('users_public')
          .where('username', isEqualTo: input.toLowerCase())
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(t.errorUserNotFound)));
        }
        return;
      }

      final invitedUserId = userQuery.docs.first.id;
      if (!memberIds.contains(invitedUserId) &&
          memberIds.length >= entitlement.maxAccounts) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                t.householdMemberLimitReached(entitlement.maxAccounts),
              ),
            ),
          );
        }
        return;
      }

      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      final appCheckToken = await FirebaseAppCheck.instance.getToken();
      if (idToken == null || idToken.isEmpty) {
        throw StateError('unauthenticated');
      }

      await Dio().post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('invitehouseholdmember'),
        data: {'householdId': householdId, 'userId': invitedUserId},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
            if (appCheckToken != null && appCheckToken.isNotEmpty)
              'X-Firebase-AppCheck': appCheckToken,
          },
        ),
      );

      _inviteController.clear();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.memberAdded)));
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final errorCode = e.response?.data is Map
          ? (e.response?.data as Map)['error']?.toString()
          : null;
      final message = errorCode == 'member-limit'
          ? t.householdMemberLimitReached(
              AiCreditPolicy.entitlementFor(tier).maxAccounts,
            )
          : t.errorSomethingWentWrong;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _isInviting = false);
    }
  }

  Future<void> _removeMember(String householdId, String memberId) async {
    final t = AppLocalizations.of(context)!;
    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      final appCheckToken = await FirebaseAppCheck.instance.getToken();
      if (idToken == null || idToken.isEmpty) {
        throw StateError('unauthenticated');
      }

      await Dio().post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('removehouseholdmember'),
        data: {'householdId': householdId, 'userId': memberId},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
            if (appCheckToken != null && appCheckToken.isNotEmpty)
              'X-Firebase-AppCheck': appCheckToken,
          },
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.errorSomethingWentWrong)));
    }
  }
}

class _HouseholdSettingsShell extends StatelessWidget {
  const _HouseholdSettingsShell({
    required this.title,
    required this.embedded,
    required this.child,
    this.standaloneAppBar = true,
  });

  final String title;
  final bool embedded;
  final Widget child;
  final bool standaloneAppBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      MediaQuery.sizeOf(context).width,
      compactPadding: AppSpacing.screenPadding,
    );

    if (embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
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
          Expanded(child: child),
        ],
      );
    }

    return Scaffold(
      appBar: standaloneAppBar
          ? AppBar(
              leading: IconButton(
                icon: const Icon(CupertinoIcons.back),
                onPressed: () => context.pop(),
              ),
              title: Text(title),
            )
          : null,
      body: Center(child: AdaptiveContentWidth(child: child)),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child, this.padding});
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

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.memberId,
    required this.isOwner,
    required this.currentUserId,
    required this.canRemove,
    required this.onRemove,
  });

  final String memberId;
  final bool isOwner;
  final String currentUserId;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('users_public')
          .doc(memberId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(height: 56);
        final data = snapshot.data!.data() ?? {};
        final displayName =
            data['displayName']?.toString() ??
            data['username']?.toString() ??
            t.unknownUser;
        final isMe = memberId == currentUserId;

        return ListTile(
          leading: UserAvatar(url: data['avatarUrl']?.toString(), radius: 18),
          title: Text(
            isMe ? '$displayName (${t.profile})' : displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMedium.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          subtitle: isOwner
              ? Text(
                  t.owner,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                )
              : null,
          trailing: canRemove
              ? IconButton(
                  icon: Icon(
                    CupertinoIcons.person_badge_minus,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                  onPressed: onRemove,
                )
              : null,
        );
      },
    );
  }
}
