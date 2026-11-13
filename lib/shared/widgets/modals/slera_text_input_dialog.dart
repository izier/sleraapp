import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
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
  return showDialog<String>(
    context: context,
    builder: (_) => _SleraTextInputDialog(
      title: title,
      hintText: hintText,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      initialValue: initialValue,
      textCapitalization: textCapitalization,
      keyboardType: keyboardType,
      validator: validator,
    ),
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
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      backgroundColor: theme.colorScheme.surface,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _controller,
                  autofocus: true,
                  textCapitalization: widget.textCapitalization,
                  keyboardType: widget.keyboardType,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.2),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.2),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(
                        color: theme.colorScheme.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                  validator: widget.validator ??
                      (val) {
                        if (val == null || val.trim().isEmpty) {
                          return widget.hintText;
                        }
                        return null;
                      },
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
    );
  }
}
