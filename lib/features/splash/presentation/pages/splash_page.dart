import 'package:flutter/material.dart';
import 'package:slera/app/theme/tokens/app_spacing.dart';
import 'package:slera/shared/widgets/loading/loading_widgets.dart';
import 'package:slera/l10n/app_localizations.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppleLoadingIndicator(),
            const SizedBox(height: AppSpacing.base),
            Text(
              t.loadingApp,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
