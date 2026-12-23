@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

final List<Skin> _modes = [
  for (final Skin skin in skins)
    if (skin.family == 'ascii') skin,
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
  // Layout starts the font downloads that ready then waits for.
  _one('.arcane-ui').getBoundingClientRect();
  await web.document.fonts.ready.toDart;
}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

String _style(web.Element element, String property, [String? part]) =>
    (part == null
            ? web.window.getComputedStyle(element)
            : web.window.getComputedStyle(element, part))
        .getPropertyValue(property);

/// Width of [text] in the type of [element].
double _advance(web.Element element, String text) {
  final web.HTMLElement probe =
      web.document.createElement('span') as web.HTMLElement..textContent = text;
  probe.style.position = 'absolute';
  probe.style.whiteSpace = 'pre';
  element.append(probe);
  final double width = probe.getBoundingClientRect().width;
  probe.remove();
  return width;
}

web.HTMLElement _nth(String selector, int index) =>
    web.document.querySelectorAll(selector).item(index)! as web.HTMLElement;

String _frame(String control, [int index = 0]) =>
    _style(_nth('$control>[data-ascii-frame]', index), 'mask-image');

String _ink(int value) {
  final web.HTMLElement probe =
      web.document.createElement('i') as web.HTMLElement;
  probe.style.color =
      '#${(value & 0xffffff).toRadixString(16).padLeft(6, '0')}';
  web.document.body!.append(probe);
  final String color = _style(probe, 'color');
  probe.remove();
  return color;
}

/// The key as the element with the focus gets it.
void _press(String key) => web.document.activeElement!.dispatchEvent(
  web.KeyboardEvent(
    'keydown',
    web.KeyboardEventInit(key: key, bubbles: true, cancelable: true),
  ),
);

