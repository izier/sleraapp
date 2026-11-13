import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../l10n/app_localizations.dart';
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
    final theme = Theme.of(context);
    final reportsAsync = ref.watch(userReportsProvider);

    return SettingsDetailScaffold(
      title: t.reports,
      children: [
        reportsAsync.when(
          data: (reports) {
            if (reports.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Column(
                    children: [
                      Icon(
                        CupertinoIcons.flag,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        t.noReportsSubmitted,
                        style: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SettingsSurface(
              padding: EdgeInsets.zero,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reports.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, indent: 16),
                itemBuilder: (context, index) {
                  final report = reports[index];
                  final formattedDate = DateFormat.yMMMd().add_jm().format(
                    report.createdAt,
                  );

                  return ListTile(
                    contentPadding: const EdgeInsets.all(AppSpacing.md),
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            t.reportReasonPrefix(report.reason),
                            style: AppTypography.bodyEmphasized,
                          ),
                        ),
                        _StatusBadge(status: report.status),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '${t.typeLabel(report.contentType)} • $formattedDate',
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (report.details.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            report.details,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.footnote.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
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
                style: TextStyle(color: theme.colorScheme.error),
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
    final theme = Theme.of(context);
    final normalized = status.toLowerCase();

    Color bgColor;
    Color textColor;

    switch (normalized) {
      case 'pending':
        bgColor = AppColors.warning.withValues(alpha: 0.15);
        textColor = AppColors.warning;
        break;
      case 'resolved':
      case 'reviewed':
        bgColor = AppColors.success.withValues(alpha: 0.15);
        textColor = AppColors.success;
        break;
      default:
        bgColor = theme.colorScheme.surfaceContainerHighest;
        textColor = theme.colorScheme.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTypography.caption2Emphasized.copyWith(color: textColor),
      ),
    );
  }
}
