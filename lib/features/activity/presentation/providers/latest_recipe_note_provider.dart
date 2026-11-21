import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_provider.dart';

final latestRecipeNoteProvider = FutureProvider.family<String?, String>((
  ref,
  recipeId,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || recipeId.trim().isEmpty) return null;

  final snapshot = await FirebaseFirestore.instance
      .collection('recipe_ratings')
      .where('recipeId', isEqualTo: recipeId)
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .limit(1)
      .get();

  return latestRecipeNoteFromRatingDocs(snapshot.docs.map((doc) => doc.data()));
});

String? latestRecipeNoteFromRatingDocs(
  Iterable<Map<String, dynamic>> documents,
) {
  for (final data in documents) {
    final notes = data['notes']?.toString().trim();
    if (notes != null && notes.isNotEmpty) return notes;
  }
  return null;
}
