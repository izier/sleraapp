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

    final region = data['region']?.toString() ?? '';
    final rawUnits = _normalizedUnitSystem(
      data['unitSystem']?.toString() ?? '',
    );
    final rawCurrency = data['currency']?.toString().trim() ?? '';
    final resolvedUnits =
        rawUnits.isNotEmpty ? rawUnits : inferUnitsForRegion(region);
    final resolvedCurrency =
        rawCurrency.isNotEmpty ? rawCurrency : inferCurrencyForRegion(region);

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
      unitSystem: resolvedUnits,
      quantityDisplayStyle: QuantityDisplayStyle.fromName(
        data['quantityDisplayStyle']?.toString(),
      ),
      currency: resolvedCurrency,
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

  static String inferUnitsForRegion(String region) {
    final normalized = region.trim();
    if (normalized.isEmpty) return '';
    if (normalized == 'USA' ||
        normalized == 'Liberia' ||
        normalized == 'Myanmar') {
      return 'Imperial';
    }
    return 'Metric';
  }

  static String inferRegionFromCurrency(String currency) {
    switch (currency.trim().toUpperCase()) {
      case 'IDR':
        return 'Indonesia';
      case 'USD':
        return 'USA';
      case 'CAD':
        return 'Canada';
      case 'GBP':
        return 'UK';
      case 'EUR':
        return 'Europe';
      case 'AUD':
        return 'Australia';
      case 'JPY':
        return 'Japan';
      case 'KRW':
        return 'Korea';
      case 'MXN':
        return 'Mexico';
      case 'INR':
        return 'India';
      default:
        return '';
    }
  }

  static String inferRegionFromLocaleTag(String? localeTag) {
    final normalized = (localeTag ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return '';
    if (normalized.startsWith('id') || normalized.contains('_id') || normalized.contains('-id')) {
      return 'Indonesia';
    }
    if (normalized.contains('_gb') || normalized.contains('-gb')) return 'UK';
    if (normalized.contains('_au') || normalized.contains('-au')) return 'Australia';
    if (normalized.contains('_ca') || normalized.contains('-ca')) return 'Canada';
    if (normalized.startsWith('ja') || normalized.contains('_jp') || normalized.contains('-jp')) {
      return 'Japan';
    }
    if (normalized.startsWith('ko') || normalized.contains('_kr') || normalized.contains('-kr')) {
      return 'Korea';
    }
    if (normalized.contains('_mx') || normalized.contains('-mx')) return 'Mexico';
    if (normalized.contains('_in') || normalized.contains('-in')) return 'India';
    if (normalized.contains('_us') || normalized.contains('-us')) return 'USA';
    return '';
  }

  /// Resolves a consistent region string when legacy or skipped profiles omit [region].
  String get effectiveRegion {
    final r = region.trim();
    if (r.isNotEmpty) return r;
    final fromCurrency = inferRegionFromCurrency(currency);
    if (fromCurrency.isNotEmpty) return fromCurrency;
    return 'Indonesia';
  }

  /// Resolves a consistent currency string matching [effectiveRegion].
  String get effectiveCurrency {
    final c = currency.trim();
    if (c.isNotEmpty) return c.toUpperCase();
    final fromRegion = inferCurrencyForRegion(effectiveRegion);
    return fromRegion.isNotEmpty ? fromRegion : 'IDR';
  }

  /// Resolves a consistent unit system matching [effectiveRegion].
  String get effectiveUnitSystem {
    final u = unitSystem.trim();
    if (u.isNotEmpty) return u;
    final fromRegion = inferUnitsForRegion(effectiveRegion);
    return fromRegion.isNotEmpty ? fromRegion : 'Metric';
  }

  static String inferCurrencyForRegion(String region) {
    final normalized = region.trim().toLowerCase();
    if (normalized.isEmpty) return '';
    if (normalized.contains('indonesia') || normalized == 'id') return 'IDR';
    if (normalized == 'usa' ||
        normalized == 'us' ||
        normalized.contains('united states')) {
      return 'USD';
    }
    if (normalized == 'canada' || normalized == 'ca') return 'CAD';
    if (normalized == 'uk' ||
        normalized == 'gb' ||
        normalized.contains('united kingdom')) {
      return 'GBP';
    }
    if (normalized.contains('europe') || normalized == 'eu') return 'EUR';
    if (normalized.contains('australia') || normalized == 'au') return 'AUD';
    if (normalized.contains('japan') || normalized == 'jp') return 'JPY';
    if (normalized.contains('korea') || normalized == 'kr') return 'KRW';
    if (normalized.contains('mexico') || normalized == 'mx') return 'MXN';
    if (normalized.contains('india') || normalized == 'in') return 'INR';
    return 'USD';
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

  static final Map<String, List<String>> _staplesCache = {};
  static final Map<String, NumberFormat> _currencyFormatCache = {};

  /// Returns a list of computed staple ingredients based on region and cuisines.
  List<String> get computedStaples {
    final cacheKey = '$region|${cuisinePreferences.join(',')}';
    final cached = _staplesCache[cacheKey];
    if (cached != null) return cached;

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
    final result = List<String>.unmodifiable(list);
    if (_staplesCache.length > 64) _staplesCache.clear();
    _staplesCache[cacheKey] = result;
    return result;
  }

  bool get needsOnboarding => !isComplete && !wasSkipped && !wasSeen;

  NumberFormat get currencyFormat {
    final cacheKey = '$currency|$region';
    final cached = _currencyFormatCache[cacheKey];
    if (cached != null) return cached;

    final code = currency.trim().toUpperCase();
    final symbol = switch (code) {
      'IDR' => 'Rp',
      'USD' => '\$',
      'GBP' => '£',
      'EUR' => '€',
      'JPY' => '¥',
      'KRW' => '₩',
      'INR' => '₹',
      'AUD' => 'A\$',
      'CAD' => 'C\$',
      'MXN' => 'MX\$',
      '' => '\$',
      _ => '$code ',
    };
    final zeroDecimal = code == 'IDR' || code == 'JPY' || code == 'KRW';
    final fmt = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: zeroDecimal ? 0 : 2,
      locale: code == 'IDR' || (code.isEmpty && region == 'Indonesia')
          ? 'id_ID'
          : 'en_US',
    );
    if (_currencyFormatCache.length > 32) _currencyFormatCache.clear();
    _currencyFormatCache[cacheKey] = fmt;
    return fmt;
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
    final trimmedUnits = unitSystem.trim();
    final normalizedUnits = _normalizedUnitSystem(trimmedUnits);
    final effectiveUnits = trimmedUnits.isEmpty
        ? inferUnitsForRegion(region)
        : normalizedUnits;
    final trimmedCurrency = currency.trim();
    final effectiveCurrency = trimmedCurrency.isNotEmpty
        ? trimmedCurrency
        : inferCurrencyForRegion(region);

    return {
      'region': _capText(region, 80),
      'city': _capOptionalText(city, 80),
      'district': _capOptionalText(district, 80),
      'subdistrict': _capOptionalText(subdistrict, 80),
      'preferredVenueId': _capOptionalText(preferredVenueId, 120),
      'latitude': latitude != null && latitude! >= -90 && latitude! <= 90
          ? latitude
          : null,
      'longitude': longitude != null && longitude! >= -180 && longitude! <= 180
          ? longitude
          : null,
      'address': _capOptionalText(address, 300),
      'unitSystem': effectiveUnits,
      'quantityDisplayStyle': quantityDisplayStyle.name,
      'currency': _capText(effectiveCurrency, 10),
      'householdSize': householdSize.clamp(1, 30),
      'householdAudience': _capList(householdAudience, 20),
      'appliances': _capList(appliances, 40),
      'shoppingHabits': _capList(shoppingHabits, 30),
      'preferredStores': _capList(preferredStores, 40),
      'dietaryPreferences': _capList(dietaryPreferences, 40),
      'foodProhibitions': _capList(foodProhibitions, 40),
      'allergies': _capList(allergies, 60),
      'cuisinePreferences': _capList(cuisinePreferences, 60),
      'primaryGoals': _capList(primaryGoals, 40),
      'mealFocus': _capList(mealFocus, 40),
      'customTags': _capList(customTags, 80),
      'isComplete': complete,
      'wasSkipped': skipped,
      'wasSeen': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static String _capText(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  static String? _capOptionalText(String? value, int maxLength) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  static String _normalizedUnitSystem(String value) {
    return switch (value.trim()) {
      'Metric' => 'Metric',
      'Imperial' => 'Imperial',
      _ => '',
    };
  }

  static List<String> _capList(List<String> items, int maxItems) {
    if (items.length <= maxItems) return items;
    return items.take(maxItems).toList(growable: false);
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
    final authSelection = ref.watch(
      authStateProvider.select(
        (state) => (isLoading: state.isLoading, uid: state.value?.id),
      ),
    );

    if (authSelection.isLoading) {
      return Completer<UserPersonalization>().future;
    }

    final uid = authSelection.uid;
    if (uid == null) return UserPersonalization.empty();

    UserPersonalization? cachedPersonalization;
    try {
      if (Hive.isBoxOpen('settings')) {
        cachedPersonalization = readCachedPersonalizationFromBox(
          Hive.box('settings'),
          uid,
        );
      }
    } catch (_) {}

    final docRef = FirebaseFirestore.instance
        .collection('preferences')
        .doc(uid);

    try {
      final doc = await docRef
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 6));

      if (doc.exists && doc.data() != null) {
        final fresh = UserPersonalization.fromMap(doc.data(), userId: uid);
        _saveToLocalBox(uid, doc.data()!);
        return fresh;
      }
      if (cachedPersonalization != null) {
        return cachedPersonalization;
      }
      return UserPersonalization.empty(userId: uid);
    } catch (e) {
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: 'Personalization',
        operation: 'get',
        path: 'preferences/$uid',
        error: e,
      );
      if (cachedPersonalization != null) {
        return cachedPersonalization;
      }
      try {
        final cachedDoc = await docRef.get(
          const GetOptions(source: Source.cache),
        );
        if (cachedDoc.exists && cachedDoc.data() != null) {
          final fresh = UserPersonalization.fromMap(
            cachedDoc.data(),
            userId: uid,
          );
          _saveToLocalBox(uid, cachedDoc.data()!);
          return fresh;
        }
      } catch (_) {}
      // Do not masquerade a failed fetch as a brand-new user needing onboarding.
      rethrow;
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
    final current =
        _ref.read(personalizationProvider).asData?.value ??
        UserPersonalization.empty(userId: uid);
    final skipped = current.copyWith(
      userId: uid,
      isComplete: current.isComplete,
      wasSkipped: true,
      wasSeen: true,
    );
    await _write(
      skipped.toMap(complete: current.isComplete, skipped: true),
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
    final seen = current.copyWith(userId: uid, wasSeen: true);
    await _write(
      seen.toMap(complete: current.isComplete, skipped: current.wasSkipped),
      seen,
    );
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

    final docRef = FirebaseFirestore.instance
        .collection('preferences')
        .doc(uid);

    try {
      try {
        await docRef.set(data, SetOptions(merge: true));
      } on FirebaseException catch (e) {
        // Legacy docs with extra unknown keys fail `keys().hasOnly(...)` on merge;
        // a full sanitized set replaces stale keys cleanly.
        if (e.code == 'permission-denied') {
          await docRef.set(data);
        } else {
          rethrow;
        }
      }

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

bool isPersonalizationMapDone(Map<dynamic, dynamic>? data) {
  if (data == null) return false;
  return data['isComplete'] == true ||
      data['wasSkipped'] == true ||
      data['wasSeen'] == true;
}

UserPersonalization? readCachedPersonalizationFromBox(
  Box<dynamic> box,
  String uid,
) {
  if (uid.isEmpty) return null;
  final locallyCompleted = box.get('personalization_completed_$uid') == true;
  final raw = box.get('user_personalization_$uid');
  if (raw is Map) {
    final mapped = Map<String, dynamic>.from(raw);
    final parsed = UserPersonalization.fromMap(mapped, userId: uid);
    if (locallyCompleted && parsed.needsOnboarding) {
      return parsed.copyWith(wasSeen: true);
    }
    return parsed;
  }
  if (locallyCompleted) {
    return UserPersonalization.empty(userId: uid).copyWith(wasSeen: true);
  }
  return null;
}

Map<String, dynamic> mergeAndSavePersonalizationToBox(
  Box<dynamic> box,
  String uid,
  Map<String, dynamic> data,
) {
  final existingRaw = box.get('user_personalization_$uid');
  final merged = <String, dynamic>{
    if (existingRaw is Map) ...Map<String, dynamic>.from(existingRaw),
  };
  final serializable = _sanitizeForHive(data) as Map<String, dynamic>? ?? {};
  merged.addAll(serializable);

  box.put('user_personalization_$uid', merged);
  final wasDoneBefore = box.get('personalization_completed_$uid') == true;
  final isDone = wasDoneBefore || isPersonalizationMapDone(merged);
  box.put('personalization_completed_$uid', isDone);
  return merged;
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
      mergeAndSavePersonalizationToBox(Hive.box('settings'), uid, data);
    }
  } catch (_) {}
}
