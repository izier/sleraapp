import 'dart:async';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../providers/auth_provider.dart';

class VerificationWaitingPage extends ConsumerStatefulWidget {
  const VerificationWaitingPage({super.key});

  @override
  ConsumerState<VerificationWaitingPage> createState() =>
      _VerificationWaitingPageState();
}

class _VerificationWaitingPageState
    extends ConsumerState<VerificationWaitingPage> {
  Timer? _verificationTimer;
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    // Periodically verify every 4 seconds in the background
    _verificationTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      ref.read(authStateProvider.notifier).checkEmailVerified();
    });
  }

  @override
  void dispose() {
    _verificationTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _cooldownSeconds = 30);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_cooldownSeconds > 1) {
        setState(() => _cooldownSeconds--);
      } else {
        setState(() => _cooldownSeconds = 0);
        timer.cancel();
      }
    });
  }

  Future<void> _triggerManualCheck() async {
    setState(() => _isChecking = true);
    HapticFeedback.mediumImpact();

    // Explicitly call reload and verify auth state
    await ref.read(authStateProvider.notifier).checkEmailVerified();

    if (mounted) {
      setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? AppColors.bgDark : AppColors.bgLight,
      body: Stack(
        children: [
          // ── Page Content ───────────────────────────────────────────────────
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  title: Text(
                    t.verifyEmail,
                    style: AppTypography.title3Emphasized.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Logout',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        ref.read(authStateProvider.notifier).logout();
                      },
                      icon: Icon(
                        CupertinoIcons.square_arrow_right,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                    vertical: AppSpacing.lg,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: AppSpacing.md),

                      // Glassmorphic content card
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
                          child: Container(
                            padding: const EdgeInsets.all(
                              AppSpacing.cardPadding + 8,
                            ),
                            decoration: BoxDecoration(
                              color: (isDarkMode ? Colors.white : Colors.black)
                                  .withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              border: Border.all(
                                color:
                                    (isDarkMode ? Colors.white : Colors.black)
                                        .withValues(alpha: 0.08),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Animated Mail Icon with warm glow
                                Center(
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Container(
                                        width: 110,
                                        height: 110,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.secondary
                                                  .withValues(alpha: 0.2),
                                              blurRadius: 28,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        CupertinoIcons.mail_solid,
                                        color: AppColors.secondary,
                                        size: 76,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                Text(
                                  t.verificationEmailSent,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.title3Emphasized
                                      .copyWith(
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: -0.2,
                                      ),
                                ),
                                const SizedBox(height: AppSpacing.md),

                                RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: AppTypography.footnote.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                      height: 1.6,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text: 'Please check your email ',
                                      ),
                                      TextSpan(
                                        text:
                                            user?.email ?? 'your email address',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const TextSpan(
                                        text:
                                            ' and click the verification link to continue.',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                // Animated loading status indicator
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const AppleLoadingIndicator(size: 16),
                                    const SizedBox(width: 10),
                                    Text(
                                      _isChecking
                                          ? 'Checking status...'
                                          : 'Waiting for verification...',
                                      style: AppTypography.caption1.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.5),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                // CHECK STATUS BUTTON (Usability improvement)
                                AdaptiveButton(
                                  color: AppColors.primary,
                                  onPressed: _isChecking
                                      ? null
                                      : _triggerManualCheck,
                                  child: _isChecking
                                      ? const AppleLoadingIndicator(
                                          size: 18,
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        )
                                      : Text(
                                          'Check Verification Status',
                                          style: AppTypography.buttonLarge
                                              .copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                ),
                                const SizedBox(height: AppSpacing.md),

                                // RESEND COOLDOWN BUTTON
                                AdaptiveButton(
                                  isSecondary: true,
                                  color: AppColors.primary,
                                  onPressed: _cooldownSeconds > 0
                                      ? null
                                      : () {
                                          HapticFeedback.lightImpact();
                                          ref
                                              .read(
                                                signInStateProvider.notifier,
                                              )
                                              .sendEmailVerification();
                                          _startCooldown();
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              backgroundColor:
                                                  AppColors.success,
                                              content: Row(
                                                children: [
                                                  const Icon(
                                                    CupertinoIcons
                                                        .check_mark_circled_solid,
                                                    color: Colors.white,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(t.verificationEmailSent),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                  child: Text(
                                    _cooldownSeconds > 0
                                        ? 'Resend Email in ${_cooldownSeconds}s'
                                        : 'Resend Verification Email',
                                    style: AppTypography.buttonMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.huge),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
