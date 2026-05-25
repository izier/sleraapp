import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../providers/social_actions_provider.dart';

class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({
    super.key,
    required this.contentId,
    required this.contentType,
  });

  final String contentId;
  final String contentType;

  static void show({
    required BuildContext context,
    required String contentId,
    required String contentType,
  }) {
    AppBottomSheet.show(
      context: context,
      title: 'Report Content',
      child: ReportSheet(contentId: contentId, contentType: contentType),
    );
  }

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  String? _selectedReason;
  final _detailsController = TextEditingController();
  bool _isSubmitting = false;

  final List<String> _reasons = [
    'Spam',
    'Inappropriate Content',
    'Harassment',
    'Hate Speech',
    'False Information',
    'Other',
  ];

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Why are you reporting this?',
          style: AppTypography.headline,
        ),
        const SizedBox(height: AppSpacing.md),
        ..._reasons.map((reason) => RadioListTile<String>(
              title: Text(reason, style: AppTypography.subheadline),
              value: reason,
              groupValue: _selectedReason,
              onChanged: (value) => setState(() => _selectedReason = value),
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),),
        if (_selectedReason == 'Other') ...[
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _detailsController,
            maxLines: 3,
            style: AppTypography.subheadline,
            decoration: const InputDecoration(
              hintText: 'Please provide more details...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: (_selectedReason == null || _isSubmitting)
              ? null
              : () async {
                  setState(() => _isSubmitting = true);
                  await ref.read(socialActionsProvider.notifier).reportContent(
                        contentId: widget.contentId,
                        contentType: widget.contentType,
                        reason: _selectedReason!,
                        details: _detailsController.text,
                      );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Thank you for reporting. We will review it shortly.'),
                      ),
                    );
                  }
                },
          child: _isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Submit Report'),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}
