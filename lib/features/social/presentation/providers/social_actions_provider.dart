import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class SocialActionsNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<void> toggleLike(String recipeId, bool currentlyLiked) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final batch = FirebaseFirestore.instance.batch();

    if (currentlyLiked) {
      batch.update(doc, {
        'likesCount': FieldValue.increment(-1),
        'likes.${user.id}': FieldValue.delete(),
      });
    } else {
      batch.update(doc, {
        'likesCount': FieldValue.increment(1),
        'likes.${user.id}': true,
      });
    }

    await batch.commit();
  }

  Future<void> toggleSave(String recipeId, bool currentlySaved) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final userSaveDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('saved_recipes')
        .doc(recipeId);

    final batch = FirebaseFirestore.instance.batch();

    if (currentlySaved) {
      batch.update(doc, {'saves.${user.id}': FieldValue.delete()});
      batch.delete(userSaveDoc);
    } else {
      batch.update(doc, {'saves.${user.id}': true});
      batch.set(userSaveDoc, {
        'recipeId': recipeId,
        'savedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> togglePlan(String recipeId, bool currentlyPlanned, {String? type}) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final doc = FirebaseFirestore.instance.collection('recipes').doc(recipeId);
    final planDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .collection('cooking_plans')
        .doc(recipeId);

    final batch = FirebaseFirestore.instance.batch();

    if (currentlyPlanned && type == null) {
      batch.update(doc, {'plans.${user.id}': FieldValue.delete()});
      batch.delete(planDoc);
    } else {
      batch.update(doc, {'plans.${user.id}': true});
      batch.set(planDoc, {
        'recipeId': recipeId,
        'plannedAt': FieldValue.serverTimestamp(),
        'type': type ?? 'planned', // 'cooking', 'active', 'asap', 'planned'
      });
    }

    await batch.commit();
  }
}

final socialActionsProvider = NotifierProvider<SocialActionsNotifier, void>(() {
  return SocialActionsNotifier();
});
