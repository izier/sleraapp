import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/presentation/widgets/nutriscore_badge.dart';

void main() {
  group('NutriScoreBadge Widget', () {
    testWidgets('renders Nutri-Score grade correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NutriScoreBadge(grade: 'a'),
          ),
        ),
      );

      expect(find.text('A'), findsOneWidget);
      expect(find.text('NUTRI-SCORE'), findsOneWidget);
    });

    testWidgets('renders NovaGroupBadge correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: NovaGroupBadge(group: 4),
          ),
        ),
      );

      expect(find.text('NOVA 4 • Ultra-Processed'), findsOneWidget);
    });
  });
}
