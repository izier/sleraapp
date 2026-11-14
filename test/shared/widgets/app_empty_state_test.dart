import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';

Widget _buildTestApp(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    home: Scaffold(body: child),
  );
}

void main() {
  group('AppEmptyState', () {
    testWidgets(
      'renders initial discovery state with icon, title, message and action',
      (tester) async {
        bool actionTriggered = false;

        await tester.pumpWidget(
          _buildTestApp(
            AppEmptyState.initial(
              icon: CupertinoIcons.sparkles,
              title: 'Discover Recipes',
              message: 'Search by ingredient or dish name.',
              action: SleraButton.filled(
                onPressed: () => actionTriggered = true,
                label: 'Explore Now',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Discover Recipes'), findsOneWidget);
        expect(find.text('Search by ingredient or dish name.'), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.sparkles), findsOneWidget);
        expect(find.text('Explore Now'), findsOneWidget);

        await tester.tap(find.text('Explore Now'));
        await tester.pumpAndSettle();
        expect(actionTriggered, isTrue);
      },
    );

    testWidgets(
      'renders searchEmpty state with query interpolation and onClear button',
      (tester) async {
        bool clearTriggered = false;

        await tester.pumpWidget(
          _buildTestApp(
            AppEmptyState.searchEmpty(
              query: 'Dragonfruit',
              onClear: () => clearTriggered = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No results found for "Dragonfruit"'), findsOneWidget);
        expect(
          find.text('Check spelling or try searching with simpler keywords.'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.iconPair == AppIcons.docSearch,
          ),
          findsOneWidget,
        );
        expect(find.text('Clear search'), findsOneWidget);

        await tester.tap(find.text('Clear search'));
        await tester.pumpAndSettle();
        expect(clearTriggered, isTrue);
      },
    );

    testWidgets('renders searchEmpty in Indonesian correctly', (tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const AppEmptyState.searchEmpty(query: 'Rendang'),
          locale: const Locale('id'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Tidak ada hasil ditemukan untuk "Rendang"'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Periksa ejaan atau coba gunakan kata kunci yang lebih umum.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders collection empty state', (tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const AppEmptyState.empty(
            icon: CupertinoIcons.archivebox,
            title: 'Pantry is empty',
            message: 'Log your staples.',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pantry is empty'), findsOneWidget);
      expect(find.text('Log your staples.'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.archivebox), findsOneWidget);
    });

    testWidgets(
      'renders with useSliver: true inside a CustomScrollView without layout errors',
      (tester) async {
        await tester.pumpWidget(
          _buildTestApp(
            const CustomScrollView(
              slivers: [
                AppEmptyState.initial(
                  useSliver: true,
                  title: 'Sliver Empty',
                  message: 'Testing sliver context.',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sliver Empty'), findsOneWidget);
        expect(find.text('Testing sliver context.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
