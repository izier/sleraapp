import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/app/theme/tokens/app_spacing.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/layout/slera_card.dart';
import 'package:slera/shared/widgets/list_items/probabilistic_pantry_tile.dart';
import 'package:slera/shared/widgets/list_items/slera_swipe_card.dart';
import 'package:slera/shared/widgets/media/user_avatar.dart';

Widget _wrapWithTheme(Widget child, {bool dark = false}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: (dark ? appDarkTheme : appLightTheme).copyWith(
      extensions: [dark ? AppThemeExtension.dark : AppThemeExtension.light],
    ),
    home: Scaffold(body: child),
  );
}

void main() {
  group('SleraSwipeCard', () {
    testWidgets('keeps bottom spacing outside Dismissible and clips reveal', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const Padding(
            padding: EdgeInsets.all(16),
            child: SleraSwipeCard(
              dismissKey: ValueKey('swipe-1'),
              margin: EdgeInsets.only(bottom: AppSpacing.sm),
              startToEndAction: SleraSwipeAction(
                backgroundColor: AppColors.success,
                icon: AppIcons.checkCircle,
                label: 'Done',
              ),
              endToStartAction: SleraSwipeAction(
                backgroundColor: AppColors.error,
                icon: AppIcons.delete,
                label: 'Delete',
              ),
              child: SleraCard.elevated(
                height: 64,
                child: Center(child: Text('Item Row')),
              ),
            ),
          ),
          dark: true,
        ),
      );

      final clipSize = tester.getSize(find.byType(ClipPath));
      final cardSize = tester.getSize(find.byType(SleraCard));
      expect(clipSize, cardSize);
    });

    testWidgets('ProbabilisticPantryTile handles swipes and selectionMode', (
      tester,
    ) async {
      var consumed = false;
      var addedToShopping = false;

      await tester.pumpWidget(
        _wrapWithTheme(
          ProbabilisticPantryTile(
            id: 'chicken',
            name: 'Chicken',
            amount: '1 kg',
            confidence: 0.0,
            onQuickConsume: () => consumed = true,
            onQuickAddToShopping: () => addedToShopping = true,
          ),
          dark: true,
        ),
      );

      await tester.drag(find.byType(Dismissible), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(consumed, isTrue);

      await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(addedToShopping, isTrue);

      await tester.pumpWidget(
        _wrapWithTheme(
          ProbabilisticPantryTile(
            id: 'chicken',
            name: 'Chicken',
            amount: '1 kg',
            confidence: 0.0,
            selectionMode: true,
            onQuickConsume: () => consumed = true,
            onQuickAddToShopping: () => addedToShopping = true,
          ),
          dark: true,
        ),
      );

      expect(find.byType(Dismissible), findsNothing);
    });
  });

  group('UserAvatar.hasImage', () {
    test('detects valid vs empty image URLs', () {
      expect(UserAvatar.hasImage('https://example.com/a.jpg'), isTrue);
      expect(UserAvatar.hasImage('   '), isFalse);
      expect(UserAvatar.hasImage(null), isFalse);
    });
  });
}
