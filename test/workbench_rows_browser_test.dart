@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

List<WorkRow> _named(List<String> names) => [
  for (final String name in names) WorkRow(id: name, name: name, onTap: () {}),
];

/// Moves an item as a caller of a list does.
void _move<T>(List<T> items, int from, int to) =>
    items.insert(to, items.removeAt(from));

double _middle(String id) {
  final web.DOMRect area = areaOf(one(id));
  return area.top + area.height / 2;
}

web.HTMLElement get _menu =>
    all('[role=menu]').firstWhere((menu) => menu.checkVisibility());

List<web.HTMLElement> _items() => all('[role=menuitem]', _menu);

void main() {
  group('the keys of a list', () {
    testClient('letters lead to the next row that begins with them', (
      tester,
    ) async {
      await Bench(
        tester,
        () => WorkList(
          label: 'Fruit',
          children: _named(['Apple', 'Banana', 'Blueberry', 'Cherry']),
        ),
      ).show();
      one('Apple').focus();
      expect(await key('b'), isTrue);
      expect(focused, 'Banana');
      await key('b');
      expect(focused, 'Blueberry');
      await key('b');
      expect(focused, 'Banana');
      await Future<void>.delayed(const Duration(milliseconds: 850));
      await key('B');
      await key('l');
      expect(focused, 'Blueberry');
      await Future<void>.delayed(const Duration(milliseconds: 850));
      expect(await key('x'), isFalse, reason: 'the page may use it');
      expect(focused, 'Blueberry');
    });

    testClient('one row is a stop of the Tab key, and it is the last one', (
      tester,
    ) async {
      await Bench(
        tester,
        () => WorkList(
          label: 'Fruit',
          children: [
            ..._named(['Apple', 'Banana']),
            WorkRow(id: 'Cherry', name: 'Cherry', active: true, onTap: () {}),
          ],
        ),
      ).show();
      List<String> stops() => [
        for (final web.HTMLElement row in all('button'))
          if (row.tabIndex == 0) row.id,
      ];
      expect(stops(), ['Cherry']);
      one('Apple').focus();
      await key('ArrowDown');
      expect(focused, 'Banana');
      expect(stops(), ['Banana']);
      await key('End');
      expect(focused, 'Cherry');
      await key('Home');
      expect(focused, 'Apple');
    });

    testClient('the stop is the first row until somebody was in the list', (
      tester,
    ) async {
      List<String> names = ['Apple', 'Banana', 'Cherry'];
      bool active = false;
      final Bench bench = Bench(
        tester,
        () => WorkList(
          label: 'Fruit',
          children: [
            for (final String name in names)
              WorkRow(
                key: ValueKey<String>(name),
                id: name,
                name: name,
                active: active && name == 'Banana',
                disabled: name == 'Cherry',
                onTap: () {},
              ),
          ],
        ),
      );
      await bench.show();
      List<String> stops() => [
        for (final web.HTMLElement row in all('button'))
          if (row.tabIndex == 0) row.id,
      ];
      expect(stops(), ['Apple']);
      await bench.change(() => names = ['Cherry', 'Banana', 'Apple']);
      expect(stops(), ['Banana']);
      await bench.change(() => names = ['Apple', 'Cherry', 'Banana']);
      expect(stops(), ['Apple']);
      await bench.change(() => active = true);
      expect(stops(), ['Banana']);
      await bench.change(() => active = false);
      one('Banana').focus();
      await frames();
      await bench.change(() => names = ['Cherry', 'Apple', 'Banana']);
      expect(stops(), ['Banana']);
    });

    for (final bool mirrored in const [false, true]) {
      testClient('the arrow of a closed row points into the page, right to '
          'left: $mirrored', (tester) async {
        await Bench(
          tester,
          () => StyledBox(
            children: [
              WorkList(
                label: 'Files',
                children: [
                  WorkRow(
                    id: 'src',
                    name: 'src',
                    expanded: false,
                    onTap: () {},
                  ),
                ],
              ),
              WorkGroup(
                id: 'more',
                label: 'More',
                open: false,
                onToggle: (_) {},
                builder: () => const StyledBox(),
              ),
            ],
          ),
        ).show(mirrored: mirrored);
        final List<web.HTMLElement> arrows = all('[data-directional]');
        expect(arrows, hasLength(2));
        for (final web.HTMLElement arrow in arrows) {
          // The host turns the icon, so the page asks for the same one.
          expect(arrow.textContent, ArcaneIcon.chevronRight().character);
          expect(
            web.window.getComputedStyle(arrow).getPropertyValue('scale'),
            mirrored ? '-1 1' : 'none',
          );
        }
      });

      testClient('Left and Right walk a tree, right to left: $mirrored', (
        tester,
      ) async {
        bool open = false;
        late final Bench bench;
        bench = Bench(
          tester,
          () => WorkList(
            label: 'Files',
            children: [
              WorkRow(
                id: 'src',
                name: 'src',
                expanded: open,
                onTap: () => bench.change(() => open = !open),
              ),
              if (open)
                WorkRow(id: 'main', name: 'main', depth: 1, onTap: () {}),
              WorkRow(id: 'test', name: 'test', onTap: () {}),
            ],
          ),
        );
        await bench.show(mirrored: mirrored);
        final String inward = mirrored ? 'ArrowLeft' : 'ArrowRight';
        final String outward = mirrored ? 'ArrowRight' : 'ArrowLeft';
        one('src').focus();
        await key(inward);
        await frames();
        expect(open, isTrue);
        expect(focused, 'src');
        await key(inward);
        expect(focused, 'main');
        expect(await key(inward), isFalse);
        await key(outward);
        expect(focused, 'src');
        await key(outward);
        await frames();
        expect(open, isFalse);
        expect(await key(outward), isFalse);
      });
    }

    testClient('a row that goes away leaves the focus to its neighbor', (
      tester,
    ) async {
      final List<String> names = ['Apple', 'Banana', 'Cherry'];
      final Bench bench = Bench(
        tester,
        () => WorkList(
          label: 'Fruit',
          onKey: (KeyPress press, String id) {
            if (press.key != BoxKey.delete) return false;
            names.remove(id);
            return true;
          },
          children: _named(names),
        ),
      );
      await bench.show();
      one('Banana').focus();
      expect(await key('Delete'), isTrue);
      await bench.change(() {});
      expect(focused, 'Cherry');
      await key('Delete');
      await bench.change(() {});
      expect(focused, 'Apple');
      web.document.body!.focus();
      (web.document.activeElement! as web.HTMLElement).blur();
      await bench.change(names.clear);
      expect(web.document.activeElement, web.document.body);
    });
  });

  group('a selection', () {
    late Set<String> selected;
    late List<String> opened;
    Bench list(ClientTester tester, {bool? checks}) {
      selected = {};
      opened = [];
      late final Bench bench;
      return bench = Bench(
        tester,
        () => WorkList(
          label: 'Fruit',
          selected: selected,
          checks: checks,
          onSelected: (Set<String> ids) => bench.change(() => selected = ids),
          children: [
            for (final String name in ['Apple', 'Banana', 'Cherry', 'Date'])
              WorkRow(id: name, name: name, onTap: () => opened.add(name)),
          ],
        ),
      );
    }

    testClient('grows with Ctrl and Shift and ends with a plain press', (
      tester,
    ) async {
      await list(tester).show();
      await press('Banana', more: true);
      await press('Date', more: true);
      await frames();
      expect(selected, {'Banana', 'Date'});
      expect(one('Date').getAttribute('aria-pressed'), 'true');
      expect(one('Apple').getAttribute('aria-pressed'), 'false');
      await press('Date', more: true);
      await frames();
      expect(selected, {'Banana'});
      await press('Banana');
      await frames();
      expect(selected, isEmpty);
      expect(opened, ['Banana']);
      await press('Date', shift: true);
      await frames();
      expect(selected, {'Banana', 'Cherry', 'Date'});
      await press('Apple', shift: true);
      await frames();
      expect(selected, {'Apple', 'Banana'});
      expect(opened, ['Banana']);
      expect(all('[aria-live=polite]').first.textContent, '2 selected');
    });

    testClient('follows the keys', (tester) async {
      await list(tester).show();
      one('Banana').focus();
      await key(' ');
      await frames();
      expect(selected, {'Banana'});
      await key('ArrowDown', shift: true);
      await frames();
      expect(selected, {'Banana', 'Cherry'});
      expect(focused, 'Cherry');
      await key('ArrowUp', shift: true);
      await key('ArrowUp', shift: true);
      await frames();
      expect(selected, {'Apple', 'Banana'});
      await key('a', control: true);
      await frames();
      expect(selected, hasLength(4));
      await key('Escape');
      await frames();
      expect(selected, isEmpty);
      expect(await key('Escape'), isFalse, reason: 'something else may close');
    });

    testClient('has checks on request', (tester) async {
      await list(tester, checks: true).show();
      final web.HTMLElement check = all('[aria-label="Select Cherry"]').single;
      check.click();
      await frames(3);
      expect(selected, {'Cherry'});
      expect(
        all('[aria-label="Select Cherry"]').single.getAttribute('aria-pressed'),
        'true',
      );
      expect(opened, isEmpty);
    });
  });

  group('the order', () {
    late List<String> names;
    late List<String> moves;
    late Bench bench;
    Bench list(ClientTester tester, {bool Function(int, int)? canMove}) {
      names = ['Apple', 'Banana', 'Cherry', 'Date'];
      moves = [];
      return bench = Bench(
        tester,
        () => WorkList(
          label: 'Fruit',
          canMove: canMove,
          onMove: (int from, int to) {
            moves.add('$from>$to');
            bench.change(() => _move(names, from, to));
          },
          children: _named(names),
        ),
      );
    }

    testClient('changes with Alt and the arrows', (tester) async {
      await list(tester).show();
      one('Banana').focus();
      await key('ArrowUp', alt: true);
      await frames(3);
      expect(names, ['Banana', 'Apple', 'Cherry', 'Date']);
      expect(focused, 'Banana');
      expect(all('[aria-live=polite]').first.textContent, 'Banana, 1 of 4');
      await key('ArrowUp', alt: true);
      expect(moves, ['1>0']);
      await key('ArrowDown', alt: true);
      await frames(3);
      expect(moves, ['1>0', '0>1']);
      expect(focused, 'Banana');
    });

    testClient('changes with the menu that each row has then', (tester) async {
      await list(tester).show();
      one('Cherry').focus();
      await key('ContextMenu');
      await until(() => all('[role=menuitem]').isNotEmpty);
      await frames(3);
      expect(_items().map((item) => item.textContent), [
        startsWith('Move up'),
        startsWith('Move down'),
      ]);
      _items().first.click();
      await frames(4);
      expect(moves, ['2>1']);
      expect(focused, 'Cherry');
    });

    testClient('changes with the mouse, at the line that shows', (
      tester,
    ) async {
      await list(tester).show();
      final web.DOMRect cherry = areaOf(one('Cherry'));
      await dragTo(
        one('Apple'),
        cherry.left + 40,
        cherry.bottom - 4,
        drops: false,
      );
      final web.HTMLElement line = all('*').firstWhere(
        (box) =>
            web.window.getComputedStyle(box).borderTopWidth == '2px' &&
            box.getAttribute('aria-hidden') == 'true',
      );
      expect(areaOf(line).top, closeTo(cherry.bottom - 1, 1.5));
      expect(web.window.getComputedStyle(one('Apple-row')).opacity, '0.5');
      point(
        'pointerup',
        cherry.left + 40,
        cherry.bottom - 4,
        box: one('Apple'),
      );
      await frames(3);
      expect(moves, ['0>2']);
      expect(names, ['Banana', 'Cherry', 'Apple', 'Date']);
      expect(web.window.getComputedStyle(one('Apple-row')).opacity, '1');
    });

    testClient('stays after Escape, and where a row may not go', (
      tester,
    ) async {
      await list(tester, canMove: (int from, int to) => to != 3).show();
      final double x = areaOf(one('Date')).left + 40;
      await dragTo(one('Apple'), x, _middle('Cherry') + 8, drops: false);
      await key('Escape');
      point('pointerup', x, _middle('Cherry') + 8, box: one('Apple'));
      await frames(3);
      expect(moves, isEmpty);
      await dragTo(one('Apple'), x, areaOf(one('Date')).bottom - 3);
      expect(moves, isEmpty);
    });

    testClient('changes with a finger at the grip and nowhere else', (
      tester,
    ) async {
      await list(tester).show();
      final double x = areaOf(one('Date')).left + 40;
      await dragTo(one('Apple'), x, _middle('Cherry') + 8, kind: 'touch');
      expect(moves, isEmpty);
      final web.HTMLElement grip =
          one('Apple-row').firstElementChild! as web.HTMLElement;
      expect(web.window.getComputedStyle(grip).touchAction, 'none');
      await dragTo(grip, x, _middle('Cherry') + 8, kind: 'touch');
      expect(moves, ['0>2']);
    });

    testClient('takes what lies under a row along', (tester) async {
      final List<(String, int)> rows = [
        ('a', 0),
        ('a1', 1),
        ('b', 0),
        ('b1', 1),
        ('b2', 1),
      ];
      final List<String> steps = [];
      await Bench(
        tester,
        () => WorkList(
          label: 'Tree',
          onMove: (int from, int to) => steps.add('$from>$to'),
          children: [
            for (final (String name, int depth) in rows)
              WorkRow(id: name, name: name, depth: depth, onTap: () {}),
          ],
        ),
      ).show();
      one('a').focus();
      await key('ArrowDown', alt: true);
      expect(steps, ['0>3']);
      one('b').focus();
      await key('ArrowUp', alt: true);
      expect(steps, ['0>3', '2>0']);
      one('b2').focus();
      await key('ArrowDown', alt: true);
      expect(steps, hasLength(2), reason: 'it is the last one under b');
    });

    testClient('scrolls while a row is held at the edge', (tester) async {
      final List<String> many = [for (int i = 0; i < 60; i++) 'Row $i'];
      final Bench bench = Bench(
        tester,
        () => StyledBox(
          id: 'around',
          styles: const [
            BoxStyle(height: Length.px(200), overflowY: BoxOverflow.auto),
          ],
          children: [
            WorkList(
              label: 'Rows',
              onMove: (int from, int to) => _move(many, from, to),
              children: _named(many),
            ),
          ],
        ),
      );
      await bench.show();
      final web.DOMRect area = areaOf(one('around'));
      await dragTo(one('Row 1'), area.left + 40, area.bottom - 4, drops: false);
      await until(() => one('around').scrollTop > 200);
      point('pointerup', area.left + 40, area.bottom - 4, box: one('Row 1'));
      await frames(3);
      final int to = many.indexOf('Row 1');
      expect(to, greaterThan(10));
      final double stopped = one('around').scrollTop;
      await frames(4);
      expect(one('around').scrollTop, stopped);
    });
  });

  group('dropping', () {
    testClient('a row onto another asks first and shows the target', (
      tester,
    ) async {
      final List<String> drops = [];
      await Bench(
        tester,
        () => StyledBox(
          styles: const [
            BoxStyle(
              display: BoxDisplay.flex,
              direction: FlexDirection.column,
              height: Length.px(300),
            ),
          ],
          children: [
            WorkList(
              label: 'Files',
              canDrop: (List<String> from, String? onto) =>
                  onto != 'note' && (onto != null || from.single == 'main'),
              onDrop: (List<String> from, String? onto) =>
                  drops.add('$from $onto'),
              children: [
                WorkRow(id: 'src', name: 'src', expanded: true, onTap: () {}),
                WorkRow(id: 'main', name: 'main', depth: 1, onTap: () {}),
                WorkRow(id: 'lib', name: 'lib', expanded: false, onTap: () {}),
                WorkRow(id: 'note', name: 'note', onTap: () {}),
              ],
            ),
          ],
        ),
      ).show();
      final double x = areaOf(one('src')).left + 60;
      String frame(String id) =>
          web.window.getComputedStyle(one('$id-row')).outlineStyle;
      await dragTo(one('note'), x, _middle('lib'), drops: false);
      expect(frame('lib'), 'solid');
      expect(frame('src'), 'none');
      point('pointerup', x, _middle('lib'), box: one('note'));
      await frames(3);
      expect(frame('lib'), 'none');
      expect(drops, ['[note] lib']);
      await dragTo(one('lib'), x, _middle('note'));
      expect(drops, hasLength(1), reason: 'canDrop said no');
      await dragTo(one('main'), x, _middle('note'));
      expect(drops.last, '[main] null', reason: 'note lies in the list');
      drops.removeLast();
      await dragTo(one('src'), x, _middle('main'));
      expect(drops, hasLength(1), reason: 'it lies under the dragged row');
      await dragTo(one('main'), x, areaOf(one('note')).bottom + 60);
      expect(drops.last, '[main] null');
    });

    testClient('a row goes over to a list of the same group', (tester) async {
      final WorkDragGroup group = WorkDragGroup();
      final List<String> calls = [];
      Widget list(String label, List<String> names) => WorkList(
        label: label,
        group: group,
        onMove: (int from, int to) => calls.add('$label $from>$to'),
        onTake: (List<String> from, int to) =>
            calls.add('$label takes $from at $to'),
        children: _named(names),
      );
      await Bench(
        tester,
        () => StyledBox(
          children: [
            list('one', ['Apple', 'Banana']),
            const StyledBox(styles: [BoxStyle(height: Length.px(40))]),
            list('two', ['Cherry', 'Date']),
            const StyledBox(styles: [BoxStyle(height: Length.px(40))]),
            list('three', []),
          ],
        ),
      ).show();
      final double x = areaOf(one('Apple')).left + 60;
      await dragTo(one('Apple'), x, areaOf(one('Date')).top + 3);
      expect(calls, ['two takes [Apple] at 1']);
      await dragTo(one('Apple'), x, areaOf(one('Banana')).bottom - 3);
      expect(calls.last, 'one 0>1');
      final web.HTMLElement empty = all('[aria-label=three]').single;
      expect(areaOf(empty).height, greaterThanOrEqualTo(28));
      await dragTo(one('Date'), x, areaOf(empty).top + 10);
      expect(calls.last, 'three takes [Date] at 0');
    });
  });

  group('the menu of a row', () {
    late List<String> done;
    Bench list(ClientTester tester) {
      done = [];
      late final Bench bench;
      return bench = Bench(
        tester,
        () => WorkList(
          label: 'Files',
          children: [
            for (final String name in ['Apple', 'Banana'])
              WorkRow(
                id: name,
                name: name,
                onTap: () => done.add('open $name'),
                onRename: (String to) => bench.change(() => done.add(to)),
                menu: [
                  MenuItemAction(
                    label: 'Copy',
                    onSelect: () => done.add('copy $name'),
                  ),
                  const WorkRenameItem(),
                ],
              ),
          ],
        ),
      );
    }

    testClient('shows when a tool of the row opens it by key', (tester) async {
      await Bench(
        tester,
        () => WorkRow(
          name: 'Apple',
          onTap: () {},
          tools: [
            IconButtonMenu(
              icon: ArcaneIcon.plus,
              semanticLabel: 'Add',
              items: [MenuItemAction(label: 'File', onSelect: () {})],
            ),
          ],
        ),
      ).show();
      final web.HTMLElement tool = all('[aria-label=Add]').single;
      all('button').first.focus();
      await frames();
      tool.focus();
      expect(web.document.activeElement, tool);
      tool.click();
      await until(() => all('[role=menuitem]').isNotEmpty);
      await frames(3);
      final web.HTMLElement item = all('[role=menuitem]').single;
      expect(
        item.checkVisibility(
          web.CheckVisibilityOptions(checkVisibilityCSS: true),
        ),
        isTrue,
      );
      expect(web.document.activeElement, item);
    });

    testClient('opens at a right press and gives the focus back', (
      tester,
    ) async {
      await list(tester).show();
      final web.DOMRect area = areaOf(one('Banana'));
      final web.PointerEvent ask = web.PointerEvent(
        'contextmenu',
        web.PointerEventInit(
          bubbles: true,
          cancelable: true,
          button: 2,
          clientX: area.left.round() + 90,
          clientY: area.top.round() + 9,
        ),
      );
      one('Banana').dispatchEvent(ask);
      expect(ask.defaultPrevented, isTrue);
      await until(() => all('[role=menuitem]').isNotEmpty);
      await frames(3);
      expect(areaOf(_menu).left, closeTo(area.left + 90, 12));
      expect(areaOf(_menu).top, closeTo(area.top + 9, 12));
      _items().first.click();
      await frames(4);
      expect(done, ['copy Banana']);
      expect(focused, 'Banana');
    });

    testClient('opens from its tool, which waits for the pointer', (
      tester,
    ) async {
      await list(tester).show();
      expect(all('[aria-label^=More]'), isEmpty);
      one('Apple').focus();
      await frames();
      final web.HTMLElement tool = all('[aria-label="More, Apple"]').single;
      tool.click();
      await until(() => all('[role=menuitem]').isNotEmpty);
      await frames(3);
      expect(areaOf(_menu).right, closeTo(areaOf(tool).right, 12));
      await key('Escape');
      await frames(3);
      expect(
        all('[role=menuitem]').where((it) => it.checkVisibility()),
        isEmpty,
      );
    });

    testClient('opens after a long press and swallows the tap', (tester) async {
      await list(tester).show();
      final web.DOMRect area = areaOf(one('Apple'));
      final double x = area.left + 30, y = area.top + 10;
      point('pointerdown', x, y, box: one('Apple'), kind: 'touch');
      await until(() => all('[role=menuitem]').isNotEmpty);
      point('pointerup', x, y, box: one('Apple'), kind: 'touch');
      expect(click('Apple'), isTrue);
      await frames(3);
      expect(done, isEmpty);
      expect(_items(), hasLength(2));
    });

    testClient('leads to the field for the name', (tester) async {
      await list(tester).show();
      one('Apple').focus();
      await key('F10', shift: true);
      await until(() => all('[role=menuitem]').isNotEmpty);
      await frames(3);
      _items().last.click();
      await until(() => all('input').isNotEmpty);
      await frames(3);
      expect(web.document.activeElement, all('input').single);
    });
  });

  group('renaming in place', () {
    late List<String> names;
    Future<web.HTMLInputElement> field(ClientTester tester) async {
      names = [];
      final Bench bench = Bench(
        tester,
        () => WorkList(
          label: 'Files',
          children: [
            WorkRow(
              id: 'row',
              name: 'shop.json',
              onTap: () {},
              onRename: names.add,
            ),
            WorkRow(id: 'fixed', name: 'fixed', onTap: () {}),
          ],
        ),
      );
      await bench.show();
      one('fixed').focus();
      expect(await key('F2'), isFalse);
      one('row').focus();
      await key('F2');
      await frames(3);
      return all('input').single as web.HTMLInputElement;
    }

    void write(web.HTMLInputElement input, String text) {
      input.value = text;
      input.dispatchEvent(
        web.InputEvent('input', web.InputEventInit(bubbles: true)),
      );
    }

    testClient('begins with the name selected and Enter keeps the new one', (
      tester,
    ) async {
      final web.HTMLInputElement input = await field(tester);
      expect(web.document.activeElement, input);
      expect(input.value, 'shop.json');
      expect(input.selectionStart, 0);
      expect(input.selectionEnd, 9);
      expect(areaOf(one('row-row')).height, 28);
      write(input, ' market.json ');
      await frames();
      await key('Home');
      expect(web.document.activeElement, input, reason: 'the row keeps still');
      await key('Enter');
      await frames(3);
      expect(names, ['market.json']);
      expect(focused, 'row');
      expect(all('input'), isEmpty);
    });

    testClient('Escape and an empty name leave the old one', (tester) async {
      final web.HTMLInputElement input = await field(tester);
      write(input, 'other');
      await frames();
      await key('Escape');
      await frames(3);
      expect(focused, 'row');
      await key('F2');
      await frames(3);
      write(all('input').single as web.HTMLInputElement, ' ');
      await frames();
      await key('Enter');
      await frames(3);
      expect(names, isEmpty);
      expect(focused, 'row');
    });

    testClient('a press elsewhere keeps the new name', (tester) async {
      final web.HTMLInputElement input = await field(tester);
      write(input, 'market.json');
      await frames();
      one('fixed').focus();
      await frames(3);
      expect(names, ['market.json']);
      expect(focused, 'fixed');
    });
  });

  testClient('a row lights once for each new value', (tester) async {
    Object? lit = 1;
    bool added = false;
    final Bench bench = Bench(
      tester,
      () => WorkList(
        label: 'Files',
        children: [
          WorkRow(id: 'row', name: 'row', lit: lit, onTap: () {}),
          if (added) WorkRow(id: 'new', name: 'new', lit: 1, onTap: () {}),
        ],
      ),
    );
    await bench.show();
    int lights(String id) => all(
      '*',
      one('$id-row'),
    ).where((box) => web.window.getComputedStyle(box).zIndex == '-1').length;
    expect(lights('row'), 0);
    await bench.change(() => lit = 2);
    expect(lights('row'), 1);
    await Future<void>.delayed(const Duration(milliseconds: 950));
    await frames();
    expect(lights('row'), 0);
    await bench.change(() => lit = null);
    await bench.change(() {});
    expect(lights('row'), 0);
    await bench.change(() => added = true);
    expect(lights('new'), 1);
    expect(lights('row'), 0);
  });

  testClient('a link in a list opens by its tap and keeps its address', (
    tester,
  ) async {
    int opened = 0;
    await Bench(
      tester,
      () => WorkList(
        label: 'Pages',
        children: [
          WorkRow(
            id: 'page',
            name: 'Page',
            href: '#page',
            onTap: () => opened++,
          ),
        ],
      ),
    ).show();
    expect(one('page').getAttribute('href'), '#page');
    expect(click('page'), isTrue);
    expect(opened, 1);
    expect(
      click(
        'page',
        web.MouseEventInit(
          bubbles: true,
          cancelable: true,
          detail: 1,
          ctrlKey: true,
        ),
      ),
      isFalse,
      reason: 'the browser opens a tab',
    );
    expect(opened, 1);
  });
}
