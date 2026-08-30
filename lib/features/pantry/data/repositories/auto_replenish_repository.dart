import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/auto_replenish_rule.dart';
import '../models/auto_replenish_rule_model.dart';

abstract class AutoReplenishRepository {
  Stream<List<AutoReplenishRule>> streamRules(String householdId);
  Future<void> saveRule(AutoReplenishRule rule);
  Future<void> deleteRule(String householdId, String ruleId);
  Future<void> updateLastTriggered(String householdId, String ruleId, DateTime triggeredAt);
}

class AutoReplenishRepositoryImpl implements AutoReplenishRepository {
  AutoReplenishRepositoryImpl(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _rulesRef(String householdId) {
    return _firestore
        .collection('households')
        .doc(householdId)
        .collection('auto_replenish_rules');
  }

  @override
  Stream<List<AutoReplenishRule>> streamRules(String householdId) {
    if (householdId.isEmpty) {
      return Stream.value([]);
    }
    return _rulesRef(householdId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return AutoReplenishRuleModel.fromMap(doc.id, doc.data());
          }).toList();
        });
  }

  @override
  Future<void> saveRule(AutoReplenishRule rule) async {
    final model = AutoReplenishRuleModel.fromEntity(rule);
    final ref = _rulesRef(rule.householdId);
    if (rule.id.isEmpty) {
      final doc = ref.doc();
      await doc.set(AutoReplenishRuleModel.fromEntity(rule.copyWith(id: doc.id)).toMap());
    } else {
      await ref.doc(rule.id).set(model.toMap(), SetOptions(merge: true));
    }
  }

  @override
  Future<void> deleteRule(String householdId, String ruleId) async {
    await _rulesRef(householdId).doc(ruleId).delete();
  }

  @override
  Future<void> updateLastTriggered(
    String householdId,
    String ruleId,
    DateTime triggeredAt,
  ) async {
    await _rulesRef(householdId).doc(ruleId).update({
      'lastTriggeredAt': triggeredAt.toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }
}
