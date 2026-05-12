import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../auth/presentation/providers/auth_provider.dart';

class UserPersonalization {
  const UserPersonalization({
    required this.dietaryPreferences,
    required this.foodProhibitions,
    required this.allergies,
    required this.cuisinePreferences,
    required this.cookingSkill,
    required this.budget,
    required this.isComplete,
    required this.wasSkipped,
  });

  factory UserPersonalization.empty() {
    return const UserPersonalization(
      dietaryPreferences: [],
      foodProhibitions: [],
      allergies: [],
      cuisinePreferences: [],
      cookingSkill: '',
      budget: '',
      isComplete: false,
      wasSkipped: false,
    );
  }

  factory UserPersonalization.fromMap(Map<String, dynamic>? data) {
    if (data == null) return UserPersonalization.empty();

    return UserPersonalization(
      dietaryPreferences: _stringList(data['dietaryPreferences']),
      foodProhibitions: _stringList(data['foodProhibitions']),
      allergies: _stringList(data['allergies']),
      cuisinePreferences: _stringList(data['cuisinePreferences']),
      cookingSkill: data['cookingSkill']?.toString() ?? '',
      budget: data['budget']?.toString() ?? '',
      isComplete: data['isComplete'] == true,
      wasSkipped: data['wasSkipped'] == true,
    );
  }

  final List<String> dietaryPreferences;
  final List<String> foodProhibitions;
  final List<String> allergies;
  final List<String> cuisinePreferences;
  final String cookingSkill;
  final String budget;
  final bool isComplete;
  final bool wasSkipped;

  bool get needsOnboarding => !isComplete && !wasSkipped;

  Map<String, dynamic> toMap({required bool complete, required bool skipped}) {
    return {
      'dietaryPreferences': dietaryPreferences,
      'foodProhibitions': foodProhibitions,
      'allergies': allergies,
      'cuisinePreferences': cuisinePreferences,
      'cookingSkill': cookingSkill,
      'budget': budget,
      'isComplete': complete,
      'wasSkipped': skipped,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList(growable: false);
  }
}

final personalizationProvider = FutureProvider<UserPersonalization>((
  ref,
) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return UserPersonalization.empty();

  final doc = await FirebaseFirestore.instance
      .collection('preferences')
      .doc(user.id)
      .get();
  return UserPersonalization.fromMap(doc.data());
});

final personalizationControllerProvider = Provider<PersonalizationController>((
  ref,
) {
  return PersonalizationController(ref);
});

final personalizationDismissedUserProvider = StateProvider<String?>(
  (ref) => null,
);

class PersonalizationController {
  const PersonalizationController(this._ref);

  final Ref _ref;

  Future<void> save(UserPersonalization personalization) async {
    _dismissForCurrentUser();
    await _write(personalization.toMap(complete: true, skipped: false));
  }

  Future<void> skip() async {
    _dismissForCurrentUser();
    await _write(
      UserPersonalization.empty().toMap(complete: false, skipped: true),
    );
  }

  Future<void> _write(Map<String, dynamic> data) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('preferences')
        .doc(user.id)
        .set(data, SetOptions(merge: true));
    _ref.invalidate(personalizationProvider);
  }

  void _dismissForCurrentUser() {
    final user = _ref.read(authStateProvider).value;
    _ref.read(personalizationDismissedUserProvider.notifier).state = user?.id;
  }
}
