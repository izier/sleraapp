import '../../../../../core/base/entity.dart';

class AppUser extends Entity {
  const AppUser({
    required this.id,
    required this.email,
    this.username = '',
    this.displayName = '',
    this.avatarUrl,
    this.dailyAiUsage = 0,
    this.lastQuotaReset,
  });
  final String id;
  final String email;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final int dailyAiUsage;
  final DateTime? lastQuotaReset;
}
