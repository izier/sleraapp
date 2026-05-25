import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class UserPersonalization {
  const UserPersonalization({
    required this.region,
    required this.unitSystem,
    required this.currency,
    required this.householdSize,
    required this.householdAudience,
    required this.appliances,
    required this.shoppingFrequency,
    required this.preferredStores,
    required this.dietaryPreferences,
    required this.foodProhibitions,
    required this.allergies,
    required this.cuisinePreferences,
    required this.primaryGoal,
    required this.mealFocus,
    required this.customTags,
    required this.isComplete,
    required this.wasSkipped,
    required this.wasSeen,
  });

  factory UserPersonalization.empty() {
    return const UserPersonalization(
      region: 'Indonesia',
      unitSystem: 'Metric',
      currency: 'IDR',
      householdSize: 1,
      householdAudience: [],
      appliances: [],
      shoppingFrequency: 'Weekly',
      preferredStores: [],
      dietaryPreferences: [],
      foodProhibitions: [],
      allergies: [],
      cuisinePreferences: [],
      primaryGoal: 'Learn to Cook',
      mealFocus: ['Lunch', 'Dinner'],
      customTags: [],
      isComplete: false,
      wasSkipped: false,
      wasSeen: false,
    );
  }

  factory UserPersonalization.fromMap(Map<String, dynamic>? data) {
    if (data == null) return UserPersonalization.empty();

    // Mapping Unit System from Region if missing
    String inferUnits(String region) {
      if (region == 'USA' || region == 'Liberia' || region == 'Myanmar') return 'Imperial';
      return 'Metric';
    }

    // Mapping Currency from Region if missing
    String inferCurrency(String region) {
      if (region == 'USA') return 'USD';
      if (region == 'Indonesia') return 'IDR';
      if (region == 'UK') return 'GBP';
      if (region == 'Europe') return 'EUR';
      return 'USD';
    }

    final region = data['region']?.toString() ?? 'Indonesia';

    return UserPersonalization(
      region: region,
      unitSystem: data['unitSystem']?.toString() ?? inferUnits(region),
      currency: data['currency']?.toString() ?? inferCurrency(region),
      householdSize: (data['householdSize'] as num?)?.toInt() ?? 1,
      householdAudience: _stringList(data['householdAudience']),
      appliances: _stringList(data['appliances']),
      shoppingFrequency: data['shoppingFrequency']?.toString() ?? 'Weekly',
      preferredStores: _stringList(data['preferredStores']),
      dietaryPreferences: _stringList(data['dietaryPreferences']),
      foodProhibitions: _stringList(data['foodProhibitions']),
      allergies: _stringList(data['allergies']),
      cuisinePreferences: _stringList(data['cuisinePreferences']),
      primaryGoal: data['primaryGoal']?.toString() ?? 'Learn to Cook',
      mealFocus: _stringList(data['mealFocus']),
      customTags: _stringList(data['customTags']),
      isComplete: data['isComplete'] == true,
      wasSkipped: data['wasSkipped'] == true,
      wasSeen: data['wasSeen'] == true,
    );
  }

  final String region;
  final String unitSystem;
  final String currency;
  final int householdSize;
  final List<String> householdAudience;
  final List<String> appliances;
  final String shoppingFrequency;
  final List<String> preferredStores;
  final List<String> dietaryPreferences;
  final List<String> foodProhibitions;
  final List<String> allergies;
  final List<String> cuisinePreferences;
  final String primaryGoal;
  final List<String> mealFocus;
  final List<String> customTags;
  final bool isComplete;
  final bool wasSkipped;
  final bool wasSeen;

  /// Returns a list of computed staple ingredients based on region and cuisines.
  List<String> get computedStaples {
    final list = <String>{};
    final r = region.toLowerCase();
    
    if (r.contains('indonesia')) {
      list.addAll(['Rice', 'Shallots', 'Chili', 'Cooking Oil', 'Salt', 'Sugar']);
    } else if (r.contains('usa')) {
      list.addAll(['Bread', 'Milk', 'Eggs', 'Butter', 'Potatoes', 'Flour']);
    } else if (r.contains('uk') || r.contains('europe')) {
      list.addAll(['Pasta', 'Olive Oil', 'Garlic', 'Onions', 'Cheese']);
    } else if (r.contains('japan')) {
      list.addAll(['Rice', 'Soy Sauce', 'Miso', 'Mirin', 'Ginger']);
    } else if (r.contains('korea')) {
      list.addAll(['Rice', 'Gochujang', 'Sesame Oil', 'Garlic', 'Green Onion']);
    } else if (r.contains('mexico')) {
      list.addAll(['Tortillas', 'Beans', 'Avocado', 'Lime', 'Cilantro']);
    } else if (r.contains('india')) {
      list.addAll(['Rice', 'Lentils', 'Ghee', 'Cumin', 'Turmeric']);
    }

    for (final cuisine in cuisinePreferences) {
      if (cuisine == 'Italian') list.addAll(['Pasta', 'Olive Oil', 'Parmesan']);
      if (cuisine == 'Japanese') list.addAll(['Rice', 'Soy Sauce', 'Miso']);
      if (cuisine == 'Mexican') list.addAll(['Tortillas', 'Beans', 'Avocado']);
    }
    return list.toList();
  }

  bool get needsOnboarding => !isComplete && !wasSkipped && !wasSeen;

  Map<String, dynamic> toMap({required bool complete, required bool skipped}) {
    return {
      'region': region,
      'unitSystem': unitSystem,
      'currency': currency,
      'householdSize': householdSize,
      'householdAudience': householdAudience,
      'appliances': appliances,
      'shoppingFrequency': shoppingFrequency,
      'preferredStores': preferredStores,
      'dietaryPreferences': dietaryPreferences,
      'foodProhibitions': foodProhibitions,
      'allergies': allergies,
      'cuisinePreferences': cuisinePreferences,
      'primaryGoal': primaryGoal,
      'mealFocus': mealFocus,
      'customTags': customTags,
      'isComplete': complete,
      'wasSkipped': skipped,
      'wasSeen': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList(growable: false);
  }

  UserPersonalization copyWith({
    String? region,
    String? unitSystem,
    String? currency,
    int? householdSize,
    List<String>? householdAudience,
    List<String>? appliances,
    String? shoppingFrequency,
    List<String>? preferredStores,
    List<String>? dietaryPreferences,
    List<String>? foodProhibitions,
    List<String>? allergies,
    List<String>? cuisinePreferences,
    String? primaryGoal,
    List<String>? mealFocus,
    List<String>? customTags,
    bool? isComplete,
    bool? wasSkipped,
    bool? wasSeen,
  }) {
    return UserPersonalization(
      region: region ?? this.region,
      unitSystem: unitSystem ?? this.unitSystem,
      currency: currency ?? this.currency,
      householdSize: householdSize ?? this.householdSize,
      householdAudience: householdAudience ?? this.householdAudience,
      appliances: appliances ?? this.appliances,
      shoppingFrequency: shoppingFrequency ?? this.shoppingFrequency,
      preferredStores: preferredStores ?? this.preferredStores,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      foodProhibitions: foodProhibitions ?? this.foodProhibitions,
      allergies: allergies ?? this.allergies,
      cuisinePreferences: cuisinePreferences ?? this.cuisinePreferences,
      primaryGoal: primaryGoal ?? this.primaryGoal,
      mealFocus: mealFocus ?? this.mealFocus,
      customTags: customTags ?? this.customTags,
      isComplete: isComplete ?? this.isComplete,
      wasSkipped: wasSkipped ?? this.wasSkipped,
      wasSeen: wasSeen ?? this.wasSeen,
    );
  }
}

final personalizationProvider = AsyncNotifierProvider<PersonalizationNotifier, UserPersonalization>(() {
  return PersonalizationNotifier();
});

class PersonalizationNotifier extends AsyncNotifier<UserPersonalization> {
  @override
  Future<UserPersonalization> build() async {
    final authState = ref.watch(authStateProvider);

    final user = authState.value;
    if (user == null) return UserPersonalization.empty();

    final doc = await FirebaseFirestore.instance
        .collection('preferences')
        .doc(user.id)
        .get();

    if (!doc.exists) return UserPersonalization.empty();
    return UserPersonalization.fromMap(doc.data());
  }

  Future<void> reload() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final user = ref.read(authStateProvider).value;
      if (user == null) return UserPersonalization.empty();
      final doc = await FirebaseFirestore.instance
          .collection('preferences')
          .doc(user.id)
          .get();
      return UserPersonalization.fromMap(doc.data());
    });
  }
}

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

  Future<void> markAsSeen() async {
    _dismissForCurrentUser();
    await _write({
      'wasSeen': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _write(Map<String, dynamic> data) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('preferences')
        .doc(user.id)
        .set(data, SetOptions(merge: true));
    
    // Use the notifier to reload and ensure state is fresh
    await _ref.read(personalizationProvider.notifier).reload();
  }

  void _dismissForCurrentUser() {
    final user = _ref.read(authStateProvider).value;
    _ref.read(personalizationDismissedUserProvider.notifier).state = user?.id;
  }
}
