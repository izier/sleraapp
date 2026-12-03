import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/utils/logger.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';

const String kOfflineRecipeBoxName = 'saved_recipes_offline_cache';
const int kFreeTierOfflineRecipeLimit = 5;

final offlineRecipeCacheServiceProvider = Provider((ref) {
  return OfflineRecipeCacheService(
    ref,
    () => ref.read(currentUserIdProvider),
  );
});

class OfflineRecipeCacheService {
  OfflineRecipeCacheService([this._ref, String? Function()? currentUserId])
    : _currentUserId = currentUserId;

  final Ref? _ref;
  final String? Function()? _currentUserId;
  Box? _box;

  Future<Box> _getBox() async {
    if (_box != null && _box!.isOpen) return _box!;
    if (Hive.isBoxOpen(kOfflineRecipeBoxName)) {
      _box = Hive.box(kOfflineRecipeBoxName);
      return _box!;
    }
    _box = await Hive.openBox(kOfflineRecipeBoxName);
    return _box!;
  }

  Future<void> cacheRecipe(Recipe recipe) async {
    try {
      final ref = _ref;
      final box = await _getBox();
      if (ref != null) {
        final status = ref.read(
          featureAccessStatusProvider(AppFeature.offlineRecipeCache),
        );
        if (status.isGloballyDisabled) {
          return;
        }
        if (status.isTierLocked &&
            !box.containsKey(recipe.id) &&
            box.length >= kFreeTierOfflineRecipeLimit) {
          dynamic oldestKey;
          int? oldestTimestamp;
          for (final key in box.keys) {
            final entry = box.get(key);
            final cachedAt = entry is Map && entry['cachedAt'] is int
                ? entry['cachedAt'] as int
                : 0;
            if (oldestTimestamp == null || cachedAt < oldestTimestamp) {
              oldestTimestamp = cachedAt;
              oldestKey = key;
            }
          }
          if (oldestKey != null) {
            await box.delete(oldestKey);
          }
        }
      }
      final model = recipe is RecipeModel ? recipe : RecipeModel.fromRecipe(recipe);
      final sanitizedData = _sanitizeForHive(model.toMap());
      final ownerUid = _currentUserId?.call()?.trim();
      await box.put(recipe.id, {
        'cachedAt': DateTime.now().millisecondsSinceEpoch,
        if (ownerUid != null && ownerUid.isNotEmpty) 'ownerUid': ownerUid,
        'data': sanitizedData,
      });
      Logger.log('OFFLINE_CACHE: Cached recipe ${recipe.id} - ${recipe.title}');
    } catch (e, st) {
      Logger.error('OFFLINE_CACHE: Failed to cache recipe ${recipe.id}', e, st);
    }
  }

  static Map<String, dynamic> _sanitizeForHive(Map<String, dynamic> map) {
    final sanitized = <String, dynamic>{};
    for (final entry in map.entries) {
      sanitized[entry.key] = _sanitizeValue(entry.value);
    }
    return sanitized;
  }

  static dynamic _sanitizeValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate().toIso8601String();
    }
    if (value is DateTime) {
      return value.toIso8601String();
    }
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), _sanitizeValue(v)));
    }
    if (value is List) {
      return value.map(_sanitizeValue).toList();
    }
    return value;
  }

  bool _isVisibleToCurrentUser(Map entry) {
    final activeUid = _currentUserId?.call()?.trim();
    if (activeUid == null || activeUid.isEmpty) return true;
    final entryOwner = entry['ownerUid']?.toString().trim();
    if (entryOwner == null || entryOwner.isEmpty) return false;
    return entryOwner == activeUid;
  }

  Future<Recipe?> getCachedRecipe(String recipeId) async {
    try {
      final box = await _getBox();
      final entry = box.get(recipeId);
      if (entry is! Map) return null;
      if (!_isVisibleToCurrentUser(entry)) return null;
      final data = entry['data'];
      if (data is! Map) return null;
      return RecipeModel.fromMap(recipeId, Map<String, dynamic>.from(data));
    } catch (e, st) {
      Logger.error('OFFLINE_CACHE: Failed to read cached recipe $recipeId', e, st);
      return null;
    }
  }

  Future<List<Recipe>> getAllCachedRecipes() async {
    try {
      final box = await _getBox();
      final recipes = <Recipe>[];
      for (final key in box.keys) {
        final entry = box.get(key);
        if (entry is Map &&
            _isVisibleToCurrentUser(entry) &&
            entry['data'] is Map) {
          final recipe = RecipeModel.fromMap(
            key.toString(),
            Map<String, dynamic>.from(entry['data'] as Map),
          );
          recipes.add(recipe);
        }
      }
      return recipes;
    } catch (e, st) {
      Logger.error('OFFLINE_CACHE: Failed to list cached recipes', e, st);
      return [];
    }
  }

  Future<void> removeCachedRecipe(String recipeId) async {
    try {
      final box = await _getBox();
      await box.delete(recipeId);
      Logger.log('OFFLINE_CACHE: Removed cached recipe $recipeId');
    } catch (e, st) {
      Logger.error('OFFLINE_CACHE: Failed to remove cached recipe $recipeId', e, st);
    }
  }

  Future<bool> isCached(String recipeId) async {
    try {
      final box = await _getBox();
      return box.containsKey(recipeId);
    } catch (_) {
      return false;
    }
  }

  Future<void> clearCache() async {
    try {
      final box = await _getBox();
      await box.clear();
      Logger.log('OFFLINE_CACHE: Cleared offline recipe box');
    } catch (e, st) {
      Logger.error('OFFLINE_CACHE: Failed to clear offline recipe box', e, st);
    }
  }
}
