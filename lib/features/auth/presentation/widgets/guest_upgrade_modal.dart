import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/network/dio_client.dart';
import '../providers/auth_provider.dart';

Future<void> showGuestUpgradeModal(
  BuildContext context, {
  String reason = 'banner',
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => GuestUpgradeModal(reason: reason),
  );
}

class GuestUpgradeModal extends ConsumerStatefulWidget {
  const GuestUpgradeModal({super.key, this.reason = 'banner'});

  final String reason;

  @override
  ConsumerState<GuestUpgradeModal> createState() => _GuestUpgradeModalState();
}

enum _ConflictKind { email, google }

class _GuestUpgradeModalState extends ConsumerState<GuestUpgradeModal> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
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

  Future<void> _linkGoogle() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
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

  Future<void> _linkEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (!email.contains('@')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Use a password of at least 8 characters.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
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
    final isLimit = widget.reason == 'limit';
    final isDisabled = widget.reason == 'disabled';
    final title = _conflictKind != null
        ? 'Account already exists'
        : isLimit
            ? 'Guest AI preview used'
            : isDisabled
                ? 'Create a free account'
                : 'Save your progress';

    return AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_conflictKind != null) ...[
                const Text(
                  'This account already exists in Slera. Choose whether to merge your guest recipes and data into it, sign in without merging, or use a different email.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed:
                      _busy ? null : () => _resolveConflict(merge: true),
                  child: const Text('Sign in & merge guest data'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed:
                      _busy ? null : () => _resolveConflict(merge: false),
                  child: const Text('Sign in without merging'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _conflictKind = null;
                            _pendingCredential = null;
                            _error = null;
                          }),
                  child: const Text('Use a different email / Cancel'),
                ),
              ] else ...[
                Text(
                  isLimit
                      ? 'You have used your 1 free guest AI preview. Sign up for free to keep all your saved recipes and pantry data with zero data loss.'
                      : 'Sign up free with Google or Email to keep your saved recipes and pantry items permanently.',
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _busy ? null : _linkGoogle,
                  child: const Text('Continue with Google'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password (min. 8 chars)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _linkEmail,
                  child: const Text('Sign up & keep my data'),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (_conflictKind == null)
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Not now'),
          ),
      ],
    );
  }
}
