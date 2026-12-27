import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:web/web.dart' as web;

/// Keeps a layer beside its place while it is on the page.
class LayerPlace {
  late a.AreaLayer _layer;
  web.HTMLElement? _box;
  int? _frame;
  a.VoidCallback? _stop;

  void attach(h.BuildContext context, a.AreaLayer layer) {
    _layer = layer;
    late final web.Element root;
    context.visitChildElements((child) {
      root = (child as h.RenderObjectElement).renderObject.node! as web.Element;
    });
    final web.HTMLElement box = _box = root as web.HTMLElement;
    box.showPopover();
    _stop = listen(box, 'mousedown', (event) {
      if (_layer.keepsFocus) event.preventDefault();
    });
    _place();
    _wait();
  }

  void _wait() => _frame = web.window.requestAnimationFrame(
    ((JSNumber _) {
      if (_box == null) return;
      _place();
      _wait();
    }).toJS,
  );

  void update(a.AreaLayer layer) {
    _layer = layer;
    _place();
  }

  void _set(String name, String value) {
    final web.CSSStyleDeclaration style = _box!.style;
    if (style.getPropertyValue(name) != value) style.setProperty(name, value);
  }

  void _place() {
    final web.HTMLElement? box = _box;
    if (box == null) return;
    final a.BoxArea? area = _layer.area();
    _set('visibility', area == null ? 'hidden' : 'visible');
    if (area == null) return;
    // A keyboard on the screen of a phone covers the lower part of the page.
    final web.VisualViewport? seen = web.window.visualViewport;
    final double left = seen?.offsetLeft ?? 0, top = seen?.offsetTop ?? 0;
    final double width = math.min(
      seen?.width ?? double.infinity,
      web.document.documentElement!.clientWidth * 1.0,
    );
    final double height = seen?.height ?? web.window.innerHeight * 1.0;
    _set('max-width', '${math.max(0.0, width - 16)}px');
    _set(
      'min-width',
      _layer.spans ? '${math.min(area.width, width - 16)}px' : '0px',
    );
    // The larger side has the room, so nothing covers the place itself.
    final double above = area.top - top, below = top + height - area.bottom;
    final bool beside =
        _layer.position == a.FloatingPosition.left ||
        _layer.position == a.FloatingPosition.right;
    final double room = beside
        ? height
        : math.max(above, below) - _layer.offset;
    _set('max-height', '${math.max(0.0, room - (beside ? 16 : 8))}px');
    final ({double left, double top}) point = a.placeFloating(
      anchor: (
        left: area.left - left,
        top: area.top - top,
        width: area.width,
        height: area.height,
      ),
      width: box.offsetWidth * 1.0,
      height: box.offsetHeight * 1.0,
      viewportWidth: width,
      viewportHeight: height,
      position: _layer.position,
      offset: _layer.offset,
      rtl: web.window.getComputedStyle(box).direction == 'rtl',
    );
    _set('left', '${left + point.left}px');
    _set('top', '${top + point.top}px');
  }

  void dispose() {
    _box = null;
    if (_frame case final int frame) web.window.cancelAnimationFrame(frame);
    _stop?.call();
  }
}
