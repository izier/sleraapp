import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/core/firestore/resilient_firestore_stream.dart';

void main() {
  group('resilientFirestoreStream', () {
    test('forwards all values from a healthy stream', () async {
      final stream = resilientFirestoreStream<List<String>>(
        Stream.fromIterable([
          ['a'],
          ['a', 'b'],
        ]),
        fallback: const <String>[],
        contextLabel: 'test:healthy',
      );

      expect(
        stream,
        emitsInOrder([
          ['a'],
          ['a', 'b'],
          emitsDone,
        ]),
      );
    });

    test('emits fallback and closes cleanly on FirebaseException permission-denied', () async {
      final source = Stream<List<String>>.error(
        FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Missing or insufficient permissions.',
        ),
      );

      final stream = resilientFirestoreStream<List<String>>(
        source,
        fallback: const <String>['fallback'],
        contextLabel: 'test:permission_denied',
      );

      expect(
        stream,
        emitsInOrder([
          ['fallback'],
          emitsDone,
        ]),
      );
    });
  });
}

