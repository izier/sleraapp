import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app_en.arb and app_id.arb have identical localization key parity', () {
    final enRaw = File('lib/l10n/app_en.arb').readAsStringSync();
    final idRaw = File('lib/l10n/app_id.arb').readAsStringSync();

    final enMap = jsonDecode(enRaw) as Map<String, dynamic>;
    final idMap = jsonDecode(idRaw) as Map<String, dynamic>;

    final enKeys = enMap.keys
        .where((k) => !k.startsWith('@'))
        .toSet();
    final idKeys = idMap.keys
        .where((k) => !k.startsWith('@'))
        .toSet();

    final missingInId = enKeys.difference(idKeys);
    final missingInEn = idKeys.difference(enKeys);

    expect(
      missingInId,
      isEmpty,
      reason: 'Keys present in app_en.arb but missing in app_id.arb: $missingInId',
    );
    expect(
      missingInEn,
      isEmpty,
      reason: 'Keys present in app_id.arb but missing in app_en.arb: $missingInEn',
    );
  });
}
