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
    if (skin.family == 'studio') skin,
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

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

web.DOMRect _box(web.Element element) => element.getBoundingClientRect();

String _style(web.Element element, String property, [String part = '']) =>
    web.window.getComputedStyle(element, part).getPropertyValue(property);

double _pixels(web.Element element, String property, [String part = '']) =>
    double.parse(_style(element, property, part).replaceAll('px', ''));

String _rgb(int color) =>
    'rgb(${color >> 16 & 255}, ${color >> 8 & 255}, ${color & 255})';

Future<void> _press(web.HTMLElement element) async {
  element.click();
  await _settled();
}

String _sheet() =>
    [for (final web.HTMLElement style in _all('style')) style.textContent]
        .join();

void _ring(web.HTMLElement element) =>
    element.focus(web.FocusOptions(focusVisible: true));

void _finger() {
  final web.Element touch = web.document.createElement('style')
    ..textContent = '.arcane-ui{--touch:44px!important}';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

/// Holds one value the way a screen does.
class _Held<T> extends a.StatefulWidget {
  final T first;
  final a.Widget Function(T value, a.ValueChanged<T> change) child;
  const _Held(this.first, this.child);

  @override
  a.State<_Held<T>> createState() => _HeldState<T>();
}

class _HeldState<T> extends a.State<_Held<T>> {
  late T value = widget.first;

  @override
  a.Widget build(a.BuildContext context) =>
      widget.child(value, (T next) => setState(() => value = next));
}

a.Widget _switch({required bool on, List<bool>? asked}) => _Held<bool>(
  on,
  (bool value, a.ValueChanged<bool> change) => a.ArcaneToggleSwitch(
    label: 'Sync',
    value: value,
    onChanged: (bool next) {
      asked?.add(next);
      change(next);
    },
  ),
);

web.HTMLInputElement get _input =>
    _one('input[role=switch]') as web.HTMLInputElement;

web.HTMLElement _half(bool state) => _one('[data-half=$state]');

a.Widget _spans({required bool joined}) => a.ArcaneToggleGroup(
  ariaLabel: 'Span',
  value: 'day',
  joined: joined,
  onChanged: _nothing,
  items: [
    a.ToggleGroupItem.text('day', label: 'Day'),
    a.ToggleGroupItem.text('week', label: 'Week'),
  ],
);

const a.Widget _books = a.StaticTable(
  headers: ['Title', 'Year'],
  rows: [
    [a.Text('Walden'), a.Text('1854')],
    [a.Text('Dracula'), a.Text('1897')],
    [a.Text('Emma'), a.Text('1815')],
  ],
);

void main() {
  for (final Skin skin in _modes) {
    final a.ThemePalette p = skin.theme.colors.roles!;

    group(skin.name, () {
      testClient('asks for the state of the half that was pressed', (
        tester,
      ) async {
        final List<bool> asked = [];
        await _show(tester, skin, _switch(on: true, asked: asked));
        expect(
          _all('[data-half]').map((web.HTMLElement half) => half.textContent),
          ['On', 'Off'],
        );
        await _press(_half(true));
        expect(asked, isEmpty, reason: 'the switch is on already');
        await _press(_half(false));
        expect(asked, [false]);
        expect(_input.checked, isFalse);
        await _press(_half(false));
        expect(asked, [false]);
        await _press(_half(true));
        expect(asked, [false, true]);
        expect(_input.checked, isTrue);
        expect(_style(_half(true), 'background-color'), _rgb(p.primary));
        expect(_style(_half(false), 'background-color'), 'rgba(0, 0, 0, 0)');
      });

      testClient('keeps the role, the label and the keys of a switch', (
        tester,
      ) async {
        final List<bool> asked = [];
        await _show(tester, skin, _switch(on: false, asked: asked));
        expect(_input.type, 'checkbox');
        expect(
          _all('[data-half]')
              .map((web.HTMLElement half) => half.getAttribute('aria-hidden')),
          everyElement('true'),
        );
        _ring(_input);
        expect(web.document.activeElement, _input);
        expect(_style(_one('[data-switch]'), 'outline-width'), '2px');
        // Space reaches the page as a click on the input itself.
        await _press(_input);
        expect(asked, [true]);
        expect(_input.checked, isTrue);
        await _press(_one('label.check'));
        expect(asked, [true, false]);
        expect(_input.checked, isFalse);
      });

      testClient('stays where its owner holds it', (tester) async {
        await _show(
          tester,
          skin,
          const a.Collection(
            children: [
              a.ArcaneToggleSwitch(
                label: 'Sync',
                value: true,
                onChanged: _nothing,
              ),
              a.ArcaneToggleSwitch(label: 'Lent', value: true, disabled: true),
            ],
          ),
        );
        for (final web.HTMLElement half in _all('[data-half=false]')) {
          await _press(half);
        }
        for (final web.HTMLElement input in _all('input[role=switch]')) {
          expect((input as web.HTMLInputElement).checked, isTrue);
        }
        expect(_style(_all('label.check').last, 'cursor'), 'not-allowed');
      });

      testClient('keeps both halves still when the state changes', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          _Held<bool>(
            true,
            (bool value, a.ValueChanged<bool> change) => a.ArcaneToggleSwitch(
              label: 'Shelf',
              states: ('Lent', 'Shelved'),
              value: value,
              onChanged: change,
            ),
          ),
        );
        List<double> widths() => [
          for (final web.HTMLElement half in _all('[data-half]'))
            _box(half).width,
        ];
        final List<double> before = widths();
        expect(before.first, before.last);
        await _press(_half(false));
        expect(widths(), before);
      });

      testClient('clears a search with its own mark alone', (tester) async {
        await _show(
          tester,
          skin,
          const a.Search(label: 'Find a book', value: 'emma'),
        );
        expect(_all('[aria-label="Clear search"]'), hasLength(1));
        // Chromium does not report the style of its own mark.
        expect(
          _sheet(),
          contains(
            '.arcane-ui [data-field=studio] '
            'input::-webkit-search-cancel-button{display:none}',
          ),
        );
        final web.DOMRect frame = _box(_one('[data-frame]'));
        final web.DOMRect clear = _box(_one('[aria-label="Clear search"]'));
        expect(frame.height, 28);
        expect(clear.right, lessThan(frame.right));
        expect(clear.height, lessThan(frame.height));
      });

      testClient('draws a line of blue around a field in use', (tester) async {
        await _show(
          tester,
          skin,
          const a.Collection(
            children: [
              a.TextInput(label: 'Title', onChanged: _nothing),
              a.TextArea(label: 'Notes', onChanged: _nothing),
              a.TextInput(
                label: 'Year',
                error: 'Enter four digits',
                onChanged: _nothing,
              ),
            ],
          ),
        );
        for (final web.HTMLElement field in _all('input,textarea')) {
          expect(_style(field, 'outline-style'), 'none');
          _ring(field);
          expect(_style(field, 'outline-style'), 'solid');
          expect(_style(field, 'outline-color'), _rgb(p.ring));
          final bool wrong = field.getAttribute('aria-invalid') == 'true';
          expect(
            _style(field, 'border-top-color'),
            _rgb(wrong ? p.destructive : p.ring),
          );
        }
      });

      testClient('fills the track of a value and of a range', (tester) async {
        await _show(
          tester,
          skin,
          const a.Collection(
            children: [
              a.ArcaneSlider(label: 'Size', value: 40, onChanged: _nothing),
              a.ArcaneSlider.range(
                label: 'Years',
                min: 0,
                max: 100,
                minValue: 25,
                maxValue: 75,
                onRangeChanged: _nothing,
              ),
            ],
          ),
        );
        final List<web.HTMLElement> meters = _all('[data-meter=studio]');
        expect(meters, hasLength(2));
        for (final web.HTMLElement meter in meters) {
          final web.Element rail = meter.querySelector('.meter-rail')!;
          final web.Element fill = rail.querySelector(':scope>span')!;
          expect(_box(rail).height, 4);
          expect(_style(rail, 'background-color'), _rgb(p.accentHover));
          expect(_style(fill, 'background-color'), _rgb(p.ring));
          final bool range = meter.hasAttribute('data-range');
          final double start = _box(fill).left - _box(rail).left;
          final double share = _box(fill).width / _box(rail).width;
          expect(start > 1, range);
          expect(share, closeTo(range ? .5 : .4, .02));
        }
        final List<web.HTMLElement> thumbs = _all('.meter-thumb');
        expect(thumbs, hasLength(3));
        for (final web.HTMLElement thumb in thumbs) {
          expect((_box(thumb).width, _box(thumb).height), (14, 14));
          expect(_style(thumb, 'background-color'), _rgb(p.ring));
        }
      });

      testClient('scrolls with a bar of eight pixels', (tester) async {
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              for (final a.ScrollbarStyle style in a.ScrollbarStyle.values)
                a.ArcaneScrollArea.vertical(
                  label: style.name,
                  height: 80,
                  scrollbar: a.ScrollbarVisibility.always,
                  scrollbarStyle: style,
                  child: const a.SizedBox(width: 40, height: 400),
                ),
            ],
          ),
        );
        double bar(a.ScrollbarStyle style) => _pixels(
          _one('.scroll-area[aria-label="${style.name}"]'),
          'width',
          '::-webkit-scrollbar',
        );
        expect(bar(a.ScrollbarStyle.default_), 8);
        expect(bar(a.ScrollbarStyle.thin), 6);
        expect(bar(a.ScrollbarStyle.minimal), lessThan(6));
      });

      testClient('marks the current tab with two pixels of blue', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          const a.ArcaneTabBar(
            label: 'Shelves',
            selectedIndex: 0,
            onChanged: _nothing,
            tabs: [
              a.ArcaneTabBarItem(label: 'Open'),
              a.ArcaneTabBarItem(label: 'Finished'),
            ],
          ),
        );
        final [web.HTMLElement current, web.HTMLElement other] = _all(
          '[data-tab=studio]',
        );
        for (final (web.HTMLElement tab, int line, String height) in [
          (current, p.ring, '100% 2px'),
          (other, p.border, '100% 1px'),
        ]) {
          expect(_style(tab, 'background-image'), contains(_rgb(line)));
          expect(_style(tab, 'background-size'), height);
          expect(_style(tab, 'box-shadow'), 'none');
        }
        expect(_style(current, 'background-color'), _rgb(p.background));
        expect(_style(other, 'border-top-left-radius'), '0px');
      });

      testClient('stripes tables of 28 pixel rows', (tester) async {
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              _books,
              a.DataTable<int>(
                label: 'Loans',
                items: const [1, 2, 3],
                selectable: true,
                rowLabel: (int row) => 'Loan $row',
                columns: [
                  a.DataColumn<int>(
                    header: 'Number',
                    builder: (int row) => a.Text('$row'),
                  ),
                ],
              ),
            ],
          ),
        );
        for (final web.HTMLElement table in _all('table')) {
          final web.NodeList rows = table.querySelectorAll('tbody tr');
          expect(rows.length, 3);
          for (int i = 0; i < rows.length; i++) {
            final web.Element row = rows.item(i)! as web.Element;
            expect(_box(row).height, 28);
            expect(
              _style(row, 'background-color'),
              i.isOdd ? _rgb(p.backgroundTertiary) : 'rgba(0, 0, 0, 0)',
            );
          }
        }
      });

      testClient('keeps words that wrap off the rules', (tester) async {
        const String long = 'The Life and Adventures of Robinson Crusoe';
        const a.Widget cell = a.SizedBox(width: 120, child: a.Text(long));
        await _show(
          tester,
          skin,
          a.Container(
            width: 150,
            child: a.Collection(
              children: [
                const a.StaticTable(
                  headers: ['Title'],
                  rows: [
                    [cell],
                  ],
                ),
                a.DataTable<int>(
                  label: 'Loans',
                  items: const [1],
                  columns: [
                    a.DataColumn<int>(
                      header: 'Title',
                      builder: (int row) => cell,
                    ),
                  ],
                ),
                a.KeyValueTable(rows: [a.KeyValueRow.text('title', long)]),
              ],
            ),
          ),
        );
        final List<web.HTMLElement> cells = _all('td,dd');
        expect(cells, hasLength(3));
        for (final web.HTMLElement around in cells) {
          final web.Range words = web.document.createRange()
            ..selectNodeContents(around);
          final web.DOMRect text = words.getBoundingClientRect();
          final web.DOMRect box = _box(around);
          expect(text.height, greaterThan(30));
          expect(text.top - box.top, greaterThanOrEqualTo(3));
          expect(box.bottom - text.bottom, greaterThanOrEqualTo(3));
        }
      });

      testClient('starts a stacked record with its box', (tester) async {
        await _show(
          tester,
          skin,
          a.SizedBox(
            width: 320,
            child: a.DataTable<String>(
              label: 'Loans',
              items: const ['Walden', 'Emma'],
              selectable: true,
              rowLabel: (String title) => title,
              columns: [
                a.DataColumn<String>(
                  header: 'Title',
                  builder: (String title) =>
                      a.SizedBox(width: 120, child: a.Text(title)),
                ),
              ],
            ),
          ),
        );
        final double words = _box(_one('td .record-label')).left;
        for (final web.HTMLElement box in _all('[data-stack] input')) {
          expect(_box(box).left, words);
        }
        for (final web.HTMLElement record in _all('tbody tr')) {
          expect(_style(record, 'border-top-width'), '1px');
          expect(_style(record, 'border-top-color'), _rgb(p.border));
        }
      });

      testClient('rules keys from their values in mono type', (tester) async {
        await _show(
          tester,
          skin,
          a.Container(
            width: 600,
            child: a.KeyValueTable(
              rows: [
                a.KeyValueRow.text('width', '1280'),
                a.KeyValueRow.text('height', '720'),
              ],
            ),
          ),
        );
        final List<web.HTMLElement> values = _all('[data-values=studio] dd');
        for (final web.HTMLElement value in values) {
          expect(_style(value, 'border-left-width'), '1px');
          expect(
            _style(value.firstElementChild!, 'font-family'),
            _style(_one('[data-values=studio] dt'), 'font-family'),
          );
          expect(_box(value.parentElement!).height, 28);
        }
        expect(_style(_one('dt'), 'font-family'), startsWith('Hack'));
      });

      testClient('splits panes with one pixel and grabs more', (tester) async {
        a.Widget split() => a.ArcaneResizable(
          height: 120,
          panels: const [
            a.ResizablePanelData(label: 'Notes', child: a.Text('Notes')),
            a.ResizablePanelData(label: 'Reader', child: a.Text('Reader')),
          ],
        );
        double gap() {
          final web.Element grip = _one('[data-splitter=studio]');
          return _box(grip.nextElementSibling!).left -
              _box(grip.previousElementSibling!).right;
        }

        await _show(tester, skin, split());
        final web.HTMLElement grip = _one('[data-splitter=studio]');
        expect(_box(grip).width, 6);
        expect(gap(), closeTo(1, .01));
        _finger();
        expect(_box(grip).width, 44);
        expect(gap(), closeTo(1, .01));
      });

      testClient('gives a finger 44 pixels everywhere', (tester) async {
        _finger();
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              for (final a.ButtonSize size in const [
                a.ButtonSize.sm,
                a.ButtonSize.md,
                a.ButtonSize.lg,
              ])
                a.Button(label: 'Lend', size: size, onPressed: _nothing),
              a.IconButton.ghost(
                icon: a.ArcaneIcon.search(),
                tooltip: 'Search',
                onPressed: _nothing,
              ),
              const a.ArcaneTabBar(
                label: 'Shelves',
                selectedIndex: 0,
                onChanged: _nothing,
                tabs: [a.ArcaneTabBarItem(label: 'Open')],
              ),
              const a.TextInput(label: 'Title', onChanged: _nothing),
              const a.ArcaneSelect(
                label: 'Shelf',
                options: [a.ArcaneSelectOption(label: 'Emma', value: 'emma')],
                onChanged: _nothing,
              ),
              const a.ArcaneCheckbox(
                label: 'Walden',
                description: '18 chapters',
                checked: true,
                onChanged: _nothing,
              ),
            ],
          ),
        );
        for (final web.HTMLElement control in _all(
          'button,input:not([type=checkbox])',
        )) {
          expect(
            _box(control).height,
            greaterThanOrEqualTo(44),
            reason: control.outerHTML.toString(),
          );
        }
        expect(_all('button'), hasLength(greaterThanOrEqualTo(6)));
        final String reach = web.window
            .getComputedStyle(_one('.check'), '::after')
            .height;
        expect(
          double.parse(reach.replaceFirst('px', '')),
          greaterThanOrEqualTo(44),
        );
      });

      testClient('closes a dialog from its title bar', (tester) async {
        await _show(
          tester,
          skin,
          a.ArcaneDialog(
            isOpen: true,
            title: 'Edit book',
            onClose: _nothing,
            child: const a.Text('Walden'),
          ),
        );
        final web.HTMLElement panel = _one('[data-panel-style=studio]');
        web.DOMRect title() => _box(_one('[data-panel-title]'));
        web.DOMRect close() => _box(_one('[data-panel-close]'));
        void inside(double height, double mark) {
          expect(title().height, height);
          expect((close().width, close().height), (mark, mark));
          expect(close().top, greaterThanOrEqualTo(title().top));
          expect(close().bottom, lessThan(title().bottom));
          expect(panel.scrollWidth, panel.clientWidth);
        }

        inside(37, 28);
        _finger();
        inside(45, 44);
        expect(_style(_one('dialog'), 'box-shadow'), 'none');
      });

      testClient('lights the row of the keyboard in the primary blue', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          const a.ArcaneDropdownMenu(
            trigger: a.Button.outline(label: 'Shelf'),
            items: [
              a.MenuItemAction(
                label: 'New',
                shortcut: 'Ctrl+N',
                onSelect: _nothing,
              ),
              a.MenuItemAction(label: 'Sort', onSelect: _nothing),
            ],
          ),
        );
        await _press(_one('[aria-haspopup=menu]'));
        final web.HTMLElement menu = _one('[role=menu]');
        expect(_style(menu, 'box-shadow'), 'none');
        expect(_style(menu, 'border-top-color'), _rgb(p.input));
        final web.HTMLElement row = _one('[role=menuitem]');
        expect(_box(row).height, 28);
        _ring(row);
        expect(_style(row, 'background-color'), _rgb(p.primary));
        expect(
          _style(row.querySelector('kbd')!, 'color'),
          _rgb(p.primaryForeground),
        );
      });

      testClient('rings a day on its own blue from outside', (tester) async {
        await _show(
          tester,
          skin,
          a.ArcaneCalendar(
            month: DateTime(2026, 4),
            selected: DateTime(2026, 4, 24),
            onSelect: _nothing,
          ),
        );
        final web.HTMLElement picked = _one('[data-day="2026-04-24"]');
        final web.HTMLElement other = _one('[data-day="2026-04-23"]');
        _ring(other);
        expect(_pixels(other, 'outline-offset'), -2);
        _ring(picked);
        expect(_pixels(picked, 'outline-width'), 2);
        expect(_pixels(picked, 'outline-offset'), 1);
      });

      testClient('rules a one time code into cells of one frame', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          const a.ArcaneOtpInput(label: 'Code', onChanged: _nothing),
        );
        final web.HTMLElement frame = _one('[data-frame=studio]');
        expect(_box(frame).width, 168);
        expect(_style(_one('input'), 'font-family'), startsWith('Hack'));
        expect(
          'linear-gradient'.allMatches(_style(frame, 'background-image')),
          hasLength(5),
        );
      });

      testClient('keeps a ring off the fill it stands on', (tester) async {
        await _show(tester, skin, _spans(joined: true));
        final web.HTMLElement picked = _one('[aria-pressed=true]');
        _ring(picked);
        expect(_style(picked, 'background-color'), _rgb(p.primary));
        expect(_pixels(picked, 'outline-width'), 2);
        expect(_pixels(picked, 'outline-offset'), -3);
        expect(_style(picked, 'outline-color'), _rgb(p.primaryForeground));
        expect(
          a.contrastRatio(p.primaryForeground, p.primary),
          greaterThanOrEqualTo(3),
        );
      });

      testClient('rings a wrong field outside its red edge', (tester) async {
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              const a.TextInput(
                label: 'Year',
                error: 'Enter four digits',
                onChanged: _nothing,
              ),
              const a.ArcaneSelect(
                label: 'Shelf',
                error: 'Choose a shelf',
                options: [a.ArcaneSelectOption(label: 'Emma', value: 'emma')],
                onChanged: _nothing,
              ),
              a.ArcaneDatePicker(
                label: 'Return by',
                error: 'Choose a day',
                onChanged: _nothing,
              ),
            ],
          ),
        );
        final List<web.HTMLElement> fields = _all('[aria-invalid=true]');
        expect(fields, hasLength(3));
        for (final web.HTMLElement field in fields) {
          _ring(field);
          final String name = field.outerHTML.toString();
          expect(
            _style(field, 'border-top-color'),
            _rgb(p.destructive),
            reason: name,
          );
          expect(
            _style(field, 'box-shadow'),
            '${_rgb(p.destructive)} 0px 0px 0px 1px',
            reason: name,
          );
          expect(_pixels(field, 'outline-width'), 2, reason: name);
          expect(_pixels(field, 'outline-offset'), 2, reason: name);
          expect(_style(field, 'outline-color'), _rgb(p.ring), reason: name);
        }
      });

      testClient('rings a column title inside its cell', (tester) async {
        await _show(
          tester,
          skin,
          a.DataTable<int>(
            label: 'Loans',
            items: const [1, 2],
            columns: [
              a.DataColumn<int>(
                header: 'Number',
                sortable: true,
                builder: (int row) => a.Text('$row'),
              ),
            ],
          ),
        );
        final web.HTMLElement title = _one('[data-sort=studio]');
        _ring(title);
        expect(_pixels(title, 'outline-offset'), -2);
        expect(_box(title).height, lessThan(_box(_one('th')).height));
      });

      testClient('marks an open trigger the way a field in use is marked', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              const a.ArcaneSelect(
                label: 'Shelf',
                options: [a.ArcaneSelectOption(label: 'Emma', value: 'emma')],
                onChanged: _nothing,
              ),
              a.ArcaneDatePicker(label: 'Return by', onChanged: _nothing),
            ],
          ),
        );
        for (final web.HTMLElement field in _all('button[aria-haspopup]')) {
          expect(_style(field, 'border-top-color'), _rgb(p.input));
          await _press(field);
          expect(field.getAttribute('aria-expanded'), 'true');
          expect(_style(field, 'border-top-color'), _rgb(p.ring));
        }
      });

      testClient('stands labels close to their controls', (tester) async {
        await _show(
          tester,
          skin,
          const a.Collection(
            children: [
              a.TextInput(label: 'Days', onChanged: _nothing),
              a.ArcaneFormField(
                controlId: 'remind',
                orientation: a.FieldOrientation.horizontal,
                children: [
                  a.ArcaneToggleSwitch(
                    controlId: 'remind',
                    ariaLabel: 'Remind me',
                    value: true,
                    onChanged: _nothing,
                  ),
                  a.ArcaneFieldContent(
                    children: [a.ArcaneFieldTitle('Remind me')],
                  ),
                ],
              ),
            ],
          ),
        );
        web.DOMRect words(String text) => _box(
          _all('.arcane-ui *').lastWhere(
            (web.HTMLElement part) =>
                part.childElementCount == 0 && part.textContent == text,
          ),
        );
        double middle(web.DOMRect box) => box.top + box.height / 2;
        expect(
          _box(_one('input:not([role])')).top - words('Days').bottom,
          closeTo(5, .5),
        );
        for (final void Function() size in [() {}, _finger]) {
          size();
          expect(
            middle(words('Remind me')),
            closeTo(middle(_box(_one('[data-switch]'))), .5),
          );
        }
      });

      testClient('starts the words of a list in one column', (tester) async {
        await _show(
          tester,
          skin,
          a.ArcaneDropdownMenu(
            trigger: const a.Button.outline(label: 'Shelf'),
            items: [
              const a.MenuItemAction(
                label: 'Sort',
                description: 'By title',
                onSelect: _nothing,
              ),
              const a.MenuItemCheckbox(
                label: 'Covers',
                checked: true,
                onChanged: _nothing,
              ),
            ],
          ),
        );
        await _press(_one('[aria-haspopup=menu]'));
        final web.Range words = web.document.createRange();
        final Set<double> starts = {
          for (final web.HTMLElement row in _all('[data-menu-index]'))
            () {
              final web.Element text = row.querySelector(
                ':scope>span:not([aria-hidden])',
              )!;
              words.selectNodeContents(text.firstChild!);
              return words.getBoundingClientRect().left.roundToDouble();
            }(),
        };
        expect(starts, hasLength(1));
        final web.HTMLElement note = _one('[role=menu] small');
        expect(_style(note, 'font-size'), '12px');
        expect(_box(note).height, 16);
      });

      testClient('lines figures up only where they are data', (tester) async {
        await _show(
          tester,
          skin,
          const a.Collection(
            children: [
              a.Text('In 1854'),
              a.TextInput(label: 'Year', value: '1854', onChanged: _nothing),
            ],
          ),
        );
        expect(_style(_one('.arcane-ui'), 'font-variant-numeric'), 'normal');
        expect(_style(_one('input'), 'font-variant-numeric'), 'tabular-nums');
      });

      testClient('keeps a month as dense as the rows', (tester) async {
        await _show(
          tester,
          skin,
          a.ArcaneCalendar(month: DateTime(2026, 4), onSelect: _nothing),
        );
        expect(_box(_one('[data-day="2026-04-24"]')).height, 28);
        _finger();
        expect(_box(_one('[data-day="2026-04-24"]')).height, 44);
      });

      testClient('grows toggles and switches for a finger', (tester) async {
        _finger();
        await _show(
          tester,
          skin,
          a.Collection(
            children: [
              for (final bool joined in const [false, true])
                _spans(joined: joined),
              _switch(on: true),
            ],
          ),
        );
        for (final web.HTMLElement toggle in _all('[data-toggle=studio]')) {
          expect(_box(toggle).height, 44);
        }
        expect(_box(_one('[data-switch]')).height, 36);
        final double reach = _pixels(_half(true), 'height', '::before');
        expect(reach, greaterThanOrEqualTo(44));
      });

      testClient('marks an alert in a color that shows', (tester) async {
        await _show(
          tester,
          skin,
          a.ArcaneAlertDialog(
            isOpen: true,
            title: 'Shelf is full',
            message: 'Remove a book.',
            icon: a.ArcaneIcon.info(),
            onDismiss: _nothing,
          ),
        );
        final web.HTMLElement symbol = _one('[data-panel-symbol]');
        expect(_style(symbol, 'color'), _rgb(p.info));
        expect(a.contrastRatio(p.info, p.card), greaterThanOrEqualTo(3));
      });

      testClient('grows icons with the text of the page', (tester) async {
        await _show(
          tester,
          skin,
          a.Icon.catalogue(a.ArcaneIcon.search, size: a.IconSize.sm),
        );
        final web.HTMLElement root =
            web.document.documentElement! as web.HTMLElement;
        final web.HTMLElement icon = _one('[data-arcane-icon]');
        expect(_box(icon).height, 16);
        root.style.fontSize = '32px';
        addTearDown(() => root.style.fontSize = '');
        expect(_box(icon).height, 32);
      });

      testClient('has the fills of a button in a menu bar', (tester) async {
        await _show(
          tester,
          skin,
          const a.ArcaneMenubar(
            menus: [
              a.ArcaneMenubarMenu(
                label: 'File',
                items: [a.MenuItemAction(label: 'New', onSelect: _nothing)],
              ),
            ],
          ),
        );
        final web.HTMLElement name = _one('[data-menubar-trigger=studio]');
        expect(_style(name, 'background-color'), 'rgba(0, 0, 0, 0)');
        await _press(name);
        expect(name.getAttribute('aria-expanded'), 'true');
        expect(
          _style(name, 'background-color'),
          _rgb(a.PaletteGenerator.blendColors(p.accentHover, p.accent, .5)),
        );
        expect(_style(name, 'box-shadow'), 'none');
      });

      testClient('opens the menus of a bar at the width of any menu', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          const a.ArcaneMenubar(
            menus: [
              a.ArcaneMenubarMenu(
                label: 'File',
                items: [a.MenuItemAction(label: 'New', onSelect: _nothing)],
              ),
            ],
          ),
        );
        await _press(_one('[data-menubar-trigger=studio]'));
        expect(_box(_one('[role=menu]')).width, 180);
      });

      testClient('counts beside the name of a tab', (tester) async {
        await _show(
          tester,
          skin,
          const a.ArcaneTabBar(
            label: 'Shelves',
            selectedIndex: 0,
            onChanged: _nothing,
            tabs: [
              a.ArcaneTabBarItem(label: 'Open', badge: '18'),
              a.ArcaneTabBarItem(label: 'Finished'),
            ],
          ),
        );
        final web.HTMLElement tally = _one('[data-tab=studio]>span:last-child');
        expect(tally.textContent, '18');
        expect(_style(tally, 'font-size'), '12px');
        expect(_style(tally, 'color'), _rgb(p.mutedForeground));
      });
    });
  }

  testClient('gives editors on a phone the type it does not zoom', (
    tester,
  ) async {
    await _show(tester, _modes.first, const a.Text('Walden'));
    final Iterable<String> coarse = _sheet()
        .split('@media')
        .where((String part) => part.startsWith('(pointer:coarse)'));
    expect(
      coarse.where(
        (String part) =>
            part.contains('[data-field=studio]') &&
            part.contains('font-size:1rem!important'),
      ),
      hasLength(1),
    );
  });

  testClient('answers without moving or fading', (tester) async {
    await _show(
      tester,
      _modes.first,
      const a.Collection(
        children: [
          a.Button(label: 'Lend', onPressed: _nothing),
          a.ArcaneProgressBar(value: 0, label: 'Import', indeterminate: true),
        ],
      ),
    );
    final web.HTMLElement button = _one('button');
    expect(_style(button, 'box-shadow'), 'none');
    expect(_style(button, '--control-lift'), 'none');
    expect(_style(button, '--control-push'), 'none');
    expect(web.document.getAnimations().toDart, isEmpty);
  });

  testClient('names its parts again under forced colors', (tester) async {
    await _show(tester, _modes.first, const a.Text('Walden'));
    final Iterable<String> forced = [
      for (final String part in _sheet().split('@media').skip(1))
        if (part.replaceAll(' ', '').startsWith('(forced-colors:active)')) part,
    ];
    for (final String part in const [
      '[data-tab=studio][aria-selected=true]',
      '[data-switch=true]>[data-half=true]',
      '[data-sidebar-item=studio][data-sidebar-selected]',
      '[data-splitter=studio]:focus-visible',
    ]) {
      expect(forced.join(), contains(part));
    }
  });
}
