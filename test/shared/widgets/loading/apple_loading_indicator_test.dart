import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/shared/widgets/loading/loading_widgets.dart';

Widget _wrapWithApp(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  group('Unified loading widgets', () {
    testWidgets('AppleLoadingIndicator size constructors render canonical boxes', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const Column(
            children: [
              AppleLoadingIndicator.small(key: Key('small-spinner')),
              AppleLoadingIndicator.medium(key: Key('medium-spinner')),
              AppleLoadingIndicator.large(key: Key('large-spinner')),
            ],
          ),
        ),
      );

      expect(
        tester.getSize(find.byKey(const Key('small-spinner'))),
        const Size(16, 16),
      );
      expect(
        tester.getSize(find.byKey(const Key('medium-spinner'))),
        const Size(24, 24),
      );
      expect(
        tester.getSize(find.byKey(const Key('large-spinner'))),
        const Size(32, 32),
      );
      expect(find.byType(CupertinoActivityIndicator), findsNWidgets(3));
    });

    testWidgets('AppleLoadingView renders optional message and sliver mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const CustomScrollView(
            slivers: [
              AppleLoadingView(
                message: 'Loading recipes...',
                useSliver: true,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Loading recipes...'), findsOneWidget);
      expect(find.byType(AppleLoadingIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AppleLinearProgressIndicator and AppleLoadingOverlay render', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const Stack(
            children: [
              AppleLinearProgressIndicator(value: 0.6, height: 6),
              Positioned.fill(
                child: AppleLoadingOverlay(message: 'Signing in...'),
              ),
            ],
          ),
        ),
      );

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, 0.6);
      expect(bar.minHeight, 6);
      expect(find.text('Signing in...'), findsOneWidget);
    });
  });
}
