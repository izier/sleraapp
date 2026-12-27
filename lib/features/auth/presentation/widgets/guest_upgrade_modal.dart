import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/ds/slera_segmented_control.dart';
import '../providers/auth_provider.dart';

Future<void> showGuestUpgradeModal(
  BuildContext context, {
  String reason = 'banner',
}) {
  final isCompact = MediaQuery.sizeOf(context).width < 600;
  if (isCompact) {
    final t = AppLocalizations.of(context)!;
    final title = switch (reason) {
      'limit' => t.guestUpgradeTitleLimit,
      'disabled' => t.guestUpgradeTitleDisabled,
      _ => t.guestUpgradeTitleBanner,
    };
    return AppBottomSheet.show<void>(
      context: context,
      title: title,
      child: GuestUpgradeModal(reason: reason, embeddedInSheet: true),
    );
  }
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => GuestUpgradeModal(reason: reason),
  );
}

class GuestUpgradeModal extends ConsumerStatefulWidget {
  const GuestUpgradeModal({
    super.key,
    this.reason = 'banner',
    this.embeddedInSheet = false,
  });

  final String reason;
  final bool embeddedInSheet;

  @override
  ConsumerState<GuestUpgradeModal> createState() => _GuestUpgradeModalState();
}

enum _ConflictKind { email, google }

enum _AuthMode { create, signin }

