import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../providers/auth_provider.dart';

class VerificationWaitingPage extends ConsumerStatefulWidget {
  const VerificationWaitingPage({super.key});

  @override
  ConsumerState<VerificationWaitingPage> createState() => _VerificationWaitingPageState();
}

class _VerificationWaitingPageState extends ConsumerState<VerificationWaitingPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      ref.read(authStateProvider.notifier).checkEmailVerified();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.verifyEmail),
        actions: [
          IconButton(
            onPressed: () => ref.read(authStateProvider.notifier).logout(),
            icon: const Icon(CupertinoIcons.square_arrow_right),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(CupertinoIcons.mail, size: 80, color: Colors.orange),
            const SizedBox(height: AppSpacing.lg),
            Text(
              t.verificationEmailSent,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Please check your email (${user?.email}) and click the verification link to continue.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.huge),
            const AppleLoadingIndicator(),
            const SizedBox(height: AppSpacing.huge),
            TextButton(
              onPressed: () {
                ref.read(signInStateProvider.notifier).sendEmailVerification();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t.verificationEmailSent)),
                );
              },
              child: Text(t.verifyEmail), // Use Resend Email text if available
            ),
          ],
        ),
      ),
    );
  }
}
