@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';
import 'support/touch_page.dart';

const List<ArcaneMenuItem> _menu = [MenuItemAction(label: 'Copy')];

Widget _mark(String id) => StyledBox.text('Online', id: id);

/// Where the words of a row begin, counted from the row.
double _startOf(String id) =>
    areaOf(all('span', one(id)).last).left - areaOf(one('$id-row')).left;

double _pictureOf(String id) =>
    areaOf(one('$id-picture')).left - areaOf(one('$id-row')).left;

Widget _picture(String id) => StyledBox(
  id: '$id-picture',
  styles: const [
    BoxStyle(width: Length.px(16), height: Length.px(16), shrink: 0),
  ],
);

/// Shows rows as a finger or a mouse finds them.
Future<Bench> _show(
  ClientTester tester,
  List<Widget> Function() rows, {
  bool touch = false,
  bool mirrored = false,
  void Function(int, int)? onMove,
}) async {
  if (touch) useTouch();
  final Bench bench = Bench(
    tester,
    () => StyledBox(
      styles: const [BoxStyle(width: Length.px(320))],
      children: [WorkList(label: 'Rows', onMove: onMove, children: rows())],
    ),
  );
  await bench.show(mirrored: mirrored);
  if (touch) touchRules();
  await frames();
  return bench;
}

