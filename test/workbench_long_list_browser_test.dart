@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

/// A list in a box that is 280 pixels high, so ten rows show.
Widget _box(Widget list, {bool shown = true}) => StyledBox(
  styles: [
    BoxStyle(
      display: shown ? BoxDisplay.flex : BoxDisplay.none,
      direction: FlexDirection.column,
      width: const Length.px(300),
      height: const Length.px(280),
    ),
  ],
  children: [list],
);

List<String> _ids(int count) => [for (int i = 0; i < count; i++) 'r$i'];

web.HTMLElement get _list => all('[aria-label=Rows]').single;
List<String> get _built => [
  for (final web.HTMLElement row in all('button', _list))
    if (row.id.startsWith('r')) row.id,
];

/// The rows that the Tab key leads to.
List<String> _stops() => [
  for (final String id in _built)
    if (one(id).tabIndex == 0) id,
];

/// What a wheel does at the end of the list.
String get _holds => web.window
    .getComputedStyle(_list)
    .getPropertyValue('overscroll-behavior-y');

/// The rows that show, from the top.
List<String> get _seen {
  final web.DOMRect view = areaOf(_list);
  return [
    for (final String id in _built)
      if (areaOf(one(id)).top >= view.top - 1 &&
          areaOf(one(id)).bottom <= view.bottom + 1)
        id,
  ];
}

Future<void> _scrollTo(double y) async {
  _list.scrollTop = y;
  await frames(4);
}

