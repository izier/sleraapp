import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/core/constants/app_constants.dart';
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
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                AppConstants.logo,
                width: 80,
                height: 80,
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppleLoadingIndicator(),
              const SizedBox(height: AppSpacing.base),
              Text(
                t.loadingApp,
                style: AppTypography.subheadline.copyWith(
                  color: ext.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
