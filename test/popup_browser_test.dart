@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

final List<Skin> _light = [
  for (final Skin skin in skins)
    if (skin.name.endsWith('light')) skin,
];

void _nothing([Object? _, Object? _]) {}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

Future<void> _show(ClientTester tester, Skin skin, a.Widget child) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(data: skin.theme, child: child),
    ),
  );
  await pumpEventQueue();
}

/// Popups are placed again in the frame after a change.
Future<void> _settled() async {
  for (int frame = 0; frame < 2; frame++) {
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
  await pumpEventQueue();
}

Future<void> _press(web.HTMLElement element) async {
  element.click();
  await _settled();
}

Future<void> _key(String key) async {
  web.document.activeElement!.dispatchEvent(
    web.KeyboardEvent(
      'keydown',
      web.KeyboardEventInit(key: key, bubbles: true, cancelable: true),
    ),
  );
  await _settled();
}

/// Gives the page a finger, which asks for 44 pixels.
void _finger() {
  final web.Element touch = web.document.createElement('style')
    ..textContent = '.arcane-ui{--touch:44px!important}';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

/// Applies what the page keeps for a coarse pointer.
void _coarse() {
  final StringBuffer rules = StringBuffer();
  final web.StyleSheetList sheets = web.document.styleSheets;
  for (int i = 0; i < sheets.length; i++) {
    final web.CSSRuleList list = sheets.item(i)!.cssRules;
    for (int j = 0; j < list.length; j++) {
      final web.CSSRule rule = list.item(j)!;
      if (!rule.isA<web.CSSMediaRule>()) continue;
      final web.CSSMediaRule media = rule as web.CSSMediaRule;
      if (media.conditionText != '(pointer: coarse)') continue;
      for (int k = 0; k < media.cssRules.length; k++) {
        rules.writeln(media.cssRules.item(k)!.cssText);
      }
    }
  }
  expect(rules.isNotEmpty, isTrue);
  final web.Element sheet = web.document.createElement('style')
    ..textContent = '$rules';
  web.document.body!.append(sheet);
  addTearDown(() => sheet.remove());
}

void _direction(String direction) {
  web.document.documentElement!.setAttribute('dir', direction);
  addTearDown(() => web.document.documentElement!.removeAttribute('dir'));
}

/// Where the words of [part] stand.
web.DOMRect _words(web.Element part) =>
    (web.document.createRange()..selectNodeContents(part))
        .getBoundingClientRect();

const a.ArcaneCommand _commands = a.ArcaneCommand(
  isOpen: true,
  onClose: _nothing,
  groups: [
    a.CommandGroup(
      heading: 'Lists',
      items: [a.CommandItem(label: 'New list', onSelect: _nothing)],
    ),
  ],
);

const a.Widget _bar = a.ArcaneMenubar(
  menus: [
    a.ArcaneMenubarMenu(
      label: 'File',
      items: [
        a.MenuItemAction(
          label: 'New list',
          shortcut: 'Ctrl+N',
          onSelect: _nothing,
        ),
      ],
    ),
    a.ArcaneMenubarMenu(
      label: 'Edit',
      items: [a.MenuItemAction(label: 'Undo', onSelect: _nothing)],
    ),
    a.ArcaneMenubarMenu(
      label: 'View',
      items: [a.MenuItemAction(label: 'Zoom', onSelect: _nothing)],
    ),
  ],
);

/// The names in the menu bar.
List<web.HTMLElement> _names() {
  final web.NodeList names = web.document.querySelectorAll(
    '[data-menubar-trigger]',
  );
  return [
    for (int i = 0; i < names.length; i++) names.item(i)! as web.HTMLElement,
  ];
}

void _window(int width, int height) {
  final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
  frame.style.setProperty('width', '${width}px', 'important');
  frame.style.setProperty('height', '${height}px', 'important');
  addTearDown(() {
    frame.style.removeProperty('width');
    frame.style.removeProperty('height');
  });
}

/// Whether a rule of the page takes the clear mark of the browser off [input].
bool _markless(web.Element input) {
  const String mark = '::-webkit-search-cancel-button';
  final web.StyleSheetList sheets = web.document.styleSheets;
  bool hidden = false;
  for (int i = 0; i < sheets.length; i++) {
    final web.CSSRuleList rules = sheets.item(i)!.cssRules;
    for (int j = 0; j < rules.length; j++) {
      final web.CSSRule rule = rules.item(j)!;
      if (!rule.isA<web.CSSStyleRule>()) continue;
      final web.CSSStyleRule style = rule as web.CSSStyleRule;
      if ((style.style as web.CSSStyleDeclaration).getPropertyValue(
            'display',
          ) !=
          'none')
        continue;
      if (!style.selectorText.contains(mark)) continue;
      hidden |= input.matches(style.selectorText.replaceAll(mark, ''));
    }
  }
  return hidden;
}

/// Holds the value that a clear button empties.
class _Filled extends a.StatefulWidget {
  final a.Widget Function(bool filled, a.VoidCallback clear) child;
  const _Filled(this.child);

  @override
  a.State<_Filled> createState() => _FilledState();
}

class _FilledState extends a.State<_Filled> {
  bool filled = true;

  @override
  a.Widget build(a.BuildContext context) =>
      widget.child(filled, () => setState(() => filled = false));
}

const List<a.ComboboxOption<int>> _books = [
  a.ComboboxOption(value: 1, label: 'Emma'),
];

/// A field for every kind, with the label of its clear button.
final Map<String, a.Widget Function(bool, a.VoidCallback)> _fields = {
  'Clear search': (bool filled, a.VoidCallback clear) =>
      a.Search(value: filled ? 'emma' : '', onChanged: (_) => clear()),
  'Clear date': (bool filled, a.VoidCallback clear) => a.ArcaneDatePicker(
    label: 'Due',
    value: filled ? DateTime(2026, 9, 9) : null,
    onChanged: (_) => clear(),
  ),
  'Clear Book': (bool filled, a.VoidCallback clear) => a.ArcaneCombobox<int>(
    label: 'Book',
    value: filled ? 1 : null,
    options: _books,
    clearable: true,
    onChanged: (_) => clear(),
  ),
  'Clear selection': (bool filled, a.VoidCallback clear) =>
      a.ArcaneSelectDialog<int>(
        value: filled ? 1 : null,
        options: _books,
        clearable: true,
        onToggle: _nothing,
        onClear: clear,
      ),
  'Clear time': (bool filled, a.VoidCallback clear) =>
      a.ArcaneTimePicker.controlled(
        value: filled ? const a.TimeOfDay(hour: 9, minute: 30) : null,
        displayText: filled ? '09:30' : 'Pick a time',
        isOpen: false,
        selectedHour: 9,
        selectedMinute: 30,
        onToggle: _nothing,
        onClear: clear,
      ),
};

/// Popups with rows, and a row or a day of each that cannot be chosen.
final Map<String, a.Widget> _lists = {
  'menu': a.ArcaneDropdownMenu(
    trigger: const a.Button.outline(label: 'Shelf'),
    items: const [
      a.MenuItemAction(label: 'New', onSelect: _nothing),
      a.MenuItemAction(label: 'Merge', disabled: true, onSelect: _nothing),
    ],
  ),
  'select': const a.ArcaneSelect(
    label: 'Shelf',
    options: [
      a.ArcaneSelectOption(label: 'New', value: 'new'),
      a.ArcaneSelectOption(label: 'Merge', value: 'merge', disabled: true),
    ],
    onChanged: _nothing,
  ),
  'combobox': const a.ArcaneCombobox<int>(
    label: 'Shelf',
    options: [
      a.ComboboxOption(value: 1, label: 'New'),
      a.ComboboxOption(value: 2, label: 'Merge', disabled: true),
    ],
    onChanged: _nothing,
  ),
  'month': a.ArcaneDatePicker(
    label: 'Due',
    value: DateTime(2026, 9, 9),
    minDate: DateTime(2026, 9, 9),
    onChanged: _nothing,
  ),
};

void main() {
  testClient('a comic palette of two groups fits a small phone', (
    tester,
  ) async {
    _window(320, 568);
    _finger();
    await _show(
      tester,
      _light.firstWhere((Skin skin) => skin.family == 'neucomic'),
      const a.ArcaneCommand(
        isOpen: true,
        onClose: _nothing,
        groups: [
          a.CommandGroup(
            heading: 'Lists',
            items: [
              a.CommandItem(
                label: 'New list',
                shortcut: 'Ctrl+N',
                onSelect: _nothing,
              ),
              a.CommandItem(
                label: 'Find a book',
                shortcut: 'Ctrl+F',
                onSelect: _nothing,
              ),
            ],
          ),
          a.CommandGroup(
            heading: 'Appearance',
            items: [
              a.CommandItem(label: 'Use light mode', onSelect: _nothing),
              a.CommandItem(label: 'Use dark mode', onSelect: _nothing),
              a.CommandItem(label: 'Use paper mode', disabled: true),
            ],
          ),
        ],
      ),
    );
    await _settled();
    final web.HTMLElement panel = _one('dialog');
    expect(panel.scrollHeight, lessThanOrEqualTo(panel.clientHeight));
  });

  for (final Skin skin in _light) {
    group(skin.name, () {
      for (final MapEntry<String, a.Widget Function(bool, a.VoidCallback)>(
            key: label,
            value: field,
          )
          in _fields.entries) {
        testClient('$label hands the focus back to its field', (tester) async {
          await _show(tester, skin, _Filled(field));
          final web.HTMLElement clear =
              web.document
                      .querySelectorAll('button')
                      .item(web.document.querySelectorAll('button').length - 1)!
                  as web.HTMLElement;
          expect(clear.getAttribute('aria-label') ?? clear.textContent, label);
          clear.focus();
          await _press(clear);
          expect(clear.isConnected, isFalse);
          expect(
            web.document.activeElement,
            _one('input,[aria-haspopup=dialog]'),
          );
        });
      }

      for (final MapEntry<String, a.Widget>(key: kind, value: list)
          in _lists.entries) {
        testClient('a press beside the rows of a $kind keeps the focus', (
          tester,
        ) async {
          await _show(tester, skin, list);
          await _press(_one('[aria-haspopup]'));
          final web.Element? row = web.document.activeElement;
          final web.HTMLElement popup = _one('[popover]');
          expect(popup.contains(row), isTrue);
          // The browser focuses the nearest part that takes it.
          final web.Element disabled = popup.querySelector(':disabled')!;
          final web.HTMLElement? nearest =
              disabled.closest('[tabindex]:not(:disabled)') as web.HTMLElement?;
          (nearest ?? web.document.activeElement! as web.HTMLElement).blur();
          (row! as web.HTMLElement).focus();
          expect(nearest, popup);
          popup.focus();
          expect(web.document.activeElement, row);
          await _key('Escape');
          expect(popup.isConnected, isFalse);
          expect(web.document.activeElement, _one('[aria-haspopup]'));
        });
      }

      for (final (int width, int height) in [(1200, 380), (700, 300)]) {
        testClient('arrows show whole options at $width by $height', (
          tester,
        ) async {
          _window(width, height);
          await _show(
            tester,
            skin,
            a.ArcaneCombobox<int>(
              label: 'Shelf',
              options: [
                for (int i = 0; i < 12; i++)
                  a.ComboboxOption(value: i, label: 'Shelf $i'),
              ],
              onChanged: _nothing,
            ),
          );
          await _press(_one('[aria-haspopup]'));
          final web.HTMLElement popup = _one('[popover]');
          for (final String key in [
            for (int i = 0; i < 12; i++) 'ArrowDown',
            for (int i = 0; i < 11; i++) 'ArrowUp',
          ]) {
            await _key(key);
            final web.DOMRect row = web.document.activeElement!
                .getBoundingClientRect();
            final double top =
                popup.getBoundingClientRect().top + popup.clientTop;
            expect(row.top, greaterThanOrEqualTo(top - .5));
            expect(
              row.bottom,
              lessThanOrEqualTo(top + popup.clientHeight + .5),
            );
          }
        });
      }

      for (final bool touch in [false, true]) {
        testClient(
          'a ${touch ? 'finger' : 'mouse'} sees eight options without scrolling',
          (tester) async {
            _window(390, 1000);
            if (touch) _finger();
            await _show(
              tester,
              skin,
              a.ArcaneSelect(
                label: 'Shelf',
                options: [
                  for (int i = 0; i < 8; i++)
                    a.ArcaneSelectOption(label: 'Shelf $i', value: '$i'),
                ],
                onChanged: _nothing,
              ),
            );
            await _press(_one('[aria-haspopup]'));
            final web.HTMLElement popup = _one('[popover]');
            expect(popup.scrollHeight, lessThanOrEqualTo(popup.clientHeight));
            // No room is kept for a scrollbar that is not there.
            expect(popup.offsetWidth - popup.clientWidth, 2 * popup.clientLeft);
          },
        );
      }

      testClient('a phone keeps its scale while somebody types', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          const a.Collection(
            children: [
              a.TextInput(label: 'Title', onChanged: _nothing),
              a.TextArea(label: 'Notes', onChanged: _nothing),
              a.Search(label: 'Find', onChanged: _nothing),
              a.ArcaneCombobox<int>(
                label: 'Book',
                options: _books,
                onChanged: _nothing,
              ),
            ],
          ),
        );
        _coarse();
        await _press(_one('[aria-haspopup]'));
        final web.NodeList editors = web.document.querySelectorAll(
          'input,textarea',
        );
        expect(editors.length, 4);
        for (int i = 0; i < editors.length; i++) {
          final String size = web.window
              .getComputedStyle(editors.item(i)! as web.Element)
              .fontSize;
          // iOS zooms in on smaller text.
          expect(
            double.parse(size.replaceAll('px', '')),
            greaterThanOrEqualTo(16),
          );
        }
      });

      testClient('a month grows with the text size', (tester) async {
        _window(1000, 900);
        final web.HTMLElement root =
            web.document.documentElement! as web.HTMLElement;
        addTearDown(() => root.style.removeProperty('font-size'));
        await _show(tester, skin, _lists['month']!);
        Future<double> width(String size) async {
          root.style.fontSize = size;
          await _press(_one('[aria-haspopup]'));
          final web.HTMLElement popup = _one('[popover]');
          expect(popup.scrollWidth, lessThanOrEqualTo(popup.clientWidth));
          final double width = _one('[data-day]').getBoundingClientRect().width;
          await _key('Escape');
          return width;
        }

        expect(await width('200%'), greaterThan(1.6 * await width('100%')));
      });

      testClient('a menu with large text stays in the window', (tester) async {
        _window(390, 844);
        final web.HTMLElement root =
            web.document.documentElement! as web.HTMLElement;
        root.style.fontSize = '200%';
        addTearDown(() => root.style.removeProperty('font-size'));
        await _show(tester, skin, _bar);
        for (final web.HTMLElement trigger in _names()) {
          await _press(trigger);
          final web.DOMRect popup = _one('[popover]').getBoundingClientRect();
          expect(popup.left, greaterThanOrEqualTo(0));
          expect(popup.right, lessThanOrEqualTo(390));
          await _key('Escape');
        }
      });

      testClient('a hint opens on a disabled button', (tester) async {
        await _show(
          tester,
          skin,
          const a.Tooltip(
            message: 'Pick a book first',
            child: a.Button(label: 'Borrow'),
          ),
        );
        _one('[data-hint],div:has(>button)').dispatchEvent(
          web.PointerEvent(
            'pointerenter',
            web.PointerEventInit(pointerType: 'mouse'),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 400));
        await _settled();
        expect(_one('[role=tooltip]').textContent, 'Pick a book first');
      });

      testClient('Escape closes a navigation menu that has no focus', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.ArcaneNavDropdown(
            label: 'Guides',
            width: 200,
            content: const a.Text('Getting started'),
          ),
        );
        await _press(_one('button'));
        expect(web.document.querySelector('[popover]'), isNotNull);
        (web.document.activeElement! as web.HTMLElement).blur();
        await _key('Escape');
        expect(web.document.querySelector('[popover]'), isNull);
      });

      for (final String direction in ['ltr', 'rtl']) {
        testClient('the arrow keys walk along a menu bar in $direction', (
          tester,
        ) async {
          _direction(direction);
          await _show(tester, skin, _bar);
          final [web.HTMLElement file, web.HTMLElement edit, _] = _names();
          final (String next, String back) = direction == 'ltr'
              ? ('ArrowRight', 'ArrowLeft')
              : ('ArrowLeft', 'ArrowRight');
          String? open() => web.document
              .querySelector('[data-menubar-trigger][aria-expanded=true]')
              ?.textContent;
          file.focus();
          await _key(next);
          expect(web.document.activeElement, edit);
          expect(open(), isNull);
          await _key(back);
          await _key(back);
          expect(web.document.activeElement!.textContent, contains('View'));
          await _key('ArrowDown');
          expect(open(), contains('View'));
          await _key(next);
          expect(open(), contains('File'));
          expect(web.document.activeElement!.textContent, contains('New list'));
          await _key(next);
          expect(open(), contains('Edit'));
          await _key(back);
          expect(open(), contains('File'));
          await _key('Escape');
          expect(web.document.activeElement, file);
        });

        testClient('marks stand before the words of a menu in $direction', (
          tester,
        ) async {
          _direction(direction);
          await _show(
            tester,
            skin,
            a.ArcaneDropdownMenu(
              trigger: const a.Button.outline(label: 'Shelf'),
              items: const [
                a.MenuItemCheckbox(
                  label: 'Show covers',
                  checked: true,
                  onChanged: _nothing,
                ),
              ],
            ),
          );
          await _press(_one('[aria-haspopup]'));
          final web.HTMLElement row = _one('[role=menuitemcheckbox]');
          final web.DOMRect mark = row.firstElementChild!
              .getBoundingClientRect();
          final web.DOMRect words = _words(row.children.item(1)!);
          if (direction == 'ltr') {
            expect(mark.right, lessThanOrEqualTo(words.left + 1));
          } else {
            expect(mark.left, greaterThanOrEqualTo(words.right - 1));
          }
        });

        testClient(
          'the button of a palette keeps off its words in $direction',
          (tester) async {
            _window(390, 844);
            _finger();
            _direction(direction);
            await _show(tester, skin, _commands);
            await _settled();
            final web.HTMLElement close =
                _one('dialog').querySelectorAll('button').item(1)!
                    as web.HTMLElement;
            final web.DOMRect box = close.getBoundingClientRect();
            for (final String words in ['[data-command-hints]', 'h2']) {
              final web.HTMLElement part = _one('dialog $words');
              if (web.window.getComputedStyle(part).position == 'absolute') {
                continue;
              }
              final web.DOMRect other = _words(part);
              expect(
                other.right <= box.left ||
                    other.left >= box.right ||
                    other.bottom <= box.top ||
                    other.top >= box.bottom,
                isTrue,
              );
            }
            for (final double way in [-21, 21]) {
              expect(
                close.contains(
                  web.document.elementFromPoint(
                    (box.left + box.right) / 2,
                    (box.top + box.bottom) / 2 + way,
                  ),
                ),
                isTrue,
              );
            }
          },
        );
      }

      testClient('a menu widens with a label that gets another font', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          a.Row(
            children: [
              a.ArcaneDropdownMenu(
                trigger: const a.Button.outline(label: 'Shelf'),
                items: const [
                  a.MenuItemAction(
                    label: 'New shelf for the books on loan',
                    shortcut: 'N',
                    onSelect: _nothing,
                  ),
                ],
              ),
            ],
          ),
        );
        await _press(_one('[aria-haspopup]'));
        final web.HTMLElement row = _one('[role=menuitem]');
        final num rest = row.getBoundingClientRect().height;
        row.style.letterSpacing = '1px';
        expect(row.getBoundingClientRect().height, rest);
      });

      testClient('the way back names the menu it returns to', (tester) async {
        _window(500, 700);
        await _show(
          tester,
          skin,
          a.ArcaneDropdownMenu(
            trigger: const a.Button.outline(child: a.Text('Shelf')),
            items: const [
              a.MenuItemSubmenu(
                label: 'Export',
                children: [
                  a.MenuItemSubmenu(
                    label: 'As a file',
                    children: [
                      a.MenuItemAction(label: 'Plain', onSelect: _nothing),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
        await _press(_one('[aria-haspopup]'));
        await _press(_one('[role=menuitem]'));
        expect(_one('[data-menu-index="-1"]').ariaLabel, 'Back to Shelf');
        await _press(_one('[data-menu-index="0"]'));
        expect(_one('[data-menu-index="-1"]').ariaLabel, 'Back to Export');
      });

      testClient('a search has one clear button, level with its box', (
        tester,
      ) async {
        await _show(
          tester,
          skin,
          const a.Search(label: 'Find a book', value: 'emma'),
        );
        final web.HTMLElement input = _one('input');
        final web.DOMRect box =
            (input.closest('[data-frame],.au-terminal-field') ?? input)
                .getBoundingClientRect();
        final web.DOMRect clear = _one('[aria-label="Clear search"]')
            .getBoundingClientRect();
        expect(
          clear.top + clear.height / 2,
          closeTo(box.top + box.height / 2, 1),
        );
        expect(
          clear.right,
          closeTo(
            _one('.arcane-ui [data-field]').getBoundingClientRect().right,
            8,
          ),
        );
        expect(_markless(input), isTrue);
      });
    });
  }
}
