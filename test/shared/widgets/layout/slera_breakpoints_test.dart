import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('classifies screen widths into stable device classes', () {
    expect(SleraBreakpoints.classifyWidth(280), SleraScreenClass.mini);
    expect(SleraBreakpoints.classifyWidth(390), SleraScreenClass.compact);
    expect(SleraBreakpoints.classifyWidth(700), SleraScreenClass.medium);
    expect(SleraBreakpoints.classifyWidth(1024), SleraScreenClass.expanded);
    expect(SleraBreakpoints.classifyWidth(1440), SleraScreenClass.large);
  });

  test('uses bottom navigation only for phone-sized widths', () {
    expect(
      SleraBreakpoints.navigationModeForWidth(390),
      SleraNavigationMode.bottom,
    );
    expect(
      SleraBreakpoints.navigationModeForWidth(700),
      SleraNavigationMode.rail,
    );
    expect(
      SleraBreakpoints.navigationModeForWidth(1440),
      SleraNavigationMode.extendedRail,
    );
  });

  test('keeps recipe grid columns bounded and useful', () {
    expect(SleraBreakpoints.gridColumnsForWidth(320), 1);
    expect(SleraBreakpoints.gridColumnsForWidth(840), 3);
    expect(SleraBreakpoints.gridColumnsForWidth(1600), 4);
  });

  test('uses larger content padding on wider screens', () {
    expect(SleraBreakpoints.contentSidePaddingForWidth(320), 16);
    expect(SleraBreakpoints.contentSidePaddingForWidth(700), 24);
    expect(SleraBreakpoints.contentSidePaddingForWidth(1000), 32);
    expect(SleraBreakpoints.contentSidePaddingForWidth(1400), 40);
  });
}
