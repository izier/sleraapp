import 'package:bumbu/shared/widgets/loading/apple_loading_indicator.dart';
import 'package:bumbu/shared/widgets/navigation/bumbu_back_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BumbuBackButton uses Cupertino back icon', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            leading: BumbuBackButton(onPressed: () => tapped = true),
          ),
        ),
      ),
    );

    expect(find.byIcon(CupertinoIcons.back), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);

    await tester.tap(find.byType(BumbuBackButton));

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
