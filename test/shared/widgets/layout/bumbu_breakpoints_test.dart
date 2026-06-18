import 'package:bumbu/shared/widgets/layout/bumbu_breakpoints.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('classifies screen widths into stable device classes', () {
    expect(BumbuBreakpoints.classifyWidth(280), BumbuScreenClass.mini);
    expect(BumbuBreakpoints.classifyWidth(390), BumbuScreenClass.compact);
    expect(BumbuBreakpoints.classifyWidth(700), BumbuScreenClass.medium);
    expect(BumbuBreakpoints.classifyWidth(1024), BumbuScreenClass.expanded);
    expect(BumbuBreakpoints.classifyWidth(1440), BumbuScreenClass.large);
  });

  test('uses bottom navigation only for phone-sized widths', () {
    expect(
      BumbuBreakpoints.navigationModeForWidth(390),
      BumbuNavigationMode.bottom,
    );
    expect(
      BumbuBreakpoints.navigationModeForWidth(700),
      BumbuNavigationMode.rail,
    );
    expect(
      BumbuBreakpoints.navigationModeForWidth(1440),
      BumbuNavigationMode.extendedRail,
    );
  });

  test('keeps recipe grid columns bounded and useful', () {
    expect(BumbuBreakpoints.gridColumnsForWidth(320), 1);
    expect(BumbuBreakpoints.gridColumnsForWidth(840), 3);
    expect(BumbuBreakpoints.gridColumnsForWidth(1600), 4);
  });

  test('uses larger content padding on wider screens', () {
    expect(BumbuBreakpoints.contentSidePaddingForWidth(320), 16);
    expect(BumbuBreakpoints.contentSidePaddingForWidth(700), 24);
    expect(BumbuBreakpoints.contentSidePaddingForWidth(1000), 32);
    expect(BumbuBreakpoints.contentSidePaddingForWidth(1400), 40);
  });
}
