@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

void _nothing([Object? _]) {}

const List<ComboboxOption<int>> _tongues = <ComboboxOption<int>>[
  ComboboxOption<int>(value: 0, label: 'English'),
  ComboboxOption<int>(value: 1, label: 'Deutsch'),
];

final Map<String, Widget> _popups = <String, Widget>{
  'WorkPopover': WorkPopover(
    trigger: const Button(label: 'Open'),
    label: 'Grid',
    builder: (VoidCallback close) =>
        const Button(label: 'Inside', onPressed: _nothing),
  ),
  'ArcaneDropdownMenu': ArcaneDropdownMenu(
    trigger: const Button(label: 'Open'),
    items: <ArcaneMenuItem>[MenuItemAction(label: 'Copy', onSelect: _nothing)],
  ),
  'ArcaneCombobox': const ArcaneCombobox<int>(
    options: _tongues,
    onChanged: _nothing,
  ),
  'ArcaneSelect': const ArcaneSelect(
    options: <ArcaneSelectOption>[
      ArcaneSelectOption(label: 'One', value: '1'),
      ArcaneSelectOption(label: 'Two', value: '2'),
    ],
    onChanged: _nothing,
  ),
  'ArcaneDatePicker': const ArcaneDatePicker(onChanged: _nothing),
};

void main() {
  for (final MapEntry<String, Widget>(key: String name, value: Widget popup)
      in _popups.entries) {
    testClient('Escape should close the $name before the dialog', (
      ClientTester tester,
    ) async {
      int closed = 0;
      windowSize(1000, 700);
      await Bench(
        tester,
        () => ArcaneDialog(
          isOpen: true,
          title: 'Files',
          animate: false,
          showCloseButton: false,
          onClose: () => closed++,
          children: <Widget>[popup],
        ),
      ).show();
      final web.Element dialog = all('dialog').single;
      final web.HTMLElement trigger = all('button', dialog).first;
      trigger
        ..focus()
        ..click();
      await until(
        () => all(':popover-open', dialog).isNotEmpty,
        reason: 'It never opened',
      );
      await frames(3);
      expect(await key('Escape'), isTrue);
      await frames(3);
      expect(all(':popover-open', dialog), isEmpty);
      expect(closed, 0);
      expect(web.document.activeElement, trigger);
      await key('Escape');
      expect(closed, 1);
    });
  }

  for (final MapEntry<String, Widget>(key: String name, value: Widget popup)
      in _popups.entries) {
    for (final bool stays in <bool>[true, false]) {
      testClient('Escape should close the $name before the drawer, '
          'focus on its button: $stays', (ClientTester tester) async {
        int closed = 0;
        windowSize(1000, 700);
        await Bench(
          tester,
          () => WorkFrame(
            toolbar: const WorkBar(),
            side: WorkPane(
              label: 'Files',
              drawer: true,
              coversBelow: 1200,
              onDrawer: (_) => closed++,
              child: popup,
            ),
            content: const TextRun('Work'),
          ),
        ).show();
        final web.HTMLElement trigger = all('nav button, aside button').first;
        trigger
          ..focus()
          ..click();
        await until(() => all(':popover-open').isNotEmpty);
        await frames(3);
        final web.HTMLElement now =
            web.document.activeElement! as web.HTMLElement;
        stays ? trigger.focus() : now.blur();
        await frames(3);
        expect(all(':popover-open'), hasLength(1));
        expect(await key('Escape'), isTrue);
        await frames(3);
        expect(all(':popover-open'), isEmpty);
        expect(closed, 0);
        await key('Escape');
        expect(closed, 1);
      });
    }
  }

  testClient('a hint under the pointer should not keep Escape', (
    ClientTester tester,
  ) async {
    int closed = 0;
    windowSize(390, 700);
    await Bench(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        side: WorkPane(
          label: 'Files',
          drawer: true,
          onDrawer: (_) => closed++,
          child: const ArcaneHoverCard.tooltip(
            textContent: 'Copies the file',
            child: Button(id: 'copy', label: 'Copy', onPressed: _nothing),
          ),
        ),
        content: const TextRun('Work'),
      ),
    ).show();
    final web.DOMRect place = areaOf(one('copy'));
    one('copy').parentElement!.dispatchEvent(
      web.PointerEvent(
        'pointerenter',
        web.PointerEventInit(
          pointerType: 'mouse',
          clientX: place.left.round() + 2,
          clientY: place.top.round() + 2,
        ),
      ),
    );
    await until(() => all('[role=tooltip]').isNotEmpty);
    await frames(3);
    await key('Escape');
    expect(closed, 1);
    expect(all('[role=tooltip]'), isEmpty);
  });

  testClient('the focus should go to the chosen tab of a dialog', (
    tester,
  ) async {
    bool open = false;
    int chosen = 2;
    late final Bench bench;
    bench = Bench(
      tester,
      () => StyledBox(
        children: [
          StyledBox(id: 'opener', tag: BoxTag.button, onTap: () {}),
          ArcaneDialog(
            title: 'Settings',
            isOpen: open,
            showCloseButton: false,
            showTitleCloseButton: true,
            onClose: () => bench.change(() => open = false),
            child: WorkTabs<int>(
              id: 'part',
              label: 'Part',
              tabs: const [
                WorkTab(0, 'Files'),
                WorkTab(1, 'Server'),
                WorkTab(2, 'Look'),
              ],
              selected: chosen,
              onSelected: (next) => bench.change(() => chosen = next),
            ),
          ),
        ],
      ),
    );
    await bench.show();
    one('opener').focus();
    await bench.change(() => open = true);
    expect(web.document.activeElement?.textContent, 'Look');
    await key('Escape');
    expect(focused, 'opener');
    chosen = 0;
    await bench.change(() => open = true);
    expect(web.document.activeElement?.textContent, 'Files');
  });

  testClient('Escape should close the inner one of two popovers', (
    ClientTester tester,
  ) async {
    await Bench(
      tester,
      () => ArcanePopover(
        trigger: const Button(id: 'outer', label: 'Outer'),
        content: const ArcanePopover(
          trigger: Button(id: 'inner', label: 'Inner'),
          content: Button(id: 'deep', label: 'Deep', onPressed: _nothing),
        ),
      ),
    ).show();
    one('outer').click();
    await until(() => all('#inner').isNotEmpty);
    await frames(3);
    for (final bool away in <bool>[false, true]) {
      one('inner').click();
      await until(() => all('#deep').isNotEmpty);
      await frames(3);
      if (away) (web.document.activeElement! as web.HTMLElement).blur();
      await key('Escape');
      expect(all('#deep'), isEmpty);
      expect(all('#inner'), hasLength(1));
    }
    await key('Escape');
    expect(all('#inner'), isEmpty);
  });
}
