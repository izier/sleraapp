import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../../l10n/app_localizations.dart';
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
    final t = AppLocalizations.of(context)!;
    AppBottomSheet.show(
      context: context,
      title: t.reportContent,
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

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    final List<({String label, String value})> reasons = [
      (label: t.reportReasonSpam, value: 'Spam'),
      (label: t.reportReasonInappropriate, value: 'Inappropriate'),
      (label: t.reportReasonHarassment, value: 'Harassment'),
      (label: t.reportReasonHateSpeech, value: 'Hate Speech'),
      (label: t.reportReasonFalseInfo, value: 'False Information'),
      (label: t.reportReasonOther, value: 'Other'),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t.reportReasonPrompt, style: AppTypography.headline),
        const SizedBox(height: AppSpacing.md),
        RadioGroup<String>(
          groupValue: _selectedReason,
          onChanged: (value) => setState(() => _selectedReason = value),
          child: Column(
            children: [
              ...reasons.map(
                (reason) => RadioListTile<String>(
                  title: Text(reason.label, style: AppTypography.subheadline),
                  value: reason.value,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
            ],
          ),
        ),
        if (_selectedReason == 'Other') ...[
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _detailsController,
            maxLines: 3,
            style: AppTypography.subheadline,
            decoration: InputDecoration(
              hintText: t.reportDetailsHint,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: (_selectedReason == null || _isSubmitting)
              ? null
              : () async {
                  setState(() => _isSubmitting = true);
                  await ref
                      .read(socialActionsProvider.notifier)
                      .reportContent(
                        contentId: widget.contentId,
                        contentType: widget.contentType,
                        reason: _selectedReason!,
                        details: _detailsController.text,
                      );
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(t.reportThankYou)));
                },
          child: _isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: AppleLoadingIndicator(size: 20, color: Colors.white),
                )
              : Text(t.reportSubmit),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}
