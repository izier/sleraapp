import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../core/legal/legal_documents.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../../shared/widgets/text/markdown_content_view.dart';
import '../../domain/entities/app_user.dart';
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
  String? _lastAppliedModeParam;

  bool _didNavigateOnAuth = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final String? mode;
    try {
      mode = GoRouterState.of(context).uri.queryParameters['mode'];
    } catch (_) {
      return;
    }
    if (mode == _lastAppliedModeParam) return;
    _lastAppliedModeParam = mode;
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
    final isMini = SleraBreakpoints.classifyWidth(width).isMini;
    final isBounded = authUsesBoundedFormForWidth(width);
    final signInState = ref.watch(signInStateProvider);
    final notifier = ref.read(signInStateProvider.notifier);

    final isLoading = signInState.isLoading;
    final t = AppLocalizations.of(context)!;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final ext = AppThemeExtension.of(context);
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

    ref.listen<AsyncValue<AppUser?>>(authStateProvider, (prev, next) {
      if (!_didNavigateOnAuth && next.value != null && mounted) {
        _didNavigateOnAuth = true;
        if (ref.read(guestModeProvider)) {
          ref.read(guestModeProvider.notifier).exitGuestMode();
        }
        context.go(RouteNames.home);
      }
    });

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
        SleraToast.error(context, message);
      }
    });

    final systemOverlay = SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: isDarkMode ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDarkMode ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: isDarkMode
          ? AppColors.bgDark
          : AppColors.bgLight,
      systemNavigationBarDividerColor: AppColors.transparent,
      systemNavigationBarIconBrightness: isDarkMode
          ? Brightness.light
          : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlay,
      child: Scaffold(
        backgroundColor: ext.bgColor,
        body: Stack(
          children: [
            // ── Scrollable Auth Container ──────────────────────────────────────
            SafeArea(
              child: LayoutBuilder(
                builder: (context, viewportConstraints) {
                  final minBodyHeight = math.max(
                    0.0,
                    viewportConstraints.maxHeight - kToolbarHeight,
                  );
                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverAppBar(
                        pinned: true,
                        backgroundColor: ext.bgColor,
                        surfaceTintColor: AppColors.transparent,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        leadingWidth: SleraBackButton.appBarLeadingWidth,
                        leading:
                            context.canPop() ? const SleraBackButton() : null,
                      ),
                      SliverToBoxAdapter(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: minBodyHeight),
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal:
                                    SleraBreakpoints.contentSidePaddingForWidth(
                                      width,
                                      compactPadding: AppSpacing.screenPadding,
                                    ),
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: isBounded ? 520 : double.infinity,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                              Image.asset(
                                AppConstants.logo,
                                height: isMini ? 84 : 120,
                              ),

                              SizedBox(
                                height: isMini ? AppSpacing.md : AppSpacing.lg,
                              ),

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
                                          .copyWith(color: ext.textPrimary),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      _isLogin
                                          ? t.authLoginSubtitle
                                          : t.authRegisterSubtitle,
                                      textAlign: TextAlign.center,
                                      style: AppTypography.subheadline.copyWith(
                                        color: ext.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(
                                height: isMini ? AppSpacing.lg : AppSpacing.xxl,
                              ),

                              // Form panel
                              SleraCard.elevated(
                                padding: EdgeInsets.all(
                                  isMini
                                      ? AppSpacing.md
                                      : AppSpacing.cardPadding,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // EMAIL FIELD
                                    _buildTextField(
                                      controller: _emailController,
                                      labelText: t.email,
                                      errorText: _emailError,
                                      icon: AppIcons.mail,
                                      keyboardType: TextInputType.emailAddress,
                                      onChanged: (_) {
                                        if (_emailError != null) {
                                          setState(() => _emailError = null);
                                        }
                                      },
                                    ),
                                    const SizedBox(height: AppSpacing.md),

                                    // REGISTRATION ADDITIONAL FIELDS
                                    AnimatedCrossFade(
                                      duration: AppAnimations.medium,
                                      crossFadeState: !_isLogin
                                          ? CrossFadeState.showFirst
                                          : CrossFadeState.showSecond,
                                      firstCurve: AppAnimations.emphasized,
                                      secondCurve: AppAnimations.emphasized,
                                      layoutBuilder:
                                          (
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
                                              icon: AppIcons.at,
                                              onChanged: (_) {
                                                if (_usernameError != null) {
                                                  setState(
                                                    () => _usernameError = null,
                                                  );
                                                }
                                              },
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.md,
                                            ),
                                            _buildTextField(
                                              controller:
                                                  _displayNameController,
                                              labelText: t.displayName,
                                              icon: AppIcons.profile,
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.md,
                                            ),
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
                                      icon: AppIcons.lock,
                                      obscureText: _isObscured,
                                      onChanged: (_) {
                                        setState(() {
                                          _passwordError = null;
                                          if (_passwordConfirmError != null) {
                                            _passwordConfirmError = null;
                                          }
                                        });
                                      },
                                      suffixIcon: SleraIconButton.ghost(
                                        appIcon: _isObscured
                                            ? AppIcons.eyeSlash
                                            : AppIcons.eye,
                                        size: SleraIconButtonSize.small,
                                        iconColor: ext.textTertiary,
                                        onPressed: () => setState(
                                          () => _isObscured = !_isObscured,
                                        ),
                                      ),
                                    ),
                                    if (!_isLogin) ...[
                                      _buildPasswordRequirements(locale, ext),
                                    ],

                                    // CONFIRM PASSWORD (REGISTER ONLY)
                                    if (!_isLogin) ...[
                                      const SizedBox(height: AppSpacing.md),
                                      _buildTextField(
                                        controller: _passwordConfirmController,
                                        labelText: t.confirmPassword,
                                        errorText: _passwordConfirmError,
                                        icon: AppIcons.lockShield,
                                        obscureText: _isObscured,
                                        suffixIcon: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (_passwordConfirmController
                                                .text
                                                .isNotEmpty) ...[
                                              AppIcon(
                                                _passwordConfirmController
                                                            .text ==
                                                        _passwordController.text
                                                    ? AppIcons.checkCircle
                                                    : AppIcons.close,
                                                selected: true,
                                                size: AppIconSize.inline,
                                                color:
                                                    _passwordConfirmController
                                                            .text ==
                                                        _passwordController.text
                                                    ? ext.successText
                                                    : ext.errorText,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.xs,
                                              ),
                                            ],
                                            SleraIconButton.ghost(
                                              appIcon: _isObscured
                                                  ? AppIcons.eyeSlash
                                                  : AppIcons.eye,
                                              size: SleraIconButtonSize.small,
                                              iconColor: ext.textTertiary,
                                              onPressed: () => setState(
                                                () =>
                                                    _isObscured = !_isObscured,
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
                                      _buildConfirmPasswordStatus(locale, ext),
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
                                            child: Wrap(
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  locale.languageCode == 'id'
                                                      ? 'Saya menyetujui '
                                                      : 'I agree to the ',
                                                  style: AppTypography.caption1
                                                      .copyWith(
                                                        color:
                                                            ext.textSecondary,
                                                      ),
                                                ),
                                                GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTap: () =>
                                                      _showTermsOfService(
                                                        context,
                                                        locale,
                                                      ),
                                                  child: Text(
                                                    locale.languageCode == 'id'
                                                        ? 'Ketentuan Layanan'
                                                        : 'Terms of Service',
                                                    style: AppTypography
                                                        .caption1Emphasized
                                                        .copyWith(
                                                          color:
                                                              ext.primaryText,
                                                          decoration:
                                                              TextDecoration
                                                                  .underline,
                                                        ),
                                                  ),
                                                ),
                                                Text(
                                                  locale.languageCode == 'id'
                                                      ? ' dan '
                                                      : ' and ',
                                                  style: AppTypography.caption1
                                                      .copyWith(
                                                        color:
                                                            ext.textSecondary,
                                                      ),
                                                ),
                                                GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTap: () =>
                                                      _showPrivacyPolicy(
                                                        context,
                                                        locale,
                                                      ),
                                                  child: Text(
                                                    locale.languageCode == 'id'
                                                        ? 'Kebijakan Privasi'
                                                        : 'Privacy Policy',
                                                    style: AppTypography
                                                        .caption1Emphasized
                                                        .copyWith(
                                                          color:
                                                              ext.primaryText,
                                                          decoration:
                                                              TextDecoration
                                                                  .underline,
                                                        ),
                                                  ),
                                                ),
                                                Text(
                                                  '.',
                                                  style: AppTypography.caption1
                                                      .copyWith(
                                                        color:
                                                            ext.textSecondary,
                                                      ),
                                                ),
                                              ],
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
                                          color: ext.errorBg,
                                          borderRadius: AppRadius.smRadius,
                                          border: Border.all(
                                            color: ext.errorText.withValues(
                                              alpha: 0.25,
                                            ),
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
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            Expanded(
                                              child: Text(
                                                serverError,
                                                style: AppTypography
                                                    .footnoteEmphasized
                                                    .copyWith(
                                                      color: ext.errorText,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: AppSpacing.lg),

                                    // SUBMIT CTA BUTTON
                                    SleraButton.filled(
                                      width: double.infinity,
                                      label: _isLogin
                                          ? t.login
                                          : t.createAccount,
                                      onPressed: isLoading
                                          ? null
                                          : () {
                                              HapticFeedback.mediumImpact();
                                              _submit();
                                            },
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
                                    color: ext.textTertiary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),

                              // SOCIAL BUTTONS (Apple Sign-In hidden pending Apple credentials)
                              _buildSocialButton(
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
                              const SizedBox(height: AppSpacing.lg),

                              // FORGOT PASSWORD
                              if (_isLogin)
                                Center(
                                  child: SleraButton.ghost(
                                    label: t.forgotPassword,
                                    foregroundColor: ext.primaryText,
                                    onPressed: () =>
                                        context.push(RouteNames.forgotPassword),
                                  ),
                                ),

                              // SWITCH MODE CTA
                              Center(
                                child: SleraButton.ghost(
                                  onPressed: isLoading
                                      ? null
                                      : () {
                                          HapticFeedback.lightImpact();
                                          notifier.clearError();
                                          _passwordConfirmController.clear();
                                          setState(() => _isLogin = !_isLogin);
                                        },
                                  child: Text.rich(
                                    TextSpan(
                                      style: AppTypography.footnote.copyWith(
                                        color: ext.textPrimary,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: _isLogin
                                              ? "${t.dontHaveAnAccount.split('?').first}? "
                                              : "${t.alreadyHaveAnAccount.split('?').first}? ",
                                          style: AppTypography.footnote
                                              .copyWith(
                                                color: ext.textSecondary,
                                              ),
                                        ),
                                        TextSpan(
                                          text: _isLogin
                                              ? t.createAccount
                                              : t.login,
                                          style: AppTypography
                                              .footnoteEmphasized
                                              .copyWith(color: ext.primaryText),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: isMini
                                    ? AppSpacing.xl
                                    : AppSpacing.huge,
                              ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // LOADING OVERLAY
            if (isLoading)
              Positioned.fill(
                child: AppleLoadingOverlay(message: t.loading),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required AppIconPair icon,
    String? errorText,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    ValueChanged<String>? onChanged,
    Widget? suffixIcon,
  }) {
    return AppTextField(
      controller: controller,
      labelText: labelText,
      prefixAppIcon: icon,
      errorText: errorText,
      obscureText: obscureText,
      isPassword: obscureText && suffixIcon == null,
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
    final ext = AppThemeExtension.of(context);

    return SleraButton.outlined(
      onPressed: isLoading ? null : onPressed,
      isLoading: isLoading,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            iconPath,
            width: AppIconSize.control,
            height: AppIconSize.control,
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.buttonMedium.copyWith(
                color: ext.textPrimary,
              ),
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
    } else if (!email.contains('@')) {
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
        final t = AppLocalizations.of(context)!;
        SleraToast.error(context, t.errorMustAgreeTerms);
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
      child: MarkdownContentView(data: LegalDocuments.getPrivacyPolicy(locale)),
    );
  }

  Widget _buildPasswordRequirements(Locale locale, AppThemeExtension ext) {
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
      (
        hasSpec,
        isId ? 'Simbol / khusus (@#\$...)' : 'Special symbol (@#\$...)',
      ),
    ];

    final mutedColor = ext.textTertiary;

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
        left: AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: reqs.map((req) {
          final isMet = req.$1;
          final label = req.$2;
          final color = isMet ? ext.successText : mutedColor;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Row(
              children: [
                isMet
                    ? AppIcon(
                        AppIcons.checkCircle,
                        selected: true,
                        size: AppIconSize.inline,
                        color: ext.successText,
                      )
                    : Container(
                        width: AppIconSize.inline,
                        height: AppIconSize.inline,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: mutedColor, width: 1.5),
                        ),
                      ),
                const SizedBox(width: AppSpacing.xs6),
                Expanded(
                  child: Text(
                    label,
                    style:
                        (isMet
                                ? AppTypography.caption1Emphasized
                                : AppTypography.caption1)
                            .copyWith(color: color),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildConfirmPasswordStatus(Locale locale, AppThemeExtension ext) {
    final password = _passwordController.text;
    final confirm = _passwordConfirmController.text;
    if (confirm.isEmpty) return const SizedBox.shrink();

    final isId = locale.languageCode == 'id';
    final matches = password.isNotEmpty && confirm == password;
    final statusColor = matches ? ext.successText : ext.errorText;

    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
        left: AppSpacing.xs,
      ),
      child: Row(
        children: [
          AppIcon(
            matches ? AppIcons.checkCircle : AppIcons.close,
            selected: true,
            size: AppIconSize.inline,
            color: statusColor,
          ),
          const SizedBox(width: AppSpacing.xs6),
          Expanded(
            child: Text(
              matches
                  ? (isId ? 'Kata sandi cocok' : 'Passwords match')
                  : (isId ? 'Kata sandi tidak cocok' : 'Passwords do not match'),
              style: AppTypography.caption1Emphasized.copyWith(
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
