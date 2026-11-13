import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/tokens/app_radius.dart';

void main() {
  test('SleraShapes generates squircle card and sheet shapes', () {
    final cardShape = SleraShapes.card(radius: 20);
    expect(cardShape, isA<RoundedSuperellipseBorder>());

    final sheetShape = SleraShapes.sheet(radius: 28);
    expect(sheetShape, isA<RoundedSuperellipseBorder>());

    final pillShape = SleraShapes.pill();
    expect(pillShape, isA<StadiumBorder>());
  });
}
