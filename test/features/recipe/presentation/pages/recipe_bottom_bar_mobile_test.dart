import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/shared/widgets/layout/adaptive_content_width.dart';
import 'package:slera/shared/widgets/layout/slera_bottom_action_bar.dart';

void main() {
  testWidgets(
    'SleraBottomActionBar and shrink-wrapped AdaptiveContentWidth stay compact at 390x844',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
          home: const Scaffold(
            key: Key('test_scaffold'),
            body: Center(
              key: Key('recipe_body_area'),
              child: Text('Gulai Ayam Jengkol'),
            ),
            bottomNavigationBar: SleraBottomActionBar(
              maxWidth: 640,
              child: AdaptiveContentWidth(
                shrinkWrapHeight: true,
                maxWidth: 640,
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      Icon(Icons.shopping_cart_outlined),
                      SizedBox(width: 8),
                      Expanded(child: Text('Start Cooking')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final barRect = tester.getRect(find.byType(SleraBottomActionBar));
      final bodyRect = tester.getRect(find.byKey(const Key('recipe_body_area')));
      expect(barRect.height, lessThan(140.0));
      expect(barRect.bottom, closeTo(844.0, 1.0));
      expect(bodyRect.height, greaterThan(650.0));
      expect(find.text('Gulai Ayam Jengkol'), findsOneWidget);
    },
  );
}
