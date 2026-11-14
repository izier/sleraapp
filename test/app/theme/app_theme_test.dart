import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';

void main() {
  group('AppThemeData & AppThemeExtension parity', () {
    test('light and dark themes attach matching AppThemeExtension presets', () {
      final light = appLightTheme;
      final dark = appDarkTheme;

      expect(light.useMaterial3, isTrue);
      expect(dark.useMaterial3, isTrue);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);

      final lightExt = light.extension<AppThemeExtension>();
      final darkExt = dark.extension<AppThemeExtension>();

      expect(lightExt, AppThemeExtension.light);
      expect(darkExt, AppThemeExtension.dark);
      expect(light.colorScheme.primary, AppColors.primary);
      expect(dark.colorScheme.primary, AppColors.primary);
      expect(light.scaffoldBackgroundColor, AppThemeExtension.light.bgColor);
      expect(dark.scaffoldBackgroundColor, AppThemeExtension.dark.bgColor);
    });

    testWidgets(
      'AppThemeExtension.of resolves extension and brightness fallback',
      (tester) async {
        late AppThemeExtension resolvedDark;
        late AppThemeExtension resolvedFallbackLight;

        await tester.pumpWidget(
          MaterialApp(
            theme: appDarkTheme,
            home: Builder(
              builder: (context) {
                resolvedDark = AppThemeExtension.of(context);
                return Theme(
                  data: ThemeData.light(),
                  child: Builder(
                    builder: (innerContext) {
                      resolvedFallbackLight = AppThemeExtension.of(
                        innerContext,
                      );
                      return const SizedBox.shrink();
                    },
                  ),
                );
              },
            ),
          ),
        );

        expect(resolvedDark, AppThemeExtension.dark);
        expect(resolvedFallbackLight, AppThemeExtension.light);
      },
    );
  });
}
