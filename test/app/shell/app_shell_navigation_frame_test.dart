import 'package:slera/app/shell/pages/app_shell.dart';
import 'package:slera/app/shell/widgets/floating_nav_bar.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses floating bottom navigation and floating search on compact phones', (
    tester,
  ) async {
    var searchTapped = false;
    await _pumpAtSize(
      tester,
      const Size(390, 800),
      AppShellNavigationFrame(
        body: const Text('body'),
        items: _items,
        currentIndex: 0,
        onTap: (_) {},
        onSearchTap: () => searchTapped = true,
        searchTooltip: 'Search recipes',
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byTooltip('Search recipes'), findsOneWidget);

    await tester.tap(find.byTooltip('Search recipes'));
    await tester.pump();
    expect(searchTapped, isTrue);
  });

  testWidgets('keeps floating navigation usable on mini widths', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(300, 700),
      AppShellNavigationFrame(
        body: const Text('body'),
        items: _items,
        currentIndex: 2,
        onTap: (_) {},
        onSearchTap: () {},
        searchTooltip: 'Search',
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
  });

  testWidgets('uses navigation rail with search action on tablet widths', (tester) async {
    var searchTapped = false;
    await _pumpAtSize(
      tester,
      const Size(900, 800),
      AppShellNavigationFrame(
        body: const Text('body'),
        items: _items,
        currentIndex: 1,
        onTap: (_) {},
        onSearchTap: () => searchTapped = true,
        searchTooltip: 'Search recipes',
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(FloatingNavBar), findsNothing);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isFalse,
    );
    await tester.tap(find.byTooltip('Search recipes'));
    await tester.pump();
    expect(searchTapped, isTrue);
  });

  testWidgets('uses extended navigation rail on desktop widths', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(1280, 900),
      AppShellNavigationFrame(
        body: const Text('body'),
        items: _items,
        currentIndex: 3,
        onTap: (_) {},
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isTrue,
    );
  });

  testWidgets('FloatingNavBar totalHeight only reserves phone bottom space', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(390, 800),
      Builder(
        builder: (context) => Text(
          FloatingNavBar.totalHeight(context).toStringAsFixed(0),
          key: const Key('height'),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('72'), findsOneWidget);

    await _pumpAtSize(
      tester,
      const Size(900, 800),
      Builder(
        builder: (context) => Text(
          FloatingNavBar.totalHeight(context).toStringAsFixed(0),
          key: const Key('height'),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('0'), findsOneWidget);
  });
}

const _items = [
  BottomNavigationBarItem(
    icon: AppIcon(AppIcons.home),
    activeIcon: AppIcon(AppIcons.home, selected: true),
    label: 'Home',
  ),
  BottomNavigationBarItem(
    icon: AppIcon(AppIcons.kitchen),
    activeIcon: AppIcon(AppIcons.kitchen, selected: true),
    label: 'Kitchen',
  ),
  BottomNavigationBarItem(
    icon: AppIcon(AppIcons.activity),
    activeIcon: AppIcon(AppIcons.activity, selected: true),
    label: 'Activity',
  ),
  BottomNavigationBarItem(
    icon: AppIcon(AppIcons.profile),
    activeIcon: AppIcon(AppIcons.profile, selected: true),
    label: 'Profile',
  ),
];

Future<void> _pumpAtSize(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(MaterialApp(home: child));
  await tester.pumpAndSettle();
}
