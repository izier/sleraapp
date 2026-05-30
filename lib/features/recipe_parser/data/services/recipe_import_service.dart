import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/recipe_import_job.dart';
import '../../../recipe/data/models/recipe_model.dart';

final recipeImportServiceProvider = Provider((ref) => RecipeImportService());

class RecipeImportService {
  final _db = FirebaseFirestore.instance;

  Stream<RecipeImportJob?> watchLatestJob(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return _mapFromFirestore(snapshot.docs.first);
        });
  }

  Future<String> createJob({
    required String userId,
    required String input,
    String? sourceUrl,
  }) async {
    final doc = _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .doc();

    await doc.set({
      'id': doc.id,
      'userId': userId,
      'input': input,
      'sourceUrl': sourceUrl,
      'status': RecipeImportStatus.checkingDuplicate.name,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  Future<void> updateJobStatus(
    String userId,
    String jobId,
    RecipeImportStatus status, {
    String? error,
    RecipeModel? parsedRecipe,
    bool? reusedExistingRecipe,
  }) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .doc(jobId)
        .update({
          'status': status.name,
          'error': error,
          if (parsedRecipe != null)
            'parsedRecipe': parsedRecipe.toMap(includeSearchIndex: false),
          'reusedExistingRecipe': reusedExistingRecipe,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> deleteJob(String userId, String jobId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('recipe_imports')
        .doc(jobId)
        .delete();
  }

  RecipeImportJob _mapFromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return RecipeImportJob(
      id: data['id'] ?? doc.id,
      userId: data['userId'] ?? '',
      input: data['input'] ?? '',
      sourceUrl: data['sourceUrl'],
      status: RecipeImportStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => RecipeImportStatus.idle,
      ),
      parsedRecipe: data['parsedRecipe'] != null
          ? RecipeModel.fromMap(
              '',
              data['parsedRecipe'] as Map<String, dynamic>,
            )
          : null,
      error: data['error'],
      reusedExistingRecipe: data['reusedExistingRecipe'] ?? false,
      createdAt: _dateTimeFromMap(data['createdAt']),
      updatedAt: _dateTimeFromMap(data['updatedAt']),
    );
  }

  DateTime _dateTimeFromMap(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }
}
