import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.pleaseEnterPollQuestion)),
      );
      return;
    }

    final validOptions = _optionControllers
        .map((c) => c.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    if (validOptions.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.pleaseProvideAtLeastTwoOptions)),
      );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.failedToCreatePoll(e.toString()))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
          prefixIcon: CupertinoIcons.question_circle,
        ),
        const SizedBox(height: 16),

        // Poll Options List
        Text(
          t.collections,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),

        ...List.generate(_optionControllers.length, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _optionControllers[index],
                    hintText: t.chatPollOption(index + 1),
                    prefixIcon: CupertinoIcons.circle,
                  ),
                ),
                if (_optionControllers.length > 2)
                  IconButton(
                    icon: const Icon(CupertinoIcons.minus_circle, color: AppColors.error),
                    onPressed: () => _removeOption(index),
                  ),
              ],
            ),
          );
        }),

        if (_optionControllers.length < 8)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(CupertinoIcons.add, size: 18),
              label: Text(t.chatPollAddOption),
              onPressed: _addOption,
            ),
          ),

        const Divider(height: 24),

        // Settings Switches
        SwitchListTile(
          title: Text(t.chatPollMultipleAnswers),
          secondary: const Icon(CupertinoIcons.checkmark_square),
          value: _allowMultiple,
          onChanged: (val) => setState(() => _allowMultiple = val),
        ),

        const SizedBox(height: 16),

        // Submit Button
        FilledButton(
          onPressed: _isSubmitting ? null : _submitPoll,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isSubmitting
              ? const CupertinoActivityIndicator(color: AppColors.textOnPrimary)
              : Text(t.chatCreatePoll, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
