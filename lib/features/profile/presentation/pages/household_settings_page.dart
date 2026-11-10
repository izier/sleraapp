import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../services/sharing/share_card_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../kitchen/presentation/widgets/kitchen_switcher_sheet.dart';
import '../../domain/entities/household_invitation.dart';
import '../providers/household_invitation_provider.dart';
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

  @override
  void initState() {
    super.initState();
    if (widget.joinHouseholdId != null &&
        widget.joinHouseholdId!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showJoinCodeDialog(
            initialCode: widget.joinHouseholdId!.trim(),
          );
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
            const _IncomingHouseholdInvitesSection(),
            isEmbedded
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
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showJoinCodeDialog(),
                icon: const Icon(CupertinoIcons.arrow_down_doc, size: 18),
                label: Text(t.joinHousehold),
              ),
            ),
          ],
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
                    // Incoming Invites
                    const _IncomingHouseholdInvitesSection(),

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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  householdName,
                                  style: AppTypography.headline.copyWith(
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                               if (user.id == ownerId)
                                IconButton(
                                  icon: const Icon(
                                    CupertinoIcons.pencil,
                                    size: 20,
                                  ),
                                  tooltip: t.renameHousehold,
                                  onPressed: () => _showRenameDialog(
                                    user.currentHouseholdId!,
                                    householdName,
                                  ),
                                ),
                              IconButton(
                                icon: const Icon(
                                  CupertinoIcons.arrow_2_squarepath,
                                  size: 20,
                                ),
                                tooltip: t.switchKitchen,
                                onPressed: () =>
                                    KitchenSwitcherSheet.show(context),
                              ),
                            ],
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

                    // Outgoing Pending Invites (Owner Only)
                    if (user.id == ownerId) ...[
                      _OutgoingHouseholdInvitesCard(
                        householdId: user.currentHouseholdId!,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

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
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                          ),
                          onPressed: () => _confirmLeaveHousehold(
                            user.currentHouseholdId!,
                            user.id,
                          ),
                          icon: const Icon(
                            CupertinoIcons.square_arrow_right,
                            size: 18,
                          ),
                          label: Text(t.leaveHousehold),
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
                          if (ownedCount <= 1) return const SizedBox.shrink();

                          return Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpacing.lg,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(
                                    color: AppColors.error,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.md,
                                  ),
                                ),
                                onPressed: () => _confirmDeleteKitchen(
                                  user.currentHouseholdId!,
                                  householdName,
                                ),
                                icon: const Icon(
                                  CupertinoIcons.trash,
                                  size: 18,
                                ),
                                label: Text(t.deleteKitchen),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => KitchenSwitcherSheet.show(context),
                        icon: const Icon(
                          CupertinoIcons.arrow_2_squarepath,
                          size: 18,
                        ),
                        label: Text(t.switchKitchen),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _showJoinCodeDialog(),
                        icon: const Icon(
                          CupertinoIcons.arrow_down_doc,
                          size: 18,
                        ),
                        label: Text(t.joinHousehold),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showRenameDialog(
    String householdId,
    String currentName,
  ) async {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();
    final theme = Theme.of(context);

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        backgroundColor: theme.colorScheme.surface,
        title: Text(
          t.renameHousehold,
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
                  hintText: t.renameHouseholdHint,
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
                    return t.renameHouseholdHint;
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
            child: Text(t.save),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != currentName) {
      try {
        await FirebaseFirestore.instance
            .collection('households')
            .doc(householdId)
            .update({
          'name': newName,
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

  Future<void> _confirmLeaveHousehold(
    String householdId,
    String userId,
  ) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog.adaptive(
        title: Text(t.leaveHouseholdConfirmTitle),
        content: Text(t.leaveHouseholdConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(t.leaveHousehold),
          ),
        ],
      ),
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
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog.adaptive(
        title: Text(t.deleteKitchenConfirmTitle),
        content: Text(t.deleteKitchenConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(t.deleteKitchen),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref
            .read(householdServiceProvider)
            .deleteHousehold(householdId);
        await ref.read(authStateProvider.notifier).refreshProfile();
        if (mounted) {
          SleraToast.info(context, t.deleteKitchenSuccess);
        }
      } catch (_) {
        if (mounted) {
          SleraToast.warning(context, t.cannotDeleteSoleKitchen);
        }
      }
    }
  }

  Future<void> _joinHousehold(String code) async {
    final t = AppLocalizations.of(context)!;
    final trimmedCode = code.trim();
    if (trimmedCode.isEmpty) return;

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
      final err = e.response?.data is Map
          ? (e.response?.data as Map)['error']?.toString()
          : null;
      final message = switch (err) {
        'member-limit' => t.householdMemberLimitReached(
            AiCreditPolicy.entitlementFor(SubscriptionTier.plus).maxAccounts,
          ),
        'household-not-found' => t.householdNoHousehold,
        _ => t.errorSomethingWentWrong,
      };
      SleraToast.error(context, message);
    } catch (_) {
      if (!mounted) return;
      SleraToast.error(context, t.errorSomethingWentWrong);
    }
  }

  Future<void> _showJoinCodeDialog({
    String? initialCode,
  }) async {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: initialCode ?? '');
    final formKey = GlobalKey<FormState>();
    final theme = Theme.of(context);

    final code = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        backgroundColor: theme.colorScheme.surface,
        title: Text(
          t.joinHousehold,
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
                decoration: InputDecoration(
                  hintText: t.joinHouseholdCodeHint,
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
                    return t.joinHouseholdCodeHint;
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
            child: Text(t.joinHousehold),
          ),
        ],
      ),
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

class _IncomingHouseholdInvitesSection extends ConsumerWidget {
  const _IncomingHouseholdInvitesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites =
        ref.watch(pendingHouseholdInvitationsProvider).value ?? const [];
    if (invites.isEmpty) return const SizedBox.shrink();

    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(t.pendingInvitations, style: AppTypography.title3Emphasized),
            const SizedBox(width: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                '${invites.length}',
                style: AppTypography.caption2.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return _SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.house_fill,
                  size: 18,
                  color: theme.colorScheme.primary,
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
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      t.invitedBy(widget.invite.inviterName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnote.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isProcessing)
                const AppleLoadingIndicator(size: 16),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isProcessing ? null : _decline,
                  child: Text(t.declineInvite),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: _isProcessing ? null : _accept,
                  child: Text(t.acceptInvite),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.pendingInvitations, style: AppTypography.title3Emphasized),
        const SizedBox(height: AppSpacing.sm),
        _SettingsCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < invites.length; i++) ...[
                _OutgoingInviteTile(invite: invites[i]),
                if (i < invites.length - 1)
                  const Divider(height: 1, indent: 56),
              ],
            ],
          ),
        ),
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
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final username = widget.invite.invitedUsername.isNotEmpty
        ? '@${widget.invite.invitedUsername}'
        : widget.invite.invitedUserId;

    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest
              .withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          CupertinoIcons.person_badge_plus,
          size: 18,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      title: Text(
        username,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.labelMedium.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        t.pendingInvitations,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption1.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: _isCancelling
          ? const AppleLoadingIndicator(size: 16)
          : IconButton(
              tooltip: t.cancelInvite,
              icon: Icon(
                CupertinoIcons.xmark_circle,
                size: 20,
                color: theme.colorScheme.error,
              ),
              onPressed: _cancel,
            ),
    );
  }
}
