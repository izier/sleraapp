import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/firestore/firestore_permission_logger.dart';
import '../../../../shared/utils/culinary_quantity_formatter.dart';

class UserPersonalization {
  const UserPersonalization({
    this.userId,
    required this.region,
    this.city,
    this.district,
    this.subdistrict,
    this.preferredVenueId,
    this.latitude,
    this.longitude,
    this.address,
    required this.unitSystem,
    required this.quantityDisplayStyle,
    required this.currency,
    required this.householdSize,
    required this.householdAudience,
    required this.appliances,
    required this.shoppingHabits,
    required this.preferredStores,
    required this.dietaryPreferences,
    required this.foodProhibitions,
    required this.allergies,
    required this.cuisinePreferences,
    required this.primaryGoals,
    required this.mealFocus,
    required this.customTags,
    required this.isComplete,
    required this.wasSkipped,
    required this.wasSeen,
  });

  factory UserPersonalization.empty({String? userId}) {
    return UserPersonalization(
      userId: userId,
      region: '',
      city: '',
      district: '',
      subdistrict: '',
      preferredVenueId: null,
      latitude: null,
      longitude: null,
      address: null,
      unitSystem: '',
      quantityDisplayStyle: QuantityDisplayStyle.fraction,
      currency: '',
      householdSize: 1,
      householdAudience: [],
      appliances: [],
      shoppingHabits: [],
      preferredStores: [],
      dietaryPreferences: [],
      foodProhibitions: [],
      allergies: [],
      cuisinePreferences: [],
      primaryGoals: [],
      mealFocus: [],
      customTags: [],
      isComplete: false,
      wasSkipped: false,
      wasSeen: false,
    );
  }

  factory UserPersonalization.fromMap(
    Map<String, dynamic>? data, {
    String? userId,
  }) {
    if (data == null) return UserPersonalization.empty(userId: userId);

    // Mapping Unit System from Region if missing
    String inferUnits(String region) {
      if (region.isEmpty) return '';
      if (region == 'USA' || region == 'Liberia' || region == 'Myanmar') {
        return 'Imperial';
      }
      return 'Metric';
    }

    // Mapping Currency from Region if missing
    String inferCurrency(String region) {
      if (region.isEmpty) return '';
      if (region == 'USA') return 'USD';
      if (region == 'Indonesia') return 'IDR';
      if (region == 'UK') return 'GBP';
      if (region == 'Europe') return 'EUR';
      return 'USD';
    }

    final region = data['region']?.toString() ?? '';

    // Handle migration from single string fields to lists
    List<String> getShoppingHabits() {
      final habits = data['shoppingHabits'];
      if (habits is List) return _stringList(habits);
      final legacy = data['shoppingFrequency']?.toString();
      if (legacy != null && legacy.isNotEmpty) return [legacy];
      return [];
    }

    List<String> getPrimaryGoals() {
      final goals = data['primaryGoals'];
      if (goals is List) return _stringList(goals);
      final legacy = data['primaryGoal']?.toString();
      if (legacy != null && legacy.isNotEmpty) return [legacy];
      return [];
    }

    return UserPersonalization(
      userId: userId,
      region: region,
      city: data['city']?.toString() ?? '',
      district: data['district']?.toString() ?? '',
      subdistrict: data['subdistrict']?.toString() ?? '',
      preferredVenueId: data['preferredVenueId']?.toString(),
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      address: data['address']?.toString(),
      unitSystem: data['unitSystem']?.toString() ?? inferUnits(region),
      quantityDisplayStyle: QuantityDisplayStyle.fromName(
        data['quantityDisplayStyle']?.toString(),
      ),
      currency: data['currency']?.toString() ?? inferCurrency(region),
      householdSize: (data['householdSize'] as num?)?.toInt() ?? 1,
      householdAudience: _stringList(data['householdAudience']),
      appliances: _stringList(data['appliances']),
      shoppingHabits: getShoppingHabits(),
      preferredStores: _stringList(data['preferredStores']),
      dietaryPreferences: _stringList(data['dietaryPreferences']),
      foodProhibitions: _stringList(data['foodProhibitions']),
      allergies: _stringList(data['allergies']),
      cuisinePreferences: _stringList(data['cuisinePreferences']),
      primaryGoals: getPrimaryGoals(),
      mealFocus: _stringList(data['mealFocus']),
      customTags: _stringList(data['customTags']),
      isComplete: data['isComplete'] == true,
      wasSkipped: data['wasSkipped'] == true,
      wasSeen: data['wasSeen'] == true,
    );
  }

  final String? userId;
  final String region;
  final String? city;
  final String? district;
  final String? subdistrict;
  final String? preferredVenueId;
  final double? latitude;
  final double? longitude;
  final String? address;
  final String unitSystem;
  final QuantityDisplayStyle quantityDisplayStyle;
  final String currency;
  final int householdSize;
  final List<String> householdAudience;
  final List<String> appliances;
  final List<String> shoppingHabits;
  final List<String> preferredStores;
  final List<String> dietaryPreferences;
  final List<String> foodProhibitions;
  final List<String> allergies;
  final List<String> cuisinePreferences;
  final List<String> primaryGoals;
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
      list.addAll([
        'Rice',
        'Shallots',
        'Chili',
        'Cooking Oil',
        'Salt',
        'Sugar',
      ]);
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

