@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

const BoxStyle _hidden = BoxStyle(display: BoxDisplay.none);
const BoxStyle _scrolls = BoxStyle(
  width: Length.px(200),
  overflowX: BoxOverflow.auto,
  overflowY: BoxOverflow.auto,
  scrollbars: false,
);

StyledBox _button(String id, {bool disabled = false, int? tabIndex}) =>
    StyledBox(
      tag: BoxTag.button,
      id: id,
      disabled: disabled,
      tabIndex: tabIndex,
      children: [TextRun(id)],
    );

/// Hands out the window of the page.
class Peek extends StatelessWidget {
  final ValueChanged<PageWindow> onWindow;
  const Peek(this.onWindow, {super.key});

  @override
  Widget build(BuildContext context) {
    onWindow(PageWindow.of(context));
    return const StyledBox();
  }
}

void main() {
  testClient('a box is found by its id while it takes part in the layout', (
    tester,
  ) async {
    windowSize(800, 600);
    final PageWindow window = showPage(tester, [
      block('space', height: 40.5),
      block('box', height: 25, styles: const [BoxStyle(width: Length.px(300))]),
      block('gone', styles: const [_hidden]),
    ]);
    await frames();
    final BoxArea area = window.areaOf('box')!;
    expect((area.left, area.top), (0, 40.5));
    expect((area.width, area.height), (300, 25));
    expect((area.right, area.bottom), (300, 65.5));
    expect(window.areaOf('gone'), isNull);
    expect(window.areaOf('nowhere'), isNull);
    expect(window.scrollOf('gone'), isNull);
    expect(window.scrollOf('nowhere'), isNull);
    expect((window.width, window.height), (800, 600));
    expect(window.hovers, isTrue);
    expect(window.address, Uri.parse(web.window.location.href));
    window
      ..reveal('nowhere')
      ..focus('nowhere')
      ..moveFocus(const ['nowhere'], 1);
  });

  testClient('a box that scrolls moves and tells about it', (tester) async {
    windowSize(800, 600);
    final PageWindow window = showPage(tester, [
      block(
        'box',
        styles: const [_scrolls],
        children: [
          block('wide', styles: const [BoxStyle(width: Length.px(500))]),
          block('low', height: 300),
        ],
      ),
    ]);
    await frames();
    final PageScroll scroll = window.scrollOf('box')!;
    expect((scroll.x, scroll.y), (0, 0));
    expect((scroll.width, scroll.height), (200, 100));
    expect((scroll.maxX, scroll.maxY), (300, 300));
    int calls = 0;
    final VoidCallback stop = scroll.follow(() => calls++);
    scroll.moveTo(x: 40);
    expect((scroll.x, scroll.y), (40, 0));
    scroll.moveTo(y: 30);
    expect((scroll.x, scroll.y), (40, 30));
    scroll.moveTo(y: 9000);
    expect(scroll.y, 300);
    await frames();
    expect(calls, greaterThan(0));
    one('box').scrollTop = 10;
    final int before = calls;
    await frames();
    expect(calls, before + 1);
    stop();
    scroll.moveTo(y: 0);
    await frames();
    expect(calls, before + 1);
  });

  testClient('the page scrolls like a box', (tester) async {
    windowSize(800, 600);
    final PageWindow window = showPage(tester, [block('long', height: 2000)]);
    await frames();
    final PageScroll scroll = window.scroll;
    expect(scroll.width, web.document.documentElement!.clientWidth);
    expect(scroll.height, 600);
    expect((scroll.maxX, scroll.maxY), (0, 1400));
    int calls = 0;
    addTearDown(scroll.follow(() => calls++));
    scroll.moveTo(y: 500);
    expect(web.window.scrollY, 500);
    expect(scroll.y, 500);
    await frames();
    expect(calls, 1);
    scroll.moveTo(y: 1000, smooth: true);
    expect(scroll.y, 500);
    await until(() => scroll.y == 1000);
  });

  testClient('a box is revealed below the inset or as little as needed', (
    tester,
  ) async {
    windowSize(800, 600);
    final PageWindow window = showPage(tester, [
      block('top', height: 1000),
      block(
        'list',
        styles: const [_scrolls],
        children: [for (int i = 0; i < 9; i++) block('row$i', height: 50)],
      ),
      block('end', height: 2000),
    ], scrollInset: 80);
    await frames();
    window.reveal('end');
    expect(window.areaOf('end')!.top, 80);
    window.scroll.moveTo(y: 700);
    window.reveal('row1', nearest: true);
    expect((window.scroll.y, window.scrollOf('list')!.y), (700, 0));
    window.reveal('row5', nearest: true);
    expect((window.scroll.y, window.scrollOf('list')!.y), (700, 200));
    window.reveal('end', smooth: true);
    expect(window.scroll.y, 700);
    await until(() => window.areaOf('end')!.top == 80);
  });

  testClient('a box is followed while it comes and goes', (tester) async {
    windowSize(800, 600);
    final PageWindow window = showPage(tester, [
      block('space', height: 2000),
      block('box'),
    ]);
    final List<bool> sights = [];
    final VoidCallback stop = window.watch('box', sights.add);
    await until(() => sights.length == 1);
    window.scroll.moveTo(y: 2000);
    await until(() => sights.length == 2);
    expect(sights, [false, true]);
    stop();
    window.scroll.moveTo(y: 0);
    await frames(4);
    expect(sights, hasLength(2));
  });

  testClient('a box is followed that is still to come', (tester) async {
    windowSize(800, 600);
    late PageWindow window;
    late void Function(VoidCallback) set;
    bool shown = false;
    double height = 100;
    tester.pumpComponent(
      StyledApp(
        child: StyledPage(
          style: const BoxStyle(),
          child: Live(
            () => Builder(
              builder: (context) => StyledBox(
                children: [
                  Peek((found) => window = found),
                  if (shown)
                    block('box', height: height, key: ValueKey<double>(height)),
                ],
              ),
            ),
            (hand) => set = hand,
          ),
        ),
      ),
    );
    await frames();
    final List<bool> sights = [];
    final List<double?> heights = [];
    final List<VoidCallback> stops = [
      window.watch('box', sights.add),
      window.onSize('box', () => heights.add(window.areaOf('box')?.height)),
    ];
    await frames(3);
    expect([...sights, ...heights], isEmpty);
    set(() => shown = true);
    await until(() => sights.isNotEmpty && heights.isNotEmpty);
    expect(sights, [true]);
    expect(heights, [100]);
    // With another key it is another element of the same id.
    set(() => height = 60);
    await until(() => heights.lastOrNull == 60);
    set(() => shown = false);
    await until(() => !sights.last);
    set(() => shown = true);
    await until(() => sights.last && heights.last == 60);
    for (final VoidCallback stop in stops) {
      stop();
    }
    final int told = sights.length + heights.length;
    set(() => height = 80);
    await frames(4);
    expect(sights.length + heights.length, told);
  });

  testClient('the next box is followed after a hidden one', (tester) async {
    windowSize(800, 600);
    late PageWindow window;
    late void Function(VoidCallback) set;
    bool hides = false;
    int count = 1;
    tester.pumpComponent(
      StyledApp(
        child: StyledPage(
          style: const BoxStyle(),
          child: Live(
            () => StyledBox(
              children: [
                Peek((found) => window = found),
                block(
                  'box',
                  height: count * 100,
                  styles: [if (hides) _hidden],
                  key: ValueKey<int>(count),
                ),
              ],
            ),
            (hand) => set = hand,
          ),
        ),
      ),
    );
    final List<bool> sights = [];
    final List<double?> heights = [];
    window.watch('box', sights.add);
    window.onSize('box', () => heights.add(window.areaOf('box')?.height));
    await until(() => sights.lastOrNull == true && heights.lastOrNull == 100);
    set(() => hides = true);
    await until(() => !sights.last && heights.last == null);
    set(() {
      hides = false;
      count = 2;
    });
    await until(() => sights.last && heights.last == 200);
  });

  testClient('any box can take the focus', (tester) async {
    windowSize(800, 600);
    final PageWindow window = showPage(tester, [
      _button('first'),
      block('space', height: 2000),
      block('box'),
      _button('last', tabIndex: -1),
    ]);
    await frames();
    window.focus('box', scrolls: false);
    expect(web.document.activeElement, one('box'));
    expect(window.scroll.y, 0);
    expect(one('box').getAttribute('tabindex'), '-1');
    window.focus('box');
    expect(window.scroll.y, 0);
    window.focus('last');
    expect(web.document.activeElement, one('last'));
    expect(window.scroll.y, greaterThan(0));
    expect(one('box').hasAttribute('tabindex'), isFalse);
    expect(one('last').getAttribute('tabindex'), '-1');
  });

  testClient('a field that takes the focus has its text selected', (
    tester,
  ) async {
    final PageWindow window = showPage(tester, [
      const StyledField(id: 'field', value: 'Search'),
    ]);
    await frames();
    window.focus('field');
    final web.HTMLInputElement field = one('field') as web.HTMLInputElement;
    expect(web.document.activeElement, field);
    expect((field.selectionStart, field.selectionEnd), (0, 6));
    field
      ..setSelectionRange(2, 2)
      ..blur();
    window.focus('field', selects: false);
    expect(web.document.activeElement, field);
    expect((field.selectionStart, field.selectionEnd), (2, 2));
  });

  testClient('the focus shows for a field and not without one', (tester) async {
    final PageWindow window = showPage(tester, [_button('one')]);
    await frames();
    expect(window.showsFocus, isFalse);
    one('one').focus(web.FocusOptions(focusVisible: true));
    expect(window.showsFocus, isTrue);
    one('one').blur();
    one('one').focus(web.FocusOptions(focusVisible: false));
    expect(window.showsFocus, isFalse);
  });

  testClient('the page tells whether anything has the focus', (tester) async {
    final PageWindow window = showPage(tester, [
      StyledBox(id: 'box', children: [_button('one')]),
      block('other'),
    ]);
    bool holds(String id) => window.holdsFocus(id);
    await frames();
    expect(window.hasFocus, isFalse);
    expect(holds('box'), isFalse);
    window.focus('one');
    expect(window.hasFocus, isTrue);
    expect((holds('one'), holds('box')), (true, true));
    expect((holds('other'), holds('nowhere')), (false, false));
    one('one').blur();
    expect(window.hasFocus, isFalse);
    expect(holds('box'), isFalse);
  });

  testClient('the focus moves among the controls of some boxes', (
    tester,
  ) async {
    final PageWindow window = showPage(tester, [
      _button('outside'),
      StyledBox(
        id: 'left',
        children: [
          _button('a'),
          _button('off', disabled: true),
          StyledBox(styles: const [_hidden], children: [_button('hidden')]),
          StyledBox(inert: true, children: [_button('inert')]),
          const StyledBox(
            tag: BoxTag.a,
            href: '/b',
            id: 'b',
            children: [TextRun('b')],
          ),
          const StyledBox(id: 'text', tabIndex: -1, children: [TextRun('t')]),
          const StyledBox(id: 'c', tabIndex: 0, children: [TextRun('c')]),
        ],
      ),
      _button('between'),
      _button('d', tabIndex: -1),
    ]);
    await frames();
    const List<String> ids = ['d', 'left'];
    String at() => web.document.activeElement!.id;
    window.moveFocus(ids, 1);
    expect(at(), 'a');
    window.moveFocus(ids, 1);
    expect(at(), 'b');
    window.moveFocus(ids, 2);
    expect(at(), 'd');
    window.moveFocus(ids, 1);
    expect(at(), 'd');
    window.moveFocus(ids, 1, wraps: true);
    expect(at(), 'a');
    window.moveFocus(ids, -1);
    expect(at(), 'a');
    window.moveFocus(ids, -1, wraps: true);
    expect(at(), 'd');
    one('outside').focus();
    window.moveFocus(ids, -1);
    expect(at(), 'd');
  });

  testClient('a held page keeps its place and its width', (tester) async {
    windowSize(800, 600);
    final web.HTMLStyleElement bars = web.HTMLStyleElement()
      ..textContent = '::-webkit-scrollbar{width:14px}';
    web.document.head!.append(bars);
    addTearDown(() => bars.remove());
    final PageWindow window = showPage(tester, [block('long', height: 2000)]);
    await frames();
    final double width = window.areaOf('long')!.width;
    window.scroll.moveTo(y: 300);
    window
      ..holdScroll(true)
      ..holdScroll(true);
    final web.CSSStyleDeclaration root = web.window.getComputedStyle(
      web.document.documentElement!,
    );
    expect(root.overflowY, 'hidden');
    expect(window.scroll.y, 300);
    expect(window.areaOf('long')!.width, width);
    window.holdScroll(false);
    expect(root.overflowY, isNot('hidden'));
    expect(window.areaOf('long')!.width, width);
    expect(web.document.body!.style.paddingRight, isEmpty);
    window.holdScroll(true);
    tester.binding.detachRootComponent();
    expect(root.overflowY, isNot('hidden'));
  });

  testClient('a new name for the page adds no step', (tester) async {
    final PageWindow window = showPage(tester, [block('box')]);
    final int steps = web.window.history.length;
    window.rename('/games?sort=new');
    expect(web.window.location.pathname, '/games');
    expect(window.address.path, '/games');
    expect(window.address.query, 'sort=new');
    expect(web.window.history.length, steps);
  });

  testClient('a callback waits for the changes made so far', (tester) async {
    late void Function(VoidCallback) change;
    int count = 0;
    final PageWindow window = showPage(tester, [
      Live(
        () => StyledBox(id: 'count', children: [TextRun('$count')]),
        (set) => change = set,
      ),
    ]);
    void grow() => change(() => count++);
    await pumpEventQueue();
    final List<String> seen = [];
    void look() => seen.add(one('count').textContent!);
    grow();
    window.afterBuild(look);
    expect(seen, isEmpty);
    await pumpEventQueue();
    expect(seen, ['1']);
    window.afterBuild(() {
      grow();
      window.afterBuild(look);
    });
    await pumpEventQueue();
    expect(seen, ['1', '2']);
  });

  testClient('a callback in another waits for the change before it', (
    tester,
  ) async {
    late void Function(VoidCallback) change;
    int count = 0;
    final PageWindow window = showPage(tester, [
      Live(
        () => StyledBox(id: 'count', children: [TextRun('$count')]),
        (set) => change = set,
      ),
    ]);
    await pumpEventQueue();
    final List<String> seen = [];
    change(() => count++);
    window.afterBuild(() {
      seen.add(one('count').textContent!);
      change(() => count++);
      window.afterBuild(() => seen.add(one('count').textContent!));
    });
    await pumpEventQueue();
    expect(seen, ['1', '2']);
  });

  testClient('the page hands on the keys that no box has used', (tester) async {
    final List<String> notes = [];
    bool uses = false;
    final PageWindow window = showPage(tester, [
      StyledBox(id: 'box', tabIndex: 0, onKey: (_) => uses),
    ]);
    await frames();
    bool press() => one('box').dispatchEvent(
      web.KeyboardEvent(
        'keydown',
        web.KeyboardEventInit(key: 'Escape', bubbles: true, cancelable: true),
      ),
    );
    final VoidCallback first = window.onKey((press) {
      notes.add('first ${press.key.name}');
      return true;
    });
    final VoidCallback second = window.onKey((_) {
      notes.add('second');
      return false;
    });
    expect(press(), isFalse);
    expect(notes, ['second', 'first escape']);
    notes.clear();
    second();
    uses = true;
    expect(press(), isFalse);
    expect(notes, isEmpty);
    uses = false;
    first();
    expect(press(), isTrue);
    expect(notes, isEmpty);
  });

  testClient('every frame reports the time until the end', (tester) async {
    final PageWindow window = showPage(tester, [block('box')]);
    final List<Duration> times = [];
    final VoidCallback stop = window.everyFrame(times.add);
    await until(() => times.length > 2);
    stop();
    final int count = times.length;
    await frames(4);
    expect(times, hasLength(count));
    expect(times[2], greaterThan(times[1]));
    expect(
      (times.last.inMilliseconds - web.window.performance.now()).abs(),
      lessThan(1000),
    );
    late final VoidCallback once;
    int calls = 0;
    once = window.everyFrame((_) {
      calls++;
      once();
    });
    await frames(4);
    expect(calls, 1);
  });

  testClient('the size of the window is followed', (tester) async {
    windowSize(800, 600);
    final PageWindow window = showPage(tester, [block('box')]);
    await frames();
    final List<double> widths = [];
    final VoidCallback stop = window.onResize(() => widths.add(window.width));
    windowSize(500, 600);
    await until(() => widths.isNotEmpty);
    expect(widths, [500]);
    stop();
    windowSize(600, 600);
    await frames(4);
    expect(widths, [500]);
  });

  testClient('a copy tells whether it worked', (tester) async {
    final PageWindow window = showPage(tester, [block('box')]);
    final JSObject navigator = web.window.navigator as JSObject;
    void clipboard(JSAny? value) =>
        (globalContext['Object'] as JSObject).callMethod(
          'defineProperty'.toJS,
          navigator,
          'clipboard'.toJS,
          JSObject()
            ..['value'] = value
            ..['configurable'] = true.toJS,
        );
    addTearDown(() => navigator.delete('clipboard'.toJS));
    final List<String> texts = [];
    clipboard(
      JSObject()
        ..['writeText'] = ((String text) {
          texts.add(text);
          return Future<JSAny?>.value().toJS;
        }).toJS,
    );
    expect(await window.copy('address'), isTrue);
    expect(texts, ['address']);
    clipboard(
      JSObject()
        ..['writeText'] = ((String _) => Future<JSAny?>.error(
          'refused',
        ).toJS).toJS,
    );
    expect(await window.copy('address'), isFalse);
    clipboard(null);
    expect(await window.copy('address'), isFalse);
  });

  testClient('a value stays for later visits', (tester) async {
    final PageWindow window = showPage(tester, [block('box')]);
    window.remember('page window test', 'yes');
    expect(window.recall('page window test'), 'yes');
    expect(web.window.localStorage.getItem('page window test'), 'yes');
    window.remember('page window test', null);
    expect(window.recall('page window test'), isNull);
    expect(web.window.localStorage.getItem('page window test'), isNull);
  });
}
