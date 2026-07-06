import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses subscription tier from public profile map', () {
    final profile = UserProfile.fromMap('user-1', {
      'username': 'cook',
      'displayName': 'Home Cook',
      'subscriptionTier': 'pro',
    });

    expect(profile.subscriptionTier, SubscriptionTier.pro);
  });

  test('falls back to free for missing public tier', () {
    final profile = UserProfile.fromMap('user-1', {
      'username': 'cook',
      'displayName': 'Home Cook',
    });

    expect(profile.subscriptionTier, SubscriptionTier.free);
  });
}