  NumberFormat get currencyFormat {
    final symbol = currency == 'IDR'
        ? 'Rp'
        : (currency == 'USD' ? '\$' : currency);
    return NumberFormat.currency(
      symbol: symbol,
      decimalDigits: 0,
      locale: region == 'Indonesia' ? 'id_ID' : 'en_US',
    );
  }

  bool get isMetric => unitSystem == 'Metric';

  /// Formatted location string (e.g., "Gubeng, Surabaya, Indonesia" or "Surabaya, Indonesia").
  String get displayLocation {
    final parts = <String>[
      if (subdistrict != null && subdistrict!.trim().isNotEmpty)
        subdistrict!.trim(),
      if (district != null && district!.trim().isNotEmpty) district!.trim(),
      if (city != null && city!.trim().isNotEmpty) city!.trim(),
      if (region.trim().isNotEmpty) region.trim(),
    ];
    return parts.join(', ');
  }

  Map<String, dynamic> toMap({required bool complete, required bool skipped}) {
    return {
      'region': region,
      'city': city,
      'district': district,
      'subdistrict': subdistrict,
      'preferredVenueId': preferredVenueId,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'unitSystem': unitSystem,
      'quantityDisplayStyle': quantityDisplayStyle.name,
      'currency': currency,
      'householdSize': householdSize,
      'householdAudience': householdAudience,
      'appliances': appliances,
      'shoppingHabits': shoppingHabits,
      'preferredStores': preferredStores,
      'dietaryPreferences': dietaryPreferences,
      'foodProhibitions': foodProhibitions,
      'allergies': allergies,
      'cuisinePreferences': cuisinePreferences,
      'primaryGoals': primaryGoals,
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
    String? city,
    String? district,
    String? subdistrict,
    String? preferredVenueId,
    double? latitude,
    double? longitude,
    String? address,
    String? unitSystem,
    QuantityDisplayStyle? quantityDisplayStyle,
    String? currency,
    int? householdSize,
    List<String>? householdAudience,
    List<String>? appliances,
    List<String>? shoppingHabits,
    List<String>? preferredStores,
    List<String>? dietaryPreferences,
    List<String>? foodProhibitions,
    List<String>? allergies,
    List<String>? cuisinePreferences,
    List<String>? primaryGoals,
    List<String>? mealFocus,
    List<String>? customTags,
    bool? isComplete,
    bool? wasSkipped,
    bool? wasSeen,
    Object? userId = _sentinel,
  }) {
    return UserPersonalization(
      userId: identical(userId, _sentinel) ? this.userId : userId as String?,
      region: region ?? this.region,
      city: city ?? this.city,
      district: district ?? this.district,
      subdistrict: subdistrict ?? this.subdistrict,
      preferredVenueId: preferredVenueId ?? this.preferredVenueId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      unitSystem: unitSystem ?? this.unitSystem,
      quantityDisplayStyle: quantityDisplayStyle ?? this.quantityDisplayStyle,
      currency: currency ?? this.currency,
      householdSize: householdSize ?? this.householdSize,
      householdAudience: householdAudience ?? this.householdAudience,
      appliances: appliances ?? this.appliances,
      shoppingHabits: shoppingHabits ?? this.shoppingHabits,
      preferredStores: preferredStores ?? this.preferredStores,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      foodProhibitions: foodProhibitions ?? this.foodProhibitions,
      allergies: allergies ?? this.allergies,
      cuisinePreferences: cuisinePreferences ?? this.cuisinePreferences,
      primaryGoals: primaryGoals ?? this.primaryGoals,
      mealFocus: mealFocus ?? this.mealFocus,
      customTags: customTags ?? this.customTags,
      isComplete: isComplete ?? this.isComplete,
      wasSkipped: wasSkipped ?? this.wasSkipped,
      wasSeen: wasSeen ?? this.wasSeen,
    );
  }
}

const Object _sentinel = Object();

final personalizationProvider =
    AsyncNotifierProvider<PersonalizationNotifier, UserPersonalization>(() {
      return PersonalizationNotifier();
    });

