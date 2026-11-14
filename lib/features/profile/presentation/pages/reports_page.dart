import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_grouped_section.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'settings_detail_pages.dart';

class UserReport {
  UserReport({
    required this.id,
    required this.contentId,
    required this.contentType,
    required this.reason,
    required this.details,
    required this.status,
    required this.createdAt,
  });

  factory UserReport.fromMap(String id, Map<String, dynamic> map) {
    final rawTimestamp = map['createdAt'];
    DateTime parsedDate = DateTime.now();
    if (rawTimestamp is Timestamp) {
      parsedDate = rawTimestamp.toDate();
    }
    return UserReport(
      id: id,
      contentId: map['contentId']?.toString() ?? '',
      contentType: map['contentType']?.toString() ?? '',
      reason: map['reason']?.toString() ?? 'Other',
      details: map['details']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      createdAt: parsedDate,
    );
  }

  final String id;
  final String contentId;
  final String contentType;
  final String reason;
  final String details;
  final String status;
  final DateTime createdAt;
}

final userReportsProvider = StreamProvider<List<UserReport>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream.value([]);
  }

  return FirebaseFirestore.instance
      .collection('reports')
      .where('reporterId', isEqualTo: user.id)
      .snapshots()
      .map((snapshot) {
        final reports = snapshot.docs
            .map((doc) => UserReport.fromMap(doc.id, doc.data()))
            .toList();
        // Sort client-side to avoid requiring index if it is a fresh collection
        reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return reports;
      });
});

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final reportsAsync = ref.watch(userReportsProvider);

    return SettingsDetailScaffold(
      title: t.reports,
      children: [
        reportsAsync.when(
          data: (reports) {
            if (reports.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: AppEmptyState.empty(
                  iconPair: AppIcons.flag,
                  title: t.noReportsSubmitted,
                  compact: true,
                ),
              );
            }

            return SleraGroupedSection(
              dividerIndent: AppSpacing.md,
              children: [
                for (final report in reports)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                t.reportReasonPrefix(report.reason),
                                style: AppTypography.subheadlineEmphasized
                                    .copyWith(color: ext.textPrimary),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            _StatusBadge(status: report.status),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${t.typeLabel(report.contentType)} • '
                          '${DateFormat.yMMMd().add_jm().format(report.createdAt)}',
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                        if (report.details.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            report.details,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.footnote.copyWith(
                              color: ext.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: AppleLoadingIndicator(size: 24),
            ),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                t.failedToLoadReports,
                style: AppTypography.subheadline.copyWith(color: ext.errorText),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final tone = switch (status.toLowerCase()) {
      'pending' => SleraBadgeTone.warning,
      'resolved' || 'reviewed' => SleraBadgeTone.success,
      _ => SleraBadgeTone.neutral,
    };

    return SleraBadge(label: status.toUpperCase(), tone: tone, compact: true);
  }
}
