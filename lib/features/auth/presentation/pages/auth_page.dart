import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_animations.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../core/legal/legal_documents.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/ds/slera_ds.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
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

enum _ConflictKind { email, google }

class _AuthPageState extends ConsumerState<AuthPage> {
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
  bool _isGuestUpgradeLoading = false;
  bool _mergeGuestOnSignIn = true;
  String? _guestError;
  String? _reasonParam;
  _ConflictKind? _conflictKind;
  AuthCredential? _pendingCredential;
  String? _lastAppliedModeParam;
  bool _defaultedGuestMode = false;

  bool _didNavigateOnAuth = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Uri? uri;
    try {
      uri = GoRouterState.of(context).uri;
    } catch (_) {
      return;
    }
    final mode = uri.queryParameters['mode'];
    _reasonParam = uri.queryParameters['reason'];
    if (mode != _lastAppliedModeParam) {
      _lastAppliedModeParam = mode;
      if (mode == 'register') _isLogin = false;
      if (mode == 'login') _isLogin = true;
    }
    final isGuestUpgrade =
        ref.read(authStateProvider).asData?.value?.isGuest == true;
    if (isGuestUpgrade && mode == null && !_defaultedGuestMode) {
      _defaultedGuestMode = true;
      _isLogin = false;
    }
  }

  @override
  void dispose() {
    _passwordController.clear();
    _passwordConfirmController.clear();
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

    final currentUser = ref.watch(authStateProvider).asData?.value;
    final isGuestUpgrade = currentUser?.isGuest == true;
    final isLoading = signInState.isLoading || _isGuestUpgradeLoading;
    final t = AppLocalizations.of(context)!;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final ext = AppThemeExtension.of(context);
    final locale = ref.watch(localeProvider);
    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final reduceMotion = AppAnimations.isReducedMotion(context);

    String? serverError = _guestError;
    if (serverError == null && signInState.hasError) {
      final error = signInState.error;
      serverError = error is AuthException
          ? localizeAuthError(error, t)
          : t.errorUnknown;
    }

    ref.listen<AsyncValue<AppUser?>>(authStateProvider, (prev, next) {
      final nextUser = next.value;
      if (!_didNavigateOnAuth &&
          nextUser != null &&
          !nextUser.isGuest &&
          mounted) {
        _didNavigateOnAuth = true;
        _passwordController.clear();
        _passwordConfirmController.clear();
        FocusManager.instance.primaryFocus?.unfocus();
        TextInput.finishAutofillContext(shouldSave: true);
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
      systemNavigationBarColor: ext.bgGrouped,
      systemNavigationBarDividerColor: AppColors.transparent,
      systemNavigationBarIconBrightness:
          isDarkMode ? Brightness.light : Brightness.dark,
    );

    final registrationFields = !_isLogin
        ? Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              children: [
                _buildTextField(
                  controller: _usernameController,
                  labelText: t.username,
                  errorText: _usernameError,
                  icon: AppIcons.at,
                  onChanged: (_) {
                    if (_usernameError != null) {
                      setState(() => _usernameError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                _buildTextField(
                  controller: _displayNameController,
                  labelText: t.displayName,
                  icon: AppIcons.profile,
                ),
              ],
            ),
          )
        : const SizedBox.shrink();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlay,
      child: Scaffold(
        backgroundColor: ext.bgGrouped,
        body: SleraBrandBackdropSlot(
          child: Stack(
            children: [
              // Scrollable single-card Auth flow
              LayoutBuilder(
                builder: (context, constraints) {
                  final topInset = MediaQuery.paddingOf(context).top;
                  final bottomInset = MediaQuery.paddingOf(context).bottom;
                  final minBodyHeight = math.max(
                    0.0,
                    constraints.maxHeight - (topInset + 72 + bottomInset),
                  );
                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          SleraBreakpoints.contentSidePaddingForWidth(
                            width,
                            compactPadding: AppSpacing.screenPadding,
                          ),
                          topInset + 76,
                          SleraBreakpoints.contentSidePaddingForWidth(
                            width,
                            compactPadding: AppSpacing.screenPadding,
                          ),
                          bottomInset + AppSpacing.lg,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: minBodyHeight,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: isBounded ? 420 : double.infinity,
                                ),
                                child: SleraSurfaceCard(
                                  variant: SleraSurfaceVariant.stage,
                                  padding: EdgeInsets.all(isMini ? 20 : 28),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const Center(
                                        child: SleraBrandMark(
                                          size: SleraBrandSize.lg,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        _conflictKind != null
                                            ? t.guestUpgradeTitleConflict
                                            : isGuestUpgrade &&
                                                  _reasonParam == 'limit'
                                            ? t.guestUpgradeTitleLimit
                                            : isGuestUpgrade &&
                                                  _reasonParam == 'disabled'
                                            ? t.guestUpgradeTitleDisabled
                                            : _isLogin
                                            ? t.logInToYourAccount
                                            : (isGuestUpgrade
                                                  ? t.guestUpgradeTitleBanner
                                                  : t.createANewAccount),
                                        textAlign: TextAlign.center,
                                        style: AppTypography.title2Emphasized
                                            .copyWith(color: ext.textPrimary),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        _conflictKind != null
                                            ? t.guestUpgradeBodyConflict
                                            : _isLogin
                                            ? t.authLoginSubtitle
                                            : (isGuestUpgrade
                                                  ? t.guestUpgradeBodyBanner
                                                  : t.authRegisterSubtitle),
                                        textAlign: TextAlign.center,
                                        style: AppTypography.subheadline
                                            .copyWith(
                                              color: ext.textSecondary,
                                            ),
                                      ),
                                      if (isGuestUpgrade &&
                                          _conflictKind == null &&
                                          (_reasonParam == 'limit' ||
                                              _reasonParam == 'disabled')) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        SleraStatusBanner(
                                          message: _reasonParam == 'limit'
                                              ? t.guestUpgradeBodyLimit
                                              : t.guestUpgradeBodyDisabled,
                                          tone: SleraStatusTone.info,
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.lg),

                                      if (_conflictKind != null) ...[
                                        SleraButton.filled(
                                          width: double.infinity,
                                          label: t.guestConflictMerge,
                                          onPressed: isLoading
                                              ? null
                                              : () => _resolveConflict(
                                                  merge: true,
                                                ),
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        SleraButton.tonal(
                                          width: double.infinity,
                                          label: t.guestConflictSwitch,
                                          onPressed: isLoading
                                              ? null
                                              : () => _resolveConflict(
                                                  merge: false,
                                                ),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        SleraButton.ghost(
                                          width: double.infinity,
                                          label: t.guestConflictCancel,
                                          onPressed: isLoading
                                              ? null
                                              : () => setState(() {
                                                  _conflictKind = null;
                                                  _pendingCredential = null;
                                                  _guestError = null;
                                                }),
                                        ),
                                        if (serverError != null) ...[
                                          const SizedBox(height: AppSpacing.md),
                                          SleraStatusBanner(
                                            message: serverError,
                                            tone: SleraStatusTone.error,
                                          ),
                                        ],
                                      ] else ...[
                                        // Gliding Login / Register switcher
                                        SleraSegmentedControl<bool>(
                                          expand: true,
                                          value: _isLogin,
                                          onChanged: isLoading
                                              ? (_) {}
                                              : (next) {
                                                  notifier.clearError();
                                                  _passwordConfirmController
                                                      .clear();
                                                  setState(() {
                                                    _isLogin = next;
                                                    _guestError = null;
                                                  });
                                                },
                                          options: [
                                            SleraSegmentedOption(
                                              value: true,
                                              label: t.login,
                                            ),
                                            SleraSegmentedOption(
                                              value: false,
                                              label: t.createAccount,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.lg),

                                      // Single clean form (no nested card)
                                      _buildTextField(
                                        controller: _emailController,
                                        labelText: t.email,
                                        errorText: _emailError,
                                        icon: AppIcons.mail,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        onChanged: (_) {
                                          if (_emailError != null) {
                                            setState(() => _emailError = null);
                                          }
                                        },
                                      ),
                                      const SizedBox(height: AppSpacing.md),

                                      if (reduceMotion)
                                        registrationFields
                                      else
                                        AnimatedSize(
                                          duration: AppAnimations.medium,
                                          curve: AppAnimations.springCurve,
                                          alignment: Alignment.topCenter,
                                          child: registrationFields,
                                        ),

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
                                        const SizedBox(height: AppSpacing.md),
                                        _buildTextField(
                                          controller:
                                              _passwordConfirmController,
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
                                                          _passwordController
                                                              .text
                                                      ? AppIcons.checkCircle
                                                      : AppIcons.close,
                                                  selected: true,
                                                  size: AppIconSize.inline,
                                                  color:
                                                      _passwordConfirmController
                                                                  .text ==
                                                              _passwordController
                                                                  .text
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
                                                  () => _isObscured =
                                                      !_isObscured,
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
                                        _buildConfirmPasswordStatus(
                                          locale,
                                          ext,
                                        ),
                                      ],

                                      const SizedBox(height: AppSpacing.md),

                                      if (_isLogin && isGuestUpgrade) ...[
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            setState(
                                              () => _mergeGuestOnSignIn =
                                                  !_mergeGuestOnSignIn,
                                            );
                                          },
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              AnimatedContainer(
                                                duration: AppAnimations.resolve(
                                                  context,
                                                  AppAnimations.fast,
                                                ),
                                                curve:
                                                    AppAnimations.springCurve,
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: _mergeGuestOnSignIn
                                                      ? AppColors.primary
                                                      : ext.surfaceAltColor,
                                                  border: Border.all(
                                                    color: _mergeGuestOnSignIn
                                                        ? AppColors.primary
                                                        : ext.borderHairline,
                                                    width: 1.2,
                                                  ),
                                                ),
                                                child: _mergeGuestOnSignIn
                                                    ? const Center(
                                                        child: AppIcon(
                                                          AppIcons.checkCircle,
                                                          selected: true,
                                                          size: 13,
                                                          color: AppColors
                                                              .textOnPrimary,
                                                        ),
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  t.guestMergeOnSignInLabel,
                                                  style: AppTypography.caption1
                                                      .copyWith(
                                                        color:
                                                            ext.textSecondary,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                      ],

                                      if (!_isLogin)
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            setState(
                                              () => _agreeToTerms =
                                                  !_agreeToTerms,
                                            );
                                          },
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              AnimatedContainer(
                                                duration: AppAnimations.resolve(
                                                  context,
                                                  AppAnimations.fast,
                                                ),
                                                curve:
                                                    AppAnimations.springCurve,
                                                width: 22,
                                                height: 22,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: _agreeToTerms
                                                      ? AppColors.primary
                                                      : ext.surfaceAltColor,
                                                  border: Border.all(
                                                    color: _agreeToTerms
                                                        ? AppColors.primary
                                                        : ext.borderHairline,
                                                    width: 1.2,
                                                  ),
                                                ),
                                                child: _agreeToTerms
                                                    ? const Center(
                                                        child: AppIcon(
                                                          AppIcons.checkCircle,
                                                          selected: true,
                                                          size: 13,
                                                          color: AppColors
                                                              .textOnPrimary,
                                                        ),
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: _buildLegalLinksWrap(
                                                  context: context,
                                                  locale: locale,
                                                  ext: ext,
                                                  prefix:
                                                      locale.languageCode ==
                                                          'id'
                                                      ? 'Saya menyetujui '
                                                      : 'I agree to the ',
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        _buildLegalLinksWrap(
                                          context: context,
                                          locale: locale,
                                          ext: ext,
                                          prefix: locale.languageCode == 'id'
                                              ? 'Dengan masuk, Anda menyetujui '
                                              : 'By signing in, you agree to the ',
                                        ),

                                      if (serverError != null) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        SleraStatusBanner(
                                          message: serverError,
                                          tone: SleraStatusTone.error,
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.lg),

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

                                      const SizedBox(height: AppSpacing.lg),

                                      LayoutBuilder(
                                        builder: (context, constraints) => Row(
                                          children: [
                                            Expanded(
                                              child: Divider(
                                                color: ext.dividerColor,
                                              ),
                                            ),
                                            ConstrainedBox(
                                              constraints: BoxConstraints(
                                                maxWidth: math.max(
                                                  0.0,
                                                  constraints.maxWidth - 48,
                                                ),
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                    ),
                                                child: Text(
                                                  t.orContinueWith,
                                                  textAlign: TextAlign.center,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTypography.caption1
                                                      .copyWith(
                                                        color: ext.textTertiary,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Divider(
                                                color: ext.dividerColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),

                                      _buildSocialButton(
                                        iconPath: AppConstants.google,
                                        label: t.brandGoogle,
                                        isLoading: _isGoogleLoading,
                                        onPressed: isLoading
                                            ? null
                                            : () => _handleGooglePressed(
                                                isGuestUpgrade: isGuestUpgrade,
                                              ),
                                      ),

                                      if (_isLogin) ...[
                                        const SizedBox(height: AppSpacing.sm),
                                        Center(
                                          child: SleraButton.ghost(
                                            label: t.forgotPassword,
                                            foregroundColor: ext.primaryText,
                                            onPressed: () => context.push(
                                              RouteNames.forgotPassword,
                                            ),
                                          ),
                                        ),
                                      ],
                                      ],
                                    ],
                                  ),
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

              // Floating Liquid-Glass Top AppBar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SleraLiquidAppBar(
                  maxWidth: 460,
                  outerHorizontalPadding: isMini ? 12 : AppSpacing.md,
                  innerHorizontalPadding: 8,
                  leading: SleraBackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else if (isGuestUpgrade) {
                        context.go(RouteNames.home);
                      } else {
                        context.go(RouteNames.landing);
                      }
                    },
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SleraSegmentedControl<String>(
                        compact: true,
                        value: locale.languageCode == 'id' ? 'id' : 'en',
                        onChanged: (next) =>
                            settingsNotifier.setLocale(Locale(next)),
                        options: const [
                          SleraSegmentedOption(value: 'id', label: 'ID'),
                          SleraSegmentedOption(value: 'en', label: 'EN'),
                        ],
                      ),
                      const SizedBox(width: 6),
                      SleraIconButton.tonal(
                        appIcon: isDarkMode ? AppIcons.sun : AppIcons.moon,
                        size: SleraIconButtonSize.small,
                        onPressed: () => settingsNotifier.setThemeMode(
                          isDarkMode ? ThemeMode.light : ThemeMode.dark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (isLoading)
                Positioned.fill(
                  child: AppleLoadingOverlay(message: t.loading),
                ),
            ],
          ),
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
      backgroundColor: ext.surfaceAltColor,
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

  Future<void> _handleGooglePressed({required bool isGuestUpgrade}) async {
    HapticFeedback.lightImpact();
    final notifier = ref.read(signInStateProvider.notifier);
    final authNotifier = ref.read(authStateProvider.notifier);
    setState(() {
      _isGoogleLoading = true;
      _guestError = null;
    });
    try {
      if (isGuestUpgrade) {
        final user = FirebaseAuth.instance.currentUser;
        if (_isLogin) {
          final guestIdToken =
              (_mergeGuestOnSignIn && (user?.isAnonymous ?? false))
              ? await user!.getIdToken()
              : null;
          await notifier.signInGoogle();
          if (mounted &&
              !ref.read(signInStateProvider).hasError &&
              guestIdToken != null &&
              guestIdToken.isNotEmpty) {
            await authNotifier
                .mergeGuestTokenIntoCurrent(guestIdToken)
                .catchError((_) {});
          }
          return;
        }
        await authNotifier.linkGuestWithGoogle();
        return;
      }
      await notifier.signInGoogle();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' ||
          e.code == 'email-already-in-use') {
        if (mounted) {
          setState(() {
            _conflictKind = _ConflictKind.google;
            _pendingCredential = e.credential;
          });
        }
      } else if (e.code != 'popup-closed-by-user' && mounted) {
        setState(() => _guestError = e.message ?? e.code);
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        setState(
          () => _guestError = e is AuthException
              ? localizeAuthError(e, t)
              : e.toString(),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  Future<void> _resolveConflict({required bool merge}) async {
    final authNotifier = ref.read(authStateProvider.notifier);
    setState(() {
      _isGuestUpgradeLoading = true;
      _guestError = null;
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
      } else {
        await ref.read(signInStateProvider.notifier).signInGoogle();
      }

      if (merge && guestIdToken != null && guestIdToken.isNotEmpty) {
        await authNotifier.mergeGuestTokenIntoCurrent(guestIdToken);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _guestError = e.message ?? e.code);
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context)!;
        setState(
          () => _guestError = e is AuthException
              ? localizeAuthError(e, t)
              : e.toString(),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGuestUpgradeLoading = false);
      }
    }
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context)!;
    final notifier = ref.read(signInStateProvider.notifier);
    final authNotifier = ref.read(authStateProvider.notifier);
    final isGuestUpgrade =
        ref.read(authStateProvider).asData?.value?.isGuest == true;

    notifier.clearError();
    if (_guestError != null) {
      setState(() => _guestError = null);
    }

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
      final currentAuthUser = FirebaseAuth.instance.currentUser;
      final guestIdToken =
          (isGuestUpgrade &&
              _mergeGuestOnSignIn &&
              (currentAuthUser?.isAnonymous ?? false))
          ? await currentAuthUser!.getIdToken()
          : null;
      await notifier.signInEmail(email, password);
      if (mounted && !ref.read(signInStateProvider).hasError) {
        if (guestIdToken != null && guestIdToken.isNotEmpty) {
          await authNotifier
              .mergeGuestTokenIntoCurrent(guestIdToken)
              .catchError((_) {});
        }
        _passwordController.clear();
        FocusManager.instance.primaryFocus?.unfocus();
      }
    } else {
      if (!_agreeToTerms) {
        SleraToast.error(context, t.errorMustAgreeTerms);
        return;
      }
      if (isGuestUpgrade) {
        setState(() => _isGuestUpgradeLoading = true);
        try {
          await authNotifier.linkGuestWithEmail(
            email: email,
            password: password,
            username: username,
            displayName: displayName,
          );
          if (mounted) {
            _passwordController.clear();
            _passwordConfirmController.clear();
            FocusManager.instance.primaryFocus?.unfocus();
          }
        } on FirebaseAuthException catch (e) {
          if (e.code == 'credential-already-in-use' ||
              e.code == 'email-already-in-use') {
            if (mounted) {
              setState(() {
                _conflictKind = _ConflictKind.email;
                _pendingCredential = EmailAuthProvider.credential(
                  email: email,
                  password: password,
                );
              });
            }
          } else if (mounted) {
            setState(() => _guestError = e.message ?? e.code);
          }
        } catch (e) {
          if (mounted) {
            setState(
              () => _guestError = e is AuthException
                  ? localizeAuthError(e, t)
                  : e.toString(),
            );
          }
        } finally {
          if (mounted) setState(() => _isGuestUpgradeLoading = false);
        }
        return;
      }
      await notifier.registerEmail(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      );
      if (mounted && !ref.read(signInStateProvider).hasError) {
        _passwordController.clear();
        _passwordConfirmController.clear();
        FocusManager.instance.primaryFocus?.unfocus();
      }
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

  Widget _buildLegalLinksWrap({
    required BuildContext context,
    required Locale locale,
    required AppThemeExtension ext,
    required String prefix,
  }) {
    final t = AppLocalizations.of(context)!;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          prefix,
          style: AppTypography.caption1.copyWith(color: ext.textSecondary),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _showTermsOfService(context, locale),
          child: Text(
            t.termsOfService,
            style: AppTypography.caption1Emphasized.copyWith(
              color: ext.primaryText,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
        Text(
          t.authTermsAndWord,
          style: AppTypography.caption1.copyWith(color: ext.textSecondary),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _showPrivacyPolicy(context, locale),
          child: Text(
            t.privacyPolicy,
            style: AppTypography.caption1Emphasized.copyWith(
              color: ext.primaryText,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
        Text(
          '.',
          style: AppTypography.caption1.copyWith(color: ext.textSecondary),
        ),
      ],
    );
  }

  Widget _buildPasswordRequirements(Locale locale, AppThemeExtension ext) {
    final t = AppLocalizations.of(context)!;
    final password = _passwordController.text;
    final reqs = [
      (PasswordPolicy.hasMinLength(password), t.authReqMinLength),
      (PasswordPolicy.hasUppercase(password), t.authReqUppercase),
      (PasswordPolicy.hasNumber(password), t.authReqNumber),
      (PasswordPolicy.hasSpecialChar(password), t.authReqSymbol),
    ];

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
          final color = isMet ? ext.successText : ext.textTertiary;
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
                          border: Border.all(
                            color: ext.textTertiary,
                            width: 1.5,
                          ),
                        ),
                      ),
                const SizedBox(width: AppSpacing.xs6),
                Expanded(
                  child: Text(
                    req.$2,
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
    final t = AppLocalizations.of(context)!;
    final password = _passwordController.text;
    final confirm = _passwordConfirmController.text;
    if (confirm.isEmpty) return const SizedBox.shrink();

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
              matches ? t.authPasswordsMatch : t.authPasswordsMismatch,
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
