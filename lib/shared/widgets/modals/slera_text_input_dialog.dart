import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../ds/slera_liquid_glass.dart';
import '../inputs/app_text_field.dart';
import '../layout/slera_breakpoints.dart';
import 'adaptive_dialog.dart';

/// Displays a Slera-styled modal dialog with a single validated text field and
/// balanced side-by-side Cancel / Confirm actions.
Future<String?> showSleraTextInputDialog(
  BuildContext context, {
  required String title,
  required String hintText,
  required String cancelLabel,
  required String confirmLabel,
  String initialValue = '',
  TextCapitalization textCapitalization = TextCapitalization.sentences,
  TextInputType keyboardType = TextInputType.text,
  String? Function(String?)? validator,
}) {
  final reduceMotion = AppAnimations.isReducedMotion(context);
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.black.withValues(alpha: 0.40),
    transitionDuration: reduceMotion ? Duration.zero : AppAnimations.medium,
    pageBuilder: (_, _, _) => _SleraTextInputDialog(
      title: title,
      hintText: hintText,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      initialValue: initialValue,
      textCapitalization: textCapitalization,
      keyboardType: keyboardType,
      validator: validator,
    ),
    transitionBuilder: (context, animation, _, dialogChild) {
      if (reduceMotion) return dialogChild;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppAnimations.springCurve,
        reverseCurve: AppAnimations.exit,
      );
      return ScaleTransition(
        scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
        child: dialogChild,
      );
    },
  );
}

class _SleraTextInputDialog extends StatefulWidget {
  const _SleraTextInputDialog({
    required this.title,
    required this.hintText,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.initialValue,
    required this.textCapitalization,
    required this.keyboardType,
    this.validator,
  });

  final String title;
  final String hintText;
  final String cancelLabel;
  final String confirmLabel;
  final String initialValue;
  final TextCapitalization textCapitalization;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;

  @override
  State<_SleraTextInputDialog> createState() => _SleraTextInputDialogState();
}

class _SleraTextInputDialogState extends State<_SleraTextInputDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() == true) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isMini = SleraBreakpoints.of(context).isMini;
    final horizontalInset = isMini ? AppSpacing.md : AppSpacing.lg;
    final verticalInset = isMini ? AppSpacing.md20 : AppSpacing.lg;
    final innerHorizontal = isMini ? AppSpacing.md : AppSpacing.lg;
    final innerVertical = isMini ? AppSpacing.md20 : AppSpacing.lg;

    return Dialog(
      backgroundColor: AppColors.transparent,
      surfaceTintColor: AppColors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: verticalInset,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: SleraBreakpoints.dialogMaxWidth,
        ),
        child: SleraLiquidGlass(
          heavyFrost: true,
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: innerHorizontal,
              vertical: innerVertical,
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: AppTypography.title3Emphasized.copyWith(
                  color: ext.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Form(
                    key: _formKey,
                    child: AppTextFormField(
                      controller: _controller,
                      autofocus: true,
                      hintText: widget.hintText,
                      textCapitalization: widget.textCapitalization,
                      keyboardType: widget.keyboardType,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator:
                          widget.validator ??
                          (val) {
                            if (val == null || val.trim().isEmpty) {
                              return widget.hintText;
                            }
                            return null;
                          },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SleraDialogActionBar(
                actions: [
                  AdaptiveDialogAction(
                    onAction: (ctx) => Navigator.pop(ctx),
                    child: Text(widget.cancelLabel),
                  ),
                  AdaptiveDialogAction(
                    isDefault: true,
                    onAction: (_) => _submit(),
                    child: Text(widget.confirmLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
