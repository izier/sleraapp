import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firestore/resilient_firestore_stream.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/entities/receipt_intake_item.dart';
import 'pantry_providers.dart';

final receiptInboxProvider = StreamProvider<List<ReceiptIntakeBatch>>((ref) {
  final auth = ref.watch(authStateProvider);
  if (auth.isLoading) {
    return const Stream.empty();
  }
  final uid = verifiedAuthenticatedUid(ref);
  final user = auth.value;
  if (uid == null || user == null) {
    return Stream.value(const <ReceiptIntakeBatch>[]);
  }
  return resilientFirestoreStream(
    ref.watch(pantryHouseholdIdProvider(user).future).asStream().asyncExpand((
      householdId,
    ) {
      return FirebaseFirestore.instance
          .collection('households')
          .doc(householdId)
          .collection('receipt_inbox')
          .where('status', isEqualTo: 'pending_review')
          .snapshots()
          .map((snapshot) {
            return snapshot.docs
                .map((doc) => ReceiptIntakeBatch.fromJson(doc.data()))
                .toList();
          });
    }),
    fallback: const <ReceiptIntakeBatch>[],
    contextLabel: 'receipt_inbox($uid)',
  );
});

class ReceiptInboxController {
  const ReceiptInboxController(this._ref);

  final Ref _ref;

  Future<void> dismissBatch({
    required String householdId,
    required String batchId,
  }) async {
    await FirebaseFirestore.instance
        .collection('households')
        .doc(householdId)
        .collection('receipt_inbox')
        .doc(batchId)
        .update({'status': 'dismissed', 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> applyBatchToShopping(ReceiptIntakeBatch batch) async {
    final shoppingController = _ref.read(shoppingListControllerProvider);

    for (final item in batch.items) {
      await shoppingController.addItem(
        name: item.name,
        quantity: '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity} ${item.unit}',
        category: item.category,
        price: item.price > 0 ? item.price : null,
        currency: batch.currency,
        storeName: batch.storeName,
      );
    }

    // Mark as processed
    await FirebaseFirestore.instance
        .collection('households')
        .doc(batch.householdId)
        .collection('receipt_inbox')
        .doc(batch.id)
        .update({'status': 'processed', 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<String> generatePairingCode({
    required String householdId,
    required String userId,
  }) async {
    final rand = Random();
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final randomPart = List.generate(4, (_) => chars[rand.nextInt(chars.length)]).join();
    final code = 'SLR-$randomPart';

    await FirebaseFirestore.instance
        .collection('messaging_link_codes')
        .doc(code)
        .set({
          'code': code,
          'householdId': householdId,
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
          'expiresAt': DateTime.now().add(const Duration(days: 7)).toIso8601String(),
        });

    return code;
  }
}

final receiptInboxControllerProvider = Provider<ReceiptInboxController>((ref) {
  return ReceiptInboxController(ref);
});
