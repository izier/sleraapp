import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/ds/slera_ds.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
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
  String? _serverError;
  bool _isSubmitting = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    final signedInEmail = ref.read(authStateProvider).asData?.value?.email;
    if (signedInEmail != null &&
        signedInEmail.isNotEmpty &&
        _emailController.text.isEmpty) {
      _emailController.text = signedInEmail;
    }
  }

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
    final isLoading = _isSubmitting;
    final serverError = _serverError;
    final ext = AppThemeExtension.of(context);

    return Scaffold(
      backgroundColor: ext.bgGrouped,
      body: SleraBrandBackdropSlot(
        child: Stack(
          children: [
            // ── Scrollable Content ─────────────────────────────────────────────
            SafeArea(
              child: CustomScrollView(
                slivers: [
                  SleraSliverAppBar(
                    leading: const SleraBackButton(),
                    title: t.forgotPassword,
                    includeTopSafeArea: false,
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
                        AdaptiveContentWidth(
                          maxWidth: isBounded ? 420 : double.infinity,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: AppSpacing.md),

                              // Transition based on success status
                              AnimatedSwitcher(
                                duration: AppAnimations.resolve(
                                  context,
                                  AppAnimations.medium,
                                ),
                                child: _sent
                                    ? _buildSuccessView(context, t, ext)
                                    : _buildFormView(
                                        context,
                                        t,
                                        ext,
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
              const ModalBarrier(
                dismissible: false,
                color: AppColors.overlayLight,
              ),
              const Center(
                child: SleraSurfaceCard(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: AppleLoadingIndicator(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFormView(
    BuildContext context,
    AppLocalizations t,
    AppThemeExtension ext,
    bool isLoading,
    String? serverError,
  ) {
    return SleraSurfaceCard(
      key: const ValueKey('form_view'),
      variant: SleraSurfaceVariant.stage,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.forgotPasswordInstruction,
            style: AppTypography.footnote.copyWith(
              color: ext.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // EMAIL INPUT
          AppTextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) {
              if (_emailError != null || _serverError != null) {
                setState(() {
                  _emailError = null;
                  _serverError = null;
                });
              }
            },
            prefixAppIcon: AppIcons.mail,
            labelText: t.email,
            errorText: _emailError,
          ),
          const SizedBox(height: AppSpacing.lg),

          if (serverError != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: ext.errorBg,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(
                  color: ext.errorText.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.error,
                    selected: true,
                    color: ext.errorText,
                    size: AppIconSize.control,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      serverError,
                      style: AppTypography.footnoteEmphasized.copyWith(
                        color: ext.errorText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // SUBMIT BUTTON
          SleraButton.filled(
            width: double.infinity,
            isLoading: isLoading,
            label: t.sendResetLink,
            onPressed: isLoading
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    _submit();
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView(
    BuildContext context,
    AppLocalizations t,
    AppThemeExtension ext,
  ) {
    return SleraSurfaceCard(
      key: const ValueKey('success_view'),
      variant: SleraSurfaceVariant.stage,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: AppSpacing.huge,
              height: AppSpacing.huge,
              decoration: BoxDecoration(
                color: ext.successBg,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.checkCircle,
                  selected: true,
                  color: ext.successText,
                  size: AppIconSize.hero,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            t.resetLinkSent,
            textAlign: TextAlign.center,
            style: AppTypography.title3Emphasized.copyWith(
              color: ext.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.resetLinkSentDetail,
            textAlign: TextAlign.center,
            style: AppTypography.footnote.copyWith(
              color: ext.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SleraButton.filled(
            width: double.infinity,
            label: t.backToLogin,
            onPressed: () {
              HapticFeedback.lightImpact();
              if (context.canPop()) {
                context.pop();
              } else {
                final isSignedIn = ref.read(authStateProvider).value != null;
                context.go(isSignedIn ? RouteNames.home : RouteNames.auth);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context)!;
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _emailError = t.errorInvalidEmail);
      return;
    }
    setState(() {
      _emailError = null;
      _serverError = null;
      _isSubmitting = true;
    });

    try {
      await ref
          .read(signInStateProvider.notifier)
          .sendPasswordResetEmailDirect(email);
      if (!mounted) return;
      setState(() => _sent = true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _serverError = localizeAuthError(e, t));
    } catch (_) {
      if (!mounted) return;
      setState(() => _serverError = t.errorUnknown);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
