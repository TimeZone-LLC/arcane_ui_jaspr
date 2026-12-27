import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'live_page.dart';

final ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// A page of the workbench that [build] draws anew after each [change].
class Bench {
  final ClientTester tester;
  final Widget Function() build;
  void Function(VoidCallback change)? _set;
  late PageWindow window;
  Bench(this.tester, this.build);

  Future<void> show({bool mirrored = false}) async {
    tester.pumpComponent(
      ArcaneApp(
        child: WorkPage(
          theme: _theme,
          rightToLeft: mirrored,
          child: Live(
            () => Builder(
              builder: (context) {
                window = PageWindow.of(context);
                return build();
              },
            ),
            (set) => _set = set,
          ),
        ),
      ),
    );
    await frames(3);
  }

  Future<void> change(VoidCallback change) async {
    _set!(change);
    await frames(3);
  }
}

List<web.HTMLElement> all(String selector, [web.Element? inside]) {
  final web.NodeList found = inside == null
      ? web.document.querySelectorAll(selector)
      : inside.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

/// The id of what has the focus.
String get focused => web.document.activeElement?.id ?? '';

/// Presses a key where the focus is, and returns whether the page used it.
Future<bool> key(
  String name, {
  bool shift = false,
  bool control = false,
  bool alt = false,
}) async {
  // Boxes hear of a new focus a moment later.
  await Future<void>.delayed(Duration.zero);
  final web.KeyboardEvent press = web.KeyboardEvent(
    'keydown',
    web.KeyboardEventInit(
      key: name,
      shiftKey: shift,
      ctrlKey: control && !_isApple,
      metaKey: control && _isApple,
      altKey: alt,
      bubbles: true,
      cancelable: true,
    ),
  );
  web.document.activeElement!.dispatchEvent(press);
  await frames();
  return press.defaultPrevented;
}

final bool _isApple = web.window.navigator.platform.contains('Mac');

/// Clicks a box, with Ctrl or Cmd held if it adds [more].
Future<void> press(String id, {bool shift = false, bool more = false}) async {
  click(
    id,
    web.MouseEventInit(
      bubbles: true,
      cancelable: true,
      detail: 1,
      shiftKey: shift,
      ctrlKey: more && !_isApple,
      metaKey: more && _isApple,
    ),
  );
  await frames();
}

/// Sends an event of a pointer to [box], or to what is at the place.
void point(
  String type,
  double x,
  double y, {
  web.Element? box,
  String kind = 'mouse',
  int button = 0,
}) {
  final bool up = type == 'pointerup';
  final web.PointerEventInit init = web.PointerEventInit(
    bubbles: true,
    cancelable: true,
    buttons: up ? 0 : 1,
    button: button,
    pointerId: 1,
    isPrimary: true,
    pointerType: kind,
  );
  // The types of package:web only take whole pixels.
  (init as JSObject)
    ..['clientX'] = x.toJS
    ..['clientY'] = y.toJS;
  (box ?? web.document.elementFromPoint(x, y) ?? web.document.body!)
      .dispatchEvent(web.PointerEvent(type, init));
}

web.DOMRect areaOf(web.Element box) => box.getBoundingClientRect();

/// Drags [from] to a place of the window in a few steps. The pointer stays
/// down unless it [drops].
Future<void> dragTo(
  web.Element from,
  double x,
  double y, {
  bool drops = true,
  String kind = 'mouse',
}) async {
  final web.DOMRect area = areaOf(from);
  final double startX = area.left + area.width / 2;
  final double startY = area.top + area.height / 2;
  point('pointerdown', startX, startY, box: from, kind: kind);
  for (int step = 1; step <= 4; step++) {
    point(
      'pointermove',
      startX + (x - startX) * step / 4,
      startY + (y - startY) * step / 4,
      box: from,
      kind: kind,
    );
    await frames(1);
  }
  if (!drops) return;
  point('pointerup', x, y, box: from, kind: kind);
  await frames(3);
}
