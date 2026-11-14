import 'package:slera/app/theme/tokens/app_icons.dart';
import 'package:slera/shared/widgets/loading/apple_loading_indicator.dart';
import 'package:slera/shared/widgets/navigation/slera_back_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SleraBackButton uses Cupertino back icon', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            leading: SleraBackButton(onPressed: () => tapped = true),
          ),
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.iconPair == AppIcons.back,
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.arrow_back), findsNothing);

    await tester.tap(find.byType(SleraBackButton));

    expect(tapped, isTrue);
  });

  testWidgets('AppleLoadingIndicator renders a Cupertino activity indicator', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: AppleLoadingIndicator())),
    );

    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