void main() {
  late List<String> ids;
  late WorkListPlace place;
  Bench list(ClientTester tester, {int count = 20000}) {
    ids = _ids(count);
    place = WorkListPlace();
    return Bench(
      tester,
      () => _box(
        WorkLongList(
          label: 'Rows',
          ids: ids,
          place: place,
          row: (int index) => WorkRow(name: 'Row ${ids[index]}', onTap: () {}),
        ),
      ),
    );
  }

  testClient('builds the rows in sight and has the height of all', (
    tester,
  ) async {
    await list(tester).show();
    expect(_built.length, lessThan(40));
    expect(_seen, [for (int i = 0; i < 10; i++) 'r$i']);
    expect(_list.scrollHeight, 20000 * 28);
    expect(_list.clientHeight, 280);
    expect(_holds, 'contain');
    await _scrollTo(10003 * 28);
    expect(_seen, [for (int i = 10003; i < 10013; i++) 'r$i']);
    expect(_built.length, lessThan(60));
    expect(_list.scrollHeight, 20000 * 28);
    await _scrollTo(1e9);
    expect(_seen.last, 'r19999');
  });

  testClient('a jump builds the rows in sight first', (tester) async {
    await list(tester).show();
    await _scrollTo(4000 * 28);
    await _scrollTo(8000 * 28 + 14);
    expect(_seen.first, 'r8001');
    final int first = _built.length;
    expect(first, lessThanOrEqualTo(3 * 8));
    await until(() => _built.length > first);
    expect(_built, containsAll(['r7990', 'r8020']));
    expect(_list.scrollTop, 8000 * 28 + 14);
  });

  testClient('scrolls without new rules and never shows a gap', (tester) async {
    await list(tester).show();
    int rules() {
      int count = 0;
      final web.StyleSheetList sheets = web.document.styleSheets;
      for (int i = 0; i < sheets.length; i++) {
        count += sheets.item(i)!.cssRules.length;
      }
      return count;
    }

    final int before = rules();
    for (int at = 0; at < 6000; at += 173) {
      await _scrollTo(at * 28.0 + at % 28);
      expect(_seen.length, greaterThanOrEqualTo(9));
      expect(_list.scrollTop, closeTo(at * 28 + at % 28, 1));
    }
    expect(rules(), before);
  });

  testClient('the keys go through all rows and keep the focus', (tester) async {
    await list(tester).show();
    one('r0').focus();
    await key('End');
    await frames(3);
    expect(focused, 'r19999');
    expect(_seen.last, 'r19999');
    await key('ArrowUp');
    expect(focused, 'r19998');
    await key('Home');
    await frames(3);
    expect(focused, 'r0');
    await key('PageDown');
    await frames(3);
    expect(focused, 'r9');
    for (int i = 0; i < 40; i++) {
      await key('ArrowDown');
    }
    expect(focused, 'r49');
    expect(_seen.last, 'r49');
    await Future<void>.delayed(const Duration(milliseconds: 850));
    for (final String letter in 'Row r777'.split('')) {
      await key(letter);
    }
    await frames(3);
    expect(focused, 'r777');
    expect(_seen, contains('r777'));
  });

  testClient('a row keeps the focus while it is scrolled away', (tester) async {
    await list(tester).show();
    one('r3').focus();
    await _scrollTo(5000 * 28);
    expect(focused, 'r3');
    expect(_built, contains('r3'));
    expect(_list.scrollTop, 5000 * 28);
    await key('ArrowDown');
    await frames(3);
    expect(focused, 'r4');
    expect(_seen, contains('r4'));
  });

  testClient('one row in sight is a stop of the Tab key', (tester) async {
    await list(tester).show();
    expect(_stops(), ['r0']);
    await _scrollTo(5000 * 28);
    expect(_stops(), ['r5000']);
  });

  testClient('an active row out of sight leaves the stop to one in sight', (
    tester,
  ) async {
    final List<String> ids = _ids(300);
    int active = 2;
    final Bench bench = Bench(
      tester,
      () => _box(
        WorkLongList(
          label: 'Rows',
          ids: ids,
          row: (int index) =>
              WorkRow(name: ids[index], active: index == active, onTap: () {}),
        ),
      ),
    );
    await bench.show();
    expect(_stops(), ['r2']);
    await _scrollTo(5 * 28);
    expect(_built, contains('r2'));
    expect(_stops(), ['r5']);
    await bench.change(() => active = 3);
    expect(_stops(), ['r5']);
    await bench.change(() => active = 7);
    expect(_stops(), ['r7']);
    await _scrollTo(200 * 28);
    expect(_stops(), ['r200']);
    await _scrollTo(0);
    expect(_stops(), ['r7']);
  });

  testClient('comes back to its place and shows a row on request', (
    tester,
  ) async {
    final List<String> ids = _ids(20000);
    final WorkListPlace place = WorkListPlace();
    bool there = true;
    final Bench bench = Bench(
      tester,
      () => there
          ? _box(
              WorkLongList(
                label: 'Rows',
                ids: ids,
                place: place,
                row: (int index) => WorkRow(name: ids[index], onTap: () {}),
              ),
            )
          : const StyledBox(),
    );
    await bench.show();
    await _scrollTo(700 * 28 + 5);
    await bench.change(() => there = false);
    expect(all('[aria-label=Rows]'), isEmpty);
    await bench.change(() => there = true);
    expect(_list.scrollTop, 700 * 28 + 5);

    place.show('r705');
    await frames(4);
    expect(_list.scrollTop, 700 * 28 + 5, reason: 'it is in sight');
    place.show('r9000', focuses: true);
    await frames(4);
    expect(_seen, contains('r9000'));
    expect(focused, 'r9000');
  });

  testClient('waits for a row that is still to come', (tester) async {
    final Bench bench = list(tester, count: 0);
    await bench.show();
    place.show('r4000');
    await frames(3);
    await bench.change(() => ids = _ids(8000));
    await frames(4);
    expect(_seen, contains('r4000'));
  });

  testClient('keeps its place while it is hidden', (tester) async {
    final List<String> ids = _ids(1000);
    bool shown = true;
    final Bench bench = Bench(
      tester,
      () => _box(
        WorkLongList(
          label: 'Rows',
          ids: ids,
          row: (int index) => WorkRow(name: ids[index], onTap: () {}),
        ),
        shown: shown,
      ),
    );
    await bench.show();
    await _scrollTo(400 * 28);
    await bench.change(() => shown = false);
    await bench.change(() => shown = true);
    await frames(3);
    expect(_list.scrollTop, 400 * 28);
    expect(_seen.first, 'r400');
  });

  testClient('rows that come above leave the ones in sight there', (
    tester,
  ) async {
    final Bench bench = list(tester, count: 1000);
    await bench.show();
    await bench.change(() => ids = ['ra', ...ids]);
    expect(_seen.first, 'ra', reason: 'at the top they show');
    await _scrollTo(501 * 28 + 6);
    final double before = areaOf(one('r505')).top;
    one('r505').focus();
    await bench.change(() => ids = ['rb', 'rc', ...ids]);
    await frames(3);
    expect(areaOf(one('r505')).top, closeTo(before, 1));
    expect(focused, 'r505');
    await bench.change(() => ids = ids.sublist(100));
    await frames(3);
    expect(areaOf(one('r505')).top, closeTo(before, 1));
    final double y = _list.scrollTop;
    await bench.change(() => ids = ids.reversed.toList());
    await frames(3);
    expect(_list.scrollTop, y, reason: 'another order moves nothing');
    expect(focused, 'r505');
  });

  testClient('a row that goes away leaves the focus to its neighbor', (
    tester,
  ) async {
    final Bench bench = list(tester, count: 1000);
    await bench.show();
    await _scrollTo(500 * 28);
    one('r505').focus();
    await frames();
    await bench.change(() => ids = [...ids]..remove('r505'));
    await frames(3);
    expect(focused, 'r506');
  });

  testClient('a selection reaches over rows that are not built', (
    tester,
  ) async {
    final List<String> ids = _ids(20000);
    Set<String> selected = {};
    late final Bench bench;
    bench = Bench(
      tester,
      () => _box(
        WorkLongList(
          label: 'Rows',
          ids: ids,
          selected: selected,
          onSelected: (Set<String> next) => bench.change(() => selected = next),
          row: (int index) => WorkRow(name: ids[index], onTap: () {}),
        ),
      ),
    );
    await bench.show();
    await press('r2', more: true);
    await _scrollTo(3000 * 28);
    await press('r3001', shift: true);
    await frames(3);
    expect(selected, hasLength(3000));
    await key('a', control: true);
    await frames(3);
    expect(selected, hasLength(20000));
    expect(one('r3001').getAttribute('aria-pressed'), 'true');
  });

  testClient('a dragged row scrolls the list and lands far away', (
    tester,
  ) async {
    List<String> ids = _ids(20000);
    final List<(int, int)> moves = [];
    late final Bench bench;
    bench = Bench(
      tester,
      () => _box(
        WorkLongList(
          label: 'Rows',
          ids: ids,
          onMove: (int from, int to) => bench.change(() {
            moves.add((from, to));
            final String id = ids[from];
            ids = [...ids]..removeAt(from);
            ids.insert(to, id);
          }),
          row: (int index) => WorkRow(name: ids[index], onTap: () {}),
        ),
      ),
    );
    await bench.show();
    final web.DOMRect view = areaOf(_list);
    await dragTo(one('r1'), view.left + 60, view.bottom - 3, drops: false);
    await until(() => _list.scrollTop > 60 * 28);
    expect(_built, contains('r1'));
    point('pointerup', view.left + 60, view.bottom - 3, box: one('r1'));
    await frames(4);
    expect(moves.single.$1, 1);
    expect(moves.single.$2, greaterThan(60));
    expect(_seen, contains('r1'));
    one('r1').focus();
    await key('ArrowUp', alt: true);
    await frames(4);
    expect(moves, hasLength(2));
    expect(focused, 'r1');
  });

  testClient('the Tab key leads to the first row until somebody was there', (
    tester,
  ) async {
    final Bench bench = list(tester, count: 200);
    await bench.show();
    expect(_stops(), ['r0']);
    final List<String> rest = _ids(200).sublist(3);
    await bench.change(() => ids = ['r2', 'r0', 'r1', ...rest]);
    expect(_stops(), ['r2']);
    one('r2').focus();
    await key('ArrowDown');
    expect(_stops(), ['r0']);
    await bench.change(() => ids = ['r1', 'r2', 'r0', ...rest]);
    expect(_stops(), ['r0']);
  });

  for (final bool sized in const [false, true]) {
    testClient('a column without a height gives the rows all of theirs, with '
        'a limit: $sized', (tester) async {
      final List<String> ids = _ids(5000);
      await Bench(
        tester,
        () => StyledBox(
          styles: const [
            BoxStyle(
              display: BoxDisplay.flex,
              direction: FlexDirection.column,
              height: Length.px(280),
            ),
          ],
          children: [
            WorkScroll(
              id: 'around',
              child: StyledBox(
                styles: [
                  BoxStyle(
                    display: BoxDisplay.flex,
                    direction: FlexDirection.column,
                    maxHeight: sized ? const Length.px(200) : null,
                  ),
                ],
                children: [
                  const StyledBox(
                    styles: [BoxStyle(height: Length.px(60), shrink: 0)],
                  ),
                  WorkLongList(
                    label: 'Rows',
                    ids: ids,
                    row: (int index) => WorkRow(name: ids[index], onTap: () {}),
                  ),
                ],
              ),
            ),
          ],
        ),
      ).show();
      expect(_list.clientHeight, sized ? 140 : 5000 * 28);
      expect(_built, contains('r3'));
      expect(_built.length, lessThan(60));
    });
  }

  testClient('a list in a box without any height draws only a few rows', (
    tester,
  ) async {
    final List<String> ids = _ids(5000);
    int builds = 0;
    bool open = false;
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        styles: [
          BoxStyle(
            display: BoxDisplay.flex,
            direction: FlexDirection.column,
            height: Length.px(open ? 280 : 0),
          ),
        ],
        children: [
          WorkLongList(
            label: 'Rows',
            ids: ids,
            row: (int index) {
              builds++;
              return WorkRow(name: ids[index], onTap: () {});
            },
          ),
        ],
      ),
    );
    await bench.show();
    final int before = builds;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(builds, before);
    expect(_built.length, lessThan(60));
    await bench.change(() => open = true);
    await frames(4);
    expect(_seen, [for (int i = 0; i < 10; i++) 'r$i']);
  });

  testClient('a list as high as its rows scrolls with the page around it', (
    tester,
  ) async {
    final List<String> ids = _ids(5000);
    await Bench(
      tester,
      () => StyledBox(
        id: 'around',
        styles: const [
          BoxStyle(height: Length.px(280), overflowY: BoxOverflow.auto),
        ],
        children: [
          const StyledBox(styles: [BoxStyle(height: Length.px(100))]),
          StyledBox(
            children: [
              WorkLongList(
                label: 'Rows',
                ids: ids,
                row: (int index) => WorkRow(name: ids[index], onTap: () {}),
              ),
            ],
          ),
        ],
      ),
    ).show();
    // What stands above the list stays in sight, and the wheel is not held.
    expect(one('around').scrollTop, 0);
    expect(_holds, 'auto');
    expect(_built.length, lessThan(60));
    one('around').scrollTop = 100 + 2000 * 28;
    await frames(4);
    expect(_built, contains('r2003'));
    expect(_built.length, lessThan(60));
  });

  testClient('a row lights when it comes and when it is shown', (tester) async {
    List<String> ids = _ids(2000);
    final WorkListPlace place = WorkListPlace();
    final Bench bench = Bench(
      tester,
      () => _box(
        WorkLongList(
          label: 'Rows',
          ids: ids,
          place: place,
          row: (int index) => WorkRow(name: ids[index], lit: 1, onTap: () {}),
        ),
      ),
    );
    await bench.show();
    bool lights(String id) => all(
      '*',
      one('$id-row'),
    ).any((box) => web.window.getComputedStyle(box).zIndex == '-1');
    expect(_seen.any(lights), isFalse);
    await _scrollTo(900 * 28);
    expect(_seen.any(lights), isFalse);
    await bench.change(() {
      ids = [...ids]..insert(903, 'rnew');
    });
    expect(_seen.where(lights), ['rnew']);
    place.show('r1500');
    await frames(4);
    expect(_seen.where(lights), ['r1500']);
  });
}
