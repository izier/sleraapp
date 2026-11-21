import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../providers/chat_provider.dart';

class CreatePollSheet extends ConsumerStatefulWidget {
  const CreatePollSheet({
    super.key,
    required this.roomId,
  });

  final String roomId;

  static Future<void> show(BuildContext context, {required String roomId}) async {
    final t = AppLocalizations.of(context)!;
    await AppBottomSheet.show<void>(
      context: context,
      title: t.chatCreatePoll,
      child: CreatePollSheet(roomId: roomId),
    );
  }

  @override
  ConsumerState<CreatePollSheet> createState() => _CreatePollSheetState();
}

class _CreatePollSheetState extends ConsumerState<CreatePollSheet> {
  final _questionController = TextEditingController();
  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  final bool _isAnonymous = false;
  bool _allowMultiple = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _questionController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addOption() {
    if (_optionControllers.length >= 8) return;
    setState(() {
      _optionControllers.add(TextEditingController());
    });
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) return;
    setState(() {
      final c = _optionControllers.removeAt(index);
      c.dispose();
    });
  }

  Future<void> _submitPoll() async {
    final t = AppLocalizations.of(context)!;
    final question = _questionController.text.trim();
    if (question.isEmpty) {
      SleraToast.warning(context, t.pleaseEnterPollQuestion);
      return;
    }

    final validOptions = _optionControllers
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    if (validOptions.length < 2) {
      SleraToast.warning(context, t.pleaseProvideAtLeastTwoOptions);
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ref.read(chatControllerProvider).createPoll(
            roomId: widget.roomId,
            question: question,
            options: validOptions,
            isAnonymous: _isAnonymous,
            allowMultiple: _allowMultiple,
          );

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        SleraToast.error(context, t.failedToCreatePoll(e.toString()));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Question Input
        AppTextField(
          controller: _questionController,
          autofocus: true,
          labelText: t.chatPollQuestionHint,
          hintText: t.chatPollQuestionHint,
          prefixAppIcon: AppIcons.help,
        ),
        const SizedBox(height: AppSpacing.lg),

        // Poll Options List
        Text(
          t.collections,
          style: AppTypography.subheadlineEmphasized.copyWith(
            color: ext.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        ...List.generate(_optionControllers.length, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _optionControllers[index],
                    hintText: t.chatPollOption(index + 1),
                    prefixAppIcon: AppIcons.circle,
                  ),
                ),
                if (_optionControllers.length > 2)
                  SleraIconButton.ghost(
                    size: SleraIconButtonSize.small,
                    appIcon: AppIcons.removeCircle,
                    iconColor: ext.errorText,
                    onPressed: () => _removeOption(index),
                  ),
              ],
            ),
          );
        }),

        if (_optionControllers.length < 8)
          Align(
            alignment: Alignment.centerLeft,
            child: SleraButton.ghost(
              size: SleraButtonSize.small,
              icon: const AppIcon(AppIcons.add, size: AppIconSize.inline),
              label: t.chatPollAddOption,
              onPressed: _addOption,
            ),
          ),

        Divider(height: AppSpacing.xxl, color: ext.dividerColor),

        // Settings Switches
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(
            t.chatPollMultipleAnswers,
            style: AppTypography.body.copyWith(color: ext.textPrimary),
          ),
          secondary: AppIcon(
            AppIcons.checkSquare,
            color: ext.textSecondary,
          ),
          value: _allowMultiple,
          onChanged: (val) => setState(() => _allowMultiple = val),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Submit Button
        SleraButton.filled(
          size: SleraButtonSize.large,
          width: double.infinity,
          isLoading: _isSubmitting,
          label: t.chatCreatePoll,
          onPressed: _isSubmitting ? null : _submitPoll,
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}
