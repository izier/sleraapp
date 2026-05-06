import 'package:bumbu/l10n/app_localizations.dart';
import 'package:bumbu/shared/widgets/feature_placeholder_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders title and localized coming soon', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: [Locale('en')],
        home: FeaturePlaceholderPage(title: 'Feed'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Feed'), findsAtLeast(1));
    expect(find.text('Coming soon'), findsOneWidget);
  });
}
