import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slera/app/theme/tokens/app_spacing.dart';
import 'package:slera/core/constants/app_constants.dart';
import 'package:slera/services/audio/sound_service.dart';
import 'package:slera/shared/widgets/loading/loading_widgets.dart';
import 'package:slera/l10n/app_localizations.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Web browsers enforce Autoplay Policy requiring a user gesture before playing audio
      if (!kIsWeb) {
        ref.read(soundServiceProvider).play(
              SleraSound.brandSonicLogo,
              haptic: SleraHaptic.light,
            );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final splashBg = theme.scaffoldBackgroundColor;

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
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
