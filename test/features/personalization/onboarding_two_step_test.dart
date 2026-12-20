import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/features/personalization/presentation/pages/onboarding_flow_page.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/l10n/app_localizations.dart';

class _FakePersonalizationNotifier extends PersonalizationNotifier {
  _FakePersonalizationNotifier([UserPersonalization? initial])
      : _initial = initial ?? UserPersonalization.empty();

  final UserPersonalization _initial;

  @override
  Future<UserPersonalization> build() async => _initial;
}

Widget _buildOnboardingHarness({
  required String initialLocation,
  UserPersonalization? initial,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingFlowPage(),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      personalizationProvider.overrideWith(
        () => _FakePersonalizationNotifier(initial),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en')],
    ),
  );
}

void main() {
  testWidgets('first-run onboarding shows streamlined 2-step flow without street address fields', (
    tester,
  ) async {
    await tester.pumpWidget(_buildOnboardingHarness(initialLocation: '/onboarding'));
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Make Slera yours'), findsOneWidget);
    expect(find.text('District / Subdistrict'), findsNothing);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('Stock your starter pantry'), findsOneWidget);
    expect(find.text('Complete'), findsOneWidget);
  });

  testWidgets('settings personalization preserves full 10-step flow', (tester) async {
    await tester.pumpWidget(
      _buildOnboardingHarness(initialLocation: '/onboarding?source=settings'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 10'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('location fields preserve spaces while typing', (tester) async {
    await tester.pumpWidget(
      _buildOnboardingHarness(
        initialLocation: '/onboarding?source=settings',
        initial: UserPersonalization.empty().copyWith(region: 'Indonesia'),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byType(TextField).last;
    await tester.ensureVisible(field);
    await tester.enterText(field, 'Jl. Sudirman No. 1 ');
    await tester.pumpAndSettle();

    final widget = tester.widget<TextField>(field);
    expect(widget.controller?.text, 'Jl. Sudirman No. 1 ');
  });

  testWidgets('household slider clamps out-of-range householdSize safely', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildOnboardingHarness(
        initialLocation: '/onboarding?source=settings',
        initial: UserPersonalization.empty().copyWith(householdSize: 25),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 10'), findsOneWidget);
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.value, 10.0);
  });
}
