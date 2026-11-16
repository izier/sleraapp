import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/shared/widgets/badges/slera_badge.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:slera/shared/widgets/layout/slera_bottom_action_bar.dart';

void main() {
  testWidgets('SleraButton renders filled button and handles tap', (
    tester,
  ) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleraButton(label: 'Cook Now', onPressed: () => tapped = true),
        ),
      ),
    );

    expect(find.text('Cook Now'), findsOneWidget);

    await tester.tap(find.text('Cook Now'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });

  testWidgets('SleraButton enforces minimum 48dp hit target', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleraButton(
            size: SleraButtonSize.small,
            label: 'Tag',
            onPressed: () {},
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byType(SleraButton));
    expect(size.height, greaterThanOrEqualTo(48.0));
  });

  testWidgets('SleraButton shows loading state and disables tap', (
    tester,
  ) async {
    bool tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SleraButton(
            isLoading: true,
            label: 'Submitting',
            onPressed: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Submitting'), findsNothing);

    await tester.tap(find.byType(SleraButton));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tapped, isFalse);
  });

  testWidgets('SleraButton.tonal uses neutral surfaceAltColor with hairline border', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        home: Scaffold(
          body: Row(
            children: [
              SleraButton.tonal(label: 'Edit profile', onPressed: () {}),
              SleraIconButton.tonal(appIcon: AppIcons.share, onPressed: () {}),
            ],
          ),
        ),
      ),
    );

    final buttonDecorations = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(SleraButton),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => box.decoration)
        .whereType<ShapeDecoration>();

    expect(
      buttonDecorations.any(
        (d) =>
            d.color == AppThemeExtension.dark.surfaceAltColor &&
            d.shape is StadiumBorder,
      ),
      isTrue,
    );
  });

  testWidgets('SleraIconButton.ghost keeps transparent fill when iconColor is set', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
        home: Scaffold(
          body: SleraIconButton.ghost(
            appIcon: AppIcons.close,
            iconColor: AppColors.error,
            onPressed: () {},
          ),
        ),
      ),
    );

    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(SleraIconButton),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, AppColors.transparent);

    final icon = tester.widget<AppIcon>(
      find.descendant(
        of: find.byType(SleraIconButton),
        matching: find.byType(AppIcon),
      ),
    );
    expect(icon.color, AppColors.error);
  });

  testWidgets(
    'SleraButton shrink-wraps in ListTile.trailing without consuming tile width',
    (tester) async {
      var resumed = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
          home: Scaffold(
            body: SizedBox(
              width: 329,
              child: ListTile(
                leading: const AppIcon(AppIcons.cook),
                title: const Text(
                  '#834 Oreo Goreng',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: const Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 2,
                  children: [
                    SleraBadge(
                      label: 'Cooking Now',
                      tone: SleraBadgeTone.error,
                      compact: true,
                    ),
                    Text('Step 4 of 5'),
                  ],
                ),
                trailing: SleraButton.tonal(
                  label: 'Resume',
                  size: SleraButtonSize.small,
                  onPressed: () => resumed = true,
                ),
              ),
            ),
          ),
        ),
      );

      final buttonSize = tester.getSize(find.byType(SleraButton));
      expect(buttonSize.width, lessThan(180));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle();
      expect(resumed, isTrue);
    },
  );

  testWidgets(
    'SleraButton inside SleraBottomActionBar does not expand over Scaffold.body',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
          home: Scaffold(
            body: NestedScrollView(
              headerSliverBuilder: (context, _) => [
                const SliverAppBar(title: Text('Egg Fried Rice')),
              ],
              body: const Center(child: Text('Recipe Content')),
            ),
            bottomNavigationBar: SleraBottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: SleraButton.outlined(
                      label: 'Add to Plan',
                      width: double.infinity,
                      onPressed: () {},
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SleraButton.filled(
                      label: 'Start Cooking',
                      width: double.infinity,
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final barSize = tester.getSize(find.byType(SleraBottomActionBar));
      final bodyRect = tester.getRect(find.text('Recipe Content'));
      final barRect = tester.getRect(find.byType(SleraBottomActionBar));

      expect(barSize.height, lessThan(120));
      expect(bodyRect.bottom, lessThanOrEqualTo(barRect.top));
      expect(find.text('Egg Fried Rice'), findsOneWidget);
      expect(find.text('Recipe Content'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
