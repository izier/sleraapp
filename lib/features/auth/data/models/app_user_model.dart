import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bumbu/core/monetization/ai_credit_policy.dart';
import '../../domain/entities/app_user.dart';

class AppUserModel extends AppUser {
  const AppUserModel({
    required super.id,
    required super.email,
    super.username,
    super.displayName,
    super.avatarUrl,
    super.dailyAiUsage = 0,
    super.lastQuotaReset,
    super.subscriptionTier = SubscriptionTier.free,
  });

  factory AppUserModel.fromFirebaseUser(dynamic user) {
    return AppUserModel(
      id: user.uid,
      email: user.email ?? '',
      username: '',
      displayName: user.displayName ?? '',
      avatarUrl: user.photoURL,
      dailyAiUsage: 0,
      lastQuotaReset: DateTime.now(),
    );
  }

  factory AppUserModel.fromMap(String id, Map<String, dynamic> map) {
    return AppUserModel(
      id: id,
      email: map['email']?.toString() ?? '',
      username: map['username']?.toString() ?? '',
      displayName: map['displayName']?.toString() ?? '',
      avatarUrl: map['avatarUrl']?.toString(),
      dailyAiUsage: map['dailyAiUsage'] is int ? map['dailyAiUsage'] as int : 0,
      lastQuotaReset: _dateTimeFromMap(map['lastQuotaReset']),
      subscriptionTier: SubscriptionTier.fromId(
        map['subscriptionTier']?.toString() ?? map['tier']?.toString(),
      ),
    );
  }

  static DateTime? _dateTimeFromMap(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
