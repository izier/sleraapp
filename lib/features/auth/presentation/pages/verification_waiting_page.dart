import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../providers/auth_provider.dart';

bool verificationWaitingUsesBoundedCardForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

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
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = verificationWaitingUsesBoundedCardForWidth(width);
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? AppColors.bgDark : AppColors.bgLight,
      body: Stack(
        children: [
          // ── Page Content ───────────────────────────────────────────────────
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar.large(
                  pinned: true,
                  backgroundColor: theme.scaffoldBackgroundColor,
                  surfaceTintColor: theme.colorScheme.surface,
                  scrolledUnderElevation: 3.0,
                  title: Text(t.verifyEmail),
                  actions: [
                    IconButton(
                      tooltip: t.logout,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        ref.read(authStateProvider.notifier).logout();
                      },
                      icon: Icon(
                        CupertinoIcons.square_arrow_right,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    vertical: AppSpacing.lg,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: AppSpacing.md),

                      // Solid Auth Content Card
                      AdaptiveContentWidth(
                        maxWidth: isBounded ? 560 : double.infinity,
                        child: Container(
                          padding: const EdgeInsets.all(
                            AppSpacing.cardPadding + 8,
                          ),
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? AppColors.cardDark
                                : AppColors.cardLight,
                            borderRadius: AppRadius.cardRadius,
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.5),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.shadow.withValues(
                                  alpha: isDarkMode ? 0.40 : 0.08,
                                ),
                                blurRadius: 32,
                                offset: const Offset(0, 8),
                              ),
                            ],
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
                                style: AppTypography.title3Emphasized.copyWith(
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              Text(
                                t.verificationInstruction(
                                  user?.email ?? 'your email',
                                ),
                                textAlign: TextAlign.center,
                                style: AppTypography.body.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxl),

                              // Status Indicator
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                  horizontal: AppSpacing.lg,
                                ),
                                decoration: BoxDecoration(
                                  color: (isDarkMode
                                          ? Colors.white
                                          : Colors.black)
                                      .withValues(alpha: 0.04),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                  border: Border.all(
                                    color: (isDarkMode
                                            ? Colors.white
                                            : Colors.black)
                                        .withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (_isChecking)
                                      const AppleLoadingIndicator(size: 16)
                                    else
                                      const Icon(
                                        CupertinoIcons.clock,
                                        size: 18,
                                        color: AppColors.secondary,
                                      ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        _isChecking
                                            ? t.verificationCheckingStatus
                                            : t.verificationWaitingStatus,
                                        style: AppTypography.footnoteEmphasized
                                            .copyWith(
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.8),
                                            ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xl),

                              // Manual Check Button
                              AdaptiveButton(
                                onPressed: _isChecking ? null : _triggerManualCheck,
                                child: _isChecking
                                    ? const AppleLoadingIndicator(
                                        size: 16,
                                        color: Colors.white,
                                      )
                                    : Text(t.checkVerificationStatus),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // Resend Email with countdown
                              TextButton(
                                onPressed: _cooldownSeconds > 0
                                    ? null
                                    : () async {
                                        HapticFeedback.lightImpact();
                                        await ref
                                            .read(signInStateProvider.notifier)
                                            .sendEmailVerification();
                                        if (!context.mounted) return;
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
                                                Text(
                                                  t.verificationEmailSent,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                child: Text(
                                  _cooldownSeconds > 0
                                      ? t.resendEmailCountdown(
                                          _cooldownSeconds,
                                        )
                                      : t.resendVerificationEmail,
                                  style: AppTypography.buttonMedium.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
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
