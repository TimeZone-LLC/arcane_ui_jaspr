@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:arcane_ui_jaspr/src/page_files.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/finger.dart';
import 'support/live_page.dart';

final ArcaneTheme _theme = workbenchTheme(
  'Bench',
  WorkAccent.purple,
).preferences(dark: true);

/// Shows what [build] gives, and hands out what builds it anew.
Future<void Function(VoidCallback change)> _show(
  ClientTester tester,
  Widget Function() build, {
  List<Widget> Function()? overlays,
  KeyHandler? onKey,
  bool mirrored = false,
}) async {
  late void Function(VoidCallback change) set;
  tester.pumpComponent(
    ArcaneApp(
      child: Live(
        () => WorkPage(
          theme: _theme,
          rightToLeft: mirrored,
          onKey: onKey,
          overlays: overlays?.call() ?? const [],
          child: build(),
        ),
        (hand) => set = hand,
      ),
    ),
  );
  await frames();
  return set;
}

web.HTMLElement _find(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

/// The controls in sight with a name.
web.HTMLElement _named(String name, [String selector = 'button']) =>
    _all(selector).firstWhere(
      (box) =>
          box.checkVisibility(
            web.CheckVisibilityOptions(checkVisibilityCSS: true),
          ) &&
          (box.getAttribute('aria-label') ?? box.textContent!.trim()) == name,
      orElse: () => fail('No $name in sight'),
    );

double _widthOf(web.Element box) => box.getBoundingClientRect().width;

Future<bool> _key(
  String key, {
  String code = '',
  bool shift = false,
  bool control = false,
  bool meta = false,
}) async {
  final web.KeyboardEvent press = web.KeyboardEvent(
    'keydown',
    web.KeyboardEventInit(
      key: key,
      code: code,
      shiftKey: shift,
      ctrlKey: control,
      metaKey: meta,
      bubbles: true,
      cancelable: true,
    ),
  );
  (web.document.activeElement ?? web.document.body!).dispatchEvent(press);
  await frames();
  return press.defaultPrevented;
}

final bool _isApple = web.window.navigator.platform.startsWith('Mac');

void main() {
  for (final bool mirrored in const [false, true]) {
    testClient('a column slides under its edge, right to left: $mirrored', (
      tester,
    ) async {
      windowSize(1200, 700);
      bool side = true, dock = true;
      final void Function(VoidCallback) set = await _show(
        tester,
        mirrored: mirrored,
        () => WorkFrame(
          toolbar: const WorkBar(),
          side: WorkPane(
            label: 'Files',
            width: 300,
            open: side,
            child: const StyledBox(id: 'files'),
          ),
          dock: WorkPane(
            label: 'Details',
            width: 260,
            open: dock,
            child: const StyledBox(id: 'details'),
          ),
          content: const TextRun('Work'),
        ),
      );
      final web.HTMLElement sideBox = one(WorkFrame.sideId);
      final web.HTMLElement dockBox = one(WorkFrame.dockId);
      String moves(web.Element box) =>
          web.window.getComputedStyle(box).transitionDuration;
      expect(_widthOf(sideBox), 300);
      expect(moves(sideBox), isNot(contains('0.16s')), reason: 'at rest');

      set(() => side = dock = false);
      final Set<double> widths = {};
      await until(() {
        if (!sideBox.checkVisibility()) return true;
        widths.add(_widthOf(sideBox));
        // The content stays as wide as it was, against the edge at the work.
        expect(_widthOf(one('files')), 300);
        expect(_widthOf(one('details')), 260);
        final web.DOMRect files = one('files').getBoundingClientRect();
        final web.DOMRect column = sideBox.getBoundingClientRect();
        expect(
          mirrored ? files.left - column.left : files.right - column.right,
          closeTo(0, .6),
        );
        return false;
      });
      expect(widths.where((width) => width > 0 && width < 300), isNotEmpty);
      expect(dockBox.checkVisibility(), isFalse);
      expect(_widthOf(_find('main')), 1200);

      set(() => side = true);
      await until(() => _widthOf(sideBox) > 20);
      expect(_widthOf(sideBox), lessThan(300));
      expect(_widthOf(one('files')), 300);
      // Half way it turns around and never jumps to an end.
      set(() => side = false);
      await frames(1);
      expect(_widthOf(sideBox), greaterThan(0));
      await until(() => !sideBox.checkVisibility());
      set(() => side = true);
      await until(() => _widthOf(sideBox) == 300);
      await until(() => !moves(sideBox).contains('0.16s'));
      expect(_widthOf(_find('main')), 899);
    });
  }

  testClient('a press beside a drawer leaves the focus with its button', (
    tester,
  ) async {
    windowSize(600, 700);
    bool shown = false;
    late final void Function(VoidCallback) set;
    set = await _show(
      tester,
      () => WorkFrame(
        toolbar: StyledBox(
          id: 'opener',
          tag: BoxTag.button,
          onTap: () => set(() => shown = true),
          children: const [TextRun('Files')],
        ),
        side: WorkPane(
          label: 'Files',
          drawer: shown,
          onDrawer: (open) => set(() => shown = open),
          opener: 'opener',
          child: const StyledBox(
            id: 'file',
            tag: BoxTag.button,
            children: [TextRun('One')],
          ),
        ),
        content: const TextRun('Work'),
      ),
    );
    _find('#opener').click();
    await until(() => _find('#work-side').contains(web.document.activeElement));
    // The press takes the focus, and the click comes after that.
    (web.document.activeElement! as web.HTMLElement).blur();
    (web.document.elementFromPoint(580, 400)! as web.HTMLElement).click();
    await until(() => web.document.activeElement?.id == 'opener');
    expect(shown, isFalse);
  });

  testClient('a drawer that opens does not move the page', (tester) async {
    windowSize(768, 700);
    bool shown = false;
    final void Function(VoidCallback) set = await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        dock: WorkPane(
          label: 'Details',
          coversBelow: 1000,
          drawer: shown,
          onDrawer: (_) {},
          child: const StyledBox(
            id: 'control',
            tag: BoxTag.button,
            children: [TextRun('One')],
          ),
        ),
        content: const TextRun('Work'),
      ),
    );
    set(() => shown = true);
    final Set<double> places = {};
    await until(() {
      places.add(_find('main').getBoundingClientRect().left);
      return one(WorkFrame.dockId).getBoundingClientRect().right == 768;
    });
    expect(web.document.activeElement?.id, 'control');
    expect(places, {0});
  });

  group('a column that goes', () {
    late void Function(VoidCallback) set;
    late PageWindow window;
    bool there = true, open = true;

    Future<void> show(ClientTester tester) async {
      windowSize(1200, 700);
      there = open = true;
      set = await _show(
        tester,
        () => WorkFrame(
          toolbar: const WorkBar(),
          dock: there
              ? WorkPane(
                  label: 'Details',
                  open: open,
                  child: const StyledBox(
                    id: 'control',
                    tag: BoxTag.button,
                    children: [TextRun('One')],
                  ),
                )
              : null,
          content: Builder(
            builder: (context) {
              window = PageWindow.of(context);
              return const StyledBox(
                id: 'row',
                tag: BoxTag.button,
                children: [TextRun('Row')],
              );
            },
          ),
        ),
      );
      one('control').focus();
      await frames();
    }

    testClient('leaves the focus where the page has put it', (tester) async {
      await show(tester);
      window.afterBuild(() => window.focus('row'));
      set(() => there = false);
      await frames(20);
      expect(web.document.activeElement?.id, 'row');
    });

    testClient('forgets that it had the focus once', (tester) async {
      await show(tester);
      set(() => there = false);
      await frames();
      set(() => there = true);
      await frames();
      one('row').focus();
      await frames();
      set(() => open = false);
      await frames(20);
      expect(web.document.activeElement?.id, 'row');
    });

    testClient('gives the focus to the work', (tester) async {
      await show(tester);
      set(() => open = false);
      await until(() => web.document.activeElement?.id == WorkFrame.workId);
    });
  });

  testClient('a column follows a new width after a drag', (tester) async {
    windowSize(1200, 700);
    double width = 300;
    final void Function(VoidCallback) set = await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        side: WorkPane(
          label: 'Files',
          width: width,
          child: const TextRun('One'),
        ),
        content: const TextRun('Work'),
      ),
    );
    _find('[role=separator]').focus();
    await _key('ArrowRight');
    final double dragged = _widthOf(one(WorkFrame.sideId));
    expect(dragged, greaterThan(300));
    set(() {});
    await frames();
    expect(_widthOf(one(WorkFrame.sideId)), dragged);
    set(() => width = 240);
    await frames();
    expect(_widthOf(one(WorkFrame.sideId)), 240);
  });

  testClient('a column is a tab, a drawer and a column in turn', (
    tester,
  ) async {
    windowSize(1200, 700);
    bool drawer = false;
    final void Function(VoidCallback) set = await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        dock: WorkPane(
          label: 'Details',
          coversBelow: 1000,
          asTab: true,
          tabBelow: 600,
          drawer: drawer,
          onDrawer: (open) => drawer = open,
          child: const StyledBox(id: 'details'),
        ),
        content: Builder(
          builder: (context) =>
              TextRun(WorkFrame.dockTabOf(context)?.label ?? 'Work'),
        ),
      ),
    );
    expect(_find('main').textContent, 'Work');
    windowSize(900, 700);
    await frames(3);
    final web.HTMLElement dock = one(WorkFrame.dockId);
    await until(
      () => !dock.checkVisibility(
        web.CheckVisibilityOptions(visibilityProperty: true),
      ),
    );
    set(() => drawer = true);
    await until(() => dock.getBoundingClientRect().right == 900);
    expect(_find('main').textContent, 'Work');
    expect(_widthOf(_find('main')), 900);
    windowSize(500, 700);
    await frames(3);
    expect(web.document.getElementById(WorkFrame.dockId), isNull);
    expect(_find('main').textContent, 'Details');
    expect(_find('main').hasAttribute('inert'), isFalse);
  });

  testClient('the strip of notices slides and keeps the last words', (
    tester,
  ) async {
    windowSize(1200, 700);
    List<WorkNotice> notices = const [];
    WorkNotice notice(String id) =>
        WorkNotice(id: id, tone: WorkTone.warning, text: 'About $id');
    final void Function(VoidCallback) set = await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        notice: WorkNotices(notices),
        content: const TextRun('Work'),
      ),
    );
    double top() => _find('main').getBoundingClientRect().top;
    expect(top(), 38);

    Future<Set<double>> watch(double end) async {
      final Set<double> seen = {};
      await until(() {
        seen.add(top());
        return top() == end;
      });
      return seen;
    }

    set(() => notices = [notice('one')]);
    expect((await watch(74)).length, greaterThan(2));
    set(() => notices = [notice('one'), notice('two')]);
    await frames();
    expect(top(), 74, reason: 'the second one waits behind a count');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _named('1 more').click();
    expect((await watch(110)).length, greaterThan(2));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    set(() => notices = const []);
    await frames(1);
    expect(_find('[role=status]').textContent, contains('About one'));
    expect(_find('[inert]').contains(_find('[role=status]')), isTrue);
    expect((await watch(38)).length, greaterThan(2));
    await until(() => web.document.querySelector('[role=status]') == null);

    set(() => notices = [notice('three')]);
    await watch(74);
    expect(_all('[role=status]'), hasLength(1));
  });

  testClient('a notice keeps to one line in a narrow window', (tester) async {
    const String words =
        'The connection to the server of the lobby is lost since an hour';
    windowSize(1200, 700);
    useFinger();
    List<String> labels = const ['Load again', 'Keep mine'];
    final void Function(VoidCallback) set = await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        notice: WorkNotices([
          WorkNotice(
            id: 'lost',
            tone: WorkTone.problem,
            text: words,
            actions: [
              for (final String label in labels) WorkAction(label, () {}),
            ],
            onDismiss: () {},
          ),
          const WorkNotice(id: 'old', tone: WorkTone.warning, text: 'Old'),
        ]),
        content: const TextRun('Work'),
      ),
    );
    await until(() => _all('[role=alert]').isNotEmpty);
    expect(_all('[role=alert] [tabindex]'), isEmpty);

    windowSize(390, 700);
    await frames(4);
    applyFingerRules();
    await frames(3);
    final web.HTMLElement line = _find('[role=alert]');
    final web.HTMLElement text = _find('[role=alert] [role=note]');
    expect(text.scrollWidth, greaterThan(text.clientWidth));
    expect(text.clientWidth, greaterThan(40));
    expect(text.getBoundingClientRect().height, greaterThanOrEqualTo(44));
    expect(text.getAttribute('aria-label'), words);
    double middle(web.Element box) {
      final web.DOMRect area = box.getBoundingClientRect();
      return area.top + area.height / 2;
    }

    for (final web.HTMLElement tool in _all('[role=alert] button')) {
      expect(middle(tool), closeTo(middle(line), 1), reason: tool.textContent);
      expect(tool.getBoundingClientRect().right, lessThanOrEqualTo(390));
    }
    expect(line.getBoundingClientRect().height, lessThan(60));
    expect(
      text.getBoundingClientRect().left,
      greaterThan(line.firstElementChild!.getBoundingClientRect().right),
    );

    // Tools that are too long for the line stay on the page all the same.
    set(() => labels = const ['Erneut verbinden', 'Eigene Fassung behalten']);
    await frames(4);
    applyFingerRules();
    await frames(3);
    for (final web.HTMLElement tool in _all('[role=alert] button')) {
      expect(tool.getBoundingClientRect().right, lessThanOrEqualTo(390));
      expect(tool.getBoundingClientRect().left, greaterThanOrEqualTo(0));
    }
    expect(text.clientWidth, greaterThan(40));

    text.parentElement!.dispatchEvent(
      web.PointerEvent(
        'pointerup',
        web.PointerEventInit(bubbles: true, pointerType: 'touch'),
      ),
    );
    await until(() => _all('[role=tooltip]').isNotEmpty);
    expect(_find('[role=tooltip]').textContent, words);
  });

  testClient('the room of a button in the footer does not scroll the page', (
    tester,
  ) async {
    windowSize(1200, 700);
    await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        content: const TextRun('Work'),
        footer: WorkBar.footer(
          end: [
            Button.ghost(label: 'Saved', size: ButtonSize.sm, onPressed: () {}),
          ],
        ),
      ),
    );
    final web.Element page = web.document.scrollingElement!;
    expect(page.scrollHeight, page.clientHeight);
    useFinger();
    await frames(3);
    expect(page.scrollHeight, page.clientHeight);
  });

  testClient('a column becomes a tab of the content', (tester) async {
    windowSize(1200, 700);
    await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        dock: const WorkPane(
          label: 'Details',
          coversBelow: 1000,
          asTab: true,
          child: StyledBox(id: 'details'),
        ),
        content: Builder(
          builder: (context) => switch (WorkFrame.dockTabOf(context)) {
            final WorkPane dock => StyledBox(
              id: 'tabs',
              children: [TextRun(dock.label), dock.child],
            ),
            null => const TextRun('Work'),
          },
        ),
      ),
    );
    expect(one(WorkFrame.dockId).contains(one('details')), isTrue);
    windowSize(900, 700);
    await frames(3);
    expect(web.document.getElementById(WorkFrame.dockId), isNull);
    expect(one('tabs').textContent, 'Details');
    expect(one('tabs').contains(one('details')), isTrue);
    windowSize(1200, 700);
    await frames(3);
    expect(one(WorkFrame.dockId).contains(one('details')), isTrue);
  });

  testClient('progress lies on the edge of the bar and moves nothing', (
    tester,
  ) async {
    bool runs = false;
    double? share;
    final void Function(VoidCallback) set = await _show(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        progress: runs ? WorkProgress('Saving', share: share) : null,
        content: const TextRun('Work'),
      ),
    );
    double top() => _find('main').getBoundingClientRect().top;
    expect(top(), 38);
    set(() => runs = true);
    await frames();
    final web.HTMLElement line = _find('[role=progressbar]');
    expect(top(), 38);
    expect(line.getBoundingClientRect().bottom, 38);
    expect(line.getBoundingClientRect().height, 2);
    expect(line.getAttribute('aria-label'), 'Saving');
    expect(line.getAttribute('aria-valuenow'), isNull);
    set(() => share = .25);
    await until(
      () =>
          (_widthOf(line.firstElementChild!) / _widthOf(line) - .25).abs() <
          .001,
    );
    expect(line.getAttribute('aria-valuenow'), '25');
  });

  group('tools', () {
    List<WorkTool> tools(void Function(String) ran, {bool stuck = false}) => [
      WorkTool(
        'Undo',
        icon: ArcaneIcon.undo2,
        priority: 2,
        onPressed: () => ran('undo'),
        disabledBecause: stuck ? 'Nothing to undo' : null,
      ),
      WorkTool(
        'Grid',
        icon: ArcaneIcon.grid2x2,
        pressed: true,
        startsGroup: true,
        onPressed: () => ran('grid'),
      ),
      WorkTool(
        'Add',
        icon: ArcaneIcon.plus,
        menu: [MenuItemAction(label: 'Menu', onSelect: () => ran('menu'))],
      ),
      WorkTool('Save', main: true, onPressed: () => ran('save')),
    ];

    testClient('that do not fit wait in a menu', (tester) async {
      windowSize(500, 400);
      final List<String> ran = [];
      double width = 480;
      final void Function(VoidCallback) set = await _show(
        tester,
        () => StyledBox(
          styles: [BoxStyle(width: Length.px(width))],
          children: [
            WorkBar(
              start: const [TextRun('Pack')],
              middle: const TextRun('lobby'),
              middleMin: 60,
              tools: WorkTools(tools(ran.add)),
            ),
          ],
        ),
      );
      final web.HTMLElement bar = _find('[id^=work-tools]');
      List<String> shown() => [
        for (final web.HTMLElement button in _all('[id^=work-tools] button'))
          if (button.checkVisibility(
            web.CheckVisibilityOptions(checkVisibilityCSS: true),
          ))
            button.getAttribute('aria-label') ?? button.textContent!,
      ];
      expect(shown(), ['Undo', 'Grid', 'Add', 'Save']);
      final double whole = _widthOf(bar);

      // No frame shows a bar that is too full, or one with room to spare.
      final Map<int, List<String>> steps = {};
      for (width = 300; width > 120; width -= 6) {
        set(() {});
        await frames(1);
        final List<String> now = shown();
        steps[now.length] ??= now;
        expect(bar.scrollWidth, lessThanOrEqualTo(bar.clientWidth + 1));
      }
      expect(steps[4], ['Undo', 'Grid', 'Add', 'Save']);
      expect(steps[3], ['Undo', 'Save', 'More']);
      expect(steps[2], ['Save', 'More']);

      _named('More').click();
      await until(() => _all('[role=menuitemcheckbox]').isNotEmpty);
      expect(
        _find('[role=menuitemcheckbox]').getAttribute('aria-checked'),
        'true',
      );
      _find('[role=menuitemcheckbox]').click();
      await frames();
      expect(ran, ['grid']);

      set(() => width = 480);
      await frames(1);
      expect(shown(), ['Undo', 'Grid', 'Add', 'Save']);
      expect(_widthOf(bar), whole);
      _named('Undo').click();
      _named('Save').click();
      expect(ran, ['grid', 'undo', 'save']);
    });

    testClient('keep the focus and say why they do nothing', (tester) async {
      bool stuck = false;
      final List<String> ran = [];
      final void Function(VoidCallback) set = await _show(
        tester,
        () => WorkBar(tools: WorkTools(tools(ran.add, stuck: stuck))),
      );
      final web.HTMLElement undo = _named('Undo')..focus();
      set(() => stuck = true);
      await frames();
      expect(web.document.activeElement, undo);
      expect(undo.getAttribute('aria-disabled'), 'true');
      expect(undo.getAttribute('aria-description'), 'Undo: Nothing to undo');
      undo.click();
      expect(ran, isEmpty);
      expect(_named('Grid').getAttribute('aria-pressed'), 'true');
    });

    testClient('say in the menu why they rest', (tester) async {
      await _show(
        tester,
        () => WorkBar(
          tools: WorkTools([
            WorkTool(
              'Snap',
              priority: -1,
              pressed: true,
              onPressed: () {},
              disabledBecause: 'The grid is off',
            ),
            WorkTool(
              'Add',
              priority: -1,
              menu: [MenuItemAction(label: 'Menu', onSelect: () {})],
              disabledBecause: 'Open a file first',
            ),
            WorkTool('Export', priority: -1, onPressed: () {}),
          ]),
        ),
      );
      _named('More').click();
      await until(() => _all('[role^=menuitem]').length == 3);
      final [
        web.HTMLElement snap,
        web.HTMLElement add,
        web.HTMLElement export,
      ] = _all(
        '[role^=menuitem]',
      );
      expect(snap.textContent, contains('The grid is off'));
      expect(snap.getAttribute('aria-checked'), 'true');
      expect(add.textContent, contains('Open a file first'));
      expect(export.textContent, 'Export');
    });

    testClient('make room for the number of one', (tester) async {
      int count = 0;
      final void Function(VoidCallback) set = await _show(
        tester,
        () => StyledBox(
          styles: const [BoxStyle(width: Length.px(120))],
          children: [
            WorkBar(
              tools: WorkTools([
                WorkTool(
                  'Problems',
                  id: 'problems',
                  icon: ArcaneIcon.triangleAlert,
                  priority: 1,
                  count: count,
                  onPressed: () {},
                ),
                WorkTool('Grid', icon: ArcaneIcon.grid2x2, onPressed: () {}),
                WorkTool('Snap', icon: ArcaneIcon.magnet, onPressed: () {}),
              ]),
            ),
          ],
        ),
      );
      final double before = _widthOf(one('problems'));
      bool grid() => _find(
        '[aria-label=Grid]',
      ).checkVisibility(web.CheckVisibilityOptions(visibilityProperty: true));
      expect(grid(), isTrue);
      set(() => count = 120);
      await frames(2);
      expect(one('problems').textContent, endsWith('120'));
      expect(_named('Problems, 120'), one('problems'));
      expect(_widthOf(one('problems')), greaterThan(before + 20));
      expect(grid(), isFalse);
      set(() => count = 0);
      await frames(2);
      expect(_widthOf(one('problems')), before);
      expect(grid(), isTrue);
    });

    testClient('fit again after another name', (tester) async {
      String name = 'Run';
      final void Function(VoidCallback) set = await _show(
        tester,
        () => StyledBox(
          styles: const [BoxStyle(width: Length.px(210))],
          children: [
            WorkBar(
              tools: WorkTools([
                WorkTool(name, onPressed: () {}, priority: 1),
                WorkTool('Stop', onPressed: () {}),
              ]),
            ),
          ],
        ),
      );
      _named('Stop');
      set(() => name = 'Run the whole pack once');
      await frames(1);
      _named(name);
      _named('More');
      set(() => name = 'Run');
      await frames(1);
      _named('Stop');
    });
  });

  testClient('a key and a row of the dialog do the same', (tester) async {
    final List<String> ran = [];
    bool open = false;
    late final void Function(VoidCallback) set;
    final WorkShortcuts shortcuts = WorkShortcuts([
      WorkShortcut('Mod+S', 'Save', group: 'File', action: () => ran.add('s')),
      const WorkShortcut('Mod+Z', 'Undo', group: 'Edit'),
      WorkShortcut('F9', 'Run', group: 'Edit', action: () => ran.add('run')),
      WorkShortcut('?', 'Keys', action: () => set(() => open = true)),
    ]);
    set = await _show(
      tester,
      () => const WorkSearch(
        id: 'find',
        label: 'Search',
        value: '',
        onChanged: _ignore,
      ),
      onKey: shortcuts.handle,
      overlays: () => [
        WorkShortcutsDialog(
          shortcuts,
          open: open,
          onClose: () => set(() => open = false),
        ),
      ],
    );
    Future<bool> mod(String key, String code) =>
        _key(key, code: code, control: !_isApple, meta: _isApple);
    expect(await mod('s', 'KeyS'), isTrue);
    expect(await mod('ы', 'KeyS'), isTrue, reason: 'the same key in Russian');
    expect(await _key('F9', code: 'F9'), isTrue);
    expect(ran, ['s', 's', 'run']);

    _find('input').focus();
    expect(await _key('?', code: 'Slash', shift: true), isFalse);
    expect(await mod('z', 'KeyZ'), isFalse, reason: 'the field undoes itself');
    expect(await mod('s', 'KeyS'), isTrue);
    expect(open, isFalse);
    _find('input').blur();
    await _key('?', code: 'Slash', shift: true);
    await until(() => web.document.querySelector('dialog[open]') != null);

    expect(await _key('F9', code: 'F9'), isFalse, reason: 'under the dialog');
    final web.HTMLElement dialog = _find('dialog[open]');
    expect(
      dialog.textContent,
      allOf(contains('File'), contains(_isApple ? 'Cmd' : 'Ctrl')),
    );
    ran.clear();
    _all('dialog[open] button')
        .firstWhere((row) => row.textContent!.startsWith('Run'))
        .click();
    await frames();
    expect(ran, ['run']);
    expect(open, isFalse);
  });

  testClient('files that fall on the page come with their bytes', (
    tester,
  ) async {
    final List<List<PageFile>> got = [];
    bool takes = true;
    final void Function(VoidCallback) set = await _show(
      tester,
      () => const TextRun('Work'),
      overlays: () => [
        WorkDrop(label: 'Open here', onFiles: takes ? got.add : null),
      ],
    );
    bool drag(String type, {required bool files}) {
      final web.DataTransfer load = web.DataTransfer();
      if (files) {
        load.items.add(
          web.File(
            ['{"a":1}'.toJS].toJS,
            'lobby.json',
            web.FilePropertyBag(type: 'application/json'),
          ),
        );
      } else {
        load.setData('text/plain', 'words');
      }
      final web.DragEvent event = web.DragEvent(
        type,
        web.DragEventInit(dataTransfer: load, bubbles: true, cancelable: true),
      );
      web.document.body!.dispatchEvent(event);
      return event.defaultPrevented;
    }

    bool shaded() => web.document.body!.textContent!.contains('Open here');
    expect(drag('dragenter', files: false), isFalse);
    await frames();
    expect(shaded(), isFalse, reason: 'a dragged word is no file');

    drag('dragenter', files: true);
    expect(drag('dragover', files: true), isTrue);
    await frames();
    expect(shaded(), isTrue);
    drag('dragleave', files: true);
    await until(() => !shaded());
    drag('dragenter', files: true);
    await until(shaded);
    web.document.body!.dispatchEvent(
      web.PointerEvent('pointermove', web.PointerEventInit(bubbles: true)),
    );
    await frames();
    expect(shaded(), isFalse, reason: 'a pointer moves only after a drag');
    drag('dragenter', files: true);
    expect(drag('drop', files: true), isTrue);
    await until(() => got.isNotEmpty);
    expect(shaded(), isFalse);
    final PageFile file = got.single.single;
    expect((file.name, file.path), ('lobby.json', 'lobby.json'));
    expect(await file.readText(), '{"a":1}');

    set(() => takes = false);
    await frames();
    drag('dragenter', files: true);
    await frames();
    expect(shaded(), isFalse);
    expect(drag('drop', files: true), isTrue, reason: 'the page stays');
    await frames();
    expect(got, hasLength(1));
  });

  testClient('files go to the view before the page', (tester) async {
    final List<String> got = [];
    bool imports = true;
    WorkDrop drop(String name) =>
        WorkDrop(label: name, onFiles: (_) => got.add(name));
    final void Function(VoidCallback) set = await _show(
      tester,
      () => StyledBox(children: [if (imports) drop('Import')]),
      overlays: () => [drop('Open here')],
    );
    await frames(3);
    void drag(String type) => web.document.body!.dispatchEvent(
      web.DragEvent(
        type,
        web.DragEventInit(
          dataTransfer: web.DataTransfer()
            ..items.add(web.File(['a'.toJS].toJS, 'a.txt')),
          bubbles: true,
          cancelable: true,
        ),
      ),
    );
    List<String> shaded() => [
      for (final String name in ['Import', 'Open here'])
        if (web.document.body!.textContent!.contains(name)) name,
    ];
    drag('dragenter');
    await frames();
    expect(shaded(), ['Import']);
    drag('drop');
    await until(() => got.isNotEmpty);
    expect(got, ['Import']);
    set(() => imports = false);
    await frames();
    drag('dragenter');
    await frames();
    expect(shaded(), ['Open here']);
    drag('drop');
    await until(() => got.length == 2);
    expect(got.last, 'Open here');
  });

  testClient('a folder of the disk is read by its handle', (tester) async {
    final web.FileSystemDirectoryHandle root = await web
        .window
        .navigator
        .storage
        .getDirectory()
        .toDart;
    Future<web.FileSystemDirectoryHandle> folder(
      web.FileSystemDirectoryHandle around,
      String name,
    ) => around
        .getDirectoryHandle(
          name,
          web.FileSystemGetDirectoryOptions(create: true),
        )
        .toDart;
    final web.FileSystemDirectoryHandle pack = await folder(root, 'pack');
    final web.FileSystemDirectoryHandle inner = await folder(pack, 'menus');
    for (final (web.FileSystemDirectoryHandle at, String name) in [
      (pack, 'pack.json'),
      (inner, 'shop.json'),
    ]) {
      final web.FileSystemFileHandle file = await at
          .getFileHandle(name, web.FileSystemGetFileOptions(create: true))
          .toDart;
      final web.FileSystemWritableFileStream out = await file
          .createWritable()
          .toDart;
      await out.write(name.toJS).toDart;
      await out.close().toDart;
    }
    final List<PageFile> files = await filesUnder(pack);
    files.sort((a, b) => a.path.compareTo(b.path));
    expect(
      [for (final PageFile file in files) file.path],
      ['pack/menus/shop.json', 'pack/pack.json'],
    );
    expect(await files.first.readText(), 'shop.json');
    await root
        .removeEntry('pack', web.FileSystemRemoveOptions(recursive: true))
        .toDart;
  });

  testClient('a question of one line has no empty part', (tester) async {
    final WorkQuestions questions = WorkQuestions();
    await _show(
      tester,
      () => const TextRun('Work'),
      overlays: () => [WorkQuestionDialog(questions)],
    );
    questions.ask(const WorkQuestion('Kick Magic_Psycho?', main: 'Kick'));
    await frames(4);
    final web.HTMLElement title = _find('dialog[open] [data-panel-title]');
    final web.HTMLElement actions = _find('dialog[open] [data-panel-actions]');
    expect(
      actions.getBoundingClientRect().top,
      closeTo(title.getBoundingClientRect().bottom, .1),
    );
    expect(
      [
        web.window.getComputedStyle(title).borderBottomWidth,
        web.window.getComputedStyle(actions).borderTopWidth,
      ],
      ['1px', '0px'],
      reason: 'one line is between them',
    );
  });

  testClient('a question starts at the safe answer', (tester) async {
    final WorkQuestions questions = WorkQuestions();
    await _show(
      tester,
      () => const StyledBox(
        id: 'opener',
        tag: BoxTag.button,
        children: [TextRun('Delete')],
      ),
      overlays: () => [WorkQuestionDialog(questions)],
    );
    String focused() => web.document.activeElement!.textContent!;
    one('opener').focus();
    final List<Future<WorkAnswer>> answers = [
      questions.ask(
        const WorkQuestion(
          'Delete lobby.json?',
          text: 'Nobody can open it after that.',
          main: 'Delete',
          other: 'Move to trash',
          destructive: true,
        ),
      ),
      questions.ask(const WorkQuestion('Publish now?', main: 'Publish')),
    ];
    await until(() => web.document.querySelector('dialog[open]') != null);
    await frames();
    expect(_all('dialog[open]'), hasLength(1));
    expect(focused(), 'Cancel');
    expect(
      [for (final web.HTMLElement b in _all('dialog button')) b.textContent],
      ['Cancel', 'Move to trash', 'Delete'],
    );
    _named('Move to trash').click();
    expect(await answers[0], WorkAnswer.other);
    await until(() => focused() == 'Publish');
    _find('dialog[open]')
        .dispatchEvent(web.Event('cancel', web.EventInit(cancelable: true)));
    expect(await answers[1], WorkAnswer.cancel);
    await until(() => web.document.querySelector('dialog[open]') == null);
    expect(focused(), 'Delete', reason: 'back at the button that has asked');
  });

  testClient('a tool with a hint takes itself away', (tester) async {
    bool there = true;
    late final void Function(VoidCallback) set;
    set = await _show(
      tester,
      () => StyledBox(
        children: [
          if (there)
            IconButton(
              icon: ArcaneIcon.x(size: IconSize.sm),
              tooltip: 'Dismiss',
              onPressed: () => set(() => there = false),
            ),
          const TextRun('Rest'),
        ],
      ),
    );
    final web.HTMLElement tool = _named('Dismiss')..focus();
    await frames();
    tool.click();
    await frames(3);
    expect(tool.isConnected, isFalse);
  });

  testClient('a trigger shows its own hint until its popup is open', (
    tester,
  ) async {
    await _show(
      tester,
      () => WorkBar(
        end: [
          WorkPopover(
            label: 'Grid',
            trigger: const Button(label: 'Grid', tooltip: 'Lines and steps'),
            builder: (close) => StyledBox(
              id: 'done',
              tag: BoxTag.button,
              onTap: close,
              children: const [TextRun('Done')],
            ),
          ),
          ArcaneHoverCard.hovercard(
            trigger: IconButton(
              icon: ArcaneIcon.info(size: IconSize.sm),
              tooltip: 'Pages',
            ),
            content: const Text('Three pages'),
          ),
          WorkPopover(
            label: 'Add',
            trigger: const Button(
              label: 'Add',
              tooltip: 'No more room',
              disabled: true,
            ),
            builder: (close) => const Text('Kinds'),
          ),
        ],
      ),
    );
    final web.HTMLElement trigger = _find('button[aria-haspopup=dialog]');
    void point(String type, web.HTMLElement at) {
      for (
        web.Element? box = at;
        box != null && box != web.document.body;
        box = box.parentElement
      ) {
        box.dispatchEvent(
          web.PointerEvent(type, web.PointerEventInit(pointerType: 'mouse')),
        );
      }
    }

    String? hint() => web.document.querySelector('[role=tooltip]')?.textContent;
    expect(trigger.getAttribute('aria-description'), 'Lines and steps');
    point('pointerenter', trigger);
    await until(() => hint() == 'Lines and steps');
    final web.DOMRect tip = _find('[role=tooltip]').getBoundingClientRect();
    final web.DOMRect face = trigger.getBoundingClientRect();
    expect(
      tip.left + tip.width / 2,
      closeTo(face.left + face.width / 2, 1),
      reason: 'over its button',
    );
    trigger.click();
    await until(() => web.document.getElementById('done') != null);
    await frames(3);
    expect(hint(), isNull);
    final web.DOMRect panel = _find('[role=dialog][popover]')
        .getBoundingClientRect();
    expect(panel.top, closeTo(face.bottom + 4, 1), reason: 'at its button');
    one('done').click();
    await until(() => web.document.getElementById('done') == null);
    // The focus is back on the button, and shows the hint as on any other.
    await until(() => web.document.activeElement == trigger);
    trigger.blur();
    await frames(3);
    expect(hint(), isNull, reason: 'the pointer has not moved');
    point('pointerleave', trigger);
    point('pointerenter', trigger);
    await until(() => hint() == 'Lines and steps');
    point('pointerleave', trigger);

    final web.HTMLElement info = _named('Pages');
    point('pointerenter', info);
    await until(() => hint() == 'Pages');
    await until(() => hint() == 'Three pages');
    expect(_all('[role=tooltip]'), hasLength(1));
    point('pointerleave', info);

    point('pointerenter', _named('Add'));
    await until(() => hint() == 'No more room');
  });

  testClient('a popover is a sheet in a narrow window', (tester) async {
    windowSize(1000, 700);
    int built = 0;
    await _show(
      tester,
      () => WorkBar(
        end: [
          WorkPopover(
            label: 'Grid',
            trigger: IconButton(
              icon: ArcaneIcon.grid2x2(size: IconSize.sm),
              tooltip: 'Grid settings',
            ),
            builder: (close) {
              built++;
              return StyledBox(
                id: 'done',
                tag: BoxTag.button,
                onTap: close,
                children: const [TextRun('Done')],
              );
            },
          ),
        ],
      ),
    );
    expect(built, 0);
    final web.HTMLElement trigger = _named('Grid settings');
    expect(trigger.getAttribute('aria-expanded'), 'false');
    trigger.click();
    await until(() => web.document.getElementById('done') != null);
    expect(trigger.getAttribute('aria-expanded'), 'true');
    expect(
      _find('[popover][role=dialog]').getAttribute('aria-label'),
      'Grid settings',
    );
    expect(web.document.querySelector('dialog[open]'), isNull);
    one('done')
      ..focus()
      ..click();
    await until(() => web.document.getElementById('done') == null);
    expect(web.document.activeElement, trigger);

    windowSize(390, 700);
    await frames(3);
    _named('Grid settings').click();
    await until(() => web.document.querySelector('dialog[open]') != null);
    expect(_find('dialog[open]').contains(one('done')), isTrue);
    expect(
      _find('button[aria-haspopup=dialog]').getAttribute('aria-expanded'),
      'true',
    );
    expect(_find('dialog[open] [role=heading]').textContent, 'Grid');
    one('done').click();
    await until(() => web.document.querySelector('dialog[open]') == null);
  });

  testClient('the platform refuses a full screen that nobody has pressed for', (
    tester,
  ) async {
    late PageFullScreen screen;
    await _show(
      tester,
      () => Builder(
        builder: (context) {
          screen = PageWindow.of(context).fullScreen;
          return const StyledBox(id: 'view');
        },
      ),
    );
    expect(await screen.enter('view'), isFalse);
    expect(await screen.enter('missing'), isFalse);
    expect(screen.box, isNull);
    await screen.leave();
  });
}

void _ignore(String _) {}