void main() {
  for (final Skin skin in _modes) {
    group(skin.name, () {
      testClient('ends a meter on a whole cell', (tester) async {
        await _show(tester, skin, [
          for (final double width in [211, 247.5, 320])
            a.SizedBox(
              width: width,
              child: const a.ArcaneProgressBar(value: .4, label: 'Import'),
            ),
        ]);
        final web.NodeList bars = web.document.querySelectorAll(
          '[data-meter-cells]',
        );
        expect(bars.length, 3);
        for (int i = 0; i < bars.length; i++) {
          final web.HTMLElement bar = bars.item(i)! as web.HTMLElement;
          final double cells =
              bar.getBoundingClientRect().width / _advance(bar, '0');
          expect(cells, closeTo(cells.roundToDouble(), .05));
          expect(bar.textContent, startsWith('['));
          expect(bar.textContent, endsWith(']'));
        }
      });

      testClient('rates with stars and no brackets', (tester) async {
        await _show(tester, skin, const [
          a.RatingStars(
            rating: 3,
            interactive: true,
            onRatingChanged: _nothing,
          ),
          a.Button.ghost(label: 'Skip', onPressed: _nothing),
        ]);
        final web.HTMLElement star = _one('button[aria-label^=Rate]');
        expect(star.textContent, '✦');
        final web.HTMLElement ghost = _one('button:not([aria-label^=Rate])');
        String ends(web.HTMLElement button) => [
          _style(button, 'content', '::before'),
          _style(button, 'content', '::after'),
        ].join();
        expect(ends(ghost), allOf(contains('‹'), contains('›')));
        expect(ends(star), isNot(contains('‹')));
      });

      testClient('dims the label of a disabled button', (tester) async {
        await _show(tester, skin, const [
          a.Button.primary(label: 'Save', onPressed: _nothing),
          a.Button.primary(label: 'Send', disabled: true, onPressed: _nothing),
        ]);
        expect(
          _style(_one('button[disabled]'), 'color'),
          isNot(_style(_one('button:not([disabled])'), 'color')),
        );
      });

      testClient('fits a menu to its entries', (tester) async {
        await _show(tester, skin, [
          a.ArcaneDropdownMenu(
            trigger: const a.Text('Shelf'),
            items: const [
              a.MenuItemAction(label: 'New shelf', onSelect: _nothing),
              a.MenuItemAction(label: 'Merge', onSelect: _nothing),
            ],
          ),
        ]);
        _one('[aria-haspopup=menu]').click();
        await pumpEventQueue();
        final web.HTMLElement menu = _one('[role=menu]');
        expect(menu.offsetWidth, lessThan(260));
        expect(menu.offsetWidth, greaterThan(100));
      });

      testClient('keeps an unpadded card clear of its frame', (tester) async {
        await _show(tester, skin, const [
          a.Card(padding: a.EdgeInsets.zero, child: a.Text('Walden')),
        ]);
        final web.HTMLElement card = _one('[data-card-style=ascii]');
        final web.DOMRect box = card.getBoundingClientRect();
        final web.Range text = web.document.createRange()
          ..selectNodeContents(
            card.querySelector(':scope > :not([data-ascii-frame])')!,
          );
        final web.DOMRect words = text.getBoundingClientRect();
        expect(words.left - box.left, greaterThanOrEqualTo(8));
        expect(words.top - box.top, greaterThanOrEqualTo(12));
      });

      for (final (double slot, double width) in const [
        (600, 320),
        (240, 220),
      ]) {
        testClient('frames an editor closely in ${slot.toInt()}px', (
          tester,
        ) async {
          await _show(tester, skin, [
            a.SizedBox(
              width: slot,
              child: const a.TextArea(
                label: 'Notes',
                minWidth: 280,
                maxWidth: 320,
                onChanged: _nothing,
              ),
            ),
          ]);
          final web.DOMRect editor = _one('textarea').getBoundingClientRect();
          final web.DOMRect frame = _one(
            '.au-terminal-field>[data-ascii-frame]',
          ).getBoundingClientRect();
          expect(editor.width, closeTo(width, .5));
          expect(editor.left - frame.left, closeTo(10, .5));
          expect(frame.right - editor.right, closeTo(10, .5));
        });
      }

      testClient('marks a date with an error', (tester) async {
        await _show(tester, skin, [
          a.ArcaneDatePicker(
            label: 'Return by',
            value: DateTime(2026, 4, 24),
            error: 'This day has passed',
            onChanged: _nothing,
          ),
        ]);
        expect(
          _one('[data-date-trigger]').getAttribute('aria-invalid'),
          'true',
        );
      });

      testClient('opens and closes a disclosure with its own marks', (
        tester,
      ) async {
        await _show(tester, skin, const [
          a.ArcaneDisclosure(
            summary: a.Text('Notes'),
            child: a.Text('Part one'),
          ),
          a.ArcaneDisclosure(
            open: true,
            variant: a.DisclosureVariant.filled,
            summary: a.Text('Books'),
            child: a.Text('Part two'),
          ),
        ]);
        final String page = _one('.arcane-ui').innerText;
        expect(page, contains('[+]'));
        expect(page, contains('[-]'));
      });

      testClient('frames an alert in the color of its status', (tester) async {
        await _show(tester, skin, const [
          a.ArcaneAlert.warning(message: 'One book is due tomorrow.'),
          a.Button.outline(label: 'Lend', disabled: true, onPressed: _nothing),
        ]);
        final web.HTMLElement frame = _one('[data-alert]>[data-ascii-frame]');
        expect(_style(frame, 'color'), _ink(skin.theme.colors.roles!.warning));
        expect(
          _frame('[data-alert]'),
          isNot(_frame('button')),
          reason: 'dashes belong to locked controls',
        );
      });

      testClient('tells elevated, outlined and flat cards apart', (
        tester,
      ) async {
        await _show(tester, skin, const [
          a.Card.elevated(child: a.Text('One')),
          a.Card.outlined(child: a.Text('Two')),
          a.Card.flat(child: a.Text('Three')),
        ]);
        final web.NodeList cards = web.document.querySelectorAll(
          '[data-card-style=ascii]',
        );
        String? outline(int index) {
          final web.Element? frame = (cards.item(index)! as web.Element)
              .querySelector('[data-ascii-frame]');
          return frame == null ? null : _style(frame, 'mask-image');
        }

        expect(outline(0), isNotNull);
        expect(outline(1), isNotNull);
        expect(outline(0), isNot(outline(1)));
        expect(outline(2), isNull);
        expect(
          _style(cards.item(2)! as web.Element, 'background-color'),
          _ink(skin.theme.colors.roles!.primaryContainer),
        );
      });

      testClient('ticks a field at rest and leaves a code square', (
        tester,
      ) async {
        await _show(tester, skin, const [
          a.TextInput(label: 'Title'),
          a.ArcaneOtpInput(length: 4),
        ]);
        expect(
          _frame('.au-terminal-field'),
          isNot(_frame('.au-terminal-field', 1)),
        );
      });

      testClient('rules one frame into the digits of a code', (tester) async {
        await _show(tester, skin, const [
          a.ArcaneOtpInput.indexed(
            length: 4,
            digits: ['2', '7', '1', '8'],
            separator: '-',
            separatorPosition: 2,
            onDigitsChanged: _nothing,
          ),
        ]);
        final web.HTMLElement code = _one('[data-code-fields]');
        final web.Element frame = code.parentElement!;
        expect(frame.querySelectorAll(':scope>[data-ascii-frame]').length, 1);
        expect(
          [
            for (int i = 0; i < code.children.length; i++)
              _style(code.children.item(i)!, 'content', '::before') != 'none',
          ],
          [false, true, false, true, true],
        );
      });

      testClient('mutes the prompt of an empty picker', (tester) async {
        await _show(tester, skin, [
          const a.ArcaneDatePicker(label: 'From', onChanged: _nothing),
          a.ArcaneDatePicker(
            label: 'To',
            value: DateTime(2026, 4, 24),
            onChanged: _nothing,
          ),
        ]);
        String color(int index) => _style(
          _nth('[data-date-trigger]', index).querySelector('span')!,
          'color',
        );
        expect(color(0), isNot(color(1)));
      });

      testClient('thins the bar of a thin scroll area', (tester) async {
        const a.Widget rows = a.SizedBox(height: 900, child: a.Text('Walden'));
        await _show(tester, skin, const [
          a.SizedBox(
            height: 90,
            child: a.ArcaneScrollArea(
              scrollbarStyle: a.ScrollbarStyle.default_,
              child: rows,
            ),
          ),
          a.SizedBox(
            height: 90,
            child: a.ArcaneScrollArea(
              scrollbarStyle: a.ScrollbarStyle.thin,
              child: rows,
            ),
          ),
        ]);
        double bar(int index) => double.parse(
          _style(
            _nth('.scroll-area', index),
            '--bar',
          ).trim().replaceAll('px', ''),
        );
        expect(bar(1), lessThan(bar(0) - 3));
      });

      testClient('sends letters typed on a command to the search', (
        tester,
      ) async {
        await _show(tester, skin, const [
          a.ArcaneCommand(
            isOpen: true,
            groups: [
              a.CommandGroup(
                heading: 'Lists',
                items: [a.CommandItem(label: 'New list', onSelect: _nothing)],
              ),
            ],
          ),
        ]);
        final web.HTMLElement search = _one('[data-command-style] input');
        search.focus();
        _press('ArrowDown');
        expect(web.document.activeElement?.tagName, 'BUTTON');
        _press('n');
        expect(web.document.activeElement, search);
      });
    });
  }
}
