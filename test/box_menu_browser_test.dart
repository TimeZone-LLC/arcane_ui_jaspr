@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart' show Bench, all, areaOf, point;
import 'support/live_page.dart';

web.MouseEventInit _held({
  bool shift = false,
  bool control = false,
  bool meta = false,
  int detail = 1,
}) => web.MouseEventInit(
  bubbles: true,
  cancelable: true,
  detail: detail,
  shiftKey: shift,
  ctrlKey: control,
  metaKey: meta,
);

/// Presses a key at a box, and returns whether the browser was kept from what
/// it does then.
bool _key(String id, String key, {bool shift = false, bool repeat = false}) {
  final web.KeyboardEvent press = web.KeyboardEvent(
    'keydown',
    web.KeyboardEventInit(
      key: key,
      shiftKey: shift,
      repeat: repeat,
      bubbles: true,
      cancelable: true,
    ),
  );
  one(id).dispatchEvent(press);
  return press.defaultPrevented;
}

/// Asks for a menu as the platform does, and returns whether it was kept from
/// showing its own.
bool _ask(String id, {int x = 20, int y = 30}) {
  final web.PointerEvent ask = web.PointerEvent(
    'contextmenu',
    web.PointerEventInit(
      bubbles: true,
      cancelable: true,
      button: 2,
      clientX: x,
      clientY: y,
    ),
  );
  one(id).dispatchEvent(ask);
  return ask.defaultPrevented;
}

/// Takes the finger off a box, and returns whether the browser was kept from
/// the mouse events that it sends after that.
bool _lift(String id) {
  final web.Event lift = web.Event(
    'touchend',
    web.EventInit(bubbles: true, cancelable: true),
  );
  one(id).dispatchEvent(lift);
  return lift.defaultPrevented;
}

