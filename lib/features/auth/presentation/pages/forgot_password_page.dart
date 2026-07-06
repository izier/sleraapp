import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_error_localizer.dart';

bool forgotPasswordUsesBoundedFormForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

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
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = forgotPasswordUsesBoundedFormForWidth(width);
    final t = AppLocalizations.of(context)!;
    final state = ref.watch(signInStateProvider);
    final isLoading = state.isLoading;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
      backgroundColor: isDarkMode ? AppColors.bgDark : AppColors.bgLight,
      body: Stack(
        children: [
          // ── Scrollable Content ─────────────────────────────────────────────
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  leading: IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      CupertinoIcons.back,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  title: Text(
                    t.forgotPassword,
                    style: AppTypography.title3Emphasized.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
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
                      AdaptiveContentWidth(
                        maxWidth: isBounded ? 560 : double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: AppSpacing.md),

                            // Transition based on success status
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: _sent
                                  ? _buildSuccessView(context, t)
                                  : _buildFormView(
                                      context,
                                      t,
                                      isDarkMode,
                                      isLoading,
                                      serverError,
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // Loading overlay
          if (isLoading) ...[
            const ModalBarrier(dismissible: false, color: Colors.black38),
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    color: isDarkMode
                        ? Colors.black87
                        : Colors.white.withValues(alpha: 0.9),
                    child: const AppleLoadingIndicator(),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFormView(
    BuildContext context,
    AppLocalizations t,
    bool isDarkMode,
    bool isLoading,
    String? serverError,
  ) {
    return ClipRRect(
      key: const ValueKey('form_view'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          decoration: BoxDecoration(
            color: (isDarkMode ? Colors.white : Colors.black).withValues(
              alpha: 0.03,
            ),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: (isDarkMode ? Colors.white : Colors.black).withValues(
                alpha: 0.08,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.forgotPasswordInstruction,
                style: AppTypography.footnote.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // EMAIL INPUT
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: (isDarkMode ? Colors.white : Colors.black)
                          .withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: _emailError != null
                            ? AppColors.error
                            : (isDarkMode ? Colors.white : Colors.black)
                                  .withValues(alpha: 0.08),
                      ),
                    ),
                    child: TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: AppTypography.subheadline,
                      onChanged: (_) {
                        if (_emailError != null) {
                          setState(() => _emailError = null);
                        }
                      },
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          CupertinoIcons.mail,
                          size: 18,
                          color: _emailError != null
                              ? AppColors.error
                              : Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        labelText: t.email,
                        labelStyle: AppTypography.labelMedium.copyWith(
                          color: _emailError != null
                              ? AppColors.error
                              : Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm + 2,
                        ),
                      ),
                    ),
                  ),
                  if (_emailError != null) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(left: 6.0),
                      child: Text(
                        _emailError!,
                        style: AppTypography.caption2.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              if (serverError != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        CupertinoIcons.exclamationmark_circle_fill,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          serverError,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // SUBMIT BUTTON
              AdaptiveButton(
                color: AppColors.primary,
                onPressed: isLoading
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        _submit();
                      },
                child: Text(
                  t.sendResetLink,
                  style: AppTypography.buttonLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context, AppLocalizations t) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      key: const ValueKey('success_view'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.cardPadding + 8),
          decoration: BoxDecoration(
            color: (isDarkMode ? Colors.white : Colors.black).withValues(
              alpha: 0.03,
            ),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: (isDarkMode ? Colors.white : Colors.black).withValues(
                alpha: 0.08,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Glow background
                    Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.success,
                            blurRadius: 28,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      CupertinoIcons.check_mark_circled_solid,
                      color: AppColors.success,
                      size: 72,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                t.resetLinkSent,
                textAlign: TextAlign.center,
                style: AppTypography.title3Emphasized.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                t.resetLinkSentDetail,
                textAlign: TextAlign.center,
                style: AppTypography.footnote.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.6),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AdaptiveButton(
                color: Theme.of(context).colorScheme.onSurface,
                textColor: Theme.of(context).colorScheme.surface,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  context.pop();
                },
                child: Text(
                  t.backToLogin,
                  style: AppTypography.buttonLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(
        () => _emailError = AppLocalizations.of(context)!.errorInvalidEmail,
      );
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
