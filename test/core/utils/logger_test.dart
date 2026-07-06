import 'package:slera/core/utils/logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('redact hides common personal and credential values', () {
    final redacted = Logger.redact(
      'chef@example.com https://slera.app/import?token=abc123&recipe=42 '
      'Bearer secret-token apiKey: live-key password=hunter2',
    );

    expect(redacted, isNot(contains('chef@example.com')));
    expect(redacted, isNot(contains('abc123')));
    expect(redacted, isNot(contains('secret-token')));
    expect(redacted, isNot(contains('live-key')));
    expect(redacted, isNot(contains('hunter2')));
    expect(redacted, contains('<email>'));
    expect(redacted, contains('token=<redacted>'));
    expect(redacted, contains('Bearer <redacted>'));
  });
}
