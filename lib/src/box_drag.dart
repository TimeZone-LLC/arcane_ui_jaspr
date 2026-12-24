import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:web/web.dart' as web;

extension on web.MouseEvent {
  // package:web reads whole pixels and throws on a part of one.
  @JS('clientX')
  external double get left;
  @JS('clientY')
  external double get top;
}

/// A pointer that is down on a box.
class _Press {
  final web.Element box;
  final int pointer;
  final double left, top;
  BoxDrag drag;
  bool drags = false;
  _Press(this.box, web.PointerEvent event, this.drag)
    : pointer = event.pointerId,
      left = event.left,
      top = event.top;

  PointerSpot spot(web.PointerEvent event) => PointerSpot(
    event.left,
    event.top,
    at: sinceStart(event.timeStamp),
    drags: drags,
  );

  bool passes(web.PointerEvent event) {
    final double x = drag.along == Axis.vertical ? 0 : event.left - left;
    final double y = drag.along == Axis.horizontal ? 0 : event.top - top;
    return x * x + y * y >= drag.slack * drag.slack;
  }

  void end([web.PointerEvent? event]) {
    _presses.remove(this);
    if (drags) _dragged = box;
    drag.onRelease?.call(event == null ? null : spot(event));
  }
}

final List<_Press> _presses = [];

/// The box of the last drag, until the next press. The click that follows the
/// release taps nothing in it.
web.Element? _dragged;

bool _watches = false;

/// Hears each press before any box does, and each click before and after.
void _watchPage() {
  if (_watches) return;
  _watches = true;
  listen(web.document, 'pointerdown', (_) => _dragged = null, capture: true);
  listen(web.document, 'click', (event) {
    // The way of the event, as a tap may have taken its target off the page.
    final List<web.EventTarget> way = event.composedPath().toDart;
    final web.NodeList boxes = web.document.querySelectorAll('[data-outside]');
    for (int i = 0; i < boxes.length; i++) {
      final web.Element box = boxes.item(i)! as web.Element;
      if (!way.contains(box)) box.dispatchEvent(web.Event('outside'));
    }
  });
  listen(web.document, 'click', (event) {
    final web.Element? box = _dragged;
    // A click from the keyboard has no count.
    if (box == null ||
        (event as web.MouseEvent).detail == 0 ||
        !box.contains(event.target as web.Node?)) {
      return;
    }
    event
      ..preventDefault()
      ..stopPropagation();
  }, capture: true);
}

_Press? _pressOn(web.PointerEvent event) {
  final web.Element box = event.currentTarget! as web.Element;
  for (final _Press press in _presses) {
    if (press.box == box) return press;
  }
  return null;
}

/// The events with which a box follows a pointer.
Map<String, h.EventCallback> pointerEvents(StyledBox box) {
  final BoxDrag? drag = box.drag;
  final ValueChanged<bool>? onHover = box.onHover;
  final VoidCallback? onTapOutside = box.onTapOutside;
  if (drag != null || onTapOutside != null) _watchPage();
  return {
    if (onTapOutside != null) 'outside': (_) => onTapOutside(),
    if (onHover != null)
      'pointerenter': (event) {
        if (_rests(event)) onHover(true);
      },
    if (onHover != null || drag != null)
      'pointerleave': (event) {
        if (drag != null) _follow(event, drag);
        if (onHover != null && _rests(event)) onHover(false);
      },
    if (drag != null) ...{
      'pointerdown': (event) => _press(event as web.PointerEvent, drag),
      for (final String type in const [
        'pointermove',
        'pointerup',
        'pointercancel',
        'lostpointercapture',
      ])
        type: (event) => _follow(event, drag),
    },
  };
}

bool _rests(web.Event event) =>
    (event as web.PointerEvent).pointerType != 'touch';

void _press(web.PointerEvent event, BoxDrag drag) {
  if (event.button != 0) return;
  _presses.removeWhere((press) => !press.box.isConnected);
  if (_pressOn(event) case final _Press held) {
    // A second finger. The first one is gone where a new one leads.
    if (held.pointer != event.pointerId && !event.isPrimary) return;
    held
      ..drag = drag
      ..end();
  }
  final _Press press = _Press(event.currentTarget! as web.Element, event, drag);
  _presses.add(press);
  drag.onPress?.call(press.spot(event));
}

void _follow(web.Event any, BoxDrag drag) {
  final web.PointerEvent event = any as web.PointerEvent;
  final _Press? press = _pressOn(event);
  if (press == null || press.pointer != event.pointerId) return;
  press.drag = drag;
  switch (event.type) {
    case 'pointerup':
      press.end(event);
    case 'pointercancel':
      press.end();
    case 'pointerleave':
      if (!press.drags) press.end();
    case 'lostpointercapture':
      // A finger belongs to what it touches first, until the box takes it.
      if (event.target == press.box) press.end();
    default:
      // The release was where the page does not hear it.
      if (event.buttons == 0) {
        press.end();
        return;
      }
      if (!press.drags && press.passes(event)) {
        press.drags = true;
        // From the press on, the capture would take the tap from a link.
        press.box.setPointerCapture(press.pointer);
        for (final _Press other in _presses.toList()) {
          if (other != press && other.pointer == press.pointer) other.end();
        }
      }
      drag.onMove?.call(press.spot(event));
  }
}
