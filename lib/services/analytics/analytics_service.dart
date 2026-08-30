import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AnalyticsService {
  AnalyticsService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<void> logEvent(String name, {Map<String, dynamic>? params}) async {
    final eventData = {
      'eventName': name,
      'params': params ?? const <String, dynamic>{},
      'timestamp': FieldValue.serverTimestamp(),
      'deviceTime': DateTime.now().toIso8601String(),
    };

    developer.log('Analytics Event [$name]: ${params ?? {}}', name: 'SleraAnalytics');

    final uid = _auth.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      try {
        await _firestore
            .collection('user_metrics')
            .doc(uid)
            .collection('events')
            .add(eventData);
      } catch (e) {
        developer.log('Failed to persist analytics event to Firestore: $e', name: 'SleraAnalytics');
      }
    }
  }
}

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService();
});
