import 'package:material_ui/material_ui.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';

class CustomOptionInput extends StatefulWidget {
  const CustomOptionInput({
    super.key,
    required this.onAdd,
    required this.hintText,
  });

  final ValueChanged<String> onAdd;
  final String hintText;

  @override
  State<CustomOptionInput> createState() => _CustomOptionInputState();
}

class _CustomOptionInputState extends State<CustomOptionInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final val = _controller.text.trim();
    if (val.isNotEmpty) {
      widget.onAdd(val);
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);

    return AppTextField(
      controller: _controller,
      hintText: widget.hintText,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _submit(),
      suffixWidget: Padding(
        padding: const EdgeInsets.only(right: AppSpacing.xs),
        child: SleraIconButton.ghost(
          appIcon: AppIcons.addCircle,
          selected: true,
          size: SleraIconButtonSize.small,
          iconColor: ext.primaryText,
          onPressed: _submit,
        ),
      ),
    );
  }
}