void main() {
  late List<String> asked;
  setUp(() => asked = []);

  ValueChanged<PointerSpot> note(String name) =>
      (PointerSpot spot) => asked.add(
        '$name ${spot.x.round()},${spot.y.round()}${spot.touch ? ' touch' : ''}',
      );

  /// A box with a menu, a control, a field and a box inside with its own.
  void show(ClientTester tester, {VoidCallback? onTap}) => showPage(tester, [
    StyledBox(
      id: 'outer',
      onMenu: note('outer'),
      styles: const [BoxStyle(padding: Insets.all(Length.px(10)))],
      children: [
        StyledBox(
          id: 'control',
          tag: BoxTag.button,
          onTap: onTap ?? () => asked.add('tap'),
          styles: const [
            BoxStyle(width: Length.px(100), height: Length.px(28)),
          ],
          children: const [TextRun('Open')],
        ),
        const StyledField(id: 'field'),
        StyledBox(
          id: 'inner',
          onMenu: note('inner'),
          children: const [
            StyledBox(id: 'deep', tag: BoxTag.button, children: [TextRun('x')]),
          ],
        ),
      ],
    ),
    const StyledBox(id: 'elsewhere', children: [TextRun('Elsewhere')]),
  ]);

  testClient('a right press asks the innermost box', (tester) async {
    show(tester);
    expect(_ask('control'), isTrue);
    expect(_ask('deep', x: 7, y: 8), isTrue);
    expect(asked, ['outer 20,30', 'inner 7,8']);
    expect(_ask('elsewhere'), isFalse);
    expect(_ask('field'), isFalse, reason: 'a text has a menu of its own');
    expect(asked, hasLength(2));
  });

  testClient('the keys ask at the control with the focus, once', (
    tester,
  ) async {
    show(tester);
    final web.DOMRect area = areaOf(one('control'));
    final String at = '${area.left.round()},${area.bottom.round()}';
    expect(_key('control', 'ContextMenu'), isTrue);
    expect(asked, ['outer $at']);
    expect(_key('control', 'ContextMenu', repeat: true), isTrue);
    expect(_ask('control'), isTrue, reason: 'what Windows sends for the key');
    expect(asked, hasLength(1));
    expect(_key('control', 'F10'), isFalse);
    expect(_key('control', 'F10', shift: true), isTrue);
    expect(asked, ['outer $at', 'outer $at']);
    expect(_key('field', 'ContextMenu'), isFalse);
  });

  testClient('a finger that rests asks, and its release taps nothing', (
    tester,
  ) async {
    show(tester);
    final web.HTMLElement control = one('control');
    point('pointerdown', 25, 26, box: control, kind: 'touch');
    await until(() => asked.isNotEmpty);
    expect(asked, ['outer 25,26 touch']);
    expect(_ask('control'), isTrue, reason: 'what Android sends as well');
    point('pointerup', 25, 26, box: control, kind: 'touch');
    expect(_lift('control'), isTrue, reason: 'a mouse press would follow');
    expect(click('control'), isTrue);
    expect(asked, hasLength(1));
    point('pointerdown', 25, 26, box: control, kind: 'touch');
    point('pointerup', 25, 26, box: control, kind: 'touch');
    expect(_lift('control'), isFalse);
    click('control');
    expect(asked.last, 'tap');
  });

  testClient('a finger that scrolls and a mouse ask nothing', (tester) async {
    show(tester);
    final web.HTMLElement control = one('control');
    point('pointerdown', 25, 26, box: control, kind: 'touch');
    point('pointermove', 25, 40, box: control, kind: 'touch');
    point('pointerdown', 25, 26, box: control);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    expect(asked, isEmpty);
  });

  testClient('a tap with keys held can do something else', (tester) async {
    final List<String> taps = [];
    showPage(tester, [
      StyledBox(
        id: 'row',
        tag: BoxTag.button,
        onTap: () => taps.add('tap'),
        onHeldTap: (HeldKeys keys) => taps.add(
          [
            if (keys.shift) 'shift',
            if (keys.control) 'control',
            if (keys.meta) 'meta',
          ].join('+'),
        ),
        children: const [TextRun('Row')],
      ),
    ]);
    click('row');
    click('row', _held(shift: true));
    click('row', _held(control: true, shift: true));
    click('row', _held(meta: true));
    click('row', _held(control: true, detail: 0));
    expect(taps, ['tap', 'shift', 'shift+control', 'meta', 'tap']);
  });

  testClient('a link with a tap stays on the page', (tester) async {
    int taps = 0;
    showPage(tester, [
      StyledBox(
        id: 'link',
        tag: BoxTag.a,
        href: '#there',
        onTap: () => taps++,
        children: const [TextRun('There')],
      ),
      const StyledBox(
        id: 'plain',
        tag: BoxTag.a,
        href: '#there',
        children: [TextRun('There')],
      ),
    ]);
    expect(click('link'), isTrue);
    // The click that Enter makes has no count.
    expect(click('link', _held(detail: 0)), isTrue);
    expect(taps, 2);
    expect(click('link', _held(control: true)), isFalse);
    expect(click('link', _held(meta: true)), isFalse);
    expect(click('link', _held(shift: true)), isFalse);
    expect(taps, 2, reason: 'the browser opens the link elsewhere');
    expect(click('plain'), isFalse);
  });

  testClient('keys have names of their own', (tester) async {
    final List<BoxKey> keys = [];
    showPage(tester, [
      StyledBox(
        id: 'box',
        tabIndex: 0,
        onKey: (KeyPress press) {
          keys.add(press.key);
          return true;
        },
      ),
    ]);
    for (final String key in ['Delete', 'Backspace', 'F2', 'ContextMenu']) {
      expect(_key('box', key), isTrue);
    }
    expect(keys, [
      BoxKey.delete,
      BoxKey.backspace,
      BoxKey.f2,
      BoxKey.contextMenu,
    ]);
  });

  testClient('a menu can hang at a place of the window', (tester) async {
    PointerSpot? at;
    final List<bool> turns = [];
    late final Bench bench;
    bench = Bench(
      tester,
      () => StyledBox(
        children: [
          const StyledBox(
            id: 'row',
            tag: BoxTag.button,
            children: [TextRun('Row')],
          ),
          ArcaneDropdownMenu(
            trigger: Button(label: 'More', onPressed: () {}),
            isOpen: at == null ? null : true,
            at: at,
            onOpenChange: (bool open) => bench.change(() {
              turns.add(open);
              if (!open) at = null;
            }),
            items: [MenuItemAction(label: 'Copy', onSelect: () {})],
          ),
        ],
      ),
    );
    await bench.show();
    one('row').focus();
    await bench.change(
      () => at = const PointerSpot(120, 90, at: Duration.zero),
    );
    await until(
      () => all('[role=menuitem]').any((item) => item.checkVisibility()),
    );
    await frames(3);
    final web.DOMRect menu = areaOf(all('[role=menu]').first);
    expect(menu.left, closeTo(120, 12));
    expect(menu.top, closeTo(90, 12));
    all('[role=menuitem]').first.click();
    await frames(4);
    expect(turns, [false]);
    expect(web.document.activeElement, one('row'));
  });
}
