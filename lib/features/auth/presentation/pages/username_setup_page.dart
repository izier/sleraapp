import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/auth_exceptions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/ds/slera_ds.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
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
    final user = ref.watch(authStateProvider).value;
    final ext = AppThemeExtension.of(context);

    return Scaffold(
      backgroundColor: ext.bgGrouped,
      body: SleraBrandBackdropSlot(
        child: SafeArea(
          top: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SleraSliverAppBar(
                title: t.claimUsernameTitle,
                automaticallyImplyLeading: false,
                actions: [
                  SleraIconButton.tonal(
                    tooltip: t.logout,
                    onPressed: _isSaving
                        ? null
                        : () => ref.read(authStateProvider.notifier).logout(),
                    appIcon: AppIcons.logout,
                    iconColor: ext.textPrimary,
                  ),
                ],
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  SleraBreakpoints.contentSidePaddingForWidth(
                    width,
                    compactPadding: AppSpacing.screenPadding,
                  ),
                  AppSpacing.md,
                  SleraBreakpoints.contentSidePaddingForWidth(
                    width,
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
                        maxWidth: isBounded ? 420 : double.infinity,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Spacer(),
                          Center(
                            child: Image.asset(
                              AppConstants.logo,
                              width: 72,
                              height: 72,
                              cacheWidth: 216,
                              cacheHeight: 216,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            t.claimUsernameTitle,
                            textAlign: TextAlign.center,
                            style: AppTypography.title1Emphasized.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            t.claimUsernameSubtitle,
                            textAlign: TextAlign.center,
                            style: AppTypography.subheadline.copyWith(
                              color: ext.textSecondary,
                              height: 1.42,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          SleraSurfaceCard(
                            variant: SleraSurfaceVariant.stage,
                            padding: const EdgeInsets.all(AppSpacing.cardPadding),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if ((user?.email ?? '').isNotEmpty) ...[
                                  Text(
                                    user!.email,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption1Emphasized
                                        .copyWith(color: ext.textSecondary),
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
                                  onSubmitted: _isSaving ? null : _submit,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                SleraButton.filled(
                                  width: double.infinity,
                                  isLoading: _isSaving,
                                  label: t.continueAction,
                                  onPressed: _isSaving ? null : _submit,
                                ),
                              ],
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
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _usernameError = t.errorUnknown;
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

class _UsernameInput extends StatelessWidget {
  const _UsernameInput({
    required this.controller,
    required this.errorText,
    required this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return AppTextField(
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
      onSubmitted: (_) {
        FocusScope.of(context).unfocus();
        onSubmitted?.call();
      },
      labelText: t.username,
      errorText: errorText,
      prefixAppIcon: AppIcons.at,
    );
  }
}
