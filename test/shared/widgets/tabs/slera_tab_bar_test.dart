import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/shared/widgets/tabs/slera_tabs.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('SleraTabBar Widget Tests', () {
    testWidgets('renders tab items with labels and handles onChanged', (
      tester,
    ) async {
      int selected = 0;

      await tester.pumpWidget(
        buildTestApp(
          StatefulBuilder(
            builder: (context, setState) {
              return SleraTabBar<int>(
                selectedValue: selected,
                onChanged: (val) => setState(() => selected = val),
                items: const [
                  SleraTabItem(
                    value: 0,
                    label: 'Recipes',
                    icon: CupertinoIcons.book,
                  ),
                  SleraTabItem(
                    value: 1,
                    label: 'Bites',
                    icon: CupertinoIcons.play_rectangle,
                    badge: 'NEW',
                  ),
                ],
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recipes'), findsOneWidget);
      expect(find.text('Bites'), findsOneWidget);
      expect(find.text('NEW'), findsOneWidget);
      expect(selected, 0);

      await tester.tap(find.text('Bites'));
      await tester.pumpAndSettle();

      expect(selected, 1);
    });

    testWidgets('synchronizes with TabController and TabBarView', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          DefaultTabController(
            length: 2,
            child: Builder(
              builder: (context) {
                return Column(
                  children: [
                    SleraTabBar<int>.controller(
                      tabController: DefaultTabController.of(context),
                      items: const [
                        SleraTabItem(value: 0, label: 'First'),
                        SleraTabItem(value: 1, label: 'Second'),
                      ],
                    ),
                    const Expanded(
                      child: TabBarView(
                        children: [
                          Center(child: Text('First View')),
                          Center(child: Text('Second View')),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('First View'), findsOneWidget);
      expect(find.text('Second View'), findsNothing);

      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();

      expect(find.text('Second View'), findsOneWidget);
    });

    testWidgets('stretches to full available width with horizontal padding', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        buildTestApp(
          SleraTabBar<int>(
            selectedValue: 0,
            onChanged: (_) {},
            items: const [
              SleraTabItem(value: 0, label: 'Pantry'),
              SleraTabItem(value: 1, label: 'Shopping'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tabBarFinder = find.byType(SleraTabBar<int>);
      expect(tabBarFinder, findsOneWidget);

      final renderBox = tester.renderObject<RenderBox>(tabBarFinder);
      expect(renderBox.size.width, 800.0);
    });

    testWidgets(
      'only shows text for active tab and icons for inactive tabs in collapseInactive mode',
      (tester) async {
        int active = 0;

        await tester.pumpWidget(
          buildTestApp(
            StatefulBuilder(
              builder: (context, setState) {
                return SleraTabBar<int>(
                  selectedValue: active,
                  collapseInactive: true,
                  onChanged: (val) => setState(() => active = val),
                  items: const [
                    SleraTabItem(
                      value: 0,
                      label: 'Media',
                      icon: CupertinoIcons.photo,
                    ),
                    SleraTabItem(
                      value: 1,
                      label: 'Docs',
                      icon: CupertinoIcons.doc,
                    ),
                    SleraTabItem(
                      value: 2,
                      label: 'Links',
                      icon: CupertinoIcons.link,
                    ),
                  ],
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Only active tab (Media) should show its text label
        expect(find.text('Media'), findsOneWidget);
        expect(find.text('Docs'), findsNothing);
        expect(find.text('Links'), findsNothing);

        // All 3 icons should be rendered
        expect(find.byIcon(CupertinoIcons.photo), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.doc), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.link), findsOneWidget);

        // Tap second tab (Docs)
        await tester.tap(find.byIcon(CupertinoIcons.doc));
        await tester.pumpAndSettle();

        expect(active, 1);
        expect(find.text('Media'), findsNothing);
        expect(find.text('Docs'), findsOneWidget);
        expect(find.text('Links'), findsNothing);
      },
    );

    testWidgets('tracks page swipe continuously via TabController.animation', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          DefaultTabController(
            length: 2,
            child: Builder(
              builder: (context) {
                return Column(
                  children: [
                    SleraTabBar<int>.controller(
                      tabController: DefaultTabController.of(context),
                      items: const [
                        SleraTabItem(value: 0, label: 'Tab 1'),
                        SleraTabItem(value: 1, label: 'Tab 2'),
                      ],
                    ),
                    const Expanded(
                      child: TabBarView(
                        children: [
                          Center(child: Text('Page 1')),
                          Center(child: Text('Page 2')),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page 1'), findsOneWidget);

      // Fling page to trigger swipe to Page 2
      await tester.fling(find.text('Page 1'), const Offset(-500, 0), 1000);
      await tester.pump();

      // Ensure thumb Positioned widget exists during continuous drag
      expect(find.byType(Positioned), findsWidgets);

      // Settle gesture to complete transition
      await tester.pumpAndSettle();
      expect(find.text('Page 2'), findsOneWidget);
    });

    testWidgets(
      'auto-collapses inactive labels for 4 tabs on compact phone widths to prevent truncation',
      (tester) async {
        tester.view.physicalSize = const Size(392, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestApp(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SleraTabBar<int>(
                selectedValue: 3,
                onChanged: (_) {},
                items: const [
                  SleraTabItem(
                    value: 0,
                    label: 'Recipes',
                    icon: CupertinoIcons.book,
                  ),
                  SleraTabItem(
                    value: 1,
                    label: 'Bites',
                    icon: CupertinoIcons.play_rectangle,
                  ),
                  SleraTabItem(
                    value: 2,
                    label: 'Lists',
                    icon: CupertinoIcons.bookmark,
                  ),
                  SleraTabItem(
                    value: 3,
                    label: 'Creators',
                    icon: CupertinoIcons.person_2,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Creators'), findsOneWidget);
        expect(find.text('Recipes'), findsNothing);
        expect(find.text('Bites'), findsNothing);
        expect(find.text('Lists'), findsNothing);
      },
    );

    testWidgets(
      'does not overflow when container width shrinks abruptly on 2-tab bar',
      (tester) async {
        Widget buildSized(double width) => buildTestApp(
          SizedBox(
            width: width,
            child: SleraTabBar<int>(
              selectedValue: 0,
              onChanged: (_) {},
              items: const [
                SleraTabItem(value: 0, label: 'Cook Log'),
                SleraTabItem(value: 1, label: "Friends' Plates"),
              ],
            ),
          ),
        );

        await tester.pumpWidget(buildSized(520));
        await tester.pumpAndSettle();

        await tester.pumpWidget(buildSized(350));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders intrinsic-width desktop underline tabs with all labels visible at >= 840px',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        int selected = 0;

        await tester.pumpWidget(
          buildTestApp(
            StatefulBuilder(
              builder: (context, setState) {
                return SleraTabBar<int>(
                  selectedValue: selected,
                  collapseInactive: true,
                  onChanged: (val) => setState(() => selected = val),
                  items: const [
                    SleraTabItem(
                      value: 0,
                      label: 'Recipes',
                      icon: CupertinoIcons.book,
                    ),
                    SleraTabItem(
                      value: 1,
                      label: 'Plates',
                      icon: CupertinoIcons.photo,
                    ),
                    SleraTabItem(
                      value: 2,
                      label: 'Reposts',
                      icon: CupertinoIcons.arrow_2_squarepath,
                      badge: '4',
                    ),
                  ],
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        // Desktop web tabs keep all labels visible even when collapseInactive is true.
        expect(find.text('Recipes'), findsOneWidget);
        expect(find.text('Plates'), findsOneWidget);
        expect(find.text('Reposts'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);

        // Intrinsic row width should be significantly smaller than 1024px viewport.
        final tabRowBox = tester.renderObject<RenderBox>(
          find.descendant(
            of: find.byType(SleraTabBar<int>),
            matching: find.byType(SingleChildScrollView),
          ),
        );
        expect(tabRowBox.size.width, lessThan(600.0));

        await tester.tap(find.text('Plates'));
        await tester.pumpAndSettle();
        expect(selected, 1);
      },
    );

    testWidgets(
      'desktop TabController-driven tabs switch views cleanly at 1440x900',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestApp(
            DefaultTabController(
              length: 2,
              child: Builder(
                builder: (context) {
                  return Column(
                    children: [
                      SleraTabBar<int>.controller(
                        tabController: DefaultTabController.of(context),
                        items: const [
                          SleraTabItem(value: 0, label: 'For You'),
                          SleraTabItem(value: 1, label: 'Following'),
                        ],
                      ),
                      const Expanded(
                        child: TabBarView(
                          children: [
                            Center(child: Text('For You Feed')),
                            Center(child: Text('Following Feed')),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('For You Feed'), findsOneWidget);
        await tester.tap(find.text('Following'));
        await tester.pumpAndSettle();
        expect(find.text('Following Feed'), findsOneWidget);
      },
    );

    testWidgets(
      'desktop underline tabs handle 1.3x textScaler without vertical overflow',
      (tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(1024, 768),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(
                body: Center(
                  child: SleraTabBar<int>(
                    selectedValue: 0,
                    onChanged: (_) {},
                    items: const [
                      SleraTabItem(
                        value: 0,
                        label: 'Recipes',
                        icon: CupertinoIcons.book,
                      ),
                      SleraTabItem(
                        value: 1,
                        label: 'Collections',
                        icon: CupertinoIcons.bookmark,
                        badge: '12',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Recipes'), findsOneWidget);
        expect(find.text('Collections'), findsOneWidget);
      },
    );
  });
}
