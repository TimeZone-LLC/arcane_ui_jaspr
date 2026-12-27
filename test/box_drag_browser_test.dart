@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

/// Writes down what a box hears, one word for each call.
class _Notes {
  final List<String> all = [];
  final List<Duration> times = [];

  String _spot(PointerSpot spot) {
    times.add(spot.at);
    return '${spot.x},${spot.y}${spot.drags ? ' drags' : ''}';
  }

  BoxDrag drag({double slack = 6, Axis? along, String name = ''}) => BoxDrag(
    slack: slack,
    along: along,
    onPress: (spot) => all.add('${name}press ${_spot(spot)}'),
    onMove: (spot) => all.add('${name}move ${_spot(spot)}'),
    onRelease: (spot) =>
        all.add('${name}release ${spot == null ? '-' : _spot(spot)}'),
  );
}

/// The pointer of a second finger.
const int _second = 8;

void _point(
  String id,
  String type,
  double x,
  double y, {
  int buttons = 1,
  int button = 0,
  int pointer = 1,
  String kind = 'mouse',
}) {
  final web.PointerEventInit init = web.PointerEventInit(
    bubbles: type != 'pointerenter' && type != 'pointerleave',
    cancelable: true,
    buttons: buttons,
    button: button,
    pointerId: pointer,
    isPrimary: pointer != _second,
    pointerType: kind,
  );
  // The types of package:web only take whole pixels.
  (init as JSObject)
    ..['clientX'] = x.toJS
    ..['clientY'] = y.toJS;
  one(id).dispatchEvent(web.PointerEvent(type, init));
}

Future<void> _show(ClientTester tester, List<Widget> boxes) async {
  tester.pumpComponent(StyledApp(child: StyledBox(children: boxes)));
  await pumpEventQueue();
}

