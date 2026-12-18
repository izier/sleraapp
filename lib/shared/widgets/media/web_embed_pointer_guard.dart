import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'web_embed_pointer_guard_stub.dart'
    if (dart.library.js_interop) 'web_embed_pointer_guard_web.dart'
    as impl;

/// Tracks active modal/popup routes so Web HTML iframe embeds yield pointer
/// events whenever a dialog, bottom sheet, or popup menu opens above them.
class WebEmbedPointerGuard {
  WebEmbedPointerGuard._();

  static final ValueNotifier<bool> modalOpen = ValueNotifier<bool>(false);
  static final Set<Route<dynamic>> _activePopups = <Route<dynamic>>{};

  static void updateRoutePresence(
    Route<dynamic>? route, {
    required bool active,
  }) {
    if (route is! PopupRoute) return;
    if (active) {
      _activePopups.add(route);
    } else {
      _activePopups.remove(route);
    }
    final next = _activePopups.isNotEmpty;
    if (modalOpen.value != next) {
      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final latest = _activePopups.isNotEmpty;
          if (modalOpen.value != latest) {
            modalOpen.value = latest;
          }
        });
      } else {
        modalOpen.value = next;
      }
    }
  }

  @visibleForTesting
  static void resetForTest() {
    _activePopups.clear();
    modalOpen.value = false;
  }
}

/// Navigator observer that keeps [WebEmbedPointerGuard.modalOpen] in sync
/// with pushed/popped [PopupRoute] instances across the app.
class WebModalRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    WebEmbedPointerGuard.updateRoutePresence(route, active: true);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    WebEmbedPointerGuard.updateRoutePresence(route, active: false);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    WebEmbedPointerGuard.updateRoutePresence(route, active: false);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    WebEmbedPointerGuard.updateRoutePresence(oldRoute, active: false);
    WebEmbedPointerGuard.updateRoutePresence(newRoute, active: true);
  }
}

/// Prevents underlying Web platform views (such as YouTube `<iframe>` embeds)
/// from intercepting pointer events on top-layer interactive widgets like
/// floating PiP action buttons.
class WebPointerBarrier extends StatelessWidget {
  const WebPointerBarrier({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return impl.buildWebPointerBarrier(child);
  }
}
