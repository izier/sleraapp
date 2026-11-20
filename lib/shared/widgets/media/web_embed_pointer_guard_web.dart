import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

const String _barrierViewType = 'slera-web-pointer-barrier';
bool _barrierRegistered = false;

void _ensureBarrierRegistered() {
  if (_barrierRegistered) return;
  _barrierRegistered = true;
  ui_web.platformViewRegistry.registerViewFactory(_barrierViewType, (int id) {
    return web.HTMLDivElement()
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.backgroundColor = 'transparent'
      ..style.pointerEvents = 'auto';
  });
}

Widget buildWebPointerBarrier(Widget child) {
  _ensureBarrierRegistered();
  return Stack(
    fit: StackFit.passthrough,
    children: [
      const Positioned.fill(
        child: IgnorePointer(
          child: HtmlElementView(viewType: _barrierViewType),
        ),
      ),
      child,
    ],
  );
}
