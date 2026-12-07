import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/core/constants/app_constants.dart';
import 'package:slera/shared/widgets/layout/adaptive_content_width.dart';
import 'package:slera/shared/widgets/layout/slera_breakpoints.dart';
import 'package:slera/shared/widgets/loading/loading_widgets.dart';
import 'package:slera/l10n/app_localizations.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final splashBg = ext.bgColor;
    final screenClass = SleraBreakpoints.of(context);
    final logoSize = switch (screenClass) {
      SleraScreenClass.mini => 72.0,
      SleraScreenClass.compact => 80.0,
      SleraScreenClass.medium => 92.0,
      SleraScreenClass.expanded => 96.0,
      SleraScreenClass.large => 104.0,
    };
    final loaderGap = screenClass.isMini ? AppSpacing.lg : AppSpacing.xl;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: splashBg,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: splashBg,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: splashBg,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                  MediaQuery.sizeOf(context).width,
                  compactPadding: AppSpacing.screenPadding,
                ),
                vertical: AppSpacing.lg,
              ),
              child: AdaptiveContentWidth(
                maxWidth: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      AppConstants.logo,
                      width: logoSize,
                      height: logoSize,
                    ),
                    SizedBox(height: loaderGap),
                    const AppleLoadingIndicator(),
                    const SizedBox(height: AppSpacing.base),
                    Text(
                      t.loadingApp,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subheadline.copyWith(
                        color: ext.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
