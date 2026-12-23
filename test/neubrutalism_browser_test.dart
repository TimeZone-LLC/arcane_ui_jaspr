@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

final List<Skin> _modes = [
  for (final Skin skin in skins)
    if (skin.family == 'neubrutalism') skin,
];

void _nothing([Object? _, Object? _]) {}

Future<void> _show(
  ClientTester tester,
  Skin skin,
  List<a.Widget> children,
) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(
        data: skin.theme,
        child: a.Collection(children: children),
      ),
    ),
  );
  await pumpEventQueue();
}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

String _style(web.Element element, String property, [String? part]) =>
    (part == null
            ? web.window.getComputedStyle(element)
            : web.window.getComputedStyle(element, part))
        .getPropertyValue(property);

/// Popups are placed again in the frame after a change.
Future<void> _settled() async {
  for (int frame = 0; frame < 2; frame++) {
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
  await pumpEventQueue();
}

/// Outline, its distance and the slab of [part] while it has the focus.
Future<List<String>> _focused(web.HTMLElement part, web.Element frame) async {
  part.focus();
  await pumpEventQueue();
  // The focus moves the frame. Read the end of the way.
  for (final web.Animation move in frame.getAnimations().toDart) {
    move.finish();
  }
  return [
    _style(frame, 'outline-width'),
    _style(frame, 'outline-offset'),
    _style(frame, 'outline-style'),
    _slab(frame),
  ];
}

/// Offset of the hard shadow, without its color.
String _slab(web.Element element) =>
    RegExp(r'(\d+px \d+px) 0px 0px')
        .firstMatch(_style(element, 'box-shadow'))
        ?.group(1) ??
    'none';

void main() {
  for (final Skin skin in _modes) {
    testClient('${skin.name} fields and triggers share one focus', (
      tester,
    ) async {
      await _show(tester, skin, [
        const a.TextInput(label: 'Name', value: 'Ada', onChanged: _nothing),
        const a.TextInput(
          label: 'Price',
          value: '12',
          prefix: a.Text('EUR'),
          onChanged: _nothing,
        ),
        const a.ArcaneSelect(
          label: 'Shelf',
          value: 'one',
          options: [a.ArcaneSelectOption(label: 'One', value: 'one')],
          onChanged: _nothing,
        ),
        a.ArcaneDatePicker(
          label: 'Return by',
          value: DateTime(2026, 4, 24),
          onChanged: _nothing,
        ),
      ]);
      const List<String> ring = ['3px', '2px', 'solid', '5px 5px'];
      final List<web.HTMLElement> inputs = _all('input');
      final web.HTMLElement framed = _one('[data-frame]');
      expect(_slab(inputs.first), '3px 3px');
      expect(_slab(framed), '3px 3px');
      expect(await _focused(inputs.first, inputs.first), ring);
      expect(await _focused(inputs[1], framed), ring);
      expect(_style(inputs[1], 'outline-style'), 'none');
      for (final String trigger in [
        '[data-select-trigger]',
        '[data-date-trigger]',
      ]) {
        expect(await _focused(_one(trigger), _one(trigger)), ring);
      }
    });

    testClient('${skin.name} marks and actions sit inside the field', (
      tester,
    ) async {
      await _show(tester, skin, [
        const a.TextInput(
          label: 'Price',
          value: '12',
          prefix: a.Text('EUR'),
          onChanged: _nothing,
        ),
        const a.Search(value: 'maps', onChanged: _nothing),
      ]);
      final List<web.HTMLElement> frames = _all('[data-frame]');
      expect(frames, hasLength(2));
      expect(frames.first.textContent, contains('EUR'));
      final web.DOMRect box = frames.last.getBoundingClientRect();
      final web.DOMRect clear = frames.last
          .querySelector('button')!
          .getBoundingClientRect();
      expect(clear.right, lessThan(box.right));
      expect(clear.top, greaterThan(box.top));
      expect(clear.bottom, lessThan(box.bottom));

      web.document.body!.focus();
      frames.first.click();
      expect(web.document.activeElement, frames.first.querySelector('input'));
    });

    testClient('${skin.name} tabs stand on one ledge', (tester) async {
      await _show(tester, skin, [
        a.ArcaneTabs(
          tabs: [
            for (final String label in ['Shelf', 'Loans', 'Archive'])
              a.ArcaneTabItem(
                label: label,
                disabled: label == 'Archive',
                content: a.Text('$label panel'),
              ),
          ],
        ),
      ]);
      final List<web.HTMLElement> tabs = _all('[role=tab]');
      for (final web.HTMLElement tab in tabs) {
        expect(_style(tab, 'border-bottom-width', '::after'), '3px');
        expect(
          _style(tab, 'border-bottom-color', '::after'),
          _style(tabs.first, 'border-bottom-color', '::after'),
        );
      }
      // The ledge has to keep its ink under a tab that is off.
      expect(_style(tabs.last, 'opacity'), '1');
      expect(_style(tabs.last, 'color'), isNot(_style(tabs[1], 'color')));
    });

    testClient('${skin.name} plain content answers a tap with a line', (
      tester,
    ) async {
      await _show(tester, skin, [
        const a.OnGesture.press(action: _nothing, child: a.Text('Ada')),
        const a.Card(onTap: _nothing, child: a.Text('Open')),
      ]);
      final web.HTMLElement tap = _one('[role=button][data-tap]');
      expect(_style(tap, 'box-shadow'), 'none');
      expect(_style(tap, '--control-hover'), startsWith('0 3px'));
      expect(_style(_one('[data-slab]'), '--control-hover'), startsWith('7px'));
    });

    testClient('${skin.name} code keeps its divider in the middle', (
      tester,
    ) async {
      await _show(tester, skin, [
        const a.ArcaneOtpInput(
          label: 'Code',
          length: 4,
          value: '1852',
          separator: '-',
          onChanged: _nothing,
        ),
        const a.TextInput(label: 'Name', onChanged: _nothing),
      ]);
      expect(_all('[data-digit]'), hasLength(4));
      final double divider = _all('[data-code-fields] *')
          .where((part) => part.textContent == '-')
          .last
          .getBoundingClientRect()
          .left;
      expect(
        divider,
        greaterThan(_one('[data-digit="1"]').getBoundingClientRect().left),
      );
      expect(
        divider,
        lessThan(_one('[data-digit="2"]').getBoundingClientRect().left),
      );
      final web.HTMLElement code = _all('label, legend, span, div').firstWhere(
        (part) => part.children.length == 0 && part.textContent == 'Code',
      );
      final web.HTMLElement name = _all('label, legend, span, div').firstWhere(
        (part) => part.children.length == 0 && part.textContent == 'Name',
      );
      for (final String property in ['font-weight', 'font-size', 'color']) {
        expect(_style(code, property), _style(name, property));
      }
    });

    testClient('${skin.name} code spends its gaps before its slots', (
      tester,
    ) async {
      for (final (double room, int length, double gap) in [
        (288, 6, 4),
        (358, 6, 10),
        (288, 4, 10),
      ]) {
        await _show(tester, skin, [
          a.SizedBox(
            width: room,
            child: a.ArcaneOtpInput(
              length: length,
              separator: '-',
              onChanged: _nothing,
            ),
          ),
        ]);
        final List<web.DOMRect> slots = [
          for (final web.HTMLElement slot in _all('[data-digit]'))
            slot.getBoundingClientRect(),
        ];
        expect(slots, hasLength(length));
        expect(slots.map((slot) => slot.top).toSet(), hasLength(1));
        expect(slots[1].left - slots[0].right, closeTo(gap, .5));
        expect(slots.first.width, greaterThan(41.5));
      }
    });

    testClient('${skin.name} range runs as one band', (tester) async {
      await _show(tester, skin, [
        a.ArcaneCalendar(
          month: DateTime(2026, 4),
          mode: a.CalendarMode.range,
          selectedRange: a.DateRange(
            start: DateTime(2026, 4, 14),
            end: DateTime(2026, 4, 17),
          ),
          onRangeSelect: _nothing,
        ),
      ]);
      web.HTMLElement day(String date) => _one('button[aria-label^="$date"]');
      expect(_style(day('Apr 14, 2026'), 'box-shadow'), 'none');
      for (final String inner in ['Apr 15, 2026', 'Apr 16, 2026']) {
        expect(
          _style(day(inner), 'box-shadow'),
          contains(_style(day(inner), 'background-color')),
        );
      }
      // Days of the next month lose their ink and keep their weight.
      expect(_style(day('May 1, 2026'), 'font-weight'), '700');
    });

    testClient('${skin.name} open trigger keeps the hover fill', (
      tester,
    ) async {
      await _show(tester, skin, [
        const a.ArcaneDropdownMenu(
          trigger: a.Button.secondary(label: 'Shelf'),
          items: [a.MenuItemAction(label: 'New shelf', onSelect: _nothing)],
        ),
      ]);
      final web.HTMLElement trigger = _one('[aria-haspopup=menu]');
      final String rest = _style(trigger, 'background-color');
      trigger.click();
      await pumpEventQueue();
      for (final web.Animation change in trigger.getAnimations().toDart) {
        change.finish();
      }
      expect(trigger.getAttribute('aria-expanded'), 'true');
      expect(_style(trigger, 'background-color'), isNot(rest));
    });

    testClient('${skin.name} panels open below the slab of a trigger', (
      tester,
    ) async {
      await _show(tester, skin, [
        const a.ArcaneDropdownMenu(
          trigger: a.Button.secondary(label: 'Shelf'),
          items: [a.MenuItemAction(label: 'New shelf', onSelect: _nothing)],
        ),
        const a.ArcaneNavDropdown(
          label: 'Guides',
          width: 200,
          content: a.Text('Themes'),
        ),
      ]);
      for (final (String trigger, String panel) in const [
        ('[aria-haspopup=menu]', '[data-menu-style]'),
        ('[data-nav-trigger]', 'nav[popover]'),
      ]) {
        // The lift of a hovered trigger does not move its panel.
        final double foot = _one(trigger).getBoundingClientRect().bottom;
        _one(trigger).click();
        await _settled();
        expect(
          _one(panel).getBoundingClientRect().top - foot,
          closeTo(8, 1),
          reason: panel,
        );
      }
    });

    testClient('${skin.name} empty table says so across its columns', (
      tester,
    ) async {
      await _show(tester, skin, [
        a.DataTable<int>(
          items: const [],
          emptyMessage: 'No scores yet',
          columns: [
            for (final String header in ['Name', 'Score'])
              a.DataColumn<int>(
                header: header,
                builder: (value) => a.Text('$value'),
              ),
          ],
        ),
      ]);
      expect(_all('th'), hasLength(2));
      final web.HTMLElement cell = _one('tbody td');
      expect(cell.getAttribute('colspan'), '2');
      expect(cell.textContent, 'No scores yet');
    });

    testClient('${skin.name} links and rows draw their marks', (tester) async {
      await _show(tester, skin, [
        const a.Button.link(label: 'Read more', href: '/more'),
        const a.ArcaneSidebarItem(label: 'Loans', onTap: _nothing),
      ]);
      expect(_style(_one('a[href]'), 'text-decoration-thickness'), '2px');
      final web.HTMLElement row = _one('[data-sidebar-item]');
      expect((await _focused(row, row)).take(3), ['2px', '-6px', 'solid']);
    });
  }
}
