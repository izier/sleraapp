import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../app/theme/tokens/app_colors.dart';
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
    this.extendBodyBehindAppBar = true,
    this.statusBarBrightness,
  });

  final Widget body;
  final Widget? appBar;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Widget? drawer;
  final Widget? secondaryPanel;
  final bool maxWidth;
  final bool extendBodyBehindAppBar;
  final Brightness? statusBarBrightness;

  static ScreenType getScreenType(BuildContext context) {
    double width = MediaQuery.sizeOf(context).width;
    if (width < 600) return ScreenType.mobile;
    if (width < 1024) return ScreenType.tablet;
    return ScreenType.desktop;
  }

  @override
  Widget build(BuildContext context) {
    final screenType = getScreenType(context);
    final isDesktop = screenType == ScreenType.desktop;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Ensure status bar is transparent and navigation bar matches app background
    final systemOverlayStyle = SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: statusBarBrightness == Brightness.dark
          ? Brightness.light
          : (statusBarBrightness == Brightness.light
                ? Brightness.dark
                : (isDark ? Brightness.light : Brightness.dark)),
      statusBarBrightness:
          statusBarBrightness ?? (isDark ? Brightness.dark : Brightness.light),
      systemNavigationBarColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      systemNavigationBarDividerColor: AppColors.transparent,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemOverlayStyle,
      child: Scaffold(
        drawer: drawer,
        bottomNavigationBar: !isDesktop ? bottomNavigationBar : null,
        floatingActionButton: floatingActionButton,
        extendBodyBehindAppBar: extendBodyBehindAppBar,
        extendBody: true, // Allows bottom nav to be glass/transparent
        body: Row(
          children: [
            if (isDesktop && drawer != null) drawer!,
            Expanded(
              child: Stack(
                children: [
                  // Main Content
                  Positioned.fill(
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

                  // Adaptive AppBar Overlay
                  if (appBar != null)
                    Positioned(top: 0, left: 0, right: 0, child: appBar!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
