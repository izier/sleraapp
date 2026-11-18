import 'package:flag/flag.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/features/personalization/presentation/widgets/personalization_option_tile.dart';
import 'package:slera/shared/utils/language_utils.dart';
import 'package:slera/shared/widgets/badges/slera_badge.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:slera/shared/widgets/inputs/app_text_field.dart';
import 'package:slera/shared/widgets/inputs/smart_parser_field.dart';
import 'package:slera/shared/widgets/layout/slera_bottom_action_bar.dart';
import 'package:slera/shared/widgets/layout/slera_grouped_section.dart';
import 'package:slera/shared/widgets/layout/slera_section_header.dart';

Widget _wrapWithTheme(Widget child, {bool dark = false}) {
  return MaterialApp(
    theme: dark ? appDarkTheme : appLightTheme,
    home: Scaffold(body: child),
  );
}

void main() {
  group('SleraBadge', () {
    testWidgets('renders all tone variants, compact, and solid modes', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const SingleChildScrollView(
            child: Wrap(
              children: [
                SleraBadge(label: 'Neutral', tone: SleraBadgeTone.neutral),
                SleraBadge(
                  label: 'Primary',
                  tone: SleraBadgeTone.primary,
                  icon: AppIcons.star,
                ),
                SleraBadge(
                  label: 'Success',
                  tone: SleraBadgeTone.success,
                  solid: true,
                ),
                SleraBadge(
                  label: 'Warning',
                  tone: SleraBadgeTone.warning,
                  compact: true,
                ),
                SleraBadge(label: 'Error', tone: SleraBadgeTone.error),
                SleraBadge(label: 'Info', tone: SleraBadgeTone.info),
                SleraBadge(
                  label: 'AI',
                  tone: SleraBadgeTone.ai,
                  icon: AppIcons.aiSparkles,
                  showBorder: true,
                ),
              ],
            ),
          ),
        ),
      );

      for (final text in [
        'Neutral',
        'Primary',
        'Success',
        'Warning',
        'Error',
        'Info',
        'AI',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.byType(AppIcon), findsNWidgets(2));
    });
  });

  group('SleraSectionHeader', () {
    testWidgets('renders title, subtitle, and triggers action callback', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrapWithTheme(
          SleraSectionHeader(
            title: 'Pantry Staples',
            subtitle: 'Updated daily',
            actionLabel: 'See All',
            onAction: () => tapped = true,
          ),
        ),
      );

      expect(find.text('Pantry Staples'), findsOneWidget);
      expect(find.text('Updated daily'), findsOneWidget);
      expect(find.text('See All'), findsOneWidget);

      await tester.tap(find.text('See All'));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });

  group('SleraGroupedSection & SleraListTile', () {
    testWidgets('renders grouped rows and respects enabled/onTap', (
      tester,
    ) async {
      var activeTapped = false;
      var disabledTapped = false;

      await tester.pumpWidget(
        _wrapWithTheme(
          SleraGroupedSection(
            header: 'Account',
            footer: 'Manage account actions',
            children: [
              SleraListTile(
                title: 'Notifications',
                subtitle: 'Alerts and timers',
                leadingIcon: AppIcons.bell,
                trailingText: 'On',
                showChevron: true,
                onTap: () => activeTapped = true,
              ),
              SleraListTile(
                title: 'Delete Account',
                leadingIcon: AppIcons.delete,
                destructive: true,
                enabled: false,
                onTap: () => disabledTapped = true,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Manage account actions'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Alerts and timers'), findsOneWidget);
      expect(find.text('On'), findsOneWidget);

      await tester.tap(find.text('Notifications'));
      await tester.tap(find.text('Delete Account'));
      await tester.pump();

      expect(activeTapped, isTrue);
      expect(disabledTapped, isFalse);
    });
  });

  group('SleraBottomActionBar', () {
    testWidgets('renders sticky child inside SafeArea', (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const Column(
            children: [
              Spacer(),
              SleraBottomActionBar(child: Text('Confirm Order')),
            ],
          ),
          dark: true,
        ),
      );

      expect(find.text('Confirm Order'), findsOneWidget);
      expect(find.byType(SleraBottomActionBar), findsOneWidget);
    });
  });

  group('AppIcon in InputDecoration', () {
    testWidgets(
      'keeps leading prefix icon at AppIconSize.control instead of expanding to 48px',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithTheme(
            const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  AppTextField(
                    labelText: 'Email',
                    prefixWidget: AppIcon(
                      AppIcons.mail,
                      size: AppIconSize.control,
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Search',
                      prefixIcon: AppIcon(
                        AppIcons.search,
                        size: AppIconSize.control,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        final svgWidgets = find.byType(SvgPicture);
        expect(svgWidgets, findsNWidgets(2));
        for (var i = 0; i < 2; i++) {
          final size = tester.getSize(svgWidgets.at(i));
          expect(size.width, AppIconSize.control);
          expect(size.height, AppIconSize.control);
        }
      },
    );
  });

  group('SleraIconButton circular geometry', () {
    testWidgets(
      'keeps exact square circular dimensions even inside tight 56x56 leading or suffix slots',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithTheme(
            Column(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints.tightFor(
                    width: 56,
                    height: 56,
                  ),
                  child: SleraIconButton.tonal(
                    appIcon: AppIcons.back,
                    size: SleraIconButtonSize.medium,
                    onPressed: () {},
                  ),
                ),
                SmartParserField(
                  hintText: 'Paste a recipe link...',
                  onParsed: (_) {},
                ),
              ],
            ),
          ),
        );

        final materials = find.descendant(
          of: find.byType(SleraIconButton),
          matching: find.byWidgetPredicate(
            (w) => w is Material && w.shape is CircleBorder,
          ),
        );
        expect(materials, findsNWidgets(2));
        expect(tester.getSize(materials.at(0)), const Size(44, 44));
        expect(tester.getSize(materials.at(1)), const Size(36, 36));
      },
    );
  });

  group('PersonalizationOptionTile flags & SleraIcons', () {
    testWidgets(
      'renders Flag for country and cuisine options and SleraIcons for Other',
      (tester) async {
        await tester.pumpWidget(
          _wrapWithTheme(
            Column(
              children: [
                PersonalizationOptionTile(
                  label: 'Indonesia',
                  flagCode: flagForRegion('Indonesia'),
                  svgAsset: SleraIcons.region_other,
                  isSelected: true,
                  onTap: () {},
                  type: SelectionType.radio,
                ),
                PersonalizationOptionTile(
                  label: 'Japanese',
                  flagCode: flagForCuisine('Japanese'),
                  svgAsset: SleraIcons.cuisine_japanese,
                  isSelected: false,
                  onTap: () {},
                ),
                PersonalizationOptionTile(
                  label: 'Other',
                  flagCode: flagForRegion('Other'),
                  svgAsset: SleraIcons.region_other,
                  isSelected: false,
                  onTap: () {},
                  type: SelectionType.radio,
                ),
              ],
            ),
          ),
        );

        expect(find.byType(Flag), findsNWidgets(2));
        expect(find.byType(SleraFlagIcon), findsNWidgets(2));
        expect(flagForRegion('Indonesia'), FlagsCode.ID);
        expect(flagForCuisine('Japanese'), FlagsCode.JP);
        expect(flagForRegion('Other'), isNull);
        expect(
          SleraIcons.resolve(SleraIcons.appliance_oven, selected: true),
          SleraIcons.appliance_ovenFill,
        );
      },
    );
  });
}
