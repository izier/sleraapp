import 'package:slera/core/config/cloud_functions_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds Cloud Function endpoints from the configured base URL', () {
    expect(
      CloudFunctionsConfig.endpoint('spendaicredit'),
      'https://us-central1-slera-351fc.cloudfunctions.net/spendaicredit',
    );
  });

  test('normalizes leading slashes in function names', () {
    expect(
      CloudFunctionsConfig.endpoint('/resolveusername'),
      'https://us-central1-slera-351fc.cloudfunctions.net/resolveusername',
    );
  });
}