class PersonalizationNotifier extends AsyncNotifier<UserPersonalization> {
  @override
  Future<UserPersonalization> build() async {
    final authState = ref.watch(authStateProvider);

    if (authState.isLoading) {
      return Completer<UserPersonalization>().future;
    }

    final user = authState.value;
    if (user == null) return UserPersonalization.empty();

    UserPersonalization? cachedPersonalization;
    try {
      if (Hive.isBoxOpen('settings')) {
        final box = Hive.box('settings');
        final raw = box.get('user_personalization_${user.id}');
        if (raw is Map) {
          final mapped = Map<String, dynamic>.from(raw);
          cachedPersonalization = UserPersonalization.fromMap(
            mapped,
            userId: user.id,
          );
        }
      }
    } catch (_) {}

    try {
      final doc = await FirebaseFirestore.instance
          .collection('preferences')
          .doc(user.id)
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(milliseconds: 3500));

      if (doc.exists && doc.data() != null) {
        final fresh = UserPersonalization.fromMap(doc.data(), userId: user.id);
        _saveToLocalBox(user.id, doc.data()!);
        return fresh;
      }
      if (cachedPersonalization != null) {
        return cachedPersonalization;
      }
      return UserPersonalization.empty(userId: user.id);
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'Personalization',
        operation: 'get',
        path: 'preferences/${user.id}',
        error: e,
      );
      if (cachedPersonalization != null) {
        return cachedPersonalization;
      }
      return UserPersonalization.empty(userId: user.id);
    }
  }

  Future<void> reload() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final user = ref.read(authStateProvider).value;
      if (user == null) return UserPersonalization.empty();
      try {
        final doc = await FirebaseFirestore.instance
            .collection('preferences')
            .doc(user.id)
            .get();
        if (!doc.exists) return UserPersonalization.empty(userId: user.id);
        return UserPersonalization.fromMap(doc.data(), userId: user.id);
      } catch (e) {
        FirestorePermissionLogger.logIfPermissionDenied(
          feature: 'Personalization',
          operation: 'reload',
          path: 'preferences/${user.id}',
          error: e,
        );
        rethrow;
      }
    });
  }

  void setLocal(UserPersonalization personalization) {
    state = AsyncValue.data(personalization);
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
    final user = _ref.read(authStateProvider).value;
    final uid = user?.id ?? FirebaseAuth.instance.currentUser?.uid;
    final saved = personalization.copyWith(
      isComplete: true,
      wasSkipped: false,
      wasSeen: true,
      userId: uid,
    );
    await _write(saved.toMap(complete: true, skipped: false), saved);
  }

  Future<void> skip() async {
    _dismissForCurrentUser();
    final user = _ref.read(authStateProvider).value;
    final uid = user?.id ?? FirebaseAuth.instance.currentUser?.uid;
    final skipped = UserPersonalization.empty(
      userId: uid,
    ).copyWith(isComplete: false, wasSkipped: true, wasSeen: true);
    await _write(
      UserPersonalization.empty().toMap(complete: false, skipped: true),
      skipped,
    );
  }

  Future<void> markAsSeen() async {
    _dismissForCurrentUser();
    final uid =
        _ref.read(authStateProvider).value?.id ??
        FirebaseAuth.instance.currentUser?.uid;
    final current =
        _ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty(userId: uid);
    await _write({
      'wasSeen': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, current.copyWith(wasSeen: true));
  }

  Future<void> _write(
    Map<String, dynamic> data,
    UserPersonalization localValue,
  ) async {
    final user = _ref.read(authStateProvider).value;
    final uid = user?.id ?? FirebaseAuth.instance.currentUser?.uid;
    _saveToLocalBox(uid, data);

    if (uid == null) {
      _ref.read(personalizationProvider.notifier).setLocal(localValue);
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('preferences')
          .doc(uid)
          .set(data, SetOptions(merge: true));

      _ref
          .read(personalizationProvider.notifier)
          .setLocal(localValue.copyWith(userId: uid));
    } catch (e, st) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'Personalization',
        operation: 'set',
        path: 'preferences/$uid',
        error: e,
        stackTrace: st,
      );
      _ref
          .read(personalizationProvider.notifier)
          .setLocal(localValue.copyWith(userId: uid));
      rethrow;
    }
  }

  void _dismissForCurrentUser() {
    final user = _ref.read(authStateProvider).value;
    final uid = user?.id ?? FirebaseAuth.instance.currentUser?.uid;
    _ref.read(personalizationDismissedUserProvider.notifier).state = uid;
  }
}

dynamic _sanitizeForHive(dynamic value) {
  if (value is FieldValue) return null;
  if (value is Timestamp) return value.millisecondsSinceEpoch;
  if (value is DateTime) return value.millisecondsSinceEpoch;
  if (value is Map) {
    final cleanMap = <String, dynamic>{};
    value.forEach((k, v) {
      final sanitized = _sanitizeForHive(v);
      if (sanitized != null) cleanMap[k.toString()] = sanitized;
    });
    return cleanMap;
  }
  if (value is List) {
    return value.map(_sanitizeForHive).where((e) => e != null).toList();
  }
  return value;
}

void _saveToLocalBox(String? uid, Map<String, dynamic> data) {
  if (uid == null || uid.isEmpty) return;
  try {
    if (Hive.isBoxOpen('settings')) {
      final box = Hive.box('settings');
      final serializable = _sanitizeForHive(data) as Map<String, dynamic>? ?? {};
      box.put('user_personalization_$uid', serializable);
      final isDone = data['isComplete'] == true || data['wasSkipped'] == true;
      box.put('personalization_completed_$uid', isDone);
    }
  } catch (_) {}
}
