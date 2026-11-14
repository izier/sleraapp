import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/shared/widgets/layout/adaptive_content_width.dart';
import 'package:slera/shared/widgets/layout/adaptive_app_bar.dart';
import 'package:slera/shared/widgets/layout/adaptive_navigation_scaffold.dart';
import 'package:slera/shared/widgets/layout/adaptive_recipe_grid.dart';
import 'package:slera/shared/widgets/layout/adaptive_two_pane_layout.dart';
import 'package:slera/shared/widgets/navigation/slera_back_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AdaptiveContentWidth bounds desktop content', (tester) async {
    await _pumpAtSize(
      tester,
      const Size(1600, 900),
      const AdaptiveContentWidth(
        child: SizedBox(
          key: Key('content'),
          width: double.infinity,
          height: 40,
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(const Key('content'))).width, 1280);
  });

  testWidgets('AdaptiveTwoPaneLayout shows one pane on compact widths', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(390, 800),
      const AdaptiveTwoPaneLayout(
        primary: Text('primary'),
        secondary: Text('secondary'),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('primary'), findsOneWidget);
    expect(find.text('secondary'), findsNothing);
  });

  testWidgets('AdaptiveTwoPaneLayout shows both panes on expanded widths', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(1100, 800),
      const AdaptiveTwoPaneLayout(
        primary: Text('primary'),
        secondary: Text('secondary'),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('primary'), findsOneWidget);
    expect(find.text('secondary'), findsOneWidget);
  });

  testWidgets('AdaptiveNavigationScaffold uses bottom nav on phones', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(390, 800),
      AdaptiveNavigationScaffold(
        body: const Text('body'),
        destinations: _destinations,
        currentIndex: 0,
        onDestinationSelected: (_) {},
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('AdaptiveNavigationScaffold uses rail on larger screens', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(900, 800),
      AdaptiveNavigationScaffold(
        body: const Text('body'),
        destinations: _destinations,
        currentIndex: 0,
        onDestinationSelected: (_) {},
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('AdaptiveRecipeGrid avoids overflow on mini widths', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(300, 700),
      AdaptiveRecipeGrid(
        itemCount: 2,
        itemBuilder: (context, index) => Text('item $index'),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('item 0'), findsOneWidget);
  });

  testWidgets('AdaptiveAppBar does not imply back on root routes', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(appBar: AdaptiveAppBar(title: 'Root')),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SleraBackButton), findsNothing);
  });

  testWidgets('AdaptiveAppBar uses SleraBackButton on pushed routes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: '/details',
        routes: {
          '/': (_) => const Scaffold(body: Text('root')),
          '/details': (_) =>
              const Scaffold(appBar: AdaptiveAppBar(title: 'Details')),
        },
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SleraBackButton), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.iconPair == AppIcons.back,
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });
}

const _destinations = [
  AdaptiveNavigationDestination(
    icon: Icon(CupertinoIcons.house),
    selectedIcon: Icon(CupertinoIcons.house_fill),
    label: 'Home',
  ),
  AdaptiveNavigationDestination(
    icon: Icon(CupertinoIcons.archivebox),
    selectedIcon: Icon(CupertinoIcons.archivebox_fill),
    label: 'Kitchen',
  ),
  AdaptiveNavigationDestination(
    icon: Icon(CupertinoIcons.person),
    selectedIcon: Icon(CupertinoIcons.person_fill),
    label: 'Profile',
  ),
];

Future<void> _pumpAtSize(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
