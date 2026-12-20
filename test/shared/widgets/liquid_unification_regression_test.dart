import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/ds/slera_liquid_glass.dart';
import 'package:slera/shared/widgets/ds/slera_page_header.dart';
import 'package:slera/shared/widgets/feedback/slera_toast.dart';
import 'package:slera/shared/widgets/modals/adaptive_dialog.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:slera/shared/widgets/tabs/sliver_tab_bar_delegate.dart';

Widget _wrap(
  Widget child, {
  Size size = const Size(390, 844),
  double textScale = 1.0,
  ThemeData? theme,
}) {
  final resolvedTheme = (theme ?? appLightTheme).copyWith(
    extensions: [
      (theme?.brightness == Brightness.dark)
          ? AppThemeExtension.dark
          : AppThemeExtension.light,
    ],
  );
  return MaterialApp(
    theme: resolvedTheme,
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: child,
    ),
  );
}

void main() {
  testWidgets(
    'SliverSleraTabBarDelegate renders without opaque background wrapper',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          DefaultTabController(
            length: 2,
            child: Scaffold(
              body: CustomScrollView(
                slivers: [
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: SliverSleraTabBarDelegate(
                      containerKey: const Key('tab_delegate_shell'),
                      tabController: null,
                      items: const [
                        SleraTabItem(value: 0, label: 'Pantry'),
                        SleraTabItem(value: 1, label: 'Shopping'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final shellFinder = find.byKey(const Key('tab_delegate_shell'));
      expect(shellFinder, findsOneWidget);
      final shellWidget = tester.widget(shellFinder);
      expect(shellWidget, isA<SizedBox>());
      expect(
        find.descendant(
          of: shellFinder,
          matching: find.byType(ColoredBox),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'SleraTabBar renders frosted SleraLiquidGlass pill on both mobile and desktop at 1.3x textScaler',
    (tester) async {
      for (final size in [const Size(390, 844), const Size(1280, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _wrap(
            Scaffold(
              body: Center(
                child: SleraTabBar<int>(
                  selectedValue: 0,
                  onChanged: (_) {},
                  items: const [
                    SleraTabItem(value: 0, label: 'For You'),
                    SleraTabItem(value: 1, label: 'Following'),
                  ],
                ),
              ),
            ),
            size: size,
            textScale: 1.3,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SleraLiquidGlass), findsOneWidget);
        final glass = tester.widget<SleraLiquidGlass>(
          find.byType(SleraLiquidGlass),
        );
        expect(glass.isPill, isTrue);
      }
    },
  );

  testWidgets(
    'SleraSliverAppBar is floating+snap (not pinned) and hides on scroll down / reveals on scroll up',
    (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: CustomScrollView(
              controller: controller,
              slivers: [
                const SleraSliverAppBar(title: 'Home'),
                SliverList.builder(
                  itemCount: 40,
                  itemBuilder: (_, i) => SizedBox(
                    height: 80,
                    child: Text('Item $i'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sliverHeader = tester.widget<SliverPersistentHeader>(
        find.byType(SliverPersistentHeader),
      );
      expect(sliverHeader.floating, isTrue);
      expect(sliverHeader.pinned, isFalse);
      expect(sliverHeader.delegate.snapConfiguration, isNotNull);
      expect(find.byType(SliverAppBar), findsNothing);

      final initialTop = tester.getTopLeft(find.text('Home')).dy;
      expect(initialTop, greaterThanOrEqualTo(0));

      // Scroll down to hide the pill AppBar
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsNothing);

      // Scroll slightly up to reveal it again
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    },
  );

  testWidgets(
    'AdaptiveDialog wraps content in SleraLiquidGlass inside a width-capped Dialog',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    AdaptiveDialog.showConfirmation(
                      context: context,
                      title: 'Delete Item',
                      message: 'Are you sure?',
                      isDestructive: true,
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
          size: const Size(1280, 800),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(SleraLiquidGlass),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byType(SleraLiquidGlass)).width,
        lessThanOrEqualTo(440.0),
      );
    },
  );

  testWidgets(
    'SleraTabBar.controller tracks horizontal swipe inside TabBarView',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          DefaultTabController(
            length: 2,
            child: Builder(
              builder: (context) => Scaffold(
                body: Column(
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
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('For You Feed'), findsOneWidget);
      await tester.fling(
        find.text('For You Feed'),
        const Offset(-350, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('Following Feed'), findsOneWidget);
    },
  );

  testWidgets(
    'SleraLiquidGlass uses clamped blur, outer CustomPaint shadow, and single-pass specular fill',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Scaffold(
            body: Center(
              child: SleraLiquidGlass(
                isPill: true,
                child: SizedBox(width: 120, height: 44),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final backdrop = tester.widget<BackdropFilter>(
        find.byType(BackdropFilter),
      );
      expect(
        backdrop.filter,
        equals(ImageFilter.blur(sigmaX: 20.0, sigmaY: 20.0, tileMode: TileMode.clamp)),
      );
      expect(
        find.descendant(
          of: find.byType(SleraLiquidGlass),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(BackdropFilter),
          matching: find.byType(Container),
        ),
      );
      final box = container.decoration! as BoxDecoration;
      expect(box.color, isNull);
      expect(box.gradient, isA<LinearGradient>());
    },
  );

  testWidgets(
    'showActionMenu defaults non-destructive icons to monochrome ink and destructive icons to errorText',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    AppBottomSheet.showActionMenu(
                      context: context,
                      title: 'Options',
                      items: [
                        SleraActionSheetItem(
                          title: 'Share',
                          appIcon: AppIcons.share,
                          onTap: () {},
                        ),
                        SleraActionSheetItem(
                          title: 'Delete',
                          appIcon: AppIcons.delete,
                          destructive: true,
                          onTap: () {},
                        ),
                      ],
                    );
                  },
                  child: const Text('Menu'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();

      final icons = tester.widgetList<AppIcon>(find.byType(AppIcon)).toList();
      final shareIcon = icons.firstWhere((i) => i.iconPair == AppIcons.share);
      final deleteIcon = icons.firstWhere((i) => i.iconPair == AppIcons.delete);
      expect(shareIcon.color, equals(AppThemeExtension.light.textPrimary));
      expect(shareIcon.color, isNot(equals(AppThemeExtension.light.primaryText)));
      expect(deleteIcon.color, equals(AppThemeExtension.light.errorText));
    },
  );

  testWidgets(
    'SleraToast and AdaptiveDialog mount SleraLiquidGlass without FadeTransition ancestors',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        SleraToast.dismiss();
      });

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () => SleraToast.info(context, 'Saved'),
                    child: const Text('Toast'),
                  ),
                  ElevatedButton(
                    onPressed: () => AdaptiveDialog.showAlert(
                      context: context,
                      title: 'Notice',
                      message: 'Body',
                    ),
                    child: const Text('Alert'),
                  ),
                ],
              ),
            ),
          ),
          size: const Size(1280, 800),
        ),
      );

      await tester.tap(find.text('Toast'));
      await tester.pump(const Duration(milliseconds: 80));
      final toastGlass = find.ancestor(
        of: find.text('Saved'),
        matching: find.byType(SleraLiquidGlass),
      );
      expect(toastGlass, findsOneWidget);
      expect(
        find.ancestor(of: toastGlass, matching: find.byType(FadeTransition)),
        findsNothing,
      );

      SleraToast.dismiss();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alert'));
      await tester.pump(const Duration(milliseconds: 80));
      final dialogGlass = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(SleraLiquidGlass),
      );
      expect(dialogGlass, findsOneWidget);
      expect(
        find.ancestor(of: dialogGlass, matching: find.byType(FadeTransition)),
        findsNothing,
      );
    },
  );

  testWidgets(
    'SleraFloatingAppBarShell with floatHeaderSlivers:false scrolls inner tab up before revealing header metadata',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          DefaultTabController(
            length: 2,
            child: Scaffold(
              body: SleraFloatingAppBarShell(
                appBar: const SleraFloatingPillBar(title: 'Recipe Title'),
                builder: (context, topClearanceSliver) => NestedScrollView(
                  floatHeaderSlivers: false,
                  headerSliverBuilder: (context, _) => [
                    topClearanceSliver,
                    const SliverToBoxAdapter(
                      child: SizedBox(
                        height: 300,
                        child: Center(child: Text('Header Metadata')),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: SliverSleraTabBarDelegate(
                        containerKey: const Key('recipe_tab_bar_header'),
                        tabController: null,
                        items: const [
                          SleraTabItem(value: 0, label: 'Ingredients'),
                          SleraTabItem(value: 1, label: 'Steps'),
                        ],
                      ),
                    ),
                  ],
                  body: TabBarView(
                    children: [
                      const SizedBox.shrink(),
                      SingleChildScrollView(
                        key: const Key('steps_inner_scroll'),
                        child: Column(
                          children: [
                            for (var i = 0; i < 30; i++)
                              SizedBox(
                                height: 60,
                                child: Text('Step $i'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Steps tab.
      await tester.tap(find.text('Steps'));
      await tester.pumpAndSettle();

      // Scroll down past the 300px metadata header and into the Steps list.
      await tester.drag(
        find.byKey(const Key('steps_inner_scroll')),
        const Offset(0, -650),
      );
      await tester.pumpAndSettle();

      expect(find.text('Header Metadata'), findsNothing);
      final appBarHiddenBottom =
          tester.getBottomLeft(find.byType(SleraFloatingPillBar)).dy;
      expect(appBarHiddenBottom, lessThanOrEqualTo(0.0));
      expect(
        tester.getTopLeft(find.byKey(const Key('recipe_tab_bar_header'))).dy,
        closeTo(0.0, 1.0),
      );

      final innerScrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(const Key('steps_inner_scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      final innerOffsetBeforeScrollUp = innerScrollable.position.pixels;
      expect(innerOffsetBeforeScrollUp, greaterThan(0.0));

      // Scroll UP slightly inside Steps: inner list must move up FIRST while
      // header metadata stays hidden, and ONLY the floating pill bar reveals.
      await tester.drag(
        find.byKey(const Key('steps_inner_scroll')),
        const Offset(0, 180),
      );
      await tester.pumpAndSettle();

      expect(
        innerScrollable.position.pixels,
        lessThan(innerOffsetBeforeScrollUp),
      );
      expect(find.text('Header Metadata'), findsNothing);

      final appBarRect = tester.getRect(find.byType(SleraFloatingPillBar));
      expect(appBarRect.top, greaterThanOrEqualTo(0.0));

      final tabBarTop =
          tester.getTopLeft(find.byKey(const Key('recipe_tab_bar_header'))).dy;
      expect(tabBarTop, greaterThanOrEqualTo(appBarRect.bottom - 1.0));
    },
  );
}
