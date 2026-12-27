@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

double _middle(String id) {
  final web.DOMRect area = areaOf(one(id));
  return area.top + area.height / 2;
}

void main() {
  late Map<String, List<String>> lists;
  late Set<String> open;
  late List<String> built;
  late Bench bench;

  /// The actions of a list, of which the one called `if` has a list inside.
  Widget order(String name, WorkDragGroup group) => WorkOrder(
    label: name,
    group: group,
    onMove: (int from, int to) => bench.change(() {
      final List<String> all = lists[name]!;
      all.insert(to, all.removeAt(from));
    }),
    onTake: (List<String> from, int to) => bench.change(() {
      for (final List<String> all in lists.values) {
        all.removeWhere(from.contains);
      }
      lists[name]!.insertAll(to, from);
    }),
    items: [
      for (final String id in lists[name]!)
        WorkOrderItem(
          WorkRow(
            id: id,
            name: id,
            expanded: open.contains(id),
            onTap: () => bench.change(
              () => open.contains(id) ? open.remove(id) : open.add(id),
            ),
            keepsTools: true,
            tools: [
              StyledBox(
                id: 'remove-$id',
                tag: BoxTag.button,
                onTap: () => bench.change(() => lists[name]!.remove(id)),
                children: const [TextRun('Remove')],
              ),
            ],
          ),
          builder: () {
            built.add(id);
            return id == 'if'
                ? order('then', group)
                : StyledBox(
                    id: 'inside-$id',
                    children: [
                      WorkRow(id: 'plain-$id', name: 'Plain', onTap: () {}),
                    ],
                  );
          },
        ),
    ],
    add: name == 'actions'
        ? StyledBox(
            id: 'add',
            tag: BoxTag.button,
            onTap: () => bench.change(() => lists[name]!.add('new')),
            children: const [TextRun('Add action')],
          )
        : null,
  );

  Future<void> show(ClientTester tester) async {
    lists = {
      'actions': ['say', 'if', 'wait'],
      'then': ['run'],
    };
    open = {};
    built = [];
    final WorkDragGroup group = WorkDragGroup();
    bench = Bench(tester, () => order('actions', group));
    await bench.show();
  }

  testClient('an item opens in place and is built only then', (tester) async {
    await show(tester);
    expect(built, isEmpty);
    await press('say');
    await frames(3);
    expect(built, isNotEmpty);
    final web.DOMRect inside = areaOf(one('inside-say'));
    expect(inside.top, greaterThanOrEqualTo(areaOf(one('say')).bottom - 1));
    expect(areaOf(one('if')).top, greaterThanOrEqualTo(inside.bottom));
    one('say').focus();
    await key('ArrowDown');
    expect(focused, 'if', reason: 'what is inside is no row of the list');
    await press('say');
    await frames(3);
    expect(web.document.getElementById('inside-say'), isNull);
  });

  testClient('an open item moves with all of it', (tester) async {
    await show(tester);
    await press('say');
    await frames(3);
    final double x = areaOf(one('say')).left + 60;
    await dragTo(one('wait'), x, areaOf(one('inside-say')).top - 6);
    expect(lists['actions'], ['wait', 'say', 'if']);
    one('say').focus();
    await key('ArrowDown', alt: true);
    await frames(3);
    expect(lists['actions'], ['wait', 'if', 'say']);
    expect(focused, 'say');
    expect(web.document.getElementById('inside-say'), isNotNull);
  });

  testClient(
    'an item goes into the list of another one, but not into its own',
    (tester) async {
      await show(tester);
      await press('if');
      await frames(3);
      final double x = areaOf(one('run')).left + 60;
      await dragTo(one('wait'), x, areaOf(one('run')).top + 4);
      expect(lists['then'], ['wait', 'run']);
      expect(lists['actions'], ['say', 'if']);
      await dragTo(one('if'), x, _middle('run'));
      expect(lists['actions'], ['say', 'if']);
      expect(lists['then'], ['wait', 'run']);
      await dragTo(one('run'), x, areaOf(one('say')).top + 3);
      expect(lists['actions'], ['run', 'say', 'if']);
    },
  );

  testClient('items come and go through the slots of the caller', (
    tester,
  ) async {
    await show(tester);
    await press('add');
    await frames(3);
    expect(lists['actions']!.last, 'new');
    expect(
      areaOf(one('add')).top,
      greaterThanOrEqualTo(areaOf(one('new')).bottom),
    );
    one('remove-if').focus();
    await frames();
    await press('remove-if');
    await frames(3);
    expect(lists['actions'], ['say', 'wait', 'new']);
    expect(focused, 'wait');
  });

  testClient('a list without items is no more than the way to add one', (
    tester,
  ) async {
    final WorkDragGroup group = WorkDragGroup();
    final Map<String, List<String>> all = {
      'full': ['one'],
      'empty': [],
    };
    late Bench bench;
    bench = Bench(
      tester,
      () => StyledBox(
        children: [
          for (final MapEntry(key: String name, value: List<String> ids)
              in all.entries)
            StyledBox(
              id: name,
              children: [
                WorkOrder(
                  label: name,
                  group: group,
                  onTake: (from, to) => bench.change(() {
                    for (final List<String> ids in all.values) {
                      ids.removeWhere(from.contains);
                    }
                    ids.insertAll(to, from);
                  }),
                  items: [
                    for (final String id in ids)
                      WorkOrderItem(WorkRow(id: id, name: id, onTap: () {})),
                  ],
                  add: StyledBox.text('Add', id: 'add-$name'),
                ),
              ],
            ),
        ],
      ),
    );
    await bench.show();
    await frames(3);
    final web.DOMRect add = areaOf(one('add-empty'));
    final web.DOMRect list = areaOf(one('empty'));
    expect(add.top - list.top, closeTo(list.bottom - add.bottom, 1));
    await dragTo(one('one'), add.left + 4, add.top + 4);
    expect(all, {
      'full': <String>[],
      'empty': ['one'],
    });
  });

  testClient('an item takes over the line at the end of what it shows', (
    tester,
  ) async {
    late Bench bench;
    bool isOpen = true;
    bench = Bench(
      tester,
      () => WorkOrder(
        label: 'Offers',
        items: [
          for (final String id in ['first', 'second'])
            WorkOrderItem(
              WorkRow(
                id: id,
                name: id,
                expanded: isOpen,
                onTap: () => bench.change(() => isOpen = !isOpen),
              ),
              builder: () => WorkGroup(
                id: 'group-$id',
                label: 'Placement',
                open: false,
                onToggle: (_) {},
                builder: () => const StyledBox(),
              ),
            ),
        ],
      ),
    );
    await bench.show();
    await frames(3);
    final web.HTMLElement item = one('first-item');
    // Each line as the place of its upper edge.
    final List<double> lines = [
      for (final web.HTMLElement box in [item, ...all('#first-item *')])
        for (final (String width, bool lower) in [
          (web.window.getComputedStyle(box).borderTopWidth, false),
          (web.window.getComputedStyle(box).borderBottomWidth, true),
        ])
          if (width != '0px') lower ? areaOf(box).bottom - 1 : areaOf(box).top,
    ];
    expect(lines, hasLength(2));
    expect(lines.first, closeTo(lines.last, .1));
    expect(lines.first, closeTo(areaOf(item).bottom - 1, .1));
    expect(areaOf(one('second-item')).top, areaOf(item).bottom);
    await press('first');
    await frames(3);
    expect(
      web.window.getComputedStyle(one('first-item')).borderBottomWidth,
      '1px',
    );
  });

  testClient('the Tab key passes over the tools of the other rows', (
    tester,
  ) async {
    await show(tester);
    one('if').focus();
    await frames(3);
    List<int> stops() => [
      for (final String id in ['say', 'if', 'wait']) one('remove-$id').tabIndex,
    ];
    void send(String type) => web.document.activeElement!.dispatchEvent(
      web.KeyboardEvent(
        type,
        web.KeyboardEventInit(key: 'Tab', bubbles: true, cancelable: true),
      ),
    );
    expect(stops(), [0, 0, 0], reason: 'a screen reader gets to all of them');
    send('keydown');
    expect(stops(), [-1, 0, -1]);
    send('keydown');
    send('keyup');
    expect(stops(), [0, 0, 0]);
    expect(one('remove-say').hasAttribute('tabindex'), isFalse);
    send('keydown');
    one('add').focus();
    expect(stops(), [0, 0, 0]);
  });

  testClient('the menu of a row knows which ways the row can go', (
    tester,
  ) async {
    await show(tester);
    web.HTMLButtonElement more(String id) =>
        all('[aria-label="More, $id"]').single as web.HTMLButtonElement;
    Future<List<(String, bool)>> ways(String id) async {
      more(id).click();
      await until(() => all('[role=menuitem]').isNotEmpty);
      return [
        for (final web.HTMLElement item in all('[role=menuitem]'))
          (
            item.textContent!.startsWith('Move up') ? 'up' : 'down',
            !item.matches(':disabled,[aria-disabled=true]'),
          ),
      ];
    }

    expect(
      [
        for (final String id in ['say', 'if', 'wait']) more(id).disabled,
      ],
      [false, false, false],
    );
    expect(await ways('say'), [('up', false), ('down', true)]);
    all('[role=menuitem]').last.click();
    await until(() => all('[role=menuitem]').isEmpty);
    await frames(3);
    expect(lists['actions'], ['if', 'say', 'wait']);
    expect(await ways('wait'), [('up', true), ('down', false)]);
    all('[role=menuitem]').first.click();
    await until(() => all('[role=menuitem]').isEmpty);

    await press('if');
    await frames(3);
    expect(more('run').disabled, isTrue, reason: 'it is alone');
    await bench.change(() => lists['then']!.add('stop'));
    expect(more('run').disabled, isFalse);
    expect(more('stop').disabled, isFalse);
  });
}
