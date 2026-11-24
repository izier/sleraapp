import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/layout/app_empty_state.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';

Widget _buildTestApp(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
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

    testWidgets(
      'does not stretch card vertically inside tight viewports and renders cleanly in ListView',
      (tester) async {
        await tester.pumpWidget(
          _buildTestApp(
            const SizedBox(
              width: 400,
              height: 700,
              child: AppEmptyState.empty(
                icon: CupertinoIcons.tray,
                title: 'Nothing here',
                message: 'Add an item to get started.',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final emptyCardSize = tester.getSize(find.byType(SleraCard));
        expect(emptyCardSize.height, lessThan(350));

        await tester.pumpWidget(
          _buildTestApp(
            const SizedBox(
              width: 400,
              height: 700,
              child: AppEmptyState.error(
                title: 'Load failed',
                message: 'Please retry.',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final errorCardSize = tester.getSize(find.byType(SleraCard));
        expect(errorCardSize.height, lessThan(350));

        await tester.pumpWidget(
          _buildTestApp(
            ListView(
              children: const [
                AppEmptyState.empty(
                  compact: true,
                  icon: CupertinoIcons.search,
                  title: 'Compact Empty',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Compact Empty'), findsOneWidget);
      },
    );

    testWidgets(
      'uses consistent tonal icon badge styling across standard and empty variants',
      (tester) async {
        await tester.pumpWidget(
          _buildTestApp(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppEmptyState(
                  iconPair: AppIcons.profile,
                  title: 'Standard State',
                ),
                AppEmptyState.empty(
                  iconPair: AppIcons.profile,
                  title: 'Empty State',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final badgeColors = tester
            .widgetList<Container>(find.byType(Container))
            .where(
              (c) =>
                  c.decoration is BoxDecoration &&
                  (c.decoration as BoxDecoration).shape == BoxShape.circle,
            )
            .map((c) => (c.decoration as BoxDecoration).color)
            .toList();

        expect(badgeColors.length, 2);
        expect(badgeColors[0], isNotNull);
        expect(badgeColors[0], equals(badgeColors[1]));
      },
    );
  });
}
