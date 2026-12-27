@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

final ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// Builds [builder] with a value that the parts on the page can change.
class _Holder<T> extends StatefulWidget {
  final T start;
  final Widget Function(T value, ValueChanged<T> change) builder;
  const _Holder(this.start, this.builder);
  @override
  State<_Holder<T>> createState() => _HolderState<T>();
}

class _HolderState<T> extends State<_Holder<T>> {
  late T value = widget.start;
  @override
  Widget build(BuildContext context) =>
      widget.builder(value, (next) => setState(() => value = next));
}

Future<void> _show(
  ClientTester tester,
  Widget child, {
  bool mirrored = false,
}) async {
  tester.pumpComponent(
    ArcaneApp(
      child: WorkPage(theme: _theme, rightToLeft: mirrored, child: child),
    ),
  );
  await frames();
}

web.HTMLElement _find(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

Future<void> _key(String key, {bool shift = false}) async {
  web.document.activeElement!.dispatchEvent(
    web.KeyboardEvent(
      'keydown',
      web.KeyboardEventInit(
        key: key,
        shiftKey: shift,
        bubbles: true,
        cancelable: true,
      ),
    ),
  );
  await frames();
}

void _point(web.Element box, String type, int x) => box.dispatchEvent(
  web.PointerEvent(
    type,
    web.PointerEventInit(
      bubbles: true,
      cancelable: true,
      buttons: type == 'pointerup' ? 0 : 1,
      pointerId: 1,
      isPrimary: true,
      pointerType: 'mouse',
      clientX: x,
      clientY: 10,
    ),
  ),
);

void main() {
  testClient('a hint on a box that takes the focus adds no stop', (
    tester,
  ) async {
    await _show(
      tester,
      const Tooltip(
        message: 'Opens the pack',
        child: StyledBox(
          id: 'open',
          tag: BoxTag.button,
          children: [TextRun('Open')],
        ),
      ),
    );
    expect(_all('[tabindex="0"]'), isEmpty);
    expect(one('open').getAttribute('aria-description'), 'Opens the pack');
    one('open').focus();
    await until(() => one('open').hasAttribute('aria-describedby'));
    expect(_find('[role=tooltip]').textContent, 'Opens the pack');
  });

  for (final bool mirrored in const [false, true]) {
    testClient(
      'the pointer and the keys move a line, right to left: $mirrored',
      (tester) async {
        final List<double> settled = [];
        await _show(
          tester,
          _Holder<double>(
            300,
            (size, change) => WorkSplitter(
              label: 'Files',
              size: size,
              min: 200,
              max: 400,
              onChanged: change,
              onSettled: settled.add,
            ),
          ),
          mirrored: mirrored,
        );
        final web.HTMLElement line = _find('[role=separator]');
        String now() => line.getAttribute('aria-valuenow')!;
        expect(now(), '300');
        expect(line.getAttribute('aria-orientation'), 'vertical');
        expect(web.window.getComputedStyle(line).cursor, 'col-resize');

        line.focus();
        await _key(mirrored ? 'ArrowLeft' : 'ArrowRight');
        expect(now(), '316');
        await _key('Home');
        expect(now(), '200');
        await _key('End');
        expect(now(), '400');
        expect(settled, [316, 200, 400]);

        settled.clear();
        _point(line, 'pointerdown', 500);
        await frames();
        _point(line, 'pointermove', mirrored ? 550 : 450);
        await frames();
        expect(now(), '350');
        expect(settled, isEmpty);
        _point(line, 'pointerup', mirrored ? 550 : 450);
        await frames();
        expect(settled, [350]);
      },
    );
  }

  testClient('the arrow keys choose a tab and take the focus along', (
    tester,
  ) async {
    final List<String> closed = [];
    await _show(
      tester,
      _Holder<String>(
        'a',
        (chosen, change) => WorkTabs<String>(
          id: 'files',
          label: 'Open files',
          selected: chosen,
          onSelected: change,
          tabs: [
            for (final String name in const ['a', 'b', 'c'])
              WorkTab(name, name, onClose: () => closed.add(name)),
          ],
        ),
      ),
    );
    List<String?> chosen() => [
      for (final web.HTMLElement tab in _all('[role=tab]'))
        tab.getAttribute('aria-selected'),
    ];
    one('files-0').focus();
    await _key('ArrowRight');
    expect(chosen(), ['false', 'true', 'false']);
    expect(web.document.activeElement, one('files-1'));
    await _key('End');
    await _key('ArrowRight');
    expect(chosen(), ['true', 'false', 'false']);
    expect(_all('[role=tab][tabindex="0"]'), hasLength(1));

    _find('[aria-label="Close b"]').click();
    expect(closed, ['b']);
    expect(chosen(), ['true', 'false', 'false']);
  });

  group('a line of tabs', () {
    const List<String> names = ['One', 'Two', 'Three', 'Four', 'Five', 'Six'];
    late ValueChanged<String> choose;
    WorkTabs<String> tabs(String chosen, ValueChanged<String> change) {
      choose = change;
      return WorkTabs<String>(
        id: 'tabs',
        label: 'Parts',
        selected: chosen,
        onSelected: change,
        tabs: [
          for (final String name in names)
            WorkTab(
              name,
              name,
              disabledBecause: name == 'Two' ? 'Nothing is chosen' : null,
            ),
        ],
      );
    }

    testClient('scrolls to the chosen one and moves nothing else', (
      tester,
    ) async {
      await _show(
        tester,
        StyledBox(
          id: 'around',
          styles: const [
            BoxStyle(
              width: Length.px(160),
              overflowX: BoxOverflow.hidden,
              overflowY: BoxOverflow.hidden,
            ),
          ],
          children: [
            StyledBox(
              // As in a drawer that is not open.
              styles: const [BoxStyle(shift: Shift(x: Length.percent(100)))],
              children: [_Holder<String>('Five', tabs)],
            ),
          ],
        ),
      );
      final web.HTMLElement strip = one('tabs');
      bool shows(int index) {
        final web.DOMRect tab = one('tabs-$index').getBoundingClientRect();
        final web.DOMRect line = strip.getBoundingClientRect();
        return tab.left >= line.left - .5 && tab.right <= line.right + .5;
      }

      await until(() => shows(4), reason: 'with the first build');
      choose('One');
      await until(() => shows(0));
      expect(strip.scrollLeft, 0);
      choose('Six');
      await until(() => shows(5));
      expect(one('around').scrollLeft, 0);
    });

    testClient('begins at the edge of a column', (tester) async {
      await _show(
        tester,
        StyledBox(
          styles: const [
            BoxStyle(
              display: BoxDisplay.flex,
              direction: FlexDirection.column,
              width: Length.px(600),
            ),
          ],
          children: [_Holder<String>('One', tabs)],
        ),
      );
      final double start = one('tabs').parentElement!
          .getBoundingClientRect()
          .left;
      expect(one('tabs-0').getBoundingClientRect().left, start);
    });

    testClient('keeps its height in a full column', (tester) async {
      await _show(
        tester,
        StyledBox(
          styles: const [
            BoxStyle(
              display: BoxDisplay.flex,
              direction: FlexDirection.column,
              height: Length.px(200),
            ),
          ],
          children: [
            _Holder<String>('One', tabs),
            const StyledBox(
              styles: [BoxStyle(shrink: 0, height: Length.px(400))],
            ),
          ],
        ),
      );
      expect(one('tabs').getBoundingClientRect().height, WorkSize.header - 1);
    });

    testClient('says why a tab has nothing to show', (tester) async {
      await _show(tester, _Holder<String>('One', tabs));
      String? selected(int index) =>
          one('tabs-$index').getAttribute('aria-selected');
      expect(one('tabs-1').getAttribute('aria-disabled'), 'true');
      one('tabs-1').click();
      await frames();
      expect(selected(0), 'true');
      one('tabs-0').focus();
      await _key('ArrowRight');
      expect(web.document.activeElement, one('tabs-1'));
      expect(selected(0), 'true');
      expect(
        one('tabs-1').getAttribute('aria-description'),
        'Nothing is chosen',
      );
      await _key('ArrowRight');
      expect(web.document.activeElement, one('tabs-2'));
      expect(selected(2), 'true');
    });
  });

  testClient('the arrow keys go through the rows and not their tools', (
    tester,
  ) async {
    await _show(
      tester,
      WorkList(
        label: 'Files',
        children: [
          for (final String name in const ['one', 'two', 'three'])
            WorkRow(
              name: name,
              active: name == 'two',
              onTap: () {},
              tools: [Button(label: 'Delete $name', onPressed: () {})],
            ),
        ],
      ),
    );
    String at() => web.document.activeElement!.textContent!;
    _find('button').focus();
    await frames();
    expect(at(), 'one');
    await _key('ArrowDown');
    expect(at(), 'two');
    expect(web.document.activeElement!.getAttribute('aria-current'), 'item');
    await _key('End');
    expect(at(), 'three');
    await _key('ArrowDown');
    expect(at(), 'three');
    await _key('Home');
    expect(at(), 'one');
  });

  testClient('a long name is cut and does not widen its row', (tester) async {
    await _show(
      tester,
      StyledBox(
        styles: const [BoxStyle(width: Length.px(200))],
        children: [WorkRow(name: 'long_name_' * 12, onTap: () {})],
      ),
    );
    final web.HTMLElement row = _find('button');
    expect(row.getBoundingClientRect().height, 28);
    expect(row.scrollWidth, lessThanOrEqualTo(200));
  });

  testClient('a drawer takes the focus and Escape gives it back', (
    tester,
  ) async {
    windowSize(390, 700);
    await _show(
      tester,
      _Holder<bool>(
        false,
        (shown, change) => WorkFrame(
          toolbar: WorkBar(
            start: [
              StyledBox(
                id: 'menu',
                tag: BoxTag.button,
                onTap: () => change(true),
                children: const [TextRun('Files')],
              ),
            ],
          ),
          side: WorkPane(
            label: 'Files',
            drawer: shown,
            onDrawer: change,
            opener: 'menu',
            child: const StyledBox(
              id: 'first',
              tag: BoxTag.button,
              children: [TextRun('lobby.json')],
            ),
          ),
          content: const StyledBox(id: 'work', children: [TextRun('Work')]),
        ),
      ),
    );
    final web.HTMLElement side = one(WorkFrame.sideId);
    String seen() => web.window.getComputedStyle(side).visibility;
    expect(seen(), 'hidden');
    expect(_find('main').hasAttribute('inert'), isFalse);

    one('menu').click();
    await until(() => web.document.activeElement == one('first'));
    expect(seen(), 'visible');
    expect(_find('main').hasAttribute('inert'), isTrue);

    await _key('Escape');
    await until(() => seen() == 'hidden');
    expect(web.document.activeElement, one('menu'));
    expect(_find('main').hasAttribute('inert'), isFalse);
  });

  testClient('a column beside the work can be put away', (tester) async {
    windowSize(1280, 700);
    await _show(
      tester,
      _Holder<bool>(
        true,
        (open, change) => WorkFrame(
          toolbar: WorkBar(
            start: [
              StyledBox(
                id: 'toggle',
                tag: BoxTag.button,
                onTap: () => change(!open),
                children: const [TextRun('Files')],
              ),
            ],
          ),
          side: WorkPane(
            label: 'Files',
            open: open,
            width: 300,
            child: const TextRun('lobby.json'),
          ),
          content: const TextRun('Work'),
          footer: const WorkBar.footer(
            end: [TextRun('Saved'), TextRun('26.4')],
          ),
        ),
      ),
    );
    double work() => _find('main').getBoundingClientRect().width;
    expect(one(WorkFrame.sideId).getBoundingClientRect().width, 300);
    expect(work(), 979);
    expect(_find('footer').getBoundingClientRect().height, 26);
    one('toggle').click();
    await until(() => !one(WorkFrame.sideId).checkVisibility());
    expect(work(), 1280);
  });

  testClient('one notice shows and the others wait behind a count', (
    tester,
  ) async {
    await _show(
      tester,
      const WorkNotices([
        WorkNotice(id: 'a', tone: WorkTone.accent, text: 'A newer version'),
        WorkNotice(id: 'b', tone: WorkTone.problem, text: 'Not saved'),
      ]),
    );
    List<String?> roles() => [
      for (final web.HTMLElement line in _all('[role=alert],[role=status]'))
        line.getAttribute('role'),
    ];
    expect(roles(), ['alert']);
    _all('button').single.click();
    await frames();
    expect(roles(), ['alert', 'status']);
  });

  testClient('a part with its own colors is as high as its content', (
    tester,
  ) async {
    final ArcaneTheme other = workbenchTheme(
      'Other',
      WorkAccent.purple,
    ).preferences(dark: false);
    Widget part(String id, ArcaneTheme theme) => Theme(
      data: theme,
      child: StyledBox(
        id: id,
        styles: const [BoxStyle(height: Length.px(20), grow: 1)],
      ),
    );
    await _show(
      tester,
      StyledBox(
        styles: const [
          BoxStyle(display: BoxDisplay.flex, width: Length.px(300)),
        ],
        children: [
          part(
            'same',
            _theme.recolor(
              'Same',
              colors: _theme.colors,
              darkColors: _theme.colors,
            ),
          ),
          part('own', other),
        ],
      ),
    );
    web.HTMLElement around(String id) =>
        one(id).parentElement! as web.HTMLElement;
    String look(String id, String name) =>
        web.window.getComputedStyle(around(id)).getPropertyValue(name);
    // It takes part in the row, as if the theme were not there.
    expect(look('same', 'display'), 'contents');
    expect(one('same').getBoundingClientRect().width, 300);
    expect(around('own').getBoundingClientRect().height, 20);
    expect(look('own', 'background-color'), isNot('rgba(0, 0, 0, 0)'));
  });
}
