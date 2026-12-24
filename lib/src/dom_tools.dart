import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' show VoidCallback;
import 'package:web/web.dart' as web;

/// Hears [type] on [source] until the result is called.
VoidCallback listen(
  web.EventTarget source,
  String type,
  void Function(web.Event event) onEvent, {
  bool capture = false,
}) {
  final JSFunction listener = onEvent.toJS;
  source.addEventListener(
    type,
    listener,
    web.AddEventListenerOptions(passive: type == 'scroll', capture: capture),
  );
  return () => source.removeEventListener(type, listener, capture.toJS);
}

extension type _Address(JSObject _) implements JSObject {
  external String get protocol;
  external String get hostname;
  external String get port;
  external String get pathname;
  external String get search;
  external String get hash;
}

/// The address of the window or of a link. The browser has its parts, so the
/// app does not need the parser of [Uri], which is 13 KB of script.
Uri addressOf(JSObject place) {
  final _Address at = _Address(place);
  String? after(String part) => part.isEmpty ? null : part.substring(1);
  return Uri(
    scheme: at.protocol.substring(0, at.protocol.length - 1),
    host: at.hostname,
    port: int.tryParse(at.port),
    path: at.pathname,
    query: after(at.search),
    fragment: after(at.hash),
  );
}

@JS('decodeURIComponent')
external String _decode(String text);

/// The id in the part of an address after the `#`.
String nameIn(Uri address) {
  try {
    return _decode(address.fragment);
  } on Object {
    return address.fragment;
  }
}

/// The time in an event or a frame, which both count from the same moment.
Duration sinceStart(double milliseconds) =>
    Duration(microseconds: (milliseconds * 1000).round());

/// How a browser scrolls. A reader who asks for less motion gets none.
String scrollBehavior(bool smooth) =>
    smooth && !web.window.matchMedia('(prefers-reduced-motion:reduce)').matches
    ? 'smooth'
    : 'instant';

/// Gives [box] the focus. One that cannot take it can for this time, as the
/// target of a link does. A line of text is selected, as after the Tab key.
void focusBox(web.HTMLElement box, {bool scrolls = true}) {
  if (!box.matches('a[href],button,input,select,textarea,summary,[tabindex]')) {
    box
      ..setAttribute('tabindex', '-1')
      ..addEventListener(
        'blur',
        ((web.Event _) => box.removeAttribute('tabindex')).toJS,
        web.AddEventListenerOptions(once: true),
      );
  }
  box.focus(web.FocusOptions(preventScroll: !scrolls));
  if (box.isA<web.HTMLInputElement>()) (box as web.HTMLInputElement).select();
}