void main() {
  for (final bool mirrored in const [false, true]) {
    testClient('a mark ends its row until a tool shows, mirrored: $mirrored', (
      tester,
    ) async {
      await _show(tester, mirrored: mirrored, () {
        return [
          WorkRow(
            id: 'a',
            name: 'With a menu',
            menu: _menu,
            marks: [_mark('a-mark')],
            onTap: () {},
          ),
          WorkRow(
            id: 'b',
            name: 'Without one',
            marks: [_mark('b-mark')],
            onTap: () {},
          ),
        ];
      });
      final web.DOMRect before = areaOf(one('a-mark'));
      final web.DOMRect row = areaOf(one('a-row'));
      expect(
        mirrored ? before.left - row.left : row.right - before.right,
        8,
        reason: 'no room for a tool that does not show',
      );
      expect(areaOf(one('b-mark')).left, before.left, reason: 'in one line');
      one('a').focus();
      await frames();
      final web.HTMLElement tool = all('[aria-label="More, With a menu"]')[0];
      expect(tool.checkVisibility(), isTrue);
      expect(areaOf(one('a-mark')).left, before.left);
      expect(areaOf(one('a-row')).height, row.height);
      // It lies over the mark, so nothing of that may shine through.
      final web.Element tools = one('a-row').lastElementChild!;
      expect(areaOf(tools).left, lessThan(before.right));
      expect(areaOf(tools).right, greaterThan(before.left));
      expect(
        web.window.getComputedStyle(tools).backgroundColor,
        allOf(startsWith('rgb('), isNot(contains('/'))),
      );
    });
  }

  testClient('a field keeps room for the tools of its row', (tester) async {
    await _show(
      tester,
      () => [
        WorkRow(
          id: 'a',
          name: 'Row',
          menu: _menu,
          field: const StyledField(
            id: 'a-text',
            value: 'Row',
            styles: [BoxStyle(width: Length.full)],
          ),
        ),
      ],
    );
    one('a-text').focus();
    await frames();
    final web.HTMLElement tool = all('[aria-label="More, Row"]')[0];
    expect(
      areaOf(tool).left,
      greaterThanOrEqualTo(areaOf(one('a-text')).right),
    );
  });

  testClient('marks stand in one line for a finger', (tester) async {
    final Bench bench = await _show(tester, touch: true, () {
      return [
        WorkRow(
          id: 'a',
          name: 'Two',
          menu: _menu,
          tools: [
            IconButton(
              icon: ArcaneIcon.x(),
              tooltip: 'Close',
              onPressed: () {},
            ),
          ],
          marks: [_mark('a-mark')],
          onTap: () {},
        ),
        WorkRow(
          id: 'b',
          name: 'One',
          menu: _menu,
          marks: [_mark('b-mark')],
          onTap: () {},
        ),
        WorkRow(id: 'c', name: 'None', marks: [_mark('c-mark')], onTap: () {}),
      ];
    });
    await bench.change(() {});
    touchRules();
    expect(areaOf(one('b-mark')).left, areaOf(one('a-mark')).left);
    expect(areaOf(one('c-mark')).left, areaOf(one('a-mark')).left);
  });

  for (final bool touch in const [false, true]) {
    testClient('tools go with a drawer that is not seen, finger: $touch', (
      tester,
    ) async {
      if (touch) useTouch();
      bool open = true;
      late final Bench bench;
      bench = Bench(
        tester,
        () => StyledBox(
          styles: [BoxStyle(visible: open)],
          children: [
            WorkList(
              label: 'Rows',
              children: [
                for (final (String id, List<Widget> marks) in [
                  ('a', <Widget>[]),
                  ('b', [_mark('mark')]),
                ])
                  WorkRow(
                    id: id,
                    name: 'Row $id',
                    marks: marks,
                    tools: [
                      IconButton(
                        id: '$id-tool',
                        icon: ArcaneIcon.x(),
                        tooltip: 'Close',
                        onPressed: () {},
                      ),
                    ],
                    onTap: () {},
                  ),
              ],
            ),
          ],
        ),
      );
      await bench.show();
      if (touch) touchRules();
      String seen(String id) =>
          web.window.getComputedStyle(one('$id-tool')).visibility;
      for (final String id in ['a', 'b']) {
        // With a finger the tools are there without a hover or the focus.
        if (!touch) {
          expect(seen(id), 'hidden');
          one(id).focus();
        }
        expect(seen(id), 'visible');
      }
      await bench.change(() => open = false);
      if (touch) touchRules();
      for (final String id in ['a', 'b']) {
        if (!touch) one(id).focus();
        expect(seen(id), 'hidden');
      }
    });
  }

  testClient('tools over a name leave the line of the focus in sight', (
    tester,
  ) async {
    await _show(
      tester,
      () => [WorkRow(id: 'a', name: 'Row', menu: _menu, onTap: () {})],
    );
    one('a').focus();
    await frames();
    final web.DOMRect row = areaOf(one('a'));
    final web.DOMRect tools = areaOf(one('a-row').lastElementChild!);
    expect(row.right - tools.right, 2);
    expect(tools.top - row.top, 2);
    expect(row.bottom - tools.bottom, 2);
  });

  for (final bool touch in const [false, true]) {
    testClient('names in a tree line up, with a finger: $touch', (
      tester,
    ) async {
      for (final bool splits in const [false, true]) {
        for (final void Function(int, int)? onMove in [null, (_, _) {}]) {
          await _show(
            tester,
            touch: touch,
            onMove: onMove,
            () => [
              for (final (int depth, String id) in ['a', 'b', 'c'].indexed) ...[
                WorkRow(
                  id: id,
                  name: id,
                  depth: depth,
                  expanded: true,
                  onTap: () {},
                  onExpand: splits ? (_) {} : null,
                ),
                WorkRow(id: '$id-leaf', name: id, depth: depth, onTap: () {}),
              ],
            ],
          );
          final List<double> starts = [
            for (final String id in ['a', 'b', 'c']) _startOf(id),
          ];
          final String at = 'splits: $splits, moves: ${onMove != null}';
          expect(starts[1] - starts[0], 14, reason: at);
          expect(starts[2] - starts[1], 14, reason: at);
          for (final (int i, String id) in ['a', 'b', 'c'].indexed) {
            expect(_startOf('$id-leaf'), starts[i], reason: '$id, $at');
          }
        }
      }
    });
  }

  testClient('a picture stands under the arrow or the pictures', (
    tester,
  ) async {
    bool pictured = false;
    final Bench bench = await _show(tester, () {
      return [
        WorkRow(
          id: 'folder',
          name: 'Folder',
          expanded: true,
          leading: pictured ? _picture('folder') : null,
          onTap: () {},
        ),
        WorkRow(
          id: 'file',
          name: 'File',
          depth: 1,
          leading: _picture('file'),
          onTap: () {},
        ),
      ];
    });
    final double arrow =
        areaOf(one('folder').firstElementChild!).left -
        areaOf(one('folder-row')).left;
    expect(_pictureOf('file'), arrow + 14);
    await bench.change(() => pictured = true);
    expect(_pictureOf('file'), _pictureOf('folder') + 14);
  });

  testClient('a note has room above and below', (tester) async {
    await _show(
      tester,
      () => [
        WorkRow(id: 'a', name: 'Row', note: 'It is wrong', onTap: () {}),
        WorkRow(id: 'b', name: 'Row', onTap: () {}),
      ],
    );
    final web.DOMRect row = areaOf(one('a-row'));
    final web.DOMRect words = areaOf(all('span', one('a')).first);
    expect(words.top - row.top, greaterThanOrEqualTo(4));
    expect(row.bottom - words.bottom, greaterThanOrEqualTo(4));
    expect(areaOf(one('b-row')).height, 28);
  });

  testClient('a field fills the row and is dragged by the grip alone', (
    tester,
  ) async {
    final List<String> moves = [];
    await _show(
      tester,
      onMove: (from, to) => moves.add('$from>$to'),
      () => [
        for (final String id in ['a', 'b'])
          WorkRow(
            id: id,
            name: id,
            marks: [_mark('$id-mark')],
            field: StyledField(
              id: '$id-text',
              value: id,
              semantics: BoxSemantics(label: id),
              styles: const [BoxStyle(width: Length.full)],
            ),
          ),
      ],
    );
    expect(areaOf(one('a-text')).width, greaterThan(160));
    final double low = areaOf(one('b-row')).bottom - 2;
    await dragTo(one('a-text'), 60, low);
    expect(moves, isEmpty);
    await dragTo(one('a-row').firstElementChild!, 60, low);
    expect(moves, ['0>1']);
  });
}
