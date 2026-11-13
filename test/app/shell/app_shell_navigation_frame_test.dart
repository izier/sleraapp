import 'package:slera/app/shell/pages/app_shell.dart';
import 'package:slera/app/shell/widgets/floating_nav_bar.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses floating bottom navigation on compact phones', (
    tester,
  ) async {
    await _pumpAtSize(
      tester,
      const Size(390, 800),
      AppShellNavigationFrame(
        body: const Text('body'),
        items: _items,
        currentIndex: 0,
        onTap: (_) {},
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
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
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingNavBar), findsOneWidget);
  });

  testWidgets('uses navigation rail on tablet widths', (tester) async {
    await _pumpAtSize(
      tester,
      const Size(900, 800),
      AppShellNavigationFrame(
        body: const Text('body'),
        items: _items,
        currentIndex: 1,
        onTap: (_) {},
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(FloatingNavBar), findsNothing);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isFalse,
    );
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
        currentIndex: 4,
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
    expect(find.text('88'), findsOneWidget);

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
    icon: Icon(CupertinoIcons.house),
    activeIcon: Icon(CupertinoIcons.house_fill),
    label: 'Home',
  ),
  BottomNavigationBarItem(
    icon: Icon(CupertinoIcons.archivebox),
    activeIcon: Icon(CupertinoIcons.archivebox_fill),
    label: 'Kitchen',
  ),
  BottomNavigationBarItem(
    icon: Icon(CupertinoIcons.rectangle_stack),
    activeIcon: Icon(CupertinoIcons.rectangle_stack_fill),
    label: 'Activity',
  ),
  BottomNavigationBarItem(
    icon: Icon(CupertinoIcons.chat_bubble),
    activeIcon: Icon(CupertinoIcons.chat_bubble_fill),
    label: 'Chat',
  ),
  BottomNavigationBarItem(
    icon: Icon(CupertinoIcons.person),
    activeIcon: Icon(CupertinoIcons.person_fill),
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
