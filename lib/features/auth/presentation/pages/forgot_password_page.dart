import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_error_localizer.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  String? _emailError;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final state = ref.watch(signInStateProvider);
    final isLoading = state.isLoading;

    String? serverError;
    if (state.hasError) {
      final error = state.error;
      if (error is AuthException) {
        serverError = localizeAuthError(error, t);
      } else {
        serverError = t.errorUnknown;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(t.forgotPassword),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(CupertinoIcons.back),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text(
            _sent ? t.resetLinkSent : t.forgotPasswordInstruction,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!_sent) ...[
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: t.email,
                errorText: _emailError,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (serverError != null) ...[
              Text(
                serverError,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            FilledButton(
              onPressed: isLoading ? null : _submit,
              child: isLoading
                  ? const AppleLoadingIndicator(size: 20, strokeWidth: 2)
                  : Text(t.sendResetLink),
            ),
          ] else ...[
            FilledButton(
              onPressed: () => context.pop(),
              child: Text(t.backToLogin),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _emailError = AppLocalizations.of(context)!.errorInvalidEmail);
      return;
    }
    setState(() => _emailError = null);

    await ref.read(signInStateProvider.notifier).sendPasswordResetEmail(email);
    if (!mounted) return;
    
    if (!ref.read(signInStateProvider).hasError) {
      setState(() => _sent = true);
    }
  }
}
