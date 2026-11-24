import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router/route_names.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/feedback/slera_toast.dart';

/// Returns `true` when a signed-in user is active; otherwise prompts the guest
/// to sign in, optionally dismisses the active modal sheet, and navigates to
/// [RouteNames.auth].
bool requireSignedInUser(
  BuildContext context,
  WidgetRef ref, {
  bool popCurrentSheet = false,
}) {
  if (ref.read(authStateProvider).value != null) return true;
  return _promptGuestSignIn(context, popCurrentSheet: popCurrentSheet);
}

/// Same as [requireSignedInUser], usable in static `.show(BuildContext)` entry
/// points without a [WidgetRef].
bool requireSignedInContext(
  BuildContext context, {
  bool popCurrentSheet = false,
}) {
  final isSignedIn =
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(authStateProvider).value !=
      null;
  if (isSignedIn) return true;
  return _promptGuestSignIn(context, popCurrentSheet: popCurrentSheet);
}

bool _promptGuestSignIn(
  BuildContext context, {
  bool popCurrentSheet = false,
}) {
  final t = AppLocalizations.of(context)!;
  final router = GoRouter.maybeOf(context);
  final navigator = Navigator.of(context);
  SleraToast.info(context, t.guestActionRequiresSignIn);
  if (popCurrentSheet && navigator.canPop()) {
    navigator.pop();
  }
  router?.push(RouteNames.auth);
  return false;
}