void main() {
  testClient('a drag is told from its press to its release', (tester) async {
    final _Notes notes = _Notes();
    await _show(tester, [
      StyledBox(
        id: 'row',
        drag: notes.drag(),
        children: const [TextRun('Row')],
      ),
    ]);
    _point('row', 'pointermove', 1, 1, buttons: 0);
    _point('row', 'pointerdown', 10.5, 20.25);
    _point('row', 'pointermove', 12.5, 20.25);
    _point('row', 'pointermove', 16.5, 20.25);
    _point('row', 'pointermove', 11.5, 20.25);
    _point('row', 'pointerup', 11, 21, buttons: 0);
    _point('row', 'pointermove', 50, 21, buttons: 0);
    expect(notes.all, [
      'press 10.5,20.25',
      'move 12.5,20.25',
      'move 16.5,20.25 drags',
      'move 11.5,20.25 drags',
      'release 11,21 drags',
    ]);
    expect(notes.times, orderedEquals([...notes.times]..sort()));
    expect(
      (notes.times.last.inMilliseconds - web.window.performance.now()).abs(),
      lessThan(1000),
    );
  });

  testClient('a press that stays is a tap', (tester) async {
    final _Notes notes = _Notes();
    await _show(tester, [
      StyledBox(
        id: 'row',
        drag: notes.drag(),
        children: [
          StyledBox(
            tag: BoxTag.a,
            id: 'link',
            href: '#there',
            onTap: () => notes.all.add('tap'),
          ),
        ],
      ),
    ]);
    _point('link', 'pointerdown', 10, 10);
    _point('link', 'pointermove', 12, 12);
    _point('link', 'pointerup', 12, 12, buttons: 0);
    expect(click('link'), isTrue);
    expect(notes.all, ['press 10,10', 'move 12,12', 'release 12,12', 'tap']);
  });

  testClient('the click after a drag taps nothing', (tester) async {
    final _Notes notes = _Notes();
    await _show(tester, [
      StyledBox(
        id: 'row',
        drag: notes.drag(),
        onTap: () => notes.all.add('row'),
        children: [
          StyledBox(
            tag: BoxTag.a,
            id: 'link',
            href: '#there',
            onTap: () => notes.all.add('tap'),
          ),
        ],
      ),
      StyledBox(
        tag: BoxTag.a,
        id: 'other',
        href: '#there',
        onTap: () => notes.all.add('other'),
      ),
    ]);
    void drag() {
      _point('link', 'pointerdown', 10, 10);
      _point('link', 'pointermove', 30, 10);
      _point('link', 'pointerup', 30, 10, buttons: 0);
      notes.all.clear();
    }

    drag();
    expect(click('link'), isTrue);
    expect(notes.all, isEmpty);
    expect(click('row'), isTrue);
    expect(notes.all, isEmpty);
    expect(
      click('link', web.MouseEventInit(bubbles: true, cancelable: true)),
      isTrue,
    );
    expect(click('other'), isTrue);
    expect(notes.all, ['tap', 'other']);
    drag();
    _point('link', 'pointerdown', 10, 10);
    _point('link', 'pointerup', 10, 10, buttons: 0);
    notes.all.clear();
    expect(click('link'), isTrue);
    expect(notes.all, ['tap']);
  });

  testClient('a drag that is broken off ends without a spot', (tester) async {
    final _Notes notes = _Notes();
    await _show(tester, [StyledBox(id: 'row', drag: notes.drag())]);
    void press() {
      _point('row', 'pointerdown', 0, 0);
      notes.all.clear();
    }

    press();
    _point('row', 'pointerleave', 3, 0, buttons: 0);
    _point('row', 'pointermove', 3, 0);
    expect(notes.all, ['release -']);

    press();
    _point('row', 'pointermove', 9, 0);
    _point('row', 'pointerleave', 9, 0);
    _point('row', 'pointermove', 90, 0);
    expect(notes.all, ['move 9,0 drags', 'move 90,0 drags']);
    _point('row', 'pointercancel', 0, 0);
    expect(notes.all.last, 'release -');

    press();
    _point('row', 'pointermove', 9, 0);
    _point('row', 'pointermove', 30, 0, buttons: 0);
    expect(notes.all, ['move 9,0 drags', 'release -']);

    press();
    _point('row', 'pointerdown', 5, 5);
    expect(notes.all, ['release -', 'press 5,5']);
  });

  testClient('a drag begins outside of a small box', (tester) async {
    final _Notes notes = _Notes();
    await _show(tester, [
      StyledBox(id: 'mark', drag: notes.drag()),
      const StyledBox(id: 'beside'),
    ]);
    // The first move of a quick hand is already past the box.
    _point('mark', 'pointerdown', 0, 0);
    _point('mark', 'pointerleave', 40, 0);
    _point('mark', 'pointermove', 60, 0);
    _point('mark', 'pointerup', 60, 0, buttons: 0);
    expect(notes.all, [
      'press 0,0',
      'move 40,0 drags',
      'move 60,0 drags',
      'release 60,0 drags',
    ]);

    notes.all.clear();
    _point('mark', 'pointerdown', 0, 0);
    _point('mark', 'pointerleave', 3, 0);
    _point('beside', 'pointermove', 5, 0);
    _point('beside', 'pointermove', 9, 0);
    _point('mark', 'pointermove', 12, 0);
    _point('mark', 'pointerup', 12, 0, buttons: 0);
    _point('beside', 'pointermove', 20, 0);
    expect(notes.all, [
      'press 0,0',
      'move 3,0',
      'move 5,0',
      'move 9,0 drags',
      'move 12,0 drags',
      'release 12,0 drags',
    ]);

    notes.all.clear();
    _point('mark', 'pointerdown', 0, 0);
    _point('mark', 'pointerleave', 3, 0);
    _point('mark', 'pointermove', 2, 0);
    _point('mark', 'pointerup', 2, 0, buttons: 0);
    expect(notes.all, ['press 0,0', 'move 3,0', 'move 2,0', 'release 2,0']);

    notes.all.clear();
    _point('mark', 'pointerdown', 0, 0);
    _point('mark', 'pointerleave', 3, 0);
    _point('beside', 'pointerup', 4, 0, buttons: 0);
    _point('beside', 'pointermove', 40, 0);
    expect(notes.all, ['press 0,0', 'move 3,0', 'release -']);
  });

  testClient('one pointer at a time and only its main button', (tester) async {
    final _Notes notes = _Notes();
    await _show(tester, [StyledBox(id: 'row', drag: notes.drag())]);
    _point('row', 'pointerdown', 0, 0, button: 2, buttons: 2);
    expect(notes.all, isEmpty);
    _point('row', 'pointerdown', 0, 0, pointer: 7, kind: 'touch');
    _point('row', 'pointerdown', 50, 0, pointer: _second, kind: 'touch');
    _point('row', 'pointermove', 90, 0, pointer: _second, kind: 'touch');
    _point(
      'row',
      'pointerup',
      90,
      0,
      pointer: _second,
      kind: 'touch',
      buttons: 0,
    );
    _point('row', 'pointerup', 1, 0, pointer: 7, kind: 'touch', buttons: 0);
    expect(notes.all, ['press 0,0', 'release 1,0']);
  });

  testClient('of two boxes the first to drag keeps the pointer', (
    tester,
  ) async {
    final _Notes notes = _Notes();
    await _show(tester, [
      StyledBox(
        id: 'outer',
        drag: notes.drag(name: 'outer '),
        children: [
          StyledBox(
            id: 'inner',
            drag: notes.drag(name: 'inner '),
          ),
        ],
      ),
    ]);
    _point('inner', 'pointerdown', 0, 0);
    notes.all.clear();
    _point('inner', 'pointermove', 9, 0);
    _point('inner', 'pointerup', 9, 0, buttons: 0);
    expect(notes.all, [
      'outer release -',
      'inner move 9,0 drags',
      'inner release 9,0 drags',
    ]);
  });

  testClient('a drag outlives a new build', (tester) async {
    final _Notes notes = _Notes();
    late void Function(VoidCallback) change;
    int builds = 0;
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => StyledBox(
            id: 'row',
            drag: notes.drag(name: '$builds '),
          ),
          (set) => change = set,
        ),
      ),
    );
    await pumpEventQueue();
    _point('row', 'pointerdown', 0, 0);
    change(() => builds++);
    await pumpEventQueue();
    _point('row', 'pointermove', 9, 0);
    _point('row', 'pointerup', 9, 0, buttons: 0);
    expect(notes.all, [
      '0 press 0,0',
      '1 move 9,0 drags',
      '1 release 9,0 drags',
    ]);
  });

  testClient('only a pointer that can rest hovers', (tester) async {
    final List<bool> hovers = [];
    await _show(tester, [
      StyledBox(id: 'box', onHover: hovers.add, drag: const BoxDrag()),
    ]);
    _point('box', 'pointerenter', 0, 0, kind: 'touch');
    _point('box', 'pointerleave', 0, 0, kind: 'touch');
    expect(hovers, isEmpty);
    _point('box', 'pointerenter', 0, 0);
    _point('box', 'pointerleave', 0, 0);
    _point('box', 'pointerenter', 0, 0, kind: 'pen');
    expect(hovers, [true, false, true]);
  });

  testClient('a drag along one direction needs a move that way', (
    tester,
  ) async {
    final _Notes notes = _Notes();
    await _show(tester, [
      StyledBox(
        id: 'row',
        drag: notes.drag(along: Axis.horizontal),
        children: const [TextRun('Row')],
      ),
    ]);
    _point('row', 'pointerdown', 10, 10);
    _point('row', 'pointermove', 15, 40);
    expect(notes.all.last, isNot(contains('drags')));
    _point('row', 'pointermove', 16, 40);
    expect(notes.all.last, contains('drags'));
  });

  testClient('the wheel is told from the inside out until one uses it', (
    tester,
  ) async {
    final List<String> notes = [];
    WheelHandler tell(String name, {required bool Function(WheelTurn) uses}) =>
        (turn) {
          notes.add('$name ${turn.x},${turn.y} ${turn.across},${turn.down}');
          return uses(turn);
        };
    await _show(tester, [
      StyledBox(
        id: 'map',
        onWheel: tell('map', uses: (_) => true),
        children: [
          StyledBox(
            id: 'mark',
            onWheel: tell('mark', uses: (turn) => turn.keys.control),
            styles: const [BoxStyle(height: Length.px(40))],
          ),
        ],
      ),
      StyledBox(id: 'off', disabled: true, onWheel: (_) => true),
    ]);
    bool turn(String id, {bool control = false}) {
      final web.WheelEvent event = web.WheelEvent(
        'wheel',
        web.WheelEventInit(
          bubbles: true,
          cancelable: true,
          clientX: 30,
          clientY: 20,
          deltaX: 4,
          deltaY: -120,
          ctrlKey: control,
        ),
      );
      one(id).dispatchEvent(event);
      return event.defaultPrevented;
    }

    expect(turn('mark', control: true), isTrue);
    expect(notes, ['mark 30,20 4,-120']);
    notes.clear();
    expect(turn('mark'), isTrue);
    expect(notes, ['mark 30,20 4,-120', 'map 30,20 4,-120']);
    expect(turn('off'), isFalse, reason: 'the page scrolls');
  });

  testClient('a tap elsewhere on the page is told after it', (tester) async {
    final List<String> notes = [];
    late void Function(VoidCallback) change;
    bool open = true, shown = true;
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => StyledBox(
            children: [
              StyledBox(
                id: 'menu',
                onTapOutside: open ? () => notes.add('menu') : null,
                children: [
                  if (shown)
                    StyledBox(
                      id: 'item',
                      onTap: () => change(() => shown = false),
                    ),
                ],
              ),
              StyledBox(id: 'tip', onTapOutside: () => notes.add('tip')),
              StyledBox(id: 'other', onTap: () => notes.add('other')),
            ],
          ),
          (set) => change = set,
        ),
      ),
    );
    await pumpEventQueue();
    final web.HTMLElement menu = one('menu');
    _point('other', 'pointerdown', 0, 0);
    _point('other', 'pointerup', 0, 0);
    expect(notes, isEmpty);
    click('other');
    expect(notes, ['other', 'menu', 'tip']);
    notes.clear();
    // The box in the menu is gone when its tap has run.
    click('item');
    expect(notes, ['tip']);
    notes.clear();
    change(() => open = false);
    await pumpEventQueue();
    expect(one('menu'), menu);
    click('other');
    expect(notes, ['other', 'tip']);
  });
}
