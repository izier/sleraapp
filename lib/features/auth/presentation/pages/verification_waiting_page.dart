import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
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
      if (!mounted || _isChecking) return;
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
    if (_isChecking) return;
    setState(() => _isChecking = true);
    HapticFeedback.mediumImpact();

    try {
      // Explicitly call reload and verify auth state
      await ref.read(authStateProvider.notifier).checkEmailVerified();
      if (!mounted) return;
      final isVerified =
          ref.read(authStateProvider).value?.emailVerified == true;
      if (!isVerified) {
        final t = AppLocalizations.of(context)!;
        SleraToast.info(context, t.verificationWaitingStatus);
      }
    } catch (_) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        SleraToast.error(context, t.errorUnknown);
      }
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = verificationWaitingUsesBoundedCardForWidth(width);
    final t = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final ext = AppThemeExtension.of(context);

    return Scaffold(
      backgroundColor: ext.bgColor,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar.large(
              pinned: true,
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              title: Text(t.verifyEmail),
              actions: [
                SleraIconButton.tonal(
                  tooltip: t.logout,
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    ref.read(authStateProvider.notifier).logout();
                  },
                  appIcon: AppIcons.logout,
                  iconColor: ext.errorText,
                ),
              ],
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                  width,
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
                    child: SleraCard.elevated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      borderRadius: AppRadius.card,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: AppSpacing.huge,
                              height: AppSpacing.huge,
                              decoration: BoxDecoration(
                                color: ext.warningBg,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: AppIcon(
                                  AppIcons.mail,
                                  selected: true,
                                  color: ext.warningText,
                                  size: AppIconSize.hero,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          Text(
                            t.verificationEmailSent,
                            textAlign: TextAlign.center,
                            style: AppTypography.title3Emphasized.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          Text(
                            t.verificationInstruction(
                              user?.email ?? 'your email',
                            ),
                            textAlign: TextAlign.center,
                            style: AppTypography.body.copyWith(
                              color: ext.textSecondary,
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
                              color: ext.surfaceAltColor,
                              borderRadius: AppRadius.mdRadius,
                              border: Border.all(
                                color: ext.borderHairline,
                                width: 0.6,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_isChecking)
                                  const AppleLoadingIndicator.small()
                                else
                                  AppIcon(
                                    AppIcons.history,
                                    size: AppIconSize.control,
                                    color: ext.warningText,
                                  ),
                                const SizedBox(width: AppSpacing.sm),
                                Flexible(
                                  child: Text(
                                    _isChecking
                                        ? t.verificationCheckingStatus
                                        : t.verificationWaitingStatus,
                                    style: AppTypography.footnoteEmphasized
                                        .copyWith(color: ext.textPrimary),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),

                          // Manual Check Button
                          SleraButton.filled(
                            width: double.infinity,
                            isLoading: _isChecking,
                            label: t.checkVerificationStatus,
                            onPressed: _isChecking
                                ? null
                                : _triggerManualCheck,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Resend Email with countdown
                          SleraButton.ghost(
                            width: double.infinity,
                            foregroundColor: ext.primaryText,
                            label: _cooldownSeconds > 0
                                ? t.resendEmailCountdown(_cooldownSeconds)
                                : t.resendVerificationEmail,
                            onPressed: _cooldownSeconds > 0
                                ? null
                                : () async {
                                    HapticFeedback.lightImpact();
                                    final sent = await ref
                                        .read(signInStateProvider.notifier)
                                        .sendEmailVerification();
                                    if (!context.mounted) return;
                                    if (sent) {
                                      _startCooldown();
                                      SleraToast.success(
                                        context,
                                        t.verificationEmailSent,
                                      );
                                    } else {
                                      SleraToast.error(context, t.errorUnknown);
                                    }
                                  },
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
    );
  }
}
