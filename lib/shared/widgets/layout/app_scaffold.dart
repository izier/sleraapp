import 'package:flutter/material.dart';
import '../../../app/theme/tokens/app_spacing.dart';

enum ScreenType { mobile, tablet, desktop }

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.drawer,
    this.secondaryPanel,
    this.maxWidth = true,
  });
  final Widget body;
  final Widget? appBar;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Widget? drawer;
  final Widget? secondaryPanel;
  final bool maxWidth;

  static ScreenType getScreenType(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    if (width < 600) return ScreenType.mobile;
    if (width < 1024) return ScreenType.tablet;
    return ScreenType.desktop;
  }

  @override
  Widget build(BuildContext context) {
    final screenType = getScreenType(context);
    final isDesktop = screenType == ScreenType.desktop;

    return Scaffold(
      drawer: drawer,
      bottomNavigationBar: !isDesktop ? bottomNavigationBar : null,
      floatingActionButton: floatingActionButton,
      body: Row(
        children: [
          if (isDesktop && drawer != null) drawer!,
          Expanded(
            child: Column(
              children: [
                appBar ?? const SizedBox.shrink(),
                if (appBar != null)
                  const SizedBox.shrink(), // Dummy to keep structure if needed, but appBar is usually handled by Scaffold
                // Actually, AdaptiveAppBar is a PreferredSizeWidget, but here it's used in a Column.
                // If appBar is provided, we just show it.
                ?appBar,
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: maxWidth ? 1200 : double.infinity,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: body),
                          if (isDesktop && secondaryPanel != null)
                            Expanded(
                              flex: 1,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  left: AppSpacing.lg,
                                ),
                                child: secondaryPanel!,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
