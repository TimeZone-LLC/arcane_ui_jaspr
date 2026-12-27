import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/src/box_drag.dart';
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:web/web.dart' as web;

/// A finger that rests on a box with a menu.
class _Hold {
  final web.PointerEvent press;
  final web.Element box;
  final ValueChanged<PointerSpot> onMenu;
  late final Timer _timer;
  late final List<VoidCallback> _stops;

  _Hold(this.press, this.box, this.onMenu) {
    _timer = Timer(const Duration(milliseconds: 500), _ask);
    _stops = [
      listen(web.document, 'pointermove', (event) {
        final web.PointerEvent move = event as web.PointerEvent;
        final double x = move.left - press.left, y = move.top - press.top;
        if (x * x + y * y > 100) end();
      }, capture: true),
      for (final String type in const ['pointerup', 'pointercancel'])
        listen(web.document, type, (_) => end(), capture: true),
    ];
  }

  void _ask() {
    end();
    if (!box.isConnected) return;
    _answered = true;
    swallowClick(box);
    onMenu(spotOf(press));
  }

  void end() {
    if (_hold == this) _hold = null;
    _timer.cancel();
    for (final VoidCallback stop in _stops) {
      stop();
    }
  }
}

_Hold? _hold;

/// Whether a box has answered before the platform came with its own menu,
/// which some do as late as the release of the key or the finger.
bool _answered = false;

bool _watches = false;

void _watchPage() {
  if (_watches) return;
  _watches = true;
  listen(web.document, 'pointerdown', (_) => _answered = false, capture: true);
  listen(web.document, 'keydown', (event) {
    if (!(event as web.KeyboardEvent).repeat) _answered = false;
  }, capture: true);
  listen(web.document, 'contextmenu', (event) {
    if (!_answered) return;
    event
      ..preventDefault()
      ..stopPropagation();
  }, capture: true);
  // The mouse events that would follow take the focus out of the menu.
  listen(web.document, 'touchend', (event) {
    if (_answered && event.cancelable) event.preventDefault();
  }, capture: true);
}

/// Whether what the reader points at has a menu of its own: a field for text,
/// or a popup that only hangs from a part of the box.
bool _isElsewhere(web.Event event) {
  final web.EventTarget? target = event.target;
  if (takesText(target)) return true;
  final web.Element box = event.currentTarget! as web.Element;
  final web.Element? popup = (target as web.Element?)?.closest(
    '[popover],dialog',
  );
  return popup != null && popup != box && box.contains(popup);
}

/// The events with which a pointer asks a box for its menu.
Map<String, h.EventCallback> menuEvents(ValueChanged<PointerSpot> onMenu) {
  _watchPage();
  return {
    'contextmenu': (event) {
      if (event.defaultPrevented || _isElsewhere(event)) return;
      event
        ..preventDefault()
        ..stopPropagation();
      _hold?.end();
      final web.MouseEvent press = event as web.MouseEvent;
      onMenu(spotOf(press));
    },
    'pointerdown': (event) {
      final web.PointerEvent press = event as web.PointerEvent;
      // The box further in has taken this one.
      if (_hold?.press == press) return;
      _hold?.end();
      if (press.pointerType != 'touch' ||
          !press.isPrimary ||
          _isElsewhere(press)) {
        return;
      }
      _hold = _Hold(press, press.currentTarget! as web.Element, onMenu);
    },
  };
}

/// Asks a box for its menu if a key does that.
void askByKey(web.Event event, ValueChanged<PointerSpot> onMenu) {
  final web.KeyboardEvent press = event as web.KeyboardEvent;
  final bool asks =
      press.key == 'ContextMenu' || press.key == 'F10' && press.shiftKey;
  if (!asks || press.defaultPrevented || _isElsewhere(press)) return;
  press
    ..preventDefault()
    ..stopPropagation();
  _answered = true;
  if (press.repeat) return;
  final web.Element control = press.target! as web.Element;
  final web.DOMRect area = control.getBoundingClientRect();
  onMenu(
    PointerSpot(
      control.matches(':dir(rtl)') ? area.right : area.left,
      area.bottom,
      at: sinceStart(press.timeStamp),
    ),
  );
}
