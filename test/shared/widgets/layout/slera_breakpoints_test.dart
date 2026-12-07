import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('classifies screen widths into stable device classes', () {
    expect(SleraBreakpoints.miniMax, 359);
    expect(SleraBreakpoints.classifyWidth(280), SleraScreenClass.mini);
    expect(SleraBreakpoints.classifyWidth(320), SleraScreenClass.mini);
    expect(SleraBreakpoints.classifyWidth(359), SleraScreenClass.mini);
    expect(SleraBreakpoints.classifyWidth(360), SleraScreenClass.compact);
    expect(SleraBreakpoints.classifyWidth(390), SleraScreenClass.compact);
    expect(SleraBreakpoints.classifyWidth(599), SleraScreenClass.compact);
    expect(SleraBreakpoints.classifyWidth(600), SleraScreenClass.medium);
    expect(SleraBreakpoints.classifyWidth(700), SleraScreenClass.medium);
    expect(SleraBreakpoints.classifyWidth(839), SleraScreenClass.medium);
    expect(SleraBreakpoints.classifyWidth(840), SleraScreenClass.expanded);
    expect(SleraBreakpoints.classifyWidth(1024), SleraScreenClass.expanded);
    expect(SleraBreakpoints.classifyWidth(1199), SleraScreenClass.expanded);
    expect(SleraBreakpoints.classifyWidth(1200), SleraScreenClass.large);
    expect(SleraBreakpoints.classifyWidth(1440), SleraScreenClass.large);
  });

  test('exposes canonical modal maxWidth and isMediumUp helper', () {
    expect(SleraBreakpoints.dialogMaxWidth, 440.0);
    expect(SleraBreakpoints.bottomSheetMaxWidth, 600.0);
    expect(SleraBreakpoints.isMediumUp(320), isFalse);
    expect(SleraBreakpoints.isMediumUp(599), isFalse);
    expect(SleraBreakpoints.isMediumUp(600), isTrue);
    expect(SleraBreakpoints.isMediumUp(1440), isTrue);
  });

  test('exposes semantic desktop width tokens and isDesktop helper', () {
    expect(SleraBreakpoints.feedColumnMaxWidth, 600.0);
    expect(SleraBreakpoints.rightSidebarWidth, 300.0);
    expect(SleraBreakpoints.homeContainerMaxWidth, 1000.0);
    expect(SleraBreakpoints.searchExploreMaxWidth, 1180.0);
    expect(SleraBreakpoints.profileMaxWidth, 935.0);
    expect(SleraBreakpoints.workspaceMaxWidth, 1200.0);
    expect(SleraBreakpoints.searchBarMaxWidth, 560.0);
    expect(SleraBreakpoints.desktopModalMaxWidth, 540.0);
    expect(SleraBreakpoints.isDesktop(839), isFalse);
    expect(SleraBreakpoints.isDesktop(840), isTrue);
    expect(SleraBreakpoints.isDesktop(1440), isTrue);
  });

  test('uses bottom navigation only for phone-sized widths', () {
    expect(
      SleraBreakpoints.navigationModeForWidth(320),
      SleraNavigationMode.bottom,
    );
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
