import 'dart:isolate';

import 'package:slera/core/performance/isolate_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('returns a result from worker isolate', () async {
    final result = await IsolateRunner.run<int, int>(_double, 21);

    expect(result, 42);
  });

  test('propagates worker failures as remote errors', () async {
    await expectLater(
      IsolateRunner.run<int, int>(_fail, 1),
      throwsA(
        isA<RemoteError>().having(
          (error) => error.toString(),
          'message',
          contains('worker boom'),
        ),
      ),
    );
  });
}

Future<int> _double(int value) async => value * 2;

Future<int> _fail(int value) async {
  throw StateError('worker boom $value');
}