class _GuestUpgradeModalState extends ConsumerState<GuestUpgradeModal> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  _AuthMode _mode = _AuthMode.create;
  bool _obscurePassword = true;
  bool _busy = false;
  String? _error;
  _ConflictKind? _conflictKind;
  AuthCredential? _pendingCredential;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _finalizeUpgrade() async {
    await ref.read(authStateProvider.notifier).finalizeGuestUpgrade();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _mergeGuestTokenIntoCurrent(String guestIdToken) async {
    final targetUser = FirebaseAuth.instance.currentUser;
    if (targetUser == null) return;
    final targetIdToken = await targetUser.getIdToken();
    if (targetIdToken == null || targetIdToken.isEmpty) return;
    String? appCheckToken;
    try {
      appCheckToken = await FirebaseAppCheck.instance.getToken();
    } catch (_) {}
    await DioClient.createDio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('mergeguestaccount'),
      data: {'guestIdToken': guestIdToken},
      options: Options(
        headers: {
          'Authorization': 'Bearer $targetIdToken',
          'Content-Type': 'application/json',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );
    await ref.read(authStateProvider.notifier).refreshProfile();
  }

  Future<void> _handleGoogle() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_mode == _AuthMode.signin) {
        final guestIdToken =
            user.isAnonymous ? await user.getIdToken() : null;
        if (kIsWeb) {
          final provider = GoogleAuthProvider()
            ..setCustomParameters({'prompt': 'select_account'});
          await FirebaseAuth.instance.signInWithPopup(provider);
        } else {
          final account = await GoogleSignIn.instance.authenticate();
          final idToken = account.authentication.idToken;
          if (idToken == null) throw StateError('missing-google-token');
          final cred = GoogleAuthProvider.credential(idToken: idToken);
          await FirebaseAuth.instance.signInWithCredential(cred);
        }
        if (guestIdToken != null && guestIdToken.isNotEmpty) {
          await _mergeGuestTokenIntoCurrent(guestIdToken).catchError((_) {});
        }
        if (mounted) Navigator.of(context).pop();
        return;
      }

      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        await user.linkWithPopup(provider);
      } else {
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        if (idToken == null) throw StateError('missing-google-token');
        final cred = GoogleAuthProvider.credential(idToken: idToken);
        await user.linkWithCredential(cred);
      }
      await user.reload();
      await _finalizeUpgrade();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' ||
          e.code == 'email-already-in-use') {
        setState(() {
          _conflictKind = _ConflictKind.google;
          _pendingCredential = e.credential;
        });
      } else if (e.code != 'popup-closed-by-user') {
        setState(() => _error = e.message ?? e.code);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleEmailSubmit(AppLocalizations t) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!email.contains('@')) {
      setState(() => _error = t.guestInvalidEmail);
      return;
    }
    if (_mode == _AuthMode.create && password.length < 8) {
      setState(() => _error = t.guestWeakPassword);
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = t.guestWeakPassword);
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_mode == _AuthMode.signin) {
        final guestIdToken =
            user.isAnonymous ? await user.getIdToken() : null;
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        if (guestIdToken != null && guestIdToken.isNotEmpty) {
          await _mergeGuestTokenIntoCurrent(guestIdToken).catchError((_) {});
        }
        if (mounted) Navigator.of(context).pop();
        return;
      }

      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.linkWithCredential(credential);
      await user.sendEmailVerification().catchError((_) {});
      await user.reload();
      await _finalizeUpgrade();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' ||
          e.code == 'email-already-in-use') {
        setState(() {
          _conflictKind = _ConflictKind.email;
          _pendingCredential = EmailAuthProvider.credential(
            email: email,
            password: password,
          );
        });
      } else {
        setState(() => _error = e.message ?? e.code);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resolveConflict({required bool merge}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final guestUser = FirebaseAuth.instance.currentUser;
      final guestIdToken = merge && (guestUser?.isAnonymous ?? false)
          ? await guestUser!.getIdToken()
          : null;

      if (_conflictKind == _ConflictKind.email) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else if (_pendingCredential != null) {
        await FirebaseAuth.instance.signInWithCredential(_pendingCredential!);
      } else if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'});
        await FirebaseAuth.instance.signInWithPopup(provider);
      }

      if (merge && guestIdToken != null && guestIdToken.isNotEmpty) {
        await _mergeGuestTokenIntoCurrent(guestIdToken);
      }
      if (mounted) Navigator.of(context).pop();
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final isLimit = widget.reason == 'limit';
    final isDisabled = widget.reason == 'disabled';

    final title = _conflictKind != null
        ? t.guestUpgradeTitleConflict
        : isLimit
            ? t.guestUpgradeTitleLimit
            : isDisabled
                ? t.guestUpgradeTitleDisabled
                : t.guestUpgradeTitleBanner;

    final bodyText = _conflictKind != null
        ? t.guestUpgradeBodyConflict
        : isLimit
            ? t.guestUpgradeBodyLimit
            : isDisabled
                ? t.guestUpgradeBodyDisabled
                : t.guestUpgradeBodyBanner;

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.embeddedInSheet) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.title3Emphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
              ),
              SleraIconButton.ghost(
                appIcon: AppIcons.close,
                tooltip: t.cancel,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Text(
          bodyText,
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_conflictKind != null) ...[
          SleraButton.filled(
            width: double.infinity,
            label: t.guestConflictMerge,
            onPressed: _busy ? null : () => _resolveConflict(merge: true),
          ),
          const SizedBox(height: AppSpacing.sm),
          SleraButton.tonal(
            width: double.infinity,
            label: t.guestConflictSwitch,
            onPressed: _busy ? null : () => _resolveConflict(merge: false),
          ),
          const SizedBox(height: AppSpacing.xs),
          SleraButton.ghost(
            width: double.infinity,
            label: t.guestConflictCancel,
            onPressed: _busy
                ? null
                : () => setState(() {
                      _conflictKind = null;
                      _pendingCredential = null;
                      _error = null;
                    }),
          ),
        ] else ...[
          SleraSegmentedControl<_AuthMode>(
            value: _mode,
            expand: true,
            onChanged: (next) => setState(() {
              _mode = next;
              _error = null;
            }),
            options: [
              SleraSegmentedOption(
                value: _AuthMode.create,
                label: t.createAccount,
              ),
              SleraSegmentedOption(
                value: _AuthMode.signin,
                label: t.login,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SleraButton.outlined(
            width: double.infinity,
            label: t.guestUpgradeContinueGoogle,
            onPressed: _busy ? null : _handleGoogle,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: Divider(color: ext.borderHairline, height: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  t.orContinueWith,
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
              Expanded(child: Divider(color: ext.borderHairline, height: 1)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _emailController,
            labelText: t.email,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _passwordController,
            labelText: t.password,
            hintText: _mode == _AuthMode.create ? t.guestUpgradePasswordHint : null,
            obscureText: _obscurePassword,
            suffixWidget: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: AppIcon(
                _obscurePassword ? AppIcons.eye : AppIcons.eyeSlash,
                size: AppIconSize.control,
                color: ext.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SleraButton.filled(
            width: double.infinity,
            label: _mode == _AuthMode.create
                ? t.guestUpgradeSubmitCreate
                : t.guestUpgradeSubmitSignin,
            onPressed: _busy ? null : () => _handleEmailSubmit(t),
          ),
          const SizedBox(height: AppSpacing.xs),
          SleraButton.ghost(
            width: double.infinity,
            label: t.guestNotNow,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _error!,
            style: AppTypography.footnote.copyWith(color: ext.errorText),
          ),
        ],
      ],
    );

    if (widget.embeddedInSheet) {
      return SingleChildScrollView(child: body);
    }

    return Dialog(
      backgroundColor: ext.surfaceElevatedColor,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.dialogRadius,
        side: BorderSide(color: ext.borderHairline, width: 0.75),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: body,
        ),
      ),
    );
  }
}
