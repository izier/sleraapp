import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';

final rewardSummaryProvider = StreamProvider.autoDispose<RewardSummary>((ref) {
  final key = ref.watch(
    authStateProvider.select((s) {
      final user = s.asData?.value;
      if (user == null) return null;
      return (id: user.id, points: user.points);
    }),
  );
  if (key == null) return Stream.value(RewardSummary.empty());

  return FirebaseFirestore.instance
      .collection('reward_events')
      .where('userId', isEqualTo: key.id)
      .limit(80)
      .snapshots()
      .map(
        (snapshot) => RewardSummary.fromDocs(
          snapshot.docs,
          acceptedPointsFallback: key.points,
        ),
      );
});

enum RewardTrustLevel { newContributor, growing, trusted }

class RewardSummary {
  const RewardSummary({
    required this.pendingPoints,
    required this.acceptedPoints,
    required this.rejectedSubmissions,
    required this.pendingSubmissions,
    required this.acceptedSubmissions,
    required this.monthlyAcceptedPoints,
    required this.monthlyRewardCap,
    required this.trustLevel,
  });

  factory RewardSummary.empty() {
    return const RewardSummary(
      pendingPoints: 0,
      acceptedPoints: 0,
      rejectedSubmissions: 0,
      pendingSubmissions: 0,
      acceptedSubmissions: 0,
      monthlyAcceptedPoints: 0,
      monthlyRewardCap: 2000,
      trustLevel: RewardTrustLevel.newContributor,
    );
  }

  factory RewardSummary.fromDocs(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
    required int acceptedPointsFallback,
  }) {
    var pendingPoints = 0;
    var acceptedPoints = 0;
    var rejectedSubmissions = 0;
    var pendingSubmissions = 0;
    var acceptedSubmissions = 0;
    var monthlyAcceptedPoints = 0;
    final now = DateTime.now();

    for (final doc in docs) {
      final data = doc.data();
      final points = _intFromAny(data['points']);
      final status = data['status']?.toString().toLowerCase() ?? '';
      final createdAt = _dateTimeFromAny(data['createdAt']);

      if (_isAccepted(status)) {
        acceptedPoints += points;
        acceptedSubmissions += 1;
        if (createdAt != null &&
            createdAt.year == now.year &&
            createdAt.month == now.month) {
          monthlyAcceptedPoints += points;
        }
      } else if (_isRejected(status)) {
        rejectedSubmissions += 1;
      } else {
        pendingPoints += points;
        pendingSubmissions += 1;
      }
    }

    final totalAccepted = acceptedPoints > acceptedPointsFallback
        ? acceptedPoints
        : acceptedPointsFallback;

    return RewardSummary(
      pendingPoints: pendingPoints,
      acceptedPoints: totalAccepted,
      rejectedSubmissions: rejectedSubmissions,
      pendingSubmissions: pendingSubmissions,
      acceptedSubmissions: acceptedSubmissions,
      monthlyAcceptedPoints: monthlyAcceptedPoints,
      monthlyRewardCap: 2000,
      trustLevel: _trustLevelFor(
        acceptedSubmissions: acceptedSubmissions,
        rejectedSubmissions: rejectedSubmissions,
      ),
    );
  }

  final int pendingPoints;
  final int acceptedPoints;
  final int rejectedSubmissions;
  final int pendingSubmissions;
  final int acceptedSubmissions;
  final int monthlyAcceptedPoints;
  final int monthlyRewardCap;
  final RewardTrustLevel trustLevel;

  bool get hasEvents =>
      pendingSubmissions > 0 ||
      acceptedSubmissions > 0 ||
      rejectedSubmissions > 0 ||
      acceptedPoints > 0;

  static RewardTrustLevel _trustLevelFor({
    required int acceptedSubmissions,
    required int rejectedSubmissions,
  }) {
    if (acceptedSubmissions >= 20 && rejectedSubmissions <= 2) {
      return RewardTrustLevel.trusted;
    }
    if (acceptedSubmissions >= 5) return RewardTrustLevel.growing;
    return RewardTrustLevel.newContributor;
  }

  static bool _isAccepted(String status) {
    return status == 'accepted' ||
        status == 'approved' ||
        status == 'validated';
  }

  static bool _isRejected(String status) {
    return status == 'rejected' || status == 'denied';
  }

  static int _intFromAny(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
