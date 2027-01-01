@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

String _style(String selector, String property) =>
    web.window.getComputedStyle(_one(selector)).getPropertyValue(property);

void main() {
  testClient('a box has its rules in an app without a page or a theme', (
    tester,
  ) async {
    tester.pumpComponent(
      const StyledApp(
        child: StyledBox(
          id: 'outer',
          styles: [
            BoxStyle(
              display: BoxDisplay.flex,
              padding: Insets.all(Length.px(12)),
              background: Color(0xff102030),
            ),
          ],
          children: [
            StyledBox(tag: BoxTag.h2, id: 'title', children: [TextRun('Plan')]),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    expect(_style('#outer', 'display'), 'flex');
    expect(_style('#outer', 'padding-left'), '12px');
    expect(_style('#outer', 'background-color'), 'rgb(16, 32, 48)');
    expect(_style('#title', 'font-size'), '16px');
    expect(_style('#title', 'margin-top'), '0px');
    expect(web.document.querySelector('.arcane-ui'), isNull);
    expect(web.document.body!.innerHTML.toString(), startsWith('<div id='));
  });

  testClient('only the innermost box takes a tap', (tester) async {
    final List<String> taps = [];
    tester.pumpComponent(
      StyledApp(
        child: StyledBox(
          id: 'outer',
          onTap: () => taps.add('outer'),
          children: [
            StyledBox(
              id: 'inner',
              tag: BoxTag.button,
              onTap: () => taps.add('inner'),
              children: const [
                StyledBox(id: 'label', children: [TextRun('Go')]),
              ],
            ),
            StyledBox(
              id: 'off',
              tag: BoxTag.button,
              disabled: true,
              onTap: () => taps.add('off'),
            ),
            StyledBox(
              id: 'waiting',
              tag: BoxTag.button,
              semantics: const BoxSemantics(disabled: true),
              onTap: () => taps.add('waiting'),
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    for (final String id in const ['label', 'outer', 'off', 'waiting']) {
      _one('#$id').click();
    }
    expect(taps, ['inner', 'outer', 'waiting']);
  });

  testClient('a plain click on a link with a tap leaves the address', (
    tester,
  ) async {
    int taps = 0;
    tester.pumpComponent(
      StyledApp(
        child: StyledBox(
          id: 'link',
          tag: BoxTag.a,
          href: '#there',
          onTap: () => taps++,
        ),
      ),
    );
    await pumpEventQueue();
    bool taken({bool meta = false}) => click(
      'link',
      web.MouseEventInit(bubbles: true, cancelable: true, metaKey: meta),
    );
    expect(taken(meta: true), isFalse);
    expect(taps, 0);
    expect(taken(), isTrue);
    expect(taps, 1);
    expect(web.window.location.hash, isEmpty);
  });

  testClient('a step inside a box is no change of its focus', (tester) async {
    final List<bool> focus = [];
    tester.pumpComponent(
      StyledApp(
        child: StyledBox(
          onFocus: focus.add,
          children: const [
            StyledBox(id: 'one', tag: BoxTag.button),
            StyledBox(id: 'two', tag: BoxTag.button),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    _one('#one').focus();
    _one('#two').focus();
    await pumpEventQueue();
    expect(focus, [true]);
    _one('#two').blur();
    await pumpEventQueue();
    expect(focus, [true, false]);
  });

  testClient('the page hears of the keys that no box has used', (tester) async {
    final List<KeyPress> page = [];
    tester.pumpComponent(
      StyledApp(
        child: StyledPage(
          style: const BoxStyle(),
          onKey: (press) {
            page.add(press);
            return press.key == BoxKey.escape;
          },
          child: StyledBox(
            id: 'box',
            tabIndex: 0,
            onKey: (press) => press.key == BoxKey.arrowDown,
          ),
        ),
      ),
    );
    await pumpEventQueue();
    bool press(String key, {bool control = false, bool composing = false}) =>
        _one('#box').dispatchEvent(
          web.KeyboardEvent(
            'keydown',
            web.KeyboardEventInit(
              key: key,
              ctrlKey: control,
              isComposing: composing,
              bubbles: true,
              cancelable: true,
            ),
          ),
        );
    expect(press('ArrowDown'), isFalse);
    expect(press('k', control: true), isTrue);
    expect(press('Escape'), isFalse);
    expect(press('Enter', composing: true), isTrue);
    expect(
      [for (final KeyPress press in page) press.key],
      [BoxKey.other, BoxKey.escape],
    );
    expect(page.first.character, 'k');
    expect(page.first.control, isTrue);
  });

  testClient('details keep what the reader has unfolded', (tester) async {
    final List<bool> told = [];
    late void Function(VoidCallback) set;
    int builds = 0;
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => StyledBox(
            id: 'more',
            tag: BoxTag.details,
            title: 'Build ${builds++}',
            onToggle: told.add,
            children: const [
              StyledBox(id: 'head', tag: BoxTag.summary),
              TextRun('Text'),
            ],
          ),
          (hand) => set = hand,
        ),
      ),
    );
    await pumpEventQueue();
    _one('#head').click();
    await until(() => told.isNotEmpty);
    set(() {});
    await pumpEventQueue();
    expect(_one('#more').title, 'Build 1');
    expect(_one('#more').hasAttribute('open'), isTrue);
    expect(told, [true]);
  });

  testClient('a name in another script keeps its beginning', (tester) async {
    const BoxStyle line = BoxStyle(
      display: BoxDisplay.block,
      width: Length.px(120),
      whiteSpace: WhiteSpace.nowrap,
      overflowX: BoxOverflow.hidden,
      ellipsis: true,
    );
    tester.pumpComponent(
      StyledApp(
        child: StyledBox(
          reading: BoxReading.rightToLeft,
          children: [
            StyledBox.text(
              'A name that is far too long',
              id: 'long',
              styles: const [line],
              reading: BoxReading.ofText,
            ),
            StyledBox.text(
              'Short',
              id: 'short',
              styles: const [line],
              reading: BoxReading.ofText,
            ),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    web.DOMRect letters(String id, int from, int to) {
      final web.Range range = web.document.createRange();
      final web.Node text = _one('#$id').firstChild!;
      range
        ..setStart(text, from)
        ..setEnd(text, to);
      return range.getBoundingClientRect();
    }

    final web.DOMRect box = _one('#long').getBoundingClientRect();
    expect(letters('long', 0, 1).left, closeTo(box.left, 1));
    // A short name stands where the page begins.
    final web.DOMRect short = _one('#short').getBoundingClientRect();
    expect(letters('short', 0, 5).right, closeTo(short.right, 1));
  });

  testClient('a moving box leaves no rules behind', (tester) async {
    late void Function(VoidCallback) set;
    double left = 0;
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => StyledBox(
            id: 'mark',
            styles: const [
              BoxStyle(position: BoxPosition.absolute, left: Length.px(500)),
            ],
            moving: BoxStyle(left: Length.px(left)),
          ),
          (hand) => set = hand,
        ),
      ),
    );
    await pumpEventQueue();
    final web.CSSStyleSheet sheet =
        (_one('style[data-boxes]') as web.HTMLStyleElement).sheet!;
    final int rules = sheet.cssRules.length;
    for (int step = 1; step < 10; step++) {
      set(() => left = 10.0 * step);
      await pumpEventQueue();
      expect(_one('#mark').getBoundingClientRect().left, left);
    }
    expect(sheet.cssRules.length, rules);
  });

  testClient('a build changes only what is new', (tester) async {
    late void Function(VoidCallback) set;
    int count = 0;
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => StyledBox(
            id: 'box',
            styles: const [BoxStyle(opacity: .5)],
            children: [
              StyledBox(styles: [BoxStyle(width: Length.px(10.0 + count))]),
              const StyledBox(children: [TextRun('Same')]),
            ],
          ),
          (hand) => set = hand,
        ),
      ),
    );
    await pumpEventQueue();
    final List<String> changes = [];
    final web.MutationObserver observer =
        web.MutationObserver(
          ((JSArray<web.MutationRecord> seen, web.MutationObserver _) {
            for (final web.MutationRecord record in seen.toDart) {
              changes.add('${record.type} ${record.attributeName}');
            }
          }).toJS,
        )..observe(
          web.document.body!,
          web.MutationObserverInit(
            subtree: true,
            childList: true,
            attributes: true,
            characterData: true,
          ),
        );
    final web.CSSStyleSheet sheet =
        (_one('style[data-boxes]') as web.HTMLStyleElement).sheet!;
    final int rules = sheet.cssRules.length;
    set(() => count++);
    await pumpEventQueue();
    expect(changes, ['attributes class']);
    expect(sheet.cssRules.length, rules + 1);
    set(() => count--);
    await pumpEventQueue();
    expect(sheet.cssRules.length, rules + 1);
    observer.disconnect();
  });

  testClient('a color with two values follows the page', (tester) async {
    late void Function(VoidCallback) set;
    bool dark = false, paged = true;
    const DuoColor ground = DuoColor(0xfff0f0f0, 0xff101010);
    const StyledBox box = StyledBox(
      id: 'box',
      styles: [
        BoxStyle(
          background: ground,
          color: DuoColor(0xff202020, 0xffe0e0e0),
          border: BoxLines.all(BoxLine(1, DuoColor(0x80000000, 0x80ffffff))),
          fills: [
            LinearFill(90, [ColorStop(ground), ColorStop(Color(0xff336699))]),
            PictureFill('data:,day', dark: 'data:,night'),
          ],
        ),
      ],
      children: [
        StyledDrawing(['M0 0h10v10z'], stroke: 0, fill: ground),
      ],
    );
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => paged
              ? StyledPage(style: const BoxStyle(), dark: dark, child: box)
              : box,
          (hand) => set = hand,
        ),
      ),
    );
    await pumpEventQueue();
    expect(_style('#box', 'background-color'), 'rgb(240, 240, 240)');
    expect(_style('#box', 'color'), 'rgb(32, 32, 32)');
    expect(_style('#box', 'border-top-color'), 'rgba(0, 0, 0, 0.5)');
    expect(_style('#box', 'background-image'), contains('rgb(240, 240, 240)'));
    expect(_style('#box', 'background-image'), contains('day'));
    expect(_style('#box path', 'fill'), 'rgb(240, 240, 240)');

    set(() => dark = true);
    await pumpEventQueue();
    expect(_style('#box', 'background-color'), 'rgb(16, 16, 16)');
    expect(_style('#box', 'color'), 'rgb(224, 224, 224)');
    expect(_style('#box', 'border-top-color'), 'rgba(255, 255, 255, 0.5)');
    expect(_style('#box', 'background-image'), contains('rgb(16, 16, 16)'));
    expect(_style('#box', 'background-image'), contains('night'));
    expect(_style('#box path', 'fill'), 'rgb(16, 16, 16)');

    set(() => paged = false);
    await pumpEventQueue();
    expect(_style('#box', 'background-color'), 'rgb(240, 240, 240)');
  });

  testClient('a page dresses the document and leaves nothing behind', (
    tester,
  ) async {
    late void Function(VoidCallback) set;
    bool shown = true, dark = true;
    tester.pumpComponent(
      StyledApp(
        child: Live(
          () => shown
              ? StyledPage(
                  style: const BoxStyle(
                    background: Color(0xff101820),
                    color: Color(0xffe0e0e0),
                    fontSize: Length.px(15),
                    leading: 1.6,
                    fonts: ['Inter', 'sans-serif'],
                  ),
                  selection: const BoxStyle(
                    background: Color(0xff334455),
                    color: Color(0xffffffff),
                  ),
                  scrollbar: const PageScrollbar(thumb: Color(0xff445566)),
                  dark: dark,
                  scrollInset: 72,
                  child: const StyledBox(
                    id: 'box',
                    children: [
                      StyledBox(id: 'plain'),
                      StyledBox(
                        id: 'bare',
                        styles: [BoxStyle(scrollbars: false)],
                      ),
                    ],
                  ),
                )
              : const StyledBox(id: 'box'),
          (hand) => set = hand,
        ),
      ),
    );
    await pumpEventQueue();
    final String before = _style('html', 'color-scheme');
    expect(before, 'dark');
    expect(_style('html', 'background-color'), 'rgb(16, 24, 32)');
    expect(_style('html', 'scroll-padding-top'), '72px');
    expect(_style('body', 'margin'), '0px');
    expect(_style('body', 'line-height'), '24px');
    expect(_style('#box', 'color'), 'rgb(224, 224, 224)');
    expect(_style('#box', 'font-family'), 'Inter, sans-serif');
    expect(_style('#plain', 'scrollbar-width'), 'thin');
    expect(_style('#plain', 'scrollbar-color'), startsWith('rgb(68, 85, 102)'));
    expect(_style('#bare', 'scrollbar-width'), 'none');
    final web.CSSStyleDeclaration picked = web.window.getComputedStyle(
      _one('#plain'),
      '::selection',
    );
    expect(picked.backgroundColor, 'rgb(51, 68, 85)');
    expect(picked.color, 'rgb(255, 255, 255)');

    set(() => dark = false);
    await pumpEventQueue();
    expect(_style('html', 'color-scheme'), 'light');
    expect(web.document.querySelectorAll('style[data-page]').length, 1);

    set(() => shown = false);
    await pumpEventQueue();
    expect(web.document.querySelector('style[data-page]'), isNull);
    expect(_style('html', 'background-color'), 'rgba(0, 0, 0, 0)');
    expect(_style('html', 'color-scheme'), 'normal');
    expect(_style('#box', 'color'), 'rgb(0, 0, 0)');
  });
}
