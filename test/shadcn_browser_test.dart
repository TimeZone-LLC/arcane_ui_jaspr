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
    if (skin.family == 'shadcn') skin,
];

void _nothing([Object? _, Object? _]) {}

Future<void> _show(ClientTester tester, Skin skin, a.Widget child) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(
        data: skin.theme,
        child: a.Collection(children: [child]),
      ),
    ),
  );
  await _settled();
}

/// Popups are placed again in the frame after a change.
Future<void> _settled() async {
  for (int frame = 0; frame < 2; frame++) {
    await pumpEventQueue();
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
  await pumpEventQueue();
}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

web.DOMRect _box(web.Element element) => element.getBoundingClientRect();

String _style(web.Element element, String property, [String part = '']) =>
    web.window.getComputedStyle(element, part).getPropertyValue(property);

double _pixels(web.Element element, String property, [String part = '']) =>
    double.parse(_style(element, property, part).replaceAll('px', ''));

String get _focused => web.document.activeElement?.textContent?.trim() ?? '';

Future<void> _key(String key) async {
  web.document.activeElement!.dispatchEvent(
    web.KeyboardEvent(
      'keydown',
      web.KeyboardEventInit(key: key, bubbles: true, cancelable: true),
    ),
  );
  await _settled();
}

void _finger() {
  final web.Element touch = web.document.createElement('style')
    ..textContent = '.arcane-ui{--touch:44px!important}';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

const List<(String, a.Widget)> _lists = [
  (
    '[data-select-trigger]',
    a.ArcaneSelect(
      label: 'Shelf',
      options: [
        a.ArcaneSelectOption(label: 'Dracula', value: 'dracula'),
        a.ArcaneSelectOption(label: 'Emma', value: 'emma'),
      ],
      onChanged: _nothing,
    ),
  ),
  (
    '[data-combobox-trigger]',
    a.ArcaneCombobox<String>(
      label: 'Book',
      options: [
        a.ComboboxOption(value: 'dracula', label: 'Dracula'),
        a.ComboboxOption(value: 'emma', label: 'Emma'),
      ],
      onChanged: _nothing,
    ),
  ),
];

void main() {
  for (final Skin skin in _modes) {
    group(skin.name, () {
      testClient('rings a focused control two pixels off its face', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              for (final a.ButtonVariant variant in [
                a.ButtonVariant.primary,
                a.ButtonVariant.outline,
                a.ButtonVariant.link,
              ])
                a.Button(label: 'Lend', variant: variant, onPressed: _nothing),
            ],
          ),
        );
        final web.NodeList controls = web.document.querySelectorAll('button');
        expect(controls.length, 3);
        for (int i = 0; i < controls.length; i++) {
          final web.HTMLElement control = controls.item(i)! as web.HTMLElement;
          control.focus(web.FocusOptions(focusVisible: true));
          expect(_style(control, 'outline-style'), 'solid');
          expect(_pixels(control, 'outline-width'), 2);
          expect(_pixels(control, 'outline-offset'), 2);
        }
      });

      testClient('keeps the face of an icon button under a finger', (
        tester,
      ) async {
        _finger();
        await _show(
          tester,
          skin,
          a.IconButton.outline(
            icon: a.ArcaneIcon.search(),
            tooltip: 'Search',
            onPressed: _nothing,
          ),
        );
        final web.HTMLElement button = _one('button');
        expect(_box(button).width, 36);
        expect(_box(button).height, 36);
        expect(_pixels(button, 'width', '::before'), closeTo(44, .1));
        expect(_pixels(button, 'height', '::before'), closeTo(44, .1));
      });

      testClient('fills a range of days within its row', (tester) async {
        await _show(
          tester,
          skin,
          a.ArcaneCalendar(
            month: DateTime(2026, 4),
            mode: a.CalendarMode.range,
            selectedRange: a.DateRange(
              start: DateTime(2026, 4, 6),
              end: DateTime(2026, 4, 10),
            ),
            onRangeSelect: _nothing,
          ),
        );
        for (final int day in const [6, 8, 10]) {
          final String date = '2026-04-${'$day'.padLeft(2, '0')}';
          final web.HTMLElement cell = _one('[data-day="$date"]');
          expect(cell.hasAttribute('data-day-band'), isTrue, reason: date);
          expect(_pixels(cell, 'height', '::before'), _box(cell).height);
          expect(
            _pixels(cell, 'width', '::before'),
            lessThan(_box(cell).width + 5),
          );
        }
      });

      testClient('keeps the band of a range behind its days when they fade', (
        tester,
      ) async {
        const List<int> days = [6, 8, 10];
        web.HTMLElement cell(int day) =>
            _one('[data-day="2026-04-${'$day'.padLeft(2, '0')}"]');
        final Map<bool, List<String>> inks = {};
        for (final bool disabled in const [false, true]) {
          await _show(
            tester,
            skin,
            a.ArcaneFieldSet(
              disabled: disabled,
              children: [
                a.ArcaneCalendar(
                  month: DateTime(2026, 4),
                  mode: a.CalendarMode.range,
                  selectedRange: a.DateRange(
                    start: DateTime(2026, 4, 6),
                    end: DateTime(2026, 4, 10),
                  ),
                  onRangeSelect: _nothing,
                ),
              ],
            ),
          );
          inks[disabled] = [
            for (final int day in days) _style(cell(day), 'color'),
            for (final int day in const [6, 10])
              _style(cell(day), 'background-color'),
          ];
        }
        // An opacity would make each day a layer with the band on its face.
        for (final int day in days) {
          expect(_style(cell(day), 'opacity'), '1', reason: '$day');
        }
        for (int i = 0; i < inks[true]!.length; i++) {
          expect(inks[true]![i], isNot(inks[false]![i]), reason: '$i');
        }
      });

      testClient('gives a finger room between the arrows of a month', (
        tester,
      ) async {
        _finger();
        await _show(
          tester,
          skin,
          a.ArcaneCalendar(month: DateTime(2026, 4), onSelect: _nothing),
        );
        final web.DOMRect back = _box(_one('[aria-label="Previous month"]'));
        final web.DOMRect next = _box(_one('[aria-label="Next month"]'));
        expect(back.width, 32);
        expect(next.left - back.left, greaterThanOrEqualTo(44));
      });

      testClient('opens a submenu beside its row', (tester) async {
        await _show(
          tester,
          skin,
          a.ArcaneDropdownMenu(
            trigger: const a.Button.outline(label: 'Shelf'),
            items: const [
              a.MenuItemSubmenu(
                label: 'Export',
                children: [
                  a.MenuItemAction(label: 'Markdown', onSelect: _nothing),
                  a.MenuItemAction(label: 'CSV', onSelect: _nothing),
                ],
              ),
              a.MenuItemAction(label: 'Remove', onSelect: _nothing),
            ],
          ),
        );
        _one('[aria-haspopup=menu]').click();
        await _settled();
        final web.HTMLElement row = _one('[role=menuitem][aria-haspopup]');
        final double height = _box(_one('[role=menu]')).height;
        row.focus();
        await _key('ArrowRight');
        expect(_focused, 'Markdown');
        final web.DOMRect flyout = _box(_one('[data-menu-flyout]'));
        expect(flyout.left, greaterThan(_box(row).right - 8));
        expect(_box(_one('[role=menu]')).height, height);
        await _key('ArrowDown');
        expect(_focused, 'CSV');
        await _key('ArrowLeft');
        expect(web.document.activeElement, row);
        expect(row.getAttribute('aria-expanded'), 'false');
      });

      for (final (String trigger, a.Widget list) in _lists) {
        testClient('rings the row that the keyboard reached in $trigger', (
          tester,
        ) async {
          await _show(tester, skin, list);
          _one(trigger).click();
          await _settled();
          final web.HTMLElement row = _one('[role=option]');
          row.focus(web.FocusOptions(focusVisible: true));
          expect(_style(row, 'outline-style'), 'solid');
          expect(_pixels(row, 'outline-width'), 1);
          expect(_pixels(row, 'outline-offset'), -1);
        });
      }

      testClient('types into the search from the list below it', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.ArcaneCombobox<String>(
            label: 'Book',
            options: const [
              a.ComboboxOption(value: 'dracula', label: 'Dracula'),
              a.ComboboxOption(value: 'emma', label: 'Emma'),
            ],
            onChanged: _nothing,
          ),
        );
        _one('button').click();
        await _settled();
        final web.HTMLElement search = _one('input');
        search.focus();
        await _key('ArrowDown');
        expect(web.document.activeElement, isNot(search));
        await _key('e');
        expect(web.document.activeElement, search);
      });
    });
  }
}
