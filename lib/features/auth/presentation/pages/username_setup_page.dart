import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../domain/services/username_policy.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_error_localizer.dart';

bool usernameSetupUsesBoundedFormForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class UsernameSetupPage extends ConsumerStatefulWidget {
  const UsernameSetupPage({super.key});

  @override
  ConsumerState<UsernameSetupPage> createState() => _UsernameSetupPageState();
}

class _UsernameSetupPageState extends ConsumerState<UsernameSetupPage> {
  final _usernameController = TextEditingController();
  String? _usernameError;
  bool _isSaving = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = usernameSetupUsesBoundedFormForWidth(width);
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.cardDark : AppColors.cardLight;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: t.logout,
            onPressed: _isSaving
                ? null
                : () => ref.read(authStateProvider.notifier).logout(),
            icon: Icon(
              CupertinoIcons.square_arrow_right,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.64),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                SleraBreakpoints.contentSidePaddingForWidth(
                  MediaQuery.sizeOf(context).width,
                  compactPadding: AppSpacing.screenPadding,
                ),
                AppSpacing.md,
                SleraBreakpoints.contentSidePaddingForWidth(
                  MediaQuery.sizeOf(context).width,
                  compactPadding: AppSpacing.screenPadding,
                ),
                AppSpacing.xl,
              ),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isBounded ? 560 : double.infinity,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(),
                        Center(
                          child: Image.asset(
                            AppConstants.logobgprimary,
                            width: 72,
                            height: 72,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          t.claimUsernameTitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.title1Emphasized.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          t.claimUsernameSubtitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.subheadline.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.68,
                            ),
                            height: 1.42,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: AppRadius.cardRadius,
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(
                              AppSpacing.cardPadding,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if ((user?.email ?? '').isNotEmpty) ...[
                                  Text(
                                    user!.email,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption1.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.56),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                _UsernameInput(
                                  controller: _usernameController,
                                  errorText: _usernameError,
                                  onChanged: (_) {
                                    if (_usernameError != null) {
                                      setState(() => _usernameError = null);
                                    }
                                  },
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                AdaptiveButton(
                                  color: AppColors.primary,
                                  onPressed: _isSaving ? null : _submit,
                                  child: _isSaving
                                      ? const AppleLoadingIndicator(
                                          size: 18,
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        )
                                      : Text(
                                          t.continueAction,
                                          style: AppTypography.buttonLarge
                                              .copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(flex: 2),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context)!;
    final username = UsernamePolicy.normalize(_usernameController.text);

    if (!UsernamePolicy.isValid(username)) {
      setState(() => _usernameError = t.errorUsernameMinLength);
      return;
    }

    setState(() {
      _isSaving = true;
      _usernameError = null;
    });
    HapticFeedback.mediumImpact();

    try {
      await ref
          .read(authStateProvider.notifier)
          .completeOAuthUsername(username);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _usernameError = localizeAuthError(e, t);
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _usernameError = t.errorUnknown;
        _isSaving = false;
      });
    }
  }
}

class _UsernameInput extends StatelessWidget {
  const _UsernameInput({
    required this.controller,
    required this.errorText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return TextField(
      controller: controller,
      autofocus: true,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._]')),
        LengthLimitingTextInputFormatter(UsernamePolicy.maxLength),
      ],
      onChanged: onChanged,
      onSubmitted: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        labelText: t.username,
        errorText: errorText,
        prefixIcon: const Icon(CupertinoIcons.at),
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.48,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.inputRadius,
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
