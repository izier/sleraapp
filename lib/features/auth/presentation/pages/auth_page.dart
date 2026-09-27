import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../core/legal/legal_documents.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/glass_container.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/text/markdown_content_view.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../domain/services/password_policy.dart';
import '../../domain/services/username_policy.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_error_localizer.dart';

bool authUsesBoundedFormForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  final _usernameController = TextEditingController();
  final _displayNameController = TextEditingController();

  String? _emailError;
  String? _passwordError;
  String? _passwordConfirmError;
  String? _usernameError;

  bool _isLogin = true;
  bool _isObscured = true;
  bool _agreeToTerms = false;
  bool _isGoogleLoading = false;
  bool _isAppleLoading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mode = GoRouterState.of(context).uri.queryParameters['mode'];
    if (mode == 'register') _isLogin = false;
    if (mode == 'login') _isLogin = true;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    _usernameController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = authUsesBoundedFormForWidth(width);
    final signInState = ref.watch(signInStateProvider);
    final notifier = ref.read(signInStateProvider.notifier);

    final isLoading = signInState.isLoading;
    final t = AppLocalizations.of(context)!;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final locale = ref.watch(localeProvider);

    String? serverError;
    if (signInState.hasError) {
      final error = signInState.error;
      if (error is AuthException) {
        serverError = localizeAuthError(error, t);
      } else {
        serverError = t.errorUnknown;
      }
    }

    ref.listen(signInStateProvider, (prev, next) {
      if (next.hasError && !next.isLoading) {
        final error = next.error;
        if (error is AuthException &&
            (error.type == AuthErrorType.cancelled ||
             error.type == AuthErrorType.popupClosed)) {
          return;
        }
        final message = error is AuthException
            ? localizeAuthError(error, t)
            : t.errorUnknown;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    final systemOverlay = SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: isDarkMode ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDarkMode ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: isDarkMode ? AppColors.bgDark : AppColors.bgLight,
      systemNavigationBarDividerColor: AppColors.transparent,
      systemNavigationBarIconBrightness: isDarkMode ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlay,
      child: Scaffold(
        backgroundColor: isDarkMode ? AppColors.bgDark : AppColors.bgLight,
        body: Stack(
        children: [
          // ── Scrollable Auth Container ──────────────────────────────────────
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: AppColors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  leading: context.canPop()
                      ? IconButton(
                          onPressed: () => context.pop(),
                          icon: Icon(
                            CupertinoIcons.back,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        )
                      : null,
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      AdaptiveContentWidth(
                        maxWidth: isBounded ? 560 : double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Image.asset(AppConstants.logo, height: 120),

                            const SizedBox(height: AppSpacing.lg),

                            // Header Section
                            Align(
                              alignment: Alignment.center,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    _isLogin
                                        ? t.logInToYourAccount
                                        : t.createANewAccount,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.title2Emphasized
                                        .copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    _isLogin
                                        ? t.authLoginSubtitle
                                        : t.authRegisterSubtitle,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.subheadline.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: AppSpacing.xxl),

                            // Form panel in GlassContainer
                            GlassContainer(
                              padding: const EdgeInsets.all(
                                AppSpacing.cardPadding,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // EMAIL/USERNAME FIELD
                                  _buildTextField(
                                    controller: _emailController,
                                    labelText: _isLogin
                                        ? t.emailOrUsernameLogin
                                        : t.email,
                                    errorText: _emailError,
                                    icon: CupertinoIcons.mail,
                                    keyboardType: _isLogin
                                        ? TextInputType.text
                                        : TextInputType.emailAddress,
                                    onChanged: (_) {
                                      if (_emailError != null) {
                                        setState(() => _emailError = null);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: AppSpacing.md),

                                  // REGISTRATION ADDITIONAL FIELDS
                                  AnimatedCrossFade(
                                    duration: const Duration(milliseconds: 250),
                                    crossFadeState: !_isLogin
                                        ? CrossFadeState.showFirst
                                        : CrossFadeState.showSecond,
                                    firstCurve: Curves.easeInOutCubic,
                                    secondCurve: Curves.easeInOutCubic,
                                    layoutBuilder: (
                                      topChild,
                                      topChildKey,
                                      bottomChild,
                                      bottomChildKey,
                                    ) {
                                      return Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          Positioned(
                                            key: bottomChildKey,
                                            left: 0.0,
                                            top: 0.0,
                                            right: 0.0,
                                            child: bottomChild,
                                          ),
                                          Positioned(
                                            key: topChildKey,
                                            child: topChild,
                                          ),
                                        ],
                                      );
                                    },
                                    firstChild: Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppSpacing.xs,
                                      ),
                                      child: Column(
                                        children: [
                                          _buildTextField(
                                            controller: _usernameController,
                                            labelText: t.username,
                                            errorText: _usernameError,
                                            icon: CupertinoIcons.at,
                                            onChanged: (_) {
                                              if (_usernameError != null) {
                                                setState(
                                                  () => _usernameError = null,
                                                );
                                              }
                                            },
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                          _buildTextField(
                                            controller: _displayNameController,
                                            labelText: t.displayName,
                                            icon:
                                                CupertinoIcons.person_crop_circle,
                                          ),
                                          const SizedBox(height: AppSpacing.md),
                                        ],
                                      ),
                                    ),
                                    secondChild: const SizedBox.shrink(),
                                  ),

                                  // PASSWORD FIELD
                                  _buildTextField(
                                    controller: _passwordController,
                                    labelText: t.password,
                                    errorText: _passwordError,
                                    icon: CupertinoIcons.lock,
                                    obscureText: _isObscured,
                                    onChanged: (_) {
                                      setState(() {
                                        _passwordError = null;
                                        if (_passwordConfirmError != null) {
                                          _passwordConfirmError = null;
                                        }
                                      });
                                    },
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _isObscured
                                            ? CupertinoIcons.eye_slash
                                            : CupertinoIcons.eye,
                                        size: 18,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.5),
                                      ),
                                      onPressed: () => setState(
                                        () => _isObscured = !_isObscured,
                                      ),
                                    ),
                                  ),
                                  if (!_isLogin) ...[
                                    _buildPasswordRequirements(locale),
                                  ],

                                  // CONFIRM PASSWORD (REGISTER ONLY)
                                  if (!_isLogin) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    _buildTextField(
                                      controller: _passwordConfirmController,
                                      labelText: t.confirmPassword,
                                      errorText: _passwordConfirmError,
                                      icon: CupertinoIcons.lock_shield,
                                      obscureText: _isObscured,
                                      suffixIcon: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (_passwordConfirmController
                                              .text
                                              .isNotEmpty) ...[
                                            Icon(
                                              _passwordConfirmController.text ==
                                                      _passwordController.text
                                                  ? CupertinoIcons
                                                      .checkmark_circle_fill
                                                  : CupertinoIcons
                                                      .xmark_circle_fill,
                                              size: 16,
                                              color: _passwordConfirmController
                                                          .text ==
                                                      _passwordController.text
                                                  ? AppColors.success
                                                  : AppColors.error,
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          IconButton(
                                            icon: Icon(
                                              _isObscured
                                                  ? CupertinoIcons.eye_slash
                                                  : CupertinoIcons.eye,
                                              size: 18,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                                  .withValues(alpha: 0.5),
                                            ),
                                            onPressed: () => setState(
                                              () => _isObscured = !_isObscured,
                                            ),
                                          ),
                                        ],
                                      ),
                                      onChanged: (_) {
                                        setState(() {
                                          _passwordConfirmError = null;
                                        });
                                      },
                                    ),
                                    _buildConfirmPasswordStatus(locale),
                                  ],

                                  if (!_isLogin) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: _agreeToTerms,
                                          activeColor: AppColors.primary,
                                          onChanged: (val) {
                                            setState(() {
                                              _agreeToTerms = val ?? false;
                                            });
                                          },
                                        ),
                                        Expanded(
                                          child: RichText(
                                            text: TextSpan(
                                              style: AppTypography.caption1.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface,
                                              ),
                                              children: [
                                                TextSpan(
                                                  text: locale.languageCode == 'id'
                                                      ? 'Saya menyetujui '
                                                      : 'I agree to the ',
                                                ),
                                                TextSpan(
                                                  text: locale.languageCode == 'id'
                                                      ? 'Ketentuan Layanan'
                                                      : 'Terms of Service',
                                                  style: const TextStyle(
                                                    color: AppColors.primary,
                                                    fontWeight: FontWeight.bold,
                                                    decoration:
                                                        TextDecoration.underline,
                                                  ),
                                                  recognizer: TapGestureRecognizer()
                                                    ..onTap = () {
                                                      _showTermsOfService(
                                                        context,
                                                        locale,
                                                      );
                                                    },
                                                ),
                                                TextSpan(
                                                  text: locale.languageCode == 'id'
                                                      ? ' dan '
                                                      : ' and ',
                                                ),
                                                TextSpan(
                                                  text: locale.languageCode == 'id'
                                                      ? 'Kebijakan Privasi'
                                                      : 'Privacy Policy',
                                                  style: const TextStyle(
                                                    color: AppColors.primary,
                                                    fontWeight: FontWeight.bold,
                                                    decoration:
                                                        TextDecoration.underline,
                                                  ),
                                                  recognizer: TapGestureRecognizer()
                                                    ..onTap = () {
                                                      _showPrivacyPolicy(
                                                        context,
                                                        locale,
                                                      );
                                                    },
                                                ),
                                                const TextSpan(text: '.'),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],

                                  // Server-side Error Display
                                  if (serverError != null) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: AppSpacing.sm,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.error.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm,
                                        ),
                                        border: Border.all(
                                          color: AppColors.error.withValues(
                                            alpha: 0.2,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            CupertinoIcons
                                                .exclamationmark_circle_fill,
                                            color: AppColors.error,
                                            size: 18,
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Text(
                                              serverError,
                                              style: AppTypography.labelSmall
                                                  .copyWith(
                                                    color: AppColors.error,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.lg),

                                  // SUBMIT CTA BUTTON
                                  AdaptiveButton(
                                    width: double.infinity,
                                    color: AppColors.primary,
                                    onPressed: isLoading
                                        ? null
                                        : () {
                                            HapticFeedback.mediumImpact();
                                            _submit();
                                          },
                                    child: Text(
                                      _isLogin ? t.login : t.createAccount,
                                      style: AppTypography.buttonLarge
                                          .copyWith(
                                            color: AppColors.textOnPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),

                            // Social continue text
                            Center(
                              child: Text(
                                t.orContinueWith,
                                style: AppTypography.caption1.copyWith(
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            // SOCIAL BUTTONS in glassmorphic rows
                            Row(
                              children: [
                                Expanded(
                                  child: _buildSocialButton(
                                    iconPath: AppConstants.google,
                                    label: t.brandGoogle,
                                    isLoading: _isGoogleLoading,
                                    onPressed: isLoading
                                        ? null
                                        : () async {
                                            HapticFeedback.lightImpact();
                                            setState(() => _isGoogleLoading = true);
                                            try {
                                              await notifier.signInGoogle();
                                            } finally {
                                              if (mounted) {
                                                setState(
                                                  () => _isGoogleLoading = false,
                                                );
                                              }
                                            }
                                          },
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: _buildSocialButton(
                                    iconPath: isDarkMode
                                        ? AppConstants.appleDark
                                        : AppConstants.appleLight,
                                    label: t.brandApple,
                                    isLoading: _isAppleLoading,
                                    onPressed: isLoading
                                        ? null
                                        : () async {
                                            HapticFeedback.lightImpact();
                                            setState(() => _isAppleLoading = true);
                                            try {
                                              await notifier.signInApple();
                                            } finally {
                                              if (mounted) {
                                                setState(
                                                  () => _isAppleLoading = false,
                                                );
                                              }
                                            }
                                          },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            // FORGOT PASSWORD
                            if (_isLogin)
                              Center(
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                  ),
                                  onPressed: () =>
                                      context.push(RouteNames.forgotPassword),
                                  child: Text(
                                    t.forgotPassword,
                                    style: AppTypography.buttonMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),

                            // SWITCH MODE CTA
                            Center(
                              child: TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.7),
                                ),
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        HapticFeedback.lightImpact();
                                        notifier.clearError();
                                        _passwordConfirmController.clear();
                                        setState(() => _isLogin = !_isLogin);
                                      },
                                child: RichText(
                                  text: TextSpan(
                                    style: AppTypography.footnote.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: _isLogin
                                            ? "${t.dontHaveAnAccount.split('?').first}? "
                                            : "${t.alreadyHaveAnAccount.split('?').first}? ",
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                      TextSpan(
                                        text: _isLogin
                                            ? t.createAccount
                                            : t.login,
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                   ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.huge),
                          ],
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // GLASSMORPHIC LOADING OVERLAY
          if (isLoading) ...[
            Positioned.fill(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
                  child: Container(
                    color: AppColors.overlayLight,
                    child: Center(
                      child: GlassContainer(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 24,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppleLoadingIndicator(size: 28),
                            const SizedBox(height: 12),
                            Text(
                              t.loading,
                              style: AppTypography.labelMedium.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData icon,
    String? errorText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    ValueChanged<String>? onChanged,
    Widget? suffixIcon,
  }) {
    return AppTextField(
      controller: controller,
      labelText: labelText,
      prefixIcon: icon,
      errorText: errorText,
      obscureText: obscureText,
      isPassword: obscureText,
      keyboardType: keyboardType,
      onChanged: onChanged,
      suffixWidget: suffixIcon,
    );
  }

  Widget _buildSocialButton({
    required String iconPath,
    required String label,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.dividerDark : AppColors.dividerLight;

    return OutlinedButton(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: theme.colorScheme.onSurface,
        side: BorderSide(
          color: borderColor,
          width: 1.0,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.buttonRadius,
        ),
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm + 4,
          horizontal: AppSpacing.md,
        ),
        minimumSize: const Size(0, 48),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading) ...[
            const AppleLoadingIndicator(size: 18),
            const SizedBox(width: AppSpacing.sm),
          ] else ...[
            Image.asset(iconPath, width: 20, height: 20),
            const SizedBox(width: AppSpacing.sm),
          ],
          Text(
            label,
            style: AppTypography.buttonMedium.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context)!;
    final notifier = ref.read(signInStateProvider.notifier);

    notifier.clearError();

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final username = _usernameController.text.trim();
    final displayName = _displayNameController.text.trim();

    bool hasError = false;

    if (email.isEmpty) {
      _emailError = t.errorEmailEmpty;
      hasError = true;
    } else if (!_isLogin && !email.contains('@')) {
      _emailError = t.errorInvalidEmail;
      hasError = true;
    } else {
      _emailError = null;
    }

    if (!_isLogin && !UsernamePolicy.isValid(username)) {
      _usernameError = t.errorUsernameMinLength;
      hasError = true;
    } else {
      _usernameError = null;
    }

    if (password.isEmpty) {
      _passwordError = t.errorPasswordEmpty;
      hasError = true;
    } else if (!_isLogin && !PasswordPolicy.isValid(password)) {
      final locale = ref.read(localeProvider);
      _passwordError = PasswordPolicy.validate(password, t, locale);
      hasError = true;
    } else if (_isLogin && password.length < 6) {
      _passwordError = t.errorWeakPassword;
      hasError = true;
    } else {
      _passwordError = null;
    }

    if (!_isLogin) {
      final confirm = _passwordConfirmController.text.trim();
      if (confirm != password) {
        _passwordConfirmError = t.errorPasswordMismatch;
        hasError = true;
      } else {
        _passwordConfirmError = null;
      }
    } else {
      _passwordConfirmError = null;
    }

    setState(() {});

    if (hasError) return;

    if (_isLogin) {
      await notifier.signInEmail(email, password);
    } else {
      if (!_agreeToTerms) {
        final locale = ref.read(localeProvider);
        final errorMsg = locale.languageCode == 'id'
            ? 'Anda harus menyetujui Ketentuan Layanan dan Kebijakan Privasi.'
            : 'You must agree to the Terms of Service and Privacy Policy.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      await notifier.registerEmail(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      );
    }
  }

  void _showTermsOfService(BuildContext context, Locale locale) {
    AppBottomSheet.show(
      context: context,
      title: LegalDocuments.getTermsOfServiceTitle(locale),
      child: MarkdownContentView(
        data: LegalDocuments.getTermsOfService(locale),
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context, Locale locale) {
    AppBottomSheet.show(
      context: context,
      title: LegalDocuments.getPrivacyPolicyTitle(locale),
      child: MarkdownContentView(
        data: LegalDocuments.getPrivacyPolicy(locale),
      ),
    );
  }

  Widget _buildPasswordRequirements(Locale locale) {
    final password = _passwordController.text;
    final isId = locale.languageCode == 'id';

    final hasLen = PasswordPolicy.hasMinLength(password);
    final hasUpper = PasswordPolicy.hasUppercase(password);
    final hasNum = PasswordPolicy.hasNumber(password);
    final hasSpec = PasswordPolicy.hasSpecialChar(password);

    final reqs = [
      (hasLen, isId ? 'Minimal 8 karakter' : 'At least 8 characters'),
      (hasUpper, isId ? 'Huruf besar (A-Z)' : 'Uppercase letter (A-Z)'),
      (hasNum, isId ? 'Angka (0-9)' : 'Number (0-9)'),
      (hasSpec, isId ? 'Simbol / khusus (@#\$...)' : 'Special symbol (@#\$...)'),
    ];

    final mutedColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.xs, left: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: reqs.map((req) {
          final isMet = req.$1;
          final label = req.$2;
          final color = isMet ? AppColors.success : mutedColor;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: [
                Icon(
                  isMet ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
                  size: 13,
                  color: color,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.caption1.copyWith(
                    color: color,
                    fontWeight: isMet ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildConfirmPasswordStatus(Locale locale) {
    final password = _passwordController.text;
    final confirm = _passwordConfirmController.text;
    if (confirm.isEmpty) return const SizedBox.shrink();

    final isId = locale.languageCode == 'id';
    final matches = password.isNotEmpty && confirm == password;

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
        left: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(
            matches
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.xmark_circle_fill,
            size: 13,
            color: matches ? AppColors.success : AppColors.error,
          ),
          const SizedBox(width: 6),
          Text(
            matches
                ? (isId ? 'Kata sandi cocok' : 'Passwords match')
                : (isId ? 'Kata sandi tidak cocok' : 'Passwords do not match'),
            style: AppTypography.caption1.copyWith(
              color: matches ? AppColors.success : AppColors.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
