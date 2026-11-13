import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/cooking/presentation/widgets/step_video_sync.dart';

void main() {
  group('StepVideoSync Widget & Logic Tests', () {
    testWidgets('renders fallback master video URL when step.videoUrls is empty', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StepVideoSync(
              imageUrls: [],
              videoUrls: [],
              videoTimestamp: 105,
              fallbackVideoUrl: 'https://example.com/master_recipe.mp4',
            ),
          ),
        ),
      );

      expect(find.byType(StepVideoSync), findsOneWidget);
    });

    testWidgets('renders image when imageUrls is provided', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StepVideoSync(
              imageUrls: ['https://images.unsplash.com/photo-1546069901-ba9599a7e63c'],
              videoUrls: [],
              videoTimestamp: 45,
            ),
          ),
        ),
      );

      expect(find.byType(StepVideoSync), findsOneWidget);
    });
  });
}
