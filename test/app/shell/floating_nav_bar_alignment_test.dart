import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/shell/widgets/floating_nav_bar.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';

void main() {
  final items = [
    const BottomNavigationBarItem(
      icon: AppIcon(AppIcons.home),
      activeIcon: AppIcon(AppIcons.home, selected: true),
      label: 'Home',
    ),
    const BottomNavigationBarItem(
      icon: AppIcon(AppIcons.kitchen),
      activeIcon: AppIcon(AppIcons.kitchen, selected: true),
      label: 'Kitchen',
    ),
    BottomNavigationBarItem(
      icon: Badge.count(
        count: 5,
        isLabelVisible: true,
        child: const AppIcon(AppIcons.activity),
      ),
      activeIcon: Badge.count(
        count: 5,
        isLabelVisible: true,
        child: const AppIcon(AppIcons.activity, selected: true),
      ),
      label: 'Activity',
    ),
    const BottomNavigationBarItem(
      icon: AppIcon(AppIcons.profile),
      activeIcon: AppIcon(AppIcons.profile, selected: true),
      label: 'Profile',
    ),
  ];

  test('AppTypography & AppColors match Tactile Swiss Minimalism contract', () {
    expect(AppTypography.fontFamily, 'Plus Jakarta Sans');
    expect(AppTypography.largeTitle.fontFamily, 'Plus Jakarta Sans');
    expect(AppTypography.largeTitle.letterSpacing, -1.53);
    expect(AppTypography.title1.letterSpacing, -1.12);
    expect(AppTypography.title2.letterSpacing, -0.88);
    expect(AppTypography.title3.letterSpacing, -0.60);
    expect(
      AppTypography.caption1.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(
      AppTypography.body.tabularFigures().fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );

    expect(AppColors.bgLight, const Color(0xFFFFFFFF));
    expect(AppColors.surfaceLight, const Color(0xFFFAFAFA));
    expect(AppColors.surfaceAlt, const Color(0xFFF4F4F5));
    expect(AppColors.borderLight, const Color(0xFFE4E4E7));
    expect(AppColors.textPrimary, const Color(0xFF09090B));
    expect(AppColors.textSecondary, const Color(0xFF52525B));

    expect(AppColors.bgDark, const Color(0xFF09090B));
    expect(AppColors.surfaceDark, const Color(0xFF18181B));
    expect(AppColors.surfaceAltDark, const Color(0xFF222226));
    expect(AppColors.borderDark, const Color(0x1AFFFFFF));
    expect(AppColors.textPrimaryDark, const Color(0xFFFAFAFA));
    expect(AppColors.textSecondaryDark, const Color(0xFFA1A1AA));

    expect(AppColors.primary, const Color(0xFFFF383C));
    expect(AppColors.primaryText, const Color(0xFFC81E24));
    expect(AppColors.primaryTextDark, const Color(0xFFFF7A7D));
    expect(AppColors.primarySurface, const Color(0xFFFFF1F1));
    expect(AppColors.primarySurfaceDark, const Color(0x29FF383C));
  });

  for (final activeIndex in [0, 1, 2, 3]) {
    testWidgets(
      'FloatingNavBar highlights only currentIndex=$activeIndex with frosted chrome',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        var tappedIndex = -1;
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            home: Scaffold(
              bottomNavigationBar: FloatingNavBar(
                currentIndex: activeIndex,
                onTap: (i) => tappedIndex = i,
                items: items,
                onSearchTap: () {},
                searchTooltip: 'Search',
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(BackdropFilter), findsWidgets);
        expect(find.text('5'), findsOneWidget);

        for (var i = 0; i < items.length; i++) {
          final itemFinder = find.byKey(ValueKey('floating_nav_item_$i'));
          expect(itemFinder, findsOneWidget);

          final container = tester.widget<AnimatedContainer>(
            find.descendant(
              of: itemFinder,
              matching: find.byType(AnimatedContainer),
            ),
          );
          final decoration = container.decoration! as BoxDecoration;
          if (i == activeIndex) {
            expect(decoration.color, AppColors.primarySurface);
            expect(find.text(items[i].label!), findsOneWidget);
          } else {
            expect(decoration.color, AppColors.transparent);
            expect(find.text(items[i].label!), findsNothing);
          }
        }

        await tester.tap(find.byKey(const ValueKey('floating_nav_item_1')));
        await tester.pump();
        expect(tappedIndex, 1);
      },
    );
  }
}
