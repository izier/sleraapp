import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/modals/slera_text_input_dialog.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../kitchen/presentation/widgets/kitchen_switcher_sheet.dart';
import '../../domain/entities/household_invitation.dart';
import '../providers/household_invitation_provider.dart';
import '../providers/social_provider.dart';
import '../providers/household_provider.dart';
import 'settings_detail_pages.dart';

bool householdSettingsUsesSplitPaneForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

class HouseholdSettingsPage extends ConsumerStatefulWidget {
  const HouseholdSettingsPage({super.key, this.joinHouseholdId});

  final String? joinHouseholdId;

  @override
  ConsumerState<HouseholdSettingsPage> createState() =>
      _HouseholdSettingsPageState();
}

class _HouseholdSettingsPageState extends ConsumerState<HouseholdSettingsPage> {
  final _inviteController = TextEditingController();
  bool _isInviting = false;
  bool _isJoining = false;

  @override
  void initState() {
    super.initState();
    if (widget.joinHouseholdId != null &&
        widget.joinHouseholdId!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showJoinCodeDialog(initialCode: widget.joinHouseholdId!.trim());
        }
      });
    }
  }

  @override
  void dispose() {
    _inviteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(
      authStateProvider.select((s) {
        final u = s.asData?.value;
        if (u == null) return null;
        return (
          id: u.id,
          currentHouseholdId: u.currentHouseholdId,
          subscriptionTier: u.subscriptionTier,
        );
      }),
    );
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
        child: ListView(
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
          children: [
            AdaptiveContentWidth(
              maxWidth: 680,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _IncomingHouseholdInvitesSection(),
                  AppEmptyState.empty(
                    iconPair: AppIcons.home,
                    title: t.householdNoHousehold,
                    message: t.householdNoHouseholdMessage,
                    compact: isEmbedded,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SleraButton.outlined(
                    label: t.joinHousehold,
                    icon: const AppIcon(
                      AppIcons.cloudDownload,
                      size: AppIconSize.control,
                    ),
                    width: double.infinity,
                    onPressed: () => _showJoinCodeDialog(),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final householdAsync = ref.watch(
      householdDocProvider(user.currentHouseholdId!),
    );

    return _HouseholdSettingsShell(
      title: t.householdSettings,
      embedded: isEmbedded,
      standaloneAppBar: !householdAsync.hasValue || householdAsync.hasError,
      child: householdAsync.when(
        loading: () => const Center(child: AppleLoadingIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: AppEmptyState.error(
              title: t.errorSomethingWentWrong,
              message: e.toString(),
              action: SleraButton.outlined(
                label: t.tryAgain,
                onPressed: () => ref.invalidate(
                  householdDocProvider(user.currentHouseholdId!),
                ),
              ),
            ),
          ),
        ),
        data: (rawData) {
          final data = rawData ?? const <String, dynamic>{};
          final memberIds = List<String>.from(data['memberIds'] ?? []);
          final householdName = data['name']?.toString() ?? t.storageOther;
          final ownerId = data['ownerId']?.toString();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              if (!isEmbedded)
                SleraSliverAppBar(
                  leading: const SleraBackButton(),
                  title: t.householdSettings,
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
                sliver: SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
                    maxWidth: 680,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Incoming Invites
                        const _IncomingHouseholdInvitesSection(),

                        // Household Info Card
                        SleraCard.elevated(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.householdName,
                                style: AppTypography.footnote.copyWith(
                                  color: AppThemeExtension.of(
                                    context,
                                  ).textSecondary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      householdName,
                                      style: AppTypography.headline.copyWith(
                                        color: AppThemeExtension.of(
                                          context,
                                        ).textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (user.id == ownerId)
                                    SleraIconButton.ghost(
                                      appIcon: AppIcons.edit,
                                      size: SleraIconButtonSize.small,
                                      tooltip: t.renameHousehold,
                                      onPressed: () => _showRenameDialog(
                                        user.currentHouseholdId!,
                                        householdName,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Members Section
                        SleraGroupedSection(
                          header: t.members,
                          dividerIndent: AppSpacing.xxl + AppSpacing.md,
                          children: [
                            for (final memberId in memberIds)
                              _MemberTile(
                                memberId: memberId,
                                isOwner: memberId == ownerId,
                                currentUserId: user.id,
                                canRemove:
                                    user.id == ownerId && memberId != ownerId,
                                onRemove: () => _removeMember(
                                  user.currentHouseholdId!,
                                  memberId,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Outgoing Pending Invites (Owner Only)
                        if (user.id == ownerId) ...[
                          _OutgoingHouseholdInvitesCard(
                            householdId: user.currentHouseholdId!,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],

                        // Invite Section (Owner Only)
                        if (user.id == ownerId) ...[
                          SleraSectionHeader(
                            title: t.inviteMember,
                            dense: true,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SleraCard.elevated(
                            child: Column(
                              children: [
                                AppTextField(
                                  controller: _inviteController,
                                  hintText: t.inviteHint,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                SleraButton.filled(
                                  label: t.invite,
                                  width: double.infinity,
                                  isLoading: _isInviting,
                                  icon: const AppIcon(
                                    AppIcons.personAdd,
                                    size: AppIconSize.control,
                                  ),
                                  onPressed: _isInviting
                                      ? null
                                      : () => _inviteMember(
                                          user.currentHouseholdId!,
                                          memberIds,
                                          user.subscriptionTier,
                                        ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SleraButton.outlined(
                                        label: t.shareInviteLink,
                                        width: double.infinity,
                                        icon: const AppIcon(
                                          AppIcons.share,
                                          size: AppIconSize.inline,
                                        ),
                                        onPressed: () {
                                          final code = data['inviteCode']
                                              ?.toString()
                                              .trim();
                                          final shareId =
                                              (code != null && code.isNotEmpty)
                                              ? code
                                              : user.currentHouseholdId!;
                                          ShareCardService.shareHouseholdInvite(
                                            context,
                                            householdId: shareId,
                                            householdName: householdName,
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    SleraIconButton.outlined(
                                      appIcon: AppIcons.copy,
                                      tooltip: t.copyInviteCode,
                                      onPressed: () {
                                        final code = data['inviteCode']
                                            ?.toString()
                                            .trim();
                                        final copyCode =
                                            (code != null && code.isNotEmpty)
                                            ? code
                                            : user.currentHouseholdId!;
                                        Clipboard.setData(
                                          ClipboardData(text: copyCode),
                                        );
                                        SleraToast.success(
                                          context,
                                          t.householdCodeCopied,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (user.id != ownerId) ...[
                          const SizedBox(height: AppSpacing.xl),
                          SleraButton.destructive(
                            label: t.leaveHousehold,
                            width: double.infinity,
                            icon: const AppIcon(
                              AppIcons.logout,
                              size: AppIconSize.control,
                            ),
                            onPressed: () => _confirmLeaveHousehold(
                              user.currentHouseholdId!,
                              user.id,
                            ),
                          ),
                        ],
                        if (user.id == ownerId) ...[
                          Consumer(
                            builder: (context, ref, _) {
                              final households =
                                  ref.watch(userHouseholdsProvider).value ??
                                  const [];
                              final ownedCount = households
                                  .where((h) => h.isOwner(user.id))
                                  .length;
                              if (ownedCount <= 1) {
                                return const SizedBox.shrink();
                              }

                              return Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.lg,
                                ),
                                child: SleraButton.destructive(
                                  label: t.deleteKitchen,
                                  width: double.infinity,
                                  icon: const AppIcon(
                                    AppIcons.delete,
                                    size: AppIconSize.control,
                                  ),
                                  onPressed: () => _confirmDeleteKitchen(
                                    user.currentHouseholdId!,
                                    householdName,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        SleraButton.outlined(
                          label: t.switchKitchen,
                          width: double.infinity,
                          icon: const AppIcon(
                            AppIcons.refresh,
                            size: AppIconSize.control,
                          ),
                          onPressed: () => KitchenSwitcherSheet.show(context),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SleraButton.outlined(
                          label: t.joinHousehold,
                          width: double.infinity,
                          icon: const AppIcon(
                            AppIcons.cloudDownload,
                            size: AppIconSize.control,
                          ),
                          onPressed: () => _showJoinCodeDialog(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showRenameDialog(String householdId, String currentName) async {
    final t = AppLocalizations.of(context)!;
    final newName = await showSleraTextInputDialog(
      context,
      title: t.renameHousehold,
      hintText: t.renameHouseholdHint,
      cancelLabel: t.cancel,
      confirmLabel: t.save,
      initialValue: currentName,
      textCapitalization: TextCapitalization.words,
    );

    final trimmed = newName?.trim();
    if (trimmed != null && trimmed.isNotEmpty && trimmed != currentName) {
      try {
        await FirebaseFirestore.instance
            .collection('households')
            .doc(householdId)
            .update({
              'name': trimmed,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        if (mounted) {
          SleraToast.success(context, t.renameHouseholdSuccess);
        }
      } catch (_) {
        if (mounted) {
          SleraToast.error(context, t.errorSomethingWentWrong);
        }
      }
    }
  }

  Future<void> _confirmLeaveHousehold(String householdId, String userId) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.leaveHouseholdConfirmTitle,
      message: t.leaveHouseholdConfirmMessage,
      cancelText: t.cancel,
      confirmText: t.leaveHousehold,
      isDestructive: true,
    );

    if (confirmed == true) {
      final success = await _removeMember(householdId, userId);
      if (success && mounted) {
        await ref.read(authStateProvider.notifier).refreshProfile();
        if (mounted) {
          SleraToast.info(context, t.leaveHouseholdSuccess);
        }
      }
    }
  }

  Future<void> _confirmDeleteKitchen(
    String householdId,
    String householdName,
  ) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.deleteKitchenConfirmTitle,
      message: t.deleteKitchenConfirmBody,
      cancelText: t.cancel,
      confirmText: t.deleteKitchen,
      isDestructive: true,
    );

    if (confirmed == true && mounted) {
      try {
        await ref.read(householdServiceProvider).deleteHousehold(householdId);
        await ref.read(authStateProvider.notifier).refreshProfile();
        if (mounted) {
          SleraToast.info(context, t.deleteKitchenSuccess);
        }
      } on DioException catch (e) {
        if (mounted) {
          final data = e.response?.data;
          final errorCode = data is Map ? data['error']?.toString() : null;
          if (errorCode == 'cannot-delete-sole-kitchen') {
            SleraToast.warning(context, t.cannotDeleteSoleKitchen);
          } else {
            SleraToast.error(context, t.errorSomethingWentWrong);
          }
        }
      } catch (_) {
        if (mounted) {
          SleraToast.error(context, t.errorSomethingWentWrong);
        }
      }
    }
  }

  Future<void> _joinHousehold(String code) async {
    final t = AppLocalizations.of(context)!;
    final trimmedCode = code.trim();
    if (_isJoining || trimmedCode.isEmpty) return;

    setState(() => _isJoining = true);
    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      final appCheckToken = await FirebaseAppCheck.instance.getToken();
      if (idToken == null || idToken.isEmpty) {
        throw StateError('unauthenticated');
      }

      await Dio().post<Map<String, dynamic>>(
        CloudFunctionsConfig.endpoint('joinhousehold'),
        data: {'householdId': trimmedCode},
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
            if (appCheckToken != null && appCheckToken.isNotEmpty)
              'X-Firebase-AppCheck': appCheckToken,
          },
        ),
      );

      if (mounted) {
        await ref.read(authStateProvider.notifier).refreshProfile();
        if (mounted) {
          SleraToast.success(context, t.joinHouseholdSuccess);
        }
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final err = data is Map ? data['error']?.toString() : null;
      final rawMax = data is Map ? data['maxAccounts'] : null;
      final serverMax = rawMax is num
          ? rawMax.toInt()
          : AiCreditPolicy.entitlementFor(SubscriptionTier.plus).maxAccounts;
      final message = switch (err) {
        'member-limit' => t.householdMemberLimitReached(serverMax),
        'household-not-found' || 'invitation-required' => t.householdNoHousehold,
        _ => t.errorSomethingWentWrong,
      };
      SleraToast.error(context, message);
    } catch (_) {
      if (!mounted) return;
      SleraToast.error(context, t.errorSomethingWentWrong);
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Future<void> _showJoinCodeDialog({String? initialCode}) async {
    final t = AppLocalizations.of(context)!;
    final code = await showSleraTextInputDialog(
      context,
      title: t.joinHousehold,
      hintText: t.joinHouseholdCodeHint,
      cancelLabel: t.cancel,
      confirmLabel: t.joinHousehold,
      initialValue: initialCode ?? '',
      textCapitalization: TextCapitalization.none,
    );

    if (code != null && code.isNotEmpty) {
      await _joinHousehold(code);
    }
  }

  Future<void> _inviteMember(
    String householdId,
    List<String> memberIds,
    SubscriptionTier tier,
  ) async {
    if (!FeatureGate.checkOrPrompt(
      context,
      ref,
      AppFeature.multiKitchenHousehold,
    )) {
      return;
    }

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
          SleraToast.error(context, t.errorUserNotFound);
        }
        return;
      }

      final invitedUserId = userQuery.docs.first.id;
      if (memberIds.contains(invitedUserId)) {
        if (mounted) {
          SleraToast.warning(context, t.alreadyMember);
        }
        return;
      }

      if (memberIds.length >= entitlement.maxAccounts) {
        if (mounted) {
          SleraToast.warning(
            context,
            t.householdMemberLimitReached(entitlement.maxAccounts),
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
        SleraToast.success(context, t.inviteSent);
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final errorCode = e.response?.data is Map
          ? (e.response?.data as Map)['error']?.toString()
          : null;
      final message = switch (errorCode) {
        'member-limit' => t.householdMemberLimitReached(
          AiCreditPolicy.entitlementFor(tier).maxAccounts,
        ),
        'already-member' => t.alreadyMember,
        _ => t.errorSomethingWentWrong,
      };
      SleraToast.error(context, message);
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } finally {
      if (mounted) setState(() => _isInviting = false);
    }
  }

  Future<bool> _removeMember(String householdId, String memberId) async {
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
      return true;
    } catch (_) {
      if (!mounted) return false;
      SleraToast.error(context, t.errorSomethingWentWrong);
      return false;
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
    final ext = AppThemeExtension.of(context);
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      MediaQuery.sizeOf(context).width,
      compactPadding: AppSpacing.screenPadding,
    );

    if (embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdaptiveContentWidth(
            maxWidth: 680,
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
              style: AppTypography.title1Emphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
          ),
          Expanded(child: child),
        ],
      );
    }

    return Scaffold(
      appBar: standaloneAppBar
          ? SleraDesktopAppBar(
              leading: const SleraBackButton(),
              title: title,
            )
          : null,
      body: child,
    );
  }
}

class _MemberTile extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final profileAsync = ref.watch(userProfileProvider(memberId));

    return profileAsync.when(
      loading: () => const SizedBox(height: 56),
      error: (_, _) => const SizedBox(height: 56),
      data: (profile) {
        final displayName = (profile?.displayName.isNotEmpty ?? false)
            ? profile!.displayName
            : ((profile?.username.isNotEmpty ?? false)
                  ? profile!.username
                  : t.unknownUser);

        return SleraListTile(
          leading: UserAvatar(url: profile?.avatarUrl, radius: 18),
          title: displayName,
          subtitle: isOwner ? t.owner : null,
          trailing: canRemove
              ? SleraIconButton.ghost(
                  appIcon: AppIcons.personRemove,
                  size: SleraIconButtonSize.small,
                  iconColor: ext.errorText,
                  onPressed: onRemove,
                )
              : null,
        );
      },
    );
  }
}

class _IncomingHouseholdInvitesSection extends ConsumerWidget {
  const _IncomingHouseholdInvitesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites =
        ref.watch(pendingHouseholdInvitationsProvider).value ?? const [];
    if (invites.isEmpty) return const SizedBox.shrink();

    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                t.pendingInvitations,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title3Emphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            SleraBadge(
              label: '${invites.length}',
              tone: SleraBadgeTone.primary,
              solid: true,
              compact: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final invite in invites) ...[
          _IncomingInviteTile(invite: invite),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _IncomingInviteTile extends ConsumerStatefulWidget {
  const _IncomingInviteTile({required this.invite});

  final HouseholdInvitation invite;

  @override
  ConsumerState<_IncomingInviteTile> createState() =>
      _IncomingInviteTileState();
}

class _IncomingInviteTileState extends ConsumerState<_IncomingInviteTile> {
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
        SleraToast.success(
          context,
          t.inviteAccepted(widget.invite.householdName),
        );
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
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
        SleraToast.info(context, t.inviteDeclined);
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.elevated(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: ext.tonalBg,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.home,
                    selected: true,
                    size: AppIconSize.control,
                    color: ext.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.invite.householdName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headline.copyWith(
                        color: ext.textPrimary,
                      ),
                    ),
                    Text(
                      t.invitedBy(widget.invite.inviterName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnote.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isProcessing) const AppleLoadingIndicator.small(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SleraButton.outlined(
                  label: t.declineInvite,
                  size: SleraBreakpoints.of(context).isMini
                      ? SleraButtonSize.small
                      : SleraButtonSize.regular,
                  onPressed: _isProcessing ? null : _decline,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SleraButton.filled(
                  label: t.acceptInvite,
                  size: SleraBreakpoints.of(context).isMini
                      ? SleraButtonSize.small
                      : SleraButtonSize.regular,
                  onPressed: _isProcessing ? null : _accept,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OutgoingHouseholdInvitesCard extends ConsumerWidget {
  const _OutgoingHouseholdInvitesCard({required this.householdId});

  final String householdId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites =
        ref.watch(outgoingHouseholdInvitationsProvider(householdId)).value ??
        const [];
    if (invites.isEmpty) return const SizedBox.shrink();

    final t = AppLocalizations.of(context)!;

    return SleraGroupedSection(
      header: t.pendingInvitations,
      children: [
        for (final invite in invites) _OutgoingInviteTile(invite: invite),
      ],
    );
  }
}

class _OutgoingInviteTile extends ConsumerStatefulWidget {
  const _OutgoingInviteTile({required this.invite});

  final HouseholdInvitation invite;

  @override
  ConsumerState<_OutgoingInviteTile> createState() =>
      _OutgoingInviteTileState();
}

class _OutgoingInviteTileState extends ConsumerState<_OutgoingInviteTile> {
  bool _isCancelling = false;

  Future<void> _cancel() async {
    if (_isCancelling) return;
    setState(() => _isCancelling = true);
    final t = AppLocalizations.of(context)!;

    try {
      await ref
          .read(householdInvitationServiceProvider)
          .cancelInvite(widget.invite.id);
      if (mounted) {
        SleraToast.info(context, t.inviteCancelled);
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final username = widget.invite.invitedUsername.isNotEmpty
        ? '@${widget.invite.invitedUsername}'
        : widget.invite.invitedUserId;

    return SleraListTile(
      leadingIcon: AppIcons.personAdd,
      title: username,
      subtitle: t.pendingInvitations,
      trailing: _isCancelling
          ? const AppleLoadingIndicator.small()
          : SleraIconButton.ghost(
              appIcon: AppIcons.close,
              size: SleraIconButtonSize.small,
              iconColor: ext.errorText,
              tooltip: t.cancelInvite,
              onPressed: _cancel,
            ),
    );
  }
}
