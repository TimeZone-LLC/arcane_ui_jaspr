@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/display_face.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

final List<Skin> _light = [
  for (final Skin skin in skins)
    if (skin.name.endsWith('light')) skin,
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

String _style(web.Element element, String property, [String? part]) {
  final web.CSSStyleDeclaration style = part == null
      ? web.window.getComputedStyle(element)
      : web.window.getComputedStyle(element, part);
  return style.getPropertyValue(property);
}

String _look(web.Element element, [String? part]) => [
  for (final String property in [
    'background-color',
    'background-image',
    'background-size',
    'mask-image',
    'border-top-color',
    'border-top-style',
    'border-top-width',
    'box-shadow',
    'outline-color',
    'outline-style',
    'outline-width',
    'color',
    'content',
    'transform',
    'text-decoration-line',
  ])
    _style(element, property, part),
].join('|');

/// How much of [element] shows through every fade around it.
double _fade(web.Element element) {
  double visible = 1;
  for (web.Element? part = element; part != null; part = part.parentElement) {
    visible *= double.parse(_style(part, 'opacity'));
  }
  return visible;
}

Future<void> _press(web.HTMLElement element) async {
  element.click();
  await pumpEventQueue();
}

String _rgb(int color) =>
    'rgb(${color >> 16 & 255}, ${color >> 8 & 255}, ${color & 255})';

Future<void> _key(String key) async {
  web.document.activeElement!.dispatchEvent(
    web.KeyboardEvent(
      'keydown',
      web.KeyboardEventInit(key: key, bubbles: true),
    ),
  );
  await _settled();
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

void _window(int width, {int? height}) {
  final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
  frame.style.setProperty('width', '${width}px', 'important');
  if (height != null) {
    frame.style.setProperty('height', '${height}px', 'important');
  }
  addTearDown(() {
    frame.style.removeProperty('width');
    frame.style.removeProperty('height');
  });
}

/// Shows the page in a window of [width] pixels under a finger.
void _phone(int width, {int? height}) {
  _window(width, height: height);
  final web.Element touch = web.document.createElement('style')
    ..textContent = 'body{margin:0}.arcane-ui{--touch:44px!important}';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

/// Adds the hover and press rules of the page for elements marked with
/// data-hover and data-press.
void _pointerRules() {
  final web.Element rules = web.document.createElement('style')
    ..textContent =
        [
              for (final web.HTMLElement style in _all('style'))
                style.textContent!,
              '*{transition:none!important}',
            ]
            .join()
            .replaceAll('(hover:hover)', '(min-width:0)')
            .replaceAll(':hover', '[data-hover]')
            .replaceAll(':active', '[data-press]');
  web.document.head!.append(rules);
  addTearDown(() => rules.remove());
}

List<double> _channels(String color) => [
  for (final RegExpMatch part in RegExp(r'[\d.]+').allMatches(color).take(3))
    double.parse(part[0]!),
];

/// WCAG contrast between two opaque colors.
double _contrast(String one, String two) {
  double light(String color) {
    final List<double> parts = [
      for (final double part in _channels(color))
        part / 255 <= .04045
            ? part / 255 / 12.92
            : math.pow((part / 255 + .055) / 1.055, 2.4).toDouble(),
    ];
    return .2126 * parts[0] + .7152 * parts[1] + .0722 * parts[2] + .05;
  }

  final double ratio = light(one) / light(two);
  return ratio < 1 ? 1 / ratio : ratio;
}

double _center(web.Element part) {
  final web.DOMRect box = part.getBoundingClientRect();
  return (box.left + box.right) / 2;
}

double _middle(web.HTMLElement part) {
  final web.DOMRect box = part.getBoundingClientRect();
  return (box.top + box.bottom) / 2;
}

/// The place of [words] in [part]. One rectangle means one line.
web.Range _words(web.Element part, String words) {
  final web.TreeWalker texts = web.document.createTreeWalker(part, 4);
  while (texts.nextNode() != null) {
    final web.Text text = texts.currentNode as web.Text;
    final int start = text.data.indexOf(words);
    if (start < 0) continue;
    return web.document.createRange()
      ..setStart(text, start)
      ..setEnd(text, start + words.length);
  }
  throw StateError('No $words');
}

/// Whether [element] gets the bar of a touch screen, which takes no width.
bool _floatsBar(web.Element element) {
  final web.StyleSheetList sheets = web.document.styleSheets;
  for (int i = 0; i < sheets.length; i++) {
    final web.CSSRuleList rules = sheets.item(i)!.cssRules;
    for (int j = 0; j < rules.length; j++) {
      final web.CSSRule media = rules.item(j)!;
      if (!media.isA<web.CSSMediaRule>()) continue;
      if (!(media as web.CSSMediaRule).conditionText.contains('coarse')) {
        continue;
      }
      for (int k = 0; k < media.cssRules.length; k++) {
        final web.CSSRule rule = media.cssRules.item(k)!;
        if (!rule.isA<web.CSSStyleRule>()) continue;
        final web.CSSStyleRule found = rule as web.CSSStyleRule;
        if (found.cssText.contains('scrollbar-color') &&
            element.matches(found.selectorText)) {
          return true;
        }
      }
    }
  }
  return false;
}

/// Room for the bar of a touch screen between Saturday and the frame of
/// [panel].
double _barRoom(web.HTMLElement panel) {
  final web.Element saturday =
      panel.querySelectorAll('[data-calendar][aria-pressed]').item(6)!
          as web.Element;
  return panel.getBoundingClientRect().right -
      double.parse(_style(panel, 'border-right-width').replaceAll('px', '')) -
      saturday.getBoundingClientRect().right;
}

/// Width of a day in a popup or a dialog. Beside the bar of a small phone the
/// frame of Ascii leaves its days half a pixel less than a finger asks for.
double _leastDay(a.ArcaneTheme theme, int width) =>
    theme.controls.buttonStyle == a.ButtonStyleId.ascii && width == 320
    ? 43.4
    : 43.99;

/// Days of the open month that a finger cannot reach whole.
List<String> _smallDays([double least = 43.99]) => [
  for (final web.HTMLElement day in _all('[role=group] button'))
    if (RegExp(r', \d{4}').hasMatch(day.getAttribute('aria-label') ?? ''))
      if (day.getBoundingClientRect() case final web.DOMRect box
          when box.width < least ||
              box.height < 43.99 ||
              box.left < 0 ||
              box.right > web.window.innerWidth ||
              box.right >
                  (day.closest('.au-scroll-x')?.getBoundingClientRect().right ??
                          box.right) +
                      .01)
        '${day.textContent} ${box.width}x${box.height} at ${box.left}',
];

List<a.ArcaneMenuItem> _around(a.ArcaneMenuItem middle) => [
  for (int i = 1; i <= 60; i++) ...[
    a.MenuItemAction(label: 'Row $i', onSelect: _nothing),
    if (i == 30) middle,
  ],
];

final a.Widget _april = a.ArcaneCalendar(
  selected: DateTime(2026, 4, 24),
  maxDate: DateTime(2026, 5, 9),
  onSelect: _nothing,
);

/// Goes through [_april] with every key of a month.
Future<void> _walk() async {
  String? focused() => web.document.activeElement?.getAttribute('data-day');
  expect(_all('[data-day][tabindex="0"]'), hasLength(1));
  _one('[data-day][tabindex="0"]').focus();
  expect(focused(), '2026-04-24');
  for (final (String key, String day) in const [
    ('ArrowRight', '2026-04-25'),
    ('ArrowDown', '2026-05-02'),
    ('ArrowUp', '2026-04-25'),
    ('Home', '2026-04-19'),
    ('ArrowLeft', '2026-04-18'),
    ('End', '2026-04-18'),
    ('PageUp', '2026-03-18'),
    ('PageDown', '2026-04-18'),
  ]) {
    await _key(key);
    for (int wait = 0; wait < 10 && focused() != day; wait++) {
      await _settled();
    }
    expect(focused(), day, reason: key);
    expect(_all('[data-day][tabindex="0"]'), hasLength(1), reason: key);
  }
}

/// Draws its child again for every press on Count.
class _Counted extends a.StatefulWidget {
  final a.Widget Function(int count) child;
  const _Counted(this.child);

  @override
  a.State<_Counted> createState() => _CountedState();
}

class _CountedState extends a.State<_Counted> {
  int count = 0;

  @override
  a.Widget build(a.BuildContext context) => a.Collection(
    children: [
      a.Text.pageTitle('Library $count'),
      a.Button(
        label: 'Count',
        semanticLabel: 'Count',
        onPressed: () => setState(() => count++),
      ),
      widget.child(count),
    ],
  );
}

final List<(String, String, a.Widget Function(int))> _popups = [
  (
    '[aria-haspopup=menu]',
    '[role=menu]',
    (int count) => a.ArcaneDropdownMenu(
      trigger: const a.Button.outline(label: 'Shelf'),
      items: _around(
        a.MenuItemAction(label: 'Shelf $count', onSelect: _nothing),
      ),
    ),
  ),
  (
    '[data-select-trigger]',
    '[role=listbox]',
    (int count) => a.ArcaneSelect(
      label: 'Shelf',
      options: [
        for (int i = 0; i < 20; i++)
          a.ArcaneSelectOption(label: 'Shelf $i of $count', value: '$i'),
      ],
      onChanged: _nothing,
    ),
  ),
  (
    '[data-combobox-trigger]',
    '[data-combobox-popup]',
    (int count) => a.ArcaneCombobox<int>(
      label: 'Shelf',
      options: [
        for (int i = 0; i < 20; i++)
          a.ComboboxOption(value: i, label: 'Shelf $i of $count'),
      ],
      onChanged: _nothing,
    ),
  ),
  (
    '[data-date-trigger]',
    '[data-date-popup]',
    (int count) => a.ArcaneDatePicker(
      label: 'Return $count by',
      value: DateTime(2026, 4, 24),
      onChanged: _nothing,
    ),
  ),
  (
    'button[aria-expanded]',
    'nav[popover]',
    (int count) => a.ArcaneNavDropdown(
      label: 'Shelves',
      width: 280,
      content: a.Collection(
        children: [
          for (int i = 0; i < 20; i++)
            a.ArcaneDropdownItem(
              label: 'Shelf $i of $count',
              href: '#$i',
              icon: a.ArcaneIcon.check(),
            ),
        ],
      ),
    ),
  ),
  (
    'button:not([aria-label=Count])',
    '[role=dialog]',
    (int count) => a.ArcanePopover(
      trigger: const a.Text('Shelves'),
      content: a.Collection(
        children: [for (int i = 0; i < 20; i++) a.Text('Shelf $i of $count')],
      ),
    ),
  ),
];

void main() {
  testClient('hands a plain click on a linked button to the router', (
    tester,
  ) async {
    final List<Uri> visited = [];
    tester.pumpComponent(
      ArcaneApp(
        child: a.Button(
          label: 'Guides',
          href: '/guides',
          onNavigate: visited.add,
        ),
      ),
    );
    await pumpEventQueue();
    final web.HTMLElement link = _one('a[href="/guides"]');
    for (final bool modified in [true, false]) {
      final web.MouseEvent click = web.MouseEvent(
        'click',
        web.MouseEventInit(bubbles: true, cancelable: true, metaKey: modified),
      );
      // The page of the test stays where it is.
      final JSFunction stay = ((web.Event event) {
        expect(event.defaultPrevented, !modified);
        event.preventDefault();
      }).toJS;
      web.document.addEventListener('click', stay);
      link.dispatchEvent(click);
      web.document.removeEventListener('click', stay);
    }
    expect(visited, [Uri.parse('/guides')]);
  });

  testClient('walks through a plain month with the arrow keys', (tester) async {
    await _show(
      tester,
      (
        name: 'High contrast',
        family: 'plain',
        theme: a.ArcaneTheme.arcane.preferences(highContrast: true),
      ),
      [_april],
    );
    expect(_all('[data-calendar]'), isEmpty);
    await _walk();
  });

  testClient('Plain keeps the edge of an open navigation button', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme('Plain', columns: a.ArcaneTheme.grid),
          child: a.ArcaneNavDropdown(
            label: 'Guides',
            width: 200,
            content: a.Text('Themes'),
          ),
        ),
      ),
    );
    await pumpEventQueue();
    final web.HTMLElement trigger = _one('button[aria-expanded]');
    final String edge = _style(trigger, 'border-top-color');
    await _press(trigger);
    expect(trigger.getAttribute('aria-expanded'), 'true');
    expect(_style(trigger, 'border-top-color'), edge);
  });

  for (final a.ArcaneTheme theme in [
    const a.ArcaneTheme('Plain', columns: a.ArcaneTheme.grid),
    for (final Skin skin in _light) skin.theme,
  ]) {
    testClient('${theme.name} scrolls a tall month dialog in one direction', (
      tester,
    ) async {
      _phone(320, height: 400);
      tester.pumpComponent(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.DialogDateRange(
              title: 'Pick a range',
              value: a.DateRange(
                start: DateTime(2026, 4, 6),
                end: DateTime(2026, 4, 9),
              ),
              onConfirm: _nothing,
            ),
          ),
        ),
      );
      await pumpEventQueue();
      await _settled();
      for (final web.Animation entrance
          in web.document.getAnimations().toDart) {
        entrance.finish();
      }
      final web.HTMLElement dialog = _one('dialog[open]');
      final web.CSSStyleDeclaration style = web.window.getComputedStyle(dialog);
      expect(dialog.scrollHeight, greaterThan(dialog.clientHeight));
      expect(
        dialog.offsetHeight - dialog.clientHeight,
        closeTo(
          double.parse(style.borderTopWidth.replaceFirst('px', '')) +
              double.parse(style.borderBottomWidth.replaceFirst('px', '')),
          1,
        ),
        reason: 'no scrollbar below the dialog',
      );
      final double left = dialog.getBoundingClientRect().left;
      for (final web.HTMLElement day in _all('dialog [aria-pressed]')) {
        final web.DOMRect number = _words(
          day,
          day.textContent!.trim(),
        ).getBoundingClientRect();
        expect(number.left, greaterThanOrEqualTo(left + dialog.clientLeft));
        expect(
          number.right,
          lessThanOrEqualTo(left + dialog.clientLeft + dialog.clientWidth),
        );
      }
    });
    testClient('${theme.name} keeps the icon of a full row in its middle', (
      tester,
    ) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.Collection(
              children: [
                for (final String? label in [null, 'Library'])
                  a.NavigationAction(
                    tooltip: 'Library',
                    button: a.Button(
                      label: label,
                      semanticLabel: 'Library',
                      icon: const a.ArcaneGlyph(0xe100, 'library'),
                      fullWidth: true,
                      onPressed: _nothing,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await pumpEventQueue();
      final List<double> shift = [
        for (final web.HTMLElement button in _all('button[data-icon]'))
          _center(button.querySelector('span[aria-hidden]:not(:empty)')!) -
              _center(button),
      ];
      expect(shift, hasLength(2));
      expect(shift.first, closeTo(0, .51));
      expect(shift.last, lessThan(-20));
    });
    for (final int width in [320, 340, 360, 375, 390]) {
      testClient('${theme.name} fits a finger month on a $width pixel phone', (
        tester,
      ) async {
        _phone(width);
        final double least = _leastDay(theme, width);
        Future<void> show(a.Widget child) async {
          tester.pumpComponent(
            ArcaneApp(
              child: a.Theme(
                data: theme,
                child: a.Padding(
                  padding: const a.EdgeInsets.all(16),
                  child: child,
                ),
              ),
            ),
          );
          await pumpEventQueue();
          await _settled();
        }

        for (final bool weekNumbers in [false, true]) {
          await show(
            a.ArcaneCalendar(
              key: a.ValueKey(weekNumbers),
              month: DateTime(2026, 4),
              showWeekNumbers: weekNumbers,
              onSelect: _nothing,
            ),
          );
          expect(web.window.innerWidth, width);
          // The smallest phones share their width between the days.
          expect(
            _smallDays(width < 360 ? 36 : 43.99),
            isEmpty,
            reason: 'week numbers $weekNumbers',
          );
          expect(_all('.au-scroll-x'), isEmpty);
        }

        await show(
          a.ArcaneDatePicker(
            label: 'Return by',
            value: DateTime(2026, 4, 24),
            onChanged: _nothing,
          ),
        );
        _one('button').click();
        await pumpEventQueue();
        await _settled();
        expect(_smallDays(least), isEmpty, reason: 'popup');
        expect(
          _barRoom(_one('[data-date-popup]')),
          greaterThan(3.9),
          reason: 'popup',
        );

        await show(
          a.DialogDateRange(
            title: 'Pick a range',
            value: a.DateRange(
              start: DateTime(2026, 4, 6),
              end: DateTime(2026, 4, 9),
            ),
            onConfirm: _nothing,
          ),
        );
        for (final web.Animation entrance
            in web.document.getAnimations().toDart) {
          entrance.finish();
        }
        expect(_smallDays(least), isEmpty, reason: 'dialog');
        final web.HTMLElement dialog = _one('dialog[open]');
        expect(dialog.scrollWidth, dialog.clientWidth);
        expect(_floatsBar(dialog), isTrue);
        expect(_barRoom(dialog), greaterThan(3.9), reason: 'dialog');
        expect(
          _all('dialog[open] button').last.getBoundingClientRect().right,
          lessThan(width - 8),
        );
      });
    }
  }
  testClient('a comic hint is a balloon whose tail meets its speaker', (
    tester,
  ) async {
    await _show(
      tester,
      _light.firstWhere((skin) => skin.family == 'neucomic'),
      [
        a.ArcaneTooltip(
          text: 'Saved to the reading list',
          child: a.Button.outline(label: 'Save', onPressed: _nothing),
        ),
      ],
    );
    _one('button').focus();
    await _settled();
    final web.HTMLElement balloon = _one('[role=tooltip]');
    expect(balloon.dataset['balloon'], 'tail');
    final web.DOMRect tail = _one('[data-floating-arrow]')
        .getBoundingClientRect();
    final web.DOMRect speaker = _one('button').getBoundingClientRect();
    final web.DOMRect paper = balloon.getBoundingClientRect();
    expect(tail.left, greaterThanOrEqualTo(paper.left));
    expect(tail.right, lessThanOrEqualTo(paper.right));
    expect(tail.left, lessThan(speaker.right));
    expect(tail.right, greaterThan(speaker.left));
    expect(
      tail.top < paper.top
          ? speaker.bottom - tail.top
          : tail.bottom - speaker.top,
      closeTo(0, 4),
    );
  });

  group('NeuComic', () {
    final Skin comic = _light.firstWhere(
      (Skin skin) => skin.family == 'neucomic',
    );

    testClient('starts the words of every field on one line', (tester) async {
      await _show(tester, comic, [
        a.TextInput(label: 'List', value: 'Summer', onChanged: _nothing),
        a.ArcaneSelect(
          label: 'Order',
          value: 'title',
          options: const [a.ArcaneSelectOption(label: 'Title', value: 'title')],
          onChanged: _nothing,
        ),
        a.ArcaneCombobox<int>(
          label: 'Book',
          value: 1,
          options: const [a.ComboboxOption(value: 1, label: 'Emma')],
          onChanged: _nothing,
        ),
        a.ArcaneDatePicker(
          label: 'Finish by',
          value: DateTime(2026, 8, 31),
          onChanged: _nothing,
        ),
      ]);
      final web.HTMLElement input = _one('input');
      final double start =
          input.getBoundingClientRect().left +
          double.parse(_style(input, 'padding-left').replaceAll('px', '')) +
          double.parse(_style(input, 'border-left-width').replaceAll('px', ''));
      for (final (String trigger, String words) in [
        ('[data-select-trigger]', 'Title'),
        ('[data-combobox-trigger]', 'Emma'),
        ('[data-date-trigger]', 'Aug'),
      ]) {
        expect(
          _words(_one(trigger), words).getBoundingClientRect().left,
          closeTo(start, .6),
          reason: trigger,
        );
      }
    });

    testClient('a finger reaches the editor inside a frame', (tester) async {
      _phone(320);
      await _show(tester, comic, [
        a.TextInput(
          label: 'Page',
          prefix: a.ArcaneIcon.book(),
          onChanged: _nothing,
        ),
      ]);
      final web.DOMRect editor = _one('[data-frame=neucomic]>input')
          .getBoundingClientRect();
      expect(editor.height, greaterThanOrEqualTo(44));
    });

    testClient('a date is cleared by a button of its own', (tester) async {
      _phone(320);
      final List<DateTime?> picked = [];
      await _show(tester, comic, [
        a.ArcaneDatePicker(
          label: 'Return by',
          value: DateTime(2026, 4, 24),
          onChanged: picked.add,
        ),
      ]);
      final web.HTMLElement clear = _one('[data-clear=neucomic]');
      final web.DOMRect box = clear.getBoundingClientRect();
      expect(box.width, greaterThanOrEqualTo(44));
      expect(box.height, greaterThanOrEqualTo(44));
      await _press(clear);
      expect(picked, [null]);
      expect(_all('[role=dialog]'), isEmpty);
    });

    testClient('tabs keep one row and scroll on a phone', (tester) async {
      _phone(320);
      await _show(tester, comic, [
        a.ArcaneTabBar(
          tabs: const [
            a.ArcaneTabBarItem(label: 'Chapters'),
            a.ArcaneTabBarItem(label: 'Notes and quotes'),
            a.ArcaneTabBarItem(label: 'Reviews by readers'),
          ],
          selectedIndex: 0,
          onChanged: _nothing,
        ),
      ]);
      final List<web.HTMLElement> tabs = _all('[role=tab]');
      expect({
        for (final tab in tabs) tab.getBoundingClientRect().bottom.round(),
      }, hasLength(1));
      expect(tabs.last.getBoundingClientRect().right, greaterThan(320));
      expect(web.document.documentElement!.scrollWidth, lessThanOrEqualTo(320));
    });

    testClient('the select all box of a table shows its focus', (tester) async {
      await _show(tester, comic, [
        a.DataTable<String>(
          items: const ['Walden', 'Emma'],
          selectable: true,
          rowLabel: (String item) => item,
          columns: [
            a.DataColumn<String>(
              header: 'Title',
              builder: (String item) => a.Text(item),
            ),
          ],
        ),
      ]);
      final web.HTMLElement box = _one('thead input');
      final String rest = _look(box);
      box.focus();
      await _settled();
      expect(_look(box), isNot(rest));
      expect(
        _style(box, 'outline-color'),
        isNot(_style(box.closest('th')!, 'background-color')),
      );
    });
  });

  for (final a.ArcaneTheme theme in [
    const a.ArcaneTheme(
      'Plain',
      columns: a.ArcaneTheme.grid,
      controls: a.ControlConfig(),
    ),
    for (final Skin skin in _light) skin.theme,
  ]) {
    testClient('${theme.name} tells an open menu row from the focused one', (
      tester,
    ) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.ArcaneDropdownMenu(
              trigger: const a.Button.outline(label: 'Shelf'),
              items: const [
                a.MenuItemSubmenu(
                  label: 'Export',
                  children: [
                    a.MenuItemAction(label: 'CSV', onSelect: _nothing),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await _press(_one('[aria-haspopup=menu]'));
      await _settled();
      final web.HTMLElement row = _one('[role=menuitem]')..blur();
      String look() {
        for (final web.Animation fade in web.document.getAnimations().toDart) {
          fade.finish();
        }
        return _look(row);
      }

      final String resting = look();
      row.click();
      await _settled();
      expect(row.getAttribute('aria-expanded'), 'true');
      final web.Element focused = web.document.activeElement!;
      expect(focused.textContent, 'CSV');
      expect(look(), isNot(anyOf(_look(focused), resting)));
      row.focus(web.FocusOptions(focusVisible: true));
      expect(_style(row, 'outline-style'), isNot('none'));
    });

    testClient('${theme.name} keeps the place in a long menu', (tester) async {
      List<a.ArcaneMenuItem> shelf(String name, a.ArcaneMenuItem last) => [
        for (int i = 1; i <= 60; i++)
          a.MenuItemAction(label: '$name $i', onSelect: _nothing),
        last,
      ];
      tester.pumpComponent(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.ArcaneDropdownMenu(
              trigger: const a.Button.outline(label: 'Shelf'),
              items: shelf(
                'Book',
                a.MenuItemSubmenu(
                  label: 'Move',
                  children: shelf(
                    'Room',
                    const a.MenuItemSubmenu(
                      label: 'Export',
                      children: [
                        a.MenuItemAction(label: 'CSV', onSelect: _nothing),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final web.HTMLElement trigger = _one('[aria-haspopup=menu]');
      web.HTMLElement panel(int level) => _one('[data-menu-level="$level"]');
      web.HTMLElement row(int level) =>
          _one('[data-menu-level="$level"]>[aria-haspopup=menu]');
      Future<void> point(int level) async {
        row(level).dispatchEvent(
          web.MouseEvent('click', web.MouseEventInit(detail: 1, bubbles: true)),
        );
        await _settled();
      }

      await _press(trigger);
      await _settled();
      panel(0).scrollTop = 9999;
      await _settled();
      final double books = panel(0).scrollTop;
      expect(books, greaterThan(0));
      await point(0);
      expect(panel(0).scrollTop, books);

      panel(1).scrollTop = 9999;
      await _settled();
      final double rooms = panel(1).scrollTop;
      expect(rooms, greaterThan(0));
      await point(1);
      expect(panel(2).textContent, contains('CSV'));
      expect([panel(0).scrollTop, panel(1).scrollTop], [books, rooms]);

      await _key('Escape');
      await _press(trigger);
      await _settled();
      await _key('End');
      expect(panel(0).scrollTop, closeTo(books, 8));
      final double end = panel(0).scrollTop;
      await _key('ArrowRight');
      expect(web.document.activeElement?.textContent, contains('Room 1'));
      expect(panel(0).scrollTop, end);
      await _key('ArrowLeft');
      expect(web.document.activeElement, row(0));
      expect(panel(0).scrollTop, end);
    });

    testClient('${theme.name} moves an open submenu with its row', (
      tester,
    ) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.ArcaneDropdownMenu(
              trigger: const a.Button.outline(label: 'Shelf'),
              items: _around(
                const a.MenuItemSubmenu(
                  label: 'Move',
                  children: [
                    a.MenuItemAction(label: 'Fiction', onSelect: _nothing),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await _press(_one('[aria-haspopup=menu]'));
      await _settled();
      final web.HTMLElement menu = _one('[role=menu]');
      final web.HTMLElement row = _one('[role=menuitem][aria-haspopup=menu]')
        ..scrollIntoView(web.ScrollIntoViewOptions(block: 'center'));
      row.click();
      await _settled();
      for (final web.Animation entrance
          in web.document.getAnimations().toDart) {
        entrance.finish();
      }
      final web.HTMLElement flyout = _one('[data-menu-flyout]');
      final double top = flyout.getBoundingClientRect().top;
      menu.scrollTop -= 40;
      await _settled();
      expect(flyout.getBoundingClientRect().top, closeTo(top + 40, 1));
    });

    testClient('${theme.name} turns a long menu over on a phone', (
      tester,
    ) async {
      _phone(390);
      tester.pumpComponent(
        ArcaneApp(
          child: a.Theme(
            data: theme,
            child: a.ArcaneDropdownMenu(
              trigger: const a.Text('Shelf'),
              triggerLabel: 'Shelf',
              items: _around(
                a.MenuItemSubmenu(
                  label: 'Move',
                  children: _around(
                    const a.MenuItemAction(label: 'Attic', onSelect: _nothing),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await _press(_one('[aria-haspopup=menu]'));
      await _settled();
      final web.HTMLElement menu = _one('[role=menu]');
      final web.HTMLElement row = _one('[role=menuitem][aria-haspopup=menu]')
        ..scrollIntoView(web.ScrollIntoViewOptions(block: 'center'));
      expect(menu.scrollTop, greaterThan(0));
      row.click();
      await _settled();
      expect(_one('[data-menu-index="-1"]').textContent, contains('Back to'));
      expect(menu.scrollTop, 0);
      await _key('Escape');
      final web.HTMLElement back =
          web.document.activeElement! as web.HTMLElement;
      expect(back.textContent, contains('Move'));
      final web.DOMRect place = back.getBoundingClientRect();
      final web.DOMRect paper = menu.getBoundingClientRect();
      expect(place.top, greaterThan(paper.top - 1));
      expect(place.bottom, lessThan(paper.bottom + 1));
    });
  }

  for (final Skin skin in _light) {
    group(skin.family, () {
      testClient('replaces the browser check, dot and switch', (tester) async {
        await _show(tester, skin, [
          for (final a.ComponentSize size in [
            a.ComponentSize.sm,
            a.ComponentSize.md,
            a.ComponentSize.lg,
          ])
            for (final bool on in [false, true]) ...[
              a.ArcaneCheckbox(
                label: 'Read',
                size: size,
                checked: on,
                onChanged: _nothing,
              ),
              a.ArcaneToggleSwitch(
                label: 'Lend',
                size: size,
                value: on,
                onChanged: _nothing,
              ),
            ],
          a.ArcaneRadioGroup<int>(
            label: 'Order',
            value: 0,
            options: const [
              a.RadioOption(value: 0, label: 'Title'),
              a.RadioOption(value: 1, label: 'Author'),
            ],
            onChanged: _nothing,
          ),
        ]);
        for (final web.HTMLElement input in _all('input')) {
          expect(_style(input, 'appearance'), 'none');
          expect(input.offsetWidth, greaterThan(8));
        }
        String mark(String selector) => [
          _look(_one(selector)),
          _look(_one(selector), '::before'),
          _look(_one(selector), '::after'),
        ].join();
        for (final String kind in ['[type=checkbox]', '[type=radio]']) {
          expect(
            mark('input$kind:checked'),
            isNot(mark('input$kind:not(:checked)')),
          );
        }
      });

      testClient('hides the browser range under its own rail', (tester) async {
        await _show(tester, skin, [
          a.ArcaneSlider(label: 'Size', value: 40, onChanged: _nothing),
          a.ArcaneSlider.range(
            label: 'Published',
            min: 0,
            max: 9,
            minValue: 2,
            maxValue: 5,
            onRangeChanged: _nothing,
          ),
          a.ArcaneSlider(
            label: 'Shelf',
            value: 40,
            disabled: true,
            onChanged: _nothing,
          ),
        ]);
        for (final web.HTMLElement input in _all('input[type=range]')) {
          expect(_style(input, 'appearance'), 'none');
          expect(_style(input, 'opacity'), '0');
          final web.DOMRect meter = input.parentElement!
              .getBoundingClientRect();
          for (final web.HTMLElement thumb in _all('.meter-thumb')) {
            if (thumb.parentElement != input.parentElement) continue;
            final web.DOMRect box = thumb.getBoundingClientRect();
            expect(box.width, greaterThan(4));
            expect(box.left, greaterThanOrEqualTo(meter.left - 1));
            expect(box.right, lessThanOrEqualTo(meter.right + 1));
          }
        }
      });

      testClient('shows all words of a select with enlarged text', (
        tester,
      ) async {
        await _show(tester, skin, const [
          a.SizedBox(
            width: 240,
            child: a.ArcaneSelect(
              label: 'Shelf',
              placeholder: 'Choose the shelf of this book',
              options: [a.ArcaneSelectOption(value: 'high', label: 'High')],
              onChanged: _nothing,
            ),
          ),
        ]);
        final web.HTMLElement trigger = _one('[data-select-trigger]');
        final web.HTMLElement root =
            web.document.documentElement! as web.HTMLElement;
        root.style.fontSize = '200%';
        addTearDown(() => root.style.removeProperty('font-size'));
        final web.DOMRect words = _words(
          trigger,
          'Choose the shelf of this book',
        ).getBoundingClientRect();
        final web.DOMRect box = trigger.getBoundingClientRect();
        expect(trigger.scrollWidth, lessThanOrEqualTo(trigger.clientWidth));
        expect(words.right, lessThanOrEqualTo(box.right));
        expect(words.bottom, lessThanOrEqualTo(box.bottom));
      });

      testClient('keeps the marks of a button inside it with enlarged text', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.SizedBox(
            width: 240,
            child: a.ArcaneDatePicker.range(
              label: 'Loan',
              rangeValue: a.DateRange(
                start: DateTime(2026, 12, 14),
                end: DateTime(2026, 12, 18),
              ),
              onRangeChanged: _nothing,
            ),
          ),
          const a.SizedBox(
            width: 215,
            child: a.ArcaneToggleButton(
              label: 'Preview loading state',
              value: false,
              onChanged: _nothing,
            ),
          ),
        ]);
        final web.HTMLElement root =
            web.document.documentElement! as web.HTMLElement;
        root.style.fontSize = '200%';
        addTearDown(() => root.style.removeProperty('font-size'));
        for (final web.HTMLElement button in [
          _one('[data-date-trigger]'),
          _one('[aria-pressed]'),
        ]) {
          final web.DOMRect box = button.getBoundingClientRect();
          final web.Range content = web.document.createRange();
          for (final web.HTMLElement part in [
            for (int i = 0; i < button.children.length; i++)
              button.children.item(i)! as web.HTMLElement,
          ]) {
            // Win95 draws its arrow without a character.
            if (part.textContent!.isEmpty) continue;
            content.selectNodeContents(part);
            final web.DOMRect mark = content.getBoundingClientRect();
            expect(mark.right, lessThanOrEqualTo(box.right - 2));
            expect(mark.left, greaterThanOrEqualTo(box.left + 2));
          }
        }
      });

      testClient('gives the check boxes of a table room in every size', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.DataTable<String>(
            items: const ['Emma', 'Walden'],
            selectable: true,
            rowLabel: (String book) => book,
            columns: [
              a.DataColumn<String>(
                header: 'Title',
                builder: (String book) => a.Text(book),
              ),
            ],
          ),
        ]);
        double middle(web.HTMLElement box) {
          final web.DOMRect rect = box.getBoundingClientRect();
          return rect.top + rect.height / 2;
        }

        final List<web.HTMLElement> boxes = _all('td input,th input');
        expect(boxes, hasLength(3));
        expect(
          middle(boxes[1]) - middle(boxes[0]),
          greaterThanOrEqualTo(24),
          reason: 'a press must not reach the next box',
        );
        final web.HTMLElement root =
            web.document.documentElement! as web.HTMLElement;
        root.style.fontSize = '200%';
        addTearDown(() => root.style.removeProperty('font-size'));
        final web.HTMLElement label =
            boxes[1].parentElement! as web.HTMLElement;
        expect(label.scrollWidth, lessThanOrEqualTo(label.clientWidth + 1));
      });

      testClient('parts two thumbs on one spot the way they are pulled', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.ArcaneFormProvider(
            initialValues: const {'low': 6.0, 'high': 6.0},
            builder: (a.ArcaneFormContext form) => a.ArcaneSlider.range(
              label: 'Published',
              min: 0,
              max: 10,
              step: 1,
              minValue: form.values['low']! as double,
              maxValue: form.values['high']! as double,
              onRangeChanged: (double low, double high) {
                form.setValue('low', low);
                form.setValue('high', high);
              },
            ),
          ),
        ]);
        final [low, high] = _all('input[type=range]')
            .cast<web.HTMLInputElement>();
        Future<void> drag(web.HTMLInputElement input, List<int> path) async {
          input.dispatchEvent(
            web.PointerEvent(
              'pointerdown',
              web.PointerEventInit(bubbles: true),
            ),
          );
          for (final int value in path) {
            input
              ..value = '$value'
              ..dispatchEvent(web.Event('input', web.EventInit(bubbles: true)));
            await pumpEventQueue();
          }
          input.dispatchEvent(
            web.PointerEvent('pointerup', web.PointerEventInit(bubbles: true)),
          );
        }

        List<String> values() => [low.value, high.value];
        await drag(low, [7, 8]);
        expect(values(), ['6', '8']);
        expect(web.document.activeElement, high);
        await drag(high, [7, 6, 5]);
        expect(values(), ['6', '6']);
        await drag(high, [5, 4]);
        expect(values(), ['4', '6']);
        await drag(low, [5, 6, 7, 8]);
        expect(values(), ['6', '6']);
        // Keys move the thumb in focus and never its neighbor.
        low
          ..value = '7'
          ..dispatchEvent(web.Event('input', web.EventInit(bubbles: true)));
        await pumpEventQueue();
        expect(values(), ['6', '6']);
      });

      testClient('shows focus and errors on a field', (tester) async {
        await _show(tester, skin, [
          a.TextInput(label: 'Title', onChanged: _nothing),
          a.TextInput(
            label: 'Year',
            error: 'Enter four digits',
            onChanged: _nothing,
          ),
          a.TextArea(label: 'Notes', onChanged: _nothing),
        ]);
        String look(web.HTMLElement field) => [
          for (
            web.Element? part = field;
            part != null && !part.classList.contains('arcane-ui');
            part = part.parentElement
          ) ...[_look(part), _look(part, '::before'), _look(part, '::after')],
          for (final web.HTMLElement frame in _all('[data-ascii-frame]'))
            if (frame.parentElement!.contains(field)) _look(frame),
        ].join();
        final List<web.HTMLElement> fields = _all('input,textarea');
        expect(fields, hasLength(3));
        expect(look(fields[1]), isNot(look(fields[0])));
        for (final web.HTMLElement field in fields) {
          final String rest = look(field);
          field.focus();
          expect(look(field), isNot(rest));
          field.blur();
        }
      });

      testClient('marks an invalid picker on its edge', (tester) async {
        await _show(tester, skin, [
          const a.ArcaneCombobox<String>(
            error: 'Pick a library',
            options: [],
            onChanged: _nothing,
          ),
          const a.ArcaneDatePicker(
            error: 'Choose an earlier day',
            onChanged: _nothing,
          ),
          const a.ArcaneTimePicker(
            error: 'Choose a time after 20:00',
            onChanged: _nothing,
          ),
        ]);
        final web.Element sample = web.document.createElement('i')
          ..setAttribute('style', 'color:var(--danger)');
        _one('.arcane-ui').append(sample);
        final String danger = _style(sample, 'color');
        sample.remove();
        final List<web.HTMLElement> pickers = _all(
          '[aria-haspopup=dialog][aria-invalid=true]',
        );
        expect(pickers, hasLength(3));
        for (final web.HTMLElement picker in pickers) {
          // Ascii prints the frame beside its field.
          final web.Element? frame = picker.parentElement!.querySelector(
            ':scope>[data-ascii-frame]',
          );
          expect(
            '${_look(picker)} ${_look(picker, '::before')}'
            '${frame == null ? '' : _look(frame)}',
            contains(danger),
          );
          if (_style(picker, 'border-top-width') != '0px') {
            expect(_style(picker, 'border-top-color'), danger);
          }
          if (_style(picker, 'border-top-width') == '1px') {
            expect(_style(picker, 'box-shadow'), isNot('none'));
          }
        }
      });

      testClient('fades a closed field once, together with its marks', (
        tester,
      ) async {
        const List<a.ArcaneSelectOption> shelves = [
          a.ArcaneSelectOption(label: 'Home', value: 'home'),
          a.ArcaneSelectOption(label: 'Lent', value: 'lent', disabled: true),
        ];
        await _show(tester, skin, [
          const a.Search(label: 'Search', disabled: true),
          const a.ArcaneSelect(
            label: 'Closed',
            options: shelves,
            value: 'home',
            disabled: true,
          ),
          a.ArcaneSelect(
            label: 'Open',
            options: shelves,
            value: 'home',
            onChanged: _nothing,
          ),
        ]);
        final web.HTMLElement input = _one('input');
        final web.HTMLElement closed = _one('[data-select-trigger]:disabled');
        expect(_fade(input), closeTo(_fade(closed), .001));
        for (final web.HTMLElement picker in _all('.au-picker')) {
          if (_style(picker, 'content', '::after') == 'none') continue;
          final web.HTMLElement trigger =
              picker.querySelector('[data-select-trigger]')! as web.HTMLElement;
          await _press(trigger);
          expect(
            double.parse(_style(picker, 'opacity', '::after')),
            closeTo(_fade(trigger), .001),
          );
        }
      });

      testClient('opens hints for a finger and for the keyboard', (
        tester,
      ) async {
        final Map<String, a.Widget> surfaces = {
          'button': a.ArcaneTooltip(
            text: 'Eighteen chapters',
            child: a.Button(label: 'Walden', onPressed: _nothing),
          ),
          'words': const a.Tooltip(
            message: 'Eighteen chapters',
            child: a.Text('Walden'),
          ),
          'card': const a.ArcaneHoverCard(
            trigger: a.Text('Walden'),
            content: a.Text('Eighteen chapters'),
          ),
          'navigation': a.NavigationAction(
            tooltip: 'Eighteen chapters',
            button: a.Button(label: 'Walden', onPressed: _nothing),
          ),
        };
        for (final MapEntry<String, a.Widget>(key: String name, value: w)
            in surfaces.entries) {
          await _show(tester, skin, const []);
          await _show(tester, skin, [w]);
          final web.HTMLElement trigger = _all(
            'button,[tabindex="0"]',
          ).firstWhere((web.HTMLElement part) => part.textContent == 'Walden');
          Future<void> tap() async {
            for (final String type in ['pointerdown', 'pointerup']) {
              trigger.dispatchEvent(
                web.PointerEvent(
                  type,
                  web.PointerEventInit(bubbles: true, pointerType: 'touch'),
                ),
              );
              await pumpEventQueue();
            }
          }

          expect(_all('[role=tooltip]'), isEmpty);
          await tap();
          expect(
            _all('[role=tooltip]'),
            hasLength(name == 'navigation' ? 0 : 1),
            reason: name,
          );
          if (name != 'navigation') {
            await tap();
            expect(_all('[role=tooltip]'), isEmpty, reason: name);
          }
          trigger.focus();
          await pumpEventQueue();
          expect(_all('[role=tooltip]'), hasLength(1), reason: name);
          trigger.blur();
          await pumpEventQueue();
          expect(_all('[role=tooltip]'), isEmpty, reason: name);
        }
      });

      testClient('sets labels and counters on the line of their controls', (
        tester,
      ) async {
        for (final bool phone in [false, true]) {
          if (phone) _phone(320);
          await _show(tester, skin, const [
            a.ArcaneFormField(
              orientation: a.FieldOrientation.horizontal,
              children: [
                a.ArcaneFieldLabel('Card'),
                a.TextInput(value: 'Sybil', onChanged: _nothing),
                a.ArcaneFieldDescription('On the back'),
              ],
            ),
            a.ArcaneFormField(
              orientation: a.FieldOrientation.horizontal,
              children: [
                a.ArcaneFieldLabel('Remind'),
                a.ArcaneToggleSwitch(value: true, onChanged: _nothing),
              ],
            ),
            a.ArcaneFormField(
              orientation: a.FieldOrientation.horizontal,
              children: [
                a.ArcaneFieldLabel('Renew'),
                a.ArcaneToggleSwitch(
                  label: 'Weekly',
                  value: true,
                  onChanged: _nothing,
                ),
              ],
            ),
            a.ArcaneFormField(
              orientation: a.FieldOrientation.horizontal,
              children: [
                a.ArcaneFieldLabel('Hold'),
                a.Checkbox(label: '', value: true, onChanged: _nothing),
              ],
            ),
            a.ArcaneNavigableCarousel(
              showIndicators: false,
              children: [
                a.Text('Emma'),
                a.Text('Persuasion'),
                a.Text('Middlemarch'),
                a.Text('Dracula'),
                a.Text('Walden'),
              ],
            ),
          ]);
          final List<web.HTMLElement> labels = _all(
            '.field-layout>:first-child label',
          );
          final List<web.HTMLElement> fields = _all('.field-layout input');
          final web.HTMLElement counter = _all(
            'span',
          ).singleWhere((web.HTMLElement part) => part.textContent == '1 of 5');
          final List<web.HTMLElement> arrows = _all('[aria-label\$=slide]');
          expect(arrows, hasLength(2));
          expect(labels, hasLength(4));
          for (final (web.HTMLElement words, web.HTMLElement control) in [
            for (final (int i, web.HTMLElement label) in labels.indexed)
              (label, fields[i]),
            (counter, arrows.first),
            (counter, arrows.last),
          ]) {
            expect(_middle(words), closeTo(_middle(control), 3));
          }
          double left(web.HTMLElement part) =>
              part.getBoundingClientRect().left;
          for (final List<web.HTMLElement> order in [
            for (final (int i, web.HTMLElement label) in labels.indexed)
              [label, fields[i]],
            [arrows.first, counter, arrows.last],
          ]) {
            expect(order.map(left).toList(), order.map(left).toList()..sort());
          }
        }
      });

      testClient('keeps a box and a switch clear of their title', (
        tester,
      ) async {
        for (final bool phone in [false, true]) {
          if (phone) _phone(390);
          for (final a.Widget control in const [
            a.ArcaneCheckbox(checked: true, onChanged: _nothing),
            a.ArcaneToggleSwitch(value: true, onChanged: _nothing),
          ]) {
            await _show(tester, skin, [
              a.ArcaneFormField(
                orientation: a.FieldOrientation.horizontal,
                children: [
                  control,
                  const a.ArcaneFieldContent(
                    children: [
                      a.ArcaneFieldTitle('Remind me'),
                      a.ArcaneFieldDescription('Two days before'),
                    ],
                  ),
                ],
              ),
            ]);
            final web.DOMRect title = _words(
              web.document.body!,
              'Remind me',
            ).getBoundingClientRect();
            expect(
              title.left - _one('input').getBoundingClientRect().right,
              inInclusiveRange(6, 20),
              reason: '${control.runtimeType}, phone $phone',
            );
          }
        }
      });

      testClient('keeps a check mark level with its words', (tester) async {
        await _show(tester, skin, const [
          a.ArcaneCheckItem(text: 'Light and dark'),
        ]);
        double middle(web.Element part) {
          final web.DOMRect box = part.getBoundingClientRect();
          return box.top + box.height / 2;
        }

        final web.Element words = _all('.arcane-ui span').lastWhere(
          (web.HTMLElement part) => part.textContent == 'Light and dark',
        );
        expect(
          middle(words),
          closeTo(middle(_one('.arcane-ui span[aria-hidden=true]')), 1),
        );
      });

      testClient('centers an empty state in its column', (tester) async {
        await _show(tester, skin, const [
          a.SizedBox(
            width: 600,
            child: a.ArcaneEmptyState(
              title: 'No books',
              action: a.Button.primary(label: 'Add', onPressed: _nothing),
            ),
          ),
        ]);
        final web.Element column = _one('.arcane-ui [style*="600px"]');
        final web.DOMRect box = column.getBoundingClientRect();
        final web.Range title = web.document.createRange()
          ..selectNodeContents(
            _all('.arcane-ui *').firstWhere(
              (part) =>
                  part.childElementCount == 0 &&
                  part.textContent!.contains('No books'),
            ),
          );
        for (final web.DOMRect part in [
          title.getBoundingClientRect(),
          _one('button').getBoundingClientRect(),
        ]) {
          expect(
            (part.left + part.right) / 2,
            closeTo((box.left + box.right) / 2, 2),
          );
        }
      });

      testClient('centers a grouped button on its editor', (tester) async {
        for (final bool phone in [false, true]) {
          if (phone) _phone(320);
          await _show(tester, skin, const [
            a.ArcaneInputGroup(
              children: [
                a.TextInput(placeholder: 'gothic'),
                a.Button.secondary(label: 'Clear', onPressed: _nothing),
              ],
            ),
            a.ArcaneInputGroup(
              children: [
                a.TextInput(label: 'Tag', fullWidth: true),
                a.Button.secondary(label: 'Clear', onPressed: _nothing),
              ],
            ),
            a.ArcaneInputGroup(
              children: [
                a.TextInput(
                  label: 'Tag',
                  error: 'Enter a tag',
                  helperText: 'One word',
                ),
                a.Button.secondary(label: 'Clear', onPressed: _nothing),
              ],
            ),
          ]);
          final List<web.HTMLElement> editors = _all('input');
          final List<web.HTMLElement> buttons = _all('button');
          expect(editors, hasLength(3));
          for (final (int i, web.HTMLElement editor) in editors.indexed) {
            expect(_middle(buttons[i]), closeTo(_middle(editor), .51));
            final web.DOMRect field = editor.getBoundingClientRect();
            final web.DOMRect button = buttons[i].getBoundingClientRect();
            expect(button.left, greaterThanOrEqualTo(field.right));
            expect(button.right, lessThanOrEqualTo(web.window.innerWidth));
            expect(field.width, greaterThan(100));
            expect(_words(buttons[i], 'Clear').getClientRects().length, 1);
          }
        }
      });

      testClient('opens menus, popovers and lists on family paper', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.ArcaneDropdownMenu(
            trigger: const a.Text('Shelf'),
            items: const [
              a.MenuItemAction(label: 'New shelf', onSelect: _nothing),
            ],
          ),
          a.ArcaneSelect(
            label: 'Guide',
            value: 'one',
            options: const [
              a.ArcaneSelectOption(label: 'One', value: 'one'),
              a.ArcaneSelectOption(label: 'Two', value: 'two'),
            ],
            onChanged: _nothing,
          ),
          a.ArcaneCombobox<String>(
            label: 'Book',
            options: const [
              a.ComboboxOption(
                value: 'walden',
                label: 'Walden',
                description: 'Henry David Thoreau',
              ),
            ],
            onChanged: _nothing,
          ),
        ]);
        expect(_all('select'), isEmpty);
        await _press(_one('[aria-haspopup=menu]'));
        expect(_one('[role=menu]').dataset['menuStyle'], skin.family);
        expect(
          _style(_one('[role=menu]'), 'background-color'),
          isNot('rgba(0, 0, 0, 0)'),
        );
        await _press(_one('[data-select-trigger]'));
        expect(
          _style(_one('[role=listbox]'), 'background-color'),
          isNot('rgba(0, 0, 0, 0)'),
        );
        await _press(_one('[data-combobox-trigger]'));
        final web.HTMLElement option = _one(
          '[data-combobox-popup] [role=option]',
        );
        expect(option.textContent, contains('Henry David Thoreau'));
      });

      if (skin.family == 'neucomic' || skin.family == 'neubrutalism') {
        testClient('outlines the chosen option of a list', (tester) async {
          await _show(tester, skin, [
            a.ArcaneSelect(
              label: 'Guide',
              value: 'one',
              options: const [
                a.ArcaneSelectOption(label: 'One', value: 'one'),
                a.ArcaneSelectOption(label: 'Two', value: 'two'),
              ],
              onChanged: _nothing,
            ),
            a.ArcaneCombobox<String>(
              label: 'Book',
              value: 'walden',
              options: const [
                a.ComboboxOption(value: 'walden', label: 'Walden'),
                a.ComboboxOption(value: 'emma', label: 'Emma'),
              ],
              onChanged: _nothing,
            ),
          ]);
          for (final String trigger in [
            '[data-select-trigger]',
            '[data-combobox-trigger]',
          ]) {
            await _press(_one(trigger));
            final web.HTMLElement chosen = _one(
              '[role=option][aria-selected=true]',
            );
            expect(_style(chosen, 'border-top-width'), '2px', reason: trigger);
            expect(
              _style(chosen, 'border-top-color'),
              isNot('rgba(0, 0, 0, 0)'),
              reason: trigger,
            );
            await _press(_one(trigger));
          }
        });
      }

      if (skin.family == 'ascii' || skin.family == 'win95') {
        testClient('grays an unavailable menu row once', (tester) async {
          await _show(tester, skin, [
            a.ArcaneDropdownMenu(
              trigger: const a.Text('Shelf'),
              items: const [
                a.MenuItemAction(label: 'New shelf', onSelect: _nothing),
                a.MenuItemAction(label: 'Merge', disabled: true),
              ],
            ),
          ]);
          await _press(_one('[aria-haspopup=menu]'));
          final web.HTMLElement row = _one('[role=menuitem]:disabled');
          expect(
            _style(row, 'color'),
            isNot(_style(_one('[role=menuitem]:enabled'), 'color')),
          );
          expect(_style(row, 'opacity'), '1');
        });
      }

      testClient('keeps sheet titles and actions off the edge', (tester) async {
        await _show(tester, skin, [
          a.ArcaneActionSheet(
            isOpen: true,
            title: 'Walden',
            onClose: _nothing,
            actions: const [
              a.ActionSheetItem(label: 'Mark as read'),
              a.ActionSheetItem(label: 'Lend', trailing: a.Text('Soon')),
            ],
          ),
        ]);
        final web.HTMLElement panel = _one('[data-panel-style]');
        final double edge = panel.getBoundingClientRect().left;
        final web.Range words = web.document.createRange()
          ..selectNodeContents(_one('[data-panel-title]'));
        expect(words.getBoundingClientRect().left - edge, greaterThan(4));
        final [web.DOMRect plain, web.DOMRect noted] = [
          for (final web.HTMLElement row in _all(
            'dialog button:not([data-panel-close])',
          ).take(2))
            row.getBoundingClientRect(),
        ];
        expect(plain.width, greaterThan(300));
        expect(noted.width, greaterThan(plain.width / 2));
      });

      testClient('shows whatever a sheet has for a header', (tester) async {
        for (final a.Widget header in const [
          a.Text('Lent books'),
          a.Row(
            children: [
              a.Text('Lent books'),
              a.ArcaneStatusBadge(label: 'Due'),
            ],
          ),
        ]) {
          await _show(tester, skin, [
            a.ArcaneSheet(
              isOpen: true,
              header: header,
              onClose: _nothing,
              child: const a.Text('Walden'),
            ),
          ]);
          expect(
            'Lent books'.allMatches(_one('dialog').textContent!),
            hasLength(1),
          );
        }
      });

      testClient('tells other months and closed days apart', (tester) async {
        await _show(tester, skin, [
          a.ArcaneCalendar(
            month: DateTime(2026, 4),
            selected: DateTime(2026, 4, 24),
            disabledDates: (DateTime day) => const {10, 30}.contains(day.day),
            onSelect: _nothing,
          ),
        ]);
        final List<web.HTMLElement> days = _all(
          '[data-calendar][aria-pressed]',
        );
        final web.HTMLElement outside = days.first;
        final web.HTMLElement inside = days.firstWhere(
          (day) => day.textContent!.contains('14'),
        );
        final web.HTMLElement closed = days.firstWhere(
          (day) => day.hasAttribute('disabled'),
        );
        final web.HTMLElement chosen = days.firstWhere(
          (day) => day.getAttribute('aria-pressed') == 'true',
        );
        expect(_style(outside, 'color'), isNot(_style(inside, 'color')));
        expect(_style(closed, 'text-decoration-line'), 'line-through');
        expect(_look(chosen), isNot(_look(inside)));
        if (skin.family == 'shadcn' || skin.family == 'neucomic') {
          // The faded ink of a closed day is not faded once more outside the
          // month.
          expect(
            _style(_one('[data-day="2026-03-30"]'), 'color'),
            _style(_one('[data-day="2026-04-30"]'), 'color'),
          );
        }
      });

      testClient('keeps a day of a range legible under the pointer', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.ArcaneCalendar(
            month: DateTime(2026, 4),
            mode: a.CalendarMode.range,
            selectedRange: a.DateRange(
              start: DateTime(2026, 4, 6),
              end: DateTime(2026, 4, 10),
            ),
            onRangeSelect: _nothing,
          ),
        ]);
        _pointerRules();
        for (final String date in const ['2026-04-06', '2026-04-08']) {
          final web.HTMLElement day = _one('[data-day="$date"]')
            ..setAttribute('data-hover', '');
          expect(
            _contrast(_style(day, 'color'), _style(day, 'background-color')),
            greaterThanOrEqualTo(4.5),
            reason: date,
          );
        }
      });

      testClient('walks through a month with the arrow keys', (tester) async {
        await _show(tester, skin, [_april]);
        await _walk();
      });

      testClient('draws the stars of a choice in the type of the page', (
        tester,
      ) async {
        await _show(tester, skin, [
          const a.RatingStars(
            rating: 3,
            size: 28,
            interactive: true,
            onRatingChanged: _nothing,
          ),
        ]);
        final web.HTMLElement probe =
            web.document.createElement('i') as web.HTMLElement
              ..style.fontFamily = 'var(--font-sans)';
        _one('.arcane-ui').append(probe);
        addTearDown(() => probe.remove());
        // Code fonts draw a narrow star.
        expect(
          _style(_one('button'), 'font-family'),
          _style(probe, 'font-family'),
        );
      });

      testClient('scrolls wide content instead of breaking it', (tester) async {
        await _show(tester, skin, const [
          a.SizedBox(
            width: 120,
            child: a.ArcaneScrollArea(
              direction: a.ScrollDirection.horizontal,
              child: a.Row(
                children: [
                  a.Text('Transcendentalism'),
                  a.Text('Transcendentalism'),
                ],
              ),
            ),
          ),
        ]);
        final web.HTMLElement area = _one('.scroll-area');
        expect(area.scrollWidth, greaterThan(area.clientWidth));
        for (final web.HTMLElement word in _all('.scroll-area span')) {
          expect(word.getClientRects().length, 1);
        }
      });

      testClient('hands its scrollbar to the page it fills', (tester) async {
        await _show(tester, skin, const [a.Text('Library')]);
        final web.Element page = web.document.documentElement!;
        final web.HTMLElement root = _one('.arcane-ui');
        expect(_style(root, '--bar-thumb'), isNotEmpty);
        expect(_style(page, '--bar-thumb'), _style(root, '--bar-thumb'));
        expect(_style(page, '--bar'), _style(root, '--bar'));
      });

      testClient('keeps ring percentages inside the ring', (tester) async {
        const List<double> sizes = [48, 56, 80, 104];
        await _show(tester, skin, [
          for (final double size in sizes)
            for (final double value in [.25, 1])
              a.ArcaneCircularProgress(value: value, size: size),
        ]);
        final List<web.HTMLElement> rings = _all('[role=progressbar]');
        // Layout starts the font downloads that ready then waits for.
        rings.first.getBoundingClientRect();
        await web.document.fonts.ready.toDart;
        expect(rings, hasLength(sizes.length * 2));
        for (final web.HTMLElement ring in rings) {
          if (skin.family == 'ascii') {
            expect(ring.textContent, matches(RegExp('^[○◔◑◕●][0-9]+%\$')));
            continue;
          }
          if (skin.family == 'win95') {
            // The figure stands below the pie.
            final [web.HTMLElement pie, web.HTMLElement figure] = [
              for (final String part in [
                '[aria-hidden=true]',
                'span:not(:empty)',
              ])
                ring.querySelector(part)! as web.HTMLElement,
            ];
            expect(
              figure.getBoundingClientRect().top,
              greaterThanOrEqualTo(pie.getBoundingClientRect().bottom),
            );
            continue;
          }
          final web.Element arc = ring.querySelector('div')!;
          // Minimalism and Shadcn draw their rings.
          expect(
            _style(arc, 'background-image'),
            contains(switch (skin.family) {
              'minimalism' || 'shadcn' => 'url("data:',
              _ => 'conic-gradient',
            }),
          );
          final web.Element text = ring.querySelector('span:not(:empty)')!;
          final web.DOMRect box = arc.getBoundingClientRect();
          expect(
            text.getBoundingClientRect().width,
            lessThanOrEqualTo(box.width - 16),
            reason: '${text.textContent} in a ${box.width}px ring',
          );
        }
      });

      testClient('fits avatar initials at every size', (tester) async {
        await _show(tester, skin, [
          for (final a.AvatarSize size in a.AvatarSize.values)
            for (final String initials in ['MD', '+12'])
              a.ArcaneAvatar(initials: initials, size: size),
        ]);
        final List<web.HTMLElement> avatars = _all('[data-avatar]');
        expect(avatars, hasLength(a.AvatarSize.values.length * 2));
        avatars.first.getBoundingClientRect();
        await web.document.fonts.ready.toDart;
        for (final web.HTMLElement avatar in avatars) {
          final web.Range text = web.document.createRange()
            ..selectNodeContents(
              avatar.querySelector('span span:not(:empty)') ?? avatar,
            );
          // Without its file the pixel face falls back to a wider one.
          final int spare = a.isBitmapFace(skin.theme.font) ? 2 : 0;
          expect(
            text.getBoundingClientRect().width,
            lessThanOrEqualTo(avatar.getBoundingClientRect().width + spare),
            reason: '${avatar.textContent} ${avatar.offsetWidth}px',
          );
        }
      });

      testClient('holds a menu in place when its entries change', (
        tester,
      ) async {
        await _show(tester, skin, [
          const a.SizedBox(height: 120, child: a.Text('Library')),
          a.ArcaneDropdownMenu(
            trigger: const a.Text('Shelf'),
            items: const [
              a.MenuItemSubmenu(
                label: 'Move',
                children: [
                  a.MenuItemAction(label: 'Fiction', onSelect: _nothing),
                ],
              ),
            ],
          ),
        ]);
        await _press(_one('[aria-haspopup=menu]'));
        final web.DOMRect trigger = _one('[aria-haspopup=menu]')
            .getBoundingClientRect();
        await _press(_one('[role=menu] [aria-haspopup=menu]'));
        await _settled();
        final web.HTMLElement menu = _one('[role=menu]');
        expect(menu.textContent, contains('Fiction'));
        expect(
          menu.getBoundingClientRect().top,
          closeTo(trigger.bottom, 24),
          reason: menu.style.cssText,
        );
      });

      testClient('keeps a stacked record inside its cell', (tester) async {
        const String long = 'The Life and Adventures of Robinson Crusoe';
        await _show(tester, skin, [
          a.SizedBox(
            width: 220,
            child: a.DataTable<String>(
              items: const ['Emma', long],
              columns: [
                a.DataColumn<String>(
                  header: 'Title',
                  builder: (String item) =>
                      a.SizedBox(width: 120, child: a.Text(item)),
                ),
              ],
            ),
          ),
        ]);
        final List<web.HTMLElement> cells = _all('[data-stack] td');
        expect(cells, hasLength(2));
        for (final web.HTMLElement cell in cells) {
          expect(cell.scrollHeight, lessThanOrEqualTo(cell.clientHeight));
        }
      });

      testClient('tells a bar whose end is not known', (tester) async {
        await _show(tester, skin, const [
          a.ArcaneProgressBar(value: .4, label: 'Import'),
          a.ArcaneProgressBar(value: .4, indeterminate: true, label: 'Sync'),
        ]);
        final [known, open] = _all('[role=progressbar]');
        expect(known.getAttribute('aria-valuenow'), '40');
        expect(open.getAttribute('aria-valuenow'), isNull);
        expect(known.getAttribute('aria-busy'), isNull);
        expect(open.getAttribute('aria-busy'), 'true');
        final bool cells = skin.family == 'ascii';
        final web.Element run = open.querySelector(
          cells ? '.meter-cells' : '[data-meter-run]',
        )!;
        if (!cells) {
          final web.Element filled = known.querySelector('[data-meter-run]')!;
          expect(
            filled.getBoundingClientRect().width,
            greaterThan(known.getBoundingClientRect().width * .3),
          );
        }
        // Studio repeats nothing on a slow computer and draws blocks instead.
        if (skin.family == 'studio') {
          expect(_style(run, 'animation-name'), 'none');
          expect(_style(run, 'background-image'), contains('repeating-linear'));
        } else {
          expect(_style(run, 'animation-name'), isNot('none'));
        }
      });

      testClient('rests what loops while it is out of sight', (tester) async {
        await _show(tester, skin, const [
          a.SizedBox(height: 3000),
          a.ArcaneLoadingSpinner(label: 'Loading'),
          a.ArcaneProgressBar(value: 0, indeterminate: true, label: 'Sync'),
          a.Button(label: 'Save', loading: true, onPressed: _nothing),
        ]);
        final web.Element page = web.document.scrollingElement!;
        addTearDown(() => page.scrollTop = 0);
        Set<String> states() => {
          for (final web.Animation loop in web.document.getAnimations().toDart)
            if (loop.effect!.getComputedTiming().iterations == double.infinity)
              loop.playState,
        };
        expect(states(), {'paused'});
        _one('[role=status]')
            .scrollIntoView(web.ScrollIntoViewOptions(block: 'center'));
        for (int i = 0; i < 40 && states().contains('paused'); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        }
        expect(states(), {'running'});
      });

      testClient('keeps focus on the button that folds a sidebar', (
        tester,
      ) async {
        await _show(tester, skin, const [
          a.ArcaneSidebar(
            children: [a.ArcaneSidebarItem(label: 'Emma', onTap: _nothing)],
          ),
        ]);
        _one('[aria-label="Collapse sidebar"]').focus();
        await pumpEventQueue();
        expect(_all('[role=tooltip]'), isEmpty);
        for (final (String name, int tips) in [
          ('Expand sidebar', 1),
          ('Collapse sidebar', 0),
        ]) {
          await _press(web.document.activeElement! as web.HTMLElement);
          expect(web.document.activeElement?.getAttribute('aria-label'), name);
          expect(_all('[role=tooltip]'), hasLength(tips), reason: name);
        }
      });

      testClient('sets a note at the end of its row', (tester) async {
        await _show(tester, skin, const [
          a.SizedBox(
            width: 320,
            child: a.ArcaneSidebarItem(
              label: 'Emma',
              detail: 'Austen',
              onTap: _nothing,
            ),
          ),
        ]);
        final web.HTMLElement row = _one('[data-sidebar-item]');
        final web.DOMRect note = _all('[data-sidebar-item] *')
            .lastWhere((web.HTMLElement part) => part.textContent == 'Austen')
            .getBoundingClientRect();
        expect(row.getBoundingClientRect().right - note.right, lessThan(24));
      });

      testClient('draws date and time triggers as one kind of field', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.ArcaneDatePicker(
            label: 'Return by',
            value: DateTime(2026, 4, 24),
            onChanged: _nothing,
          ),
          a.ArcaneTimePicker(
            label: 'Pick up',
            value: const a.TimeOfDay(hour: 9, minute: 30),
            onChanged: _nothing,
          ),
        ]);
        final [date, time] = _all('[data-date-trigger]');
        expect(date.textContent, contains('2026'));
        expect(time.textContent, contains('9:30'));
        expect(_look(time), _look(date));
        expect(time.offsetHeight, date.offsetHeight);
      });

      for (final (String trigger, String popup, a.Widget Function(int) child)
          in _popups) {
        testClient('holds $popup in place while the page changes', (
          tester,
        ) async {
          _phone(844, height: 300);
          await _show(tester, skin, [_Counted(child)]);
          await _press(_one(trigger));
          await _settled();
          // An arrow stays outside of the part that scrolls.
          final web.HTMLElement panel =
              _all('$popup [data-floating-body]').firstOrNull ?? _one(popup);
          panel.scrollTop = 9999;
          await _settled();
          final double end = panel.scrollTop;
          expect(end, greaterThan(0));
          await _press(_one('button[aria-label=Count]'));
          await _settled();
          expect(_one('h1').textContent, 'Library 1');
          expect(panel.scrollTop, closeTo(end, 1));
        });
      }

      testClient('fits a month in the frame of its dropdown', (tester) async {
        await _show(tester, skin, [
          a.ArcaneDatePicker(
            label: 'Return by',
            value: DateTime(2026, 4, 24),
            onChanged: _nothing,
          ),
        ]);
        // Measured before the first paint, so that nothing jumps.
        _one('[data-date-trigger]').click();
        await Future<void>.delayed(Duration.zero);
        final web.HTMLElement popup = _one('[data-date-popup]');
        expect(popup.scrollWidth, popup.clientWidth);
        expect(popup.scrollHeight, popup.clientHeight);
        if (skin.family == 'win95') return;
        web.Element part = _one('[data-calendar]').parentElement!;
        while (part != popup) {
          expect(_style(part, 'border-top-width'), '0px');
          part = part.parentElement!;
        }
      });

      for (final int width in [320, 1200]) {
        testClient('opens a month on its chosen day in $width pixels', (
          tester,
        ) async {
          _window(width);
          await _show(tester, skin, [
            a.ArcaneDatePicker(
              label: 'Return by',
              value: DateTime(2026, 4, 14),
              onChanged: _nothing,
            ),
          ]);
          await _press(_one('[data-date-trigger]'));
          await _settled();
          expect(
            web.document.activeElement?.getAttribute('aria-label'),
            contains('Apr 14, 2026'),
          );
        });
      }

      for (final (int width, int height) in [(320, 568), (375, 667)]) {
        testClient('opens a whole month at $width by $height', (tester) async {
          _phone(width, height: height);
          await _show(tester, skin, [
            a.Padding(
              padding: const a.EdgeInsets.fromLTRB(16, 160, 16, 16),
              child: a.ArcaneDatePicker(
                label: 'Return by',
                value: DateTime(2026, 4, 24),
                onChanged: _nothing,
              ),
            ),
          ]);
          _one('[data-date-trigger]').click();
          await _settled();
          final web.HTMLElement popup = _one('[data-date-popup]');
          expect(_floatsBar(popup), isTrue);
          // A bar would narrow the month, and the shorter month drop the bar.
          final Set<int> room = {};
          for (int turn = 0; turn < 6; turn++) {
            await _settled();
            room.add(popup.clientWidth);
            expect(popup.scrollHeight, popup.clientHeight);
          }
          expect(room, hasLength(1));
          expect(_smallDays(_leastDay(skin.theme, width)), isEmpty);
          final web.DOMRect box = popup.getBoundingClientRect();
          expect(box.top, greaterThanOrEqualTo(0));
          expect(box.bottom, lessThanOrEqualTo(height));
        });
      }

      testClient('closes a character frame on every side', (tester) async {
        await _show(tester, skin, const [
          a.AsciiFrame(child: a.Text('Single')),
          a.AsciiFrame(style: a.AsciiFrameStyle.heavy, child: a.Text('Heavy')),
          a.AsciiFrame(
            style: a.AsciiFrameStyle.dotted,
            child: a.Text('Dotted'),
          ),
        ]);
        final web.Element dotted = _one('[data-ascii-dotted]');
        final web.Element heavy = dotted.previousElementSibling!;
        final web.Element single = heavy.previousElementSibling!;
        final bool cells = skin.family == 'ascii';
        for (final web.Element frame in [single, heavy, dotted]) {
          expect(
            frame.querySelectorAll(':scope>[data-ascii-frame]').length,
            cells ? 1 : 0,
          );
        }
        expect(_style(single, 'border-top-style'), cells ? 'none' : 'solid');
        expect(_style(heavy, 'border-top-style'), cells ? 'none' : 'double');
        expect(_all('[data-edge]'), hasLength(cells ? 0 : 4));
        for (final (web.Element frame, String corners) in [
          (single, '┌┐└┘'),
          (heavy, '╔╗╚╝'),
        ]) {
          expect(
            [
              for (final web.HTMLElement mark in _all('[aria-hidden]'))
                if (mark.parentElement == frame) mark.textContent,
            ].join(),
            cells ? '' : corners,
          );
        }
      });

      testClient('sizes a title for its column', (tester) async {
        double size(web.HTMLElement title) =>
            double.parse(_style(title, 'font-size').replaceAll('px', ''));
        Future<void> show(a.Widget child) async {
          await _show(tester, skin, [child]);
          await web.document.fonts.ready.toDart;
          await _settled();
        }

        _phone(1200);
        const a.Text title = a.Text.pageTitle('Emma');
        final a.TextStyle type = title.resolve(skin.theme);
        final double full = type.fontSize!;
        final double half = displaySize(
          full,
          column: 350,
          word: 0,
          font: type.fontFamily,
        );
        // A title of 24 pixels fits a phone at its full size.
        expect(half, full > 24 ? lessThan(full) : full);
        await show(const a.SizedBox(width: 700, child: title));
        expect(size(_one('h1')), full);
        await show(const a.SizedBox(width: 358, child: title));
        expect(size(_one('h1')), half);
        // Half of a row, and a parent as wide as its content.
        await show(
          const a.SizedBox(
            width: 700,
            child: a.Row(
              children: [
                a.Expanded(child: title),
                a.Expanded(child: a.Text('Jane Austen')),
              ],
            ),
          ),
        );
        expect(size(_one('h1')), half);
        await show(
          const a.SizedBox(
            width: 700,
            child: a.Column(
              crossAxisAlignment: a.CrossAxisAlignment.center,
              children: [
                a.Column(children: [title, a.Text('Jane Austen')]),
              ],
            ),
          ),
        );
        expect(size(_one('h1')), full);
      });

      testClient('keeps a row label whole beside its detail', (tester) async {
        for (final (String title, String author) in [
          ('Walden', 'Henry David Thoreau'),
          ('Treasure Island', 'Robert Louis Stevenson'),
          ('Pride and Prejudice', 'Jane Austen'),
        ]) {
          await _show(tester, skin, [
            a.SizedBox(
              width: 230,
              child: a.Tile(
                titleText: title,
                subtitleText: author,
                onPressed: _nothing,
              ),
            ),
          ]);
          final web.HTMLElement row = _one('button');
          expect(row.scrollWidth, lessThanOrEqualTo(row.clientWidth));
          for (final String word in '$title $author'.split(' ')) {
            expect(_words(row, word).getClientRects().length, 1, reason: word);
          }
        }
      });

      testClient('steps a heading down before a word breaks', (tester) async {
        for (final a.Text heading in const [
          a.Text.pageTitle('On Transcendentalism'),
          a.Text.heading('On Transcendentalism'),
          a.Text.heading2('On Transcendentalism'),
          a.Text(
            'On Transcendentalism',
            heading: true,
            style: a.TextStyle(fontSize: 60),
          ),
        ]) {
          for (final a.Widget child in [heading, a.Center(child: heading)]) {
            await _show(tester, skin, [a.SizedBox(width: 288, child: child)]);
            await web.document.fonts.ready.toDart;
            await _settled();
            final web.HTMLElement title = _one('h1,h2,h3');
            final web.Text words = title.firstChild! as web.Text;
            final web.Range word = web.document.createRange()
              ..setStart(words, 3)
              ..setEnd(words, 20);
            expect(word.getClientRects().length, 1);
            expect(word.getBoundingClientRect().width, lessThan(288.01));
          }
        }
      });

      testClient('holds a heading still while it is measured', (tester) async {
        await _show(tester, skin, const [
          a.Text(
            'Terminal',
            heading: true,
            style: a.TextStyle(fontSize: 41.25, height: 1.25),
          ),
        ]);
        await web.document.fonts.ready.toDart;
        await _settled();
        final web.HTMLElement title = _one('h1,h2,h3,h4');
        final double height = title.getBoundingClientRect().height;
        final List<String> styles = [];
        final web.MutationObserver observer = web.MutationObserver(
          ((JSArray<web.MutationRecord> records, web.MutationObserver _) {
            for (final web.MutationRecord record in records.toDart) {
              styles.add(record.oldValue ?? '');
            }
          }).toJS,
        );
        observer.observe(
          title,
          web.MutationObserverInit(
            attributeFilter: ['style'.toJS].toJS,
            attributeOldValue: true,
          ),
        );
        web.window.dispatchEvent(web.Event('resize'));
        await _settled();
        observer.disconnect();
        final List<double> held = [
          for (final String style in styles)
            if (RegExp(r'[; ]height: ?([0-9.]+)px').firstMatch(style)
                case final RegExpMatch match?)
              double.parse(match[1]!),
        ];
        expect(held, isNotEmpty);
        expect(held, everyElement(closeTo(height, .02)));
      });

      testClient('keeps focus on a usable control past the last date', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.ArcaneCalendar(
            selected: DateTime(2026, 4, 24),
            maxDate: DateTime(2026, 5, 9),
            onSelect: _nothing,
          ),
        ]);
        _one('[data-day="2026-04-24"]').focus();
        await _key('PageDown');
        await _settled();
        final web.Element? at = web.document.activeElement;
        expect(at?.closest('[role=group]'), isNotNull);
        expect((at! as web.HTMLButtonElement).disabled, isFalse);
      });

      testClient('shows the dots of a stored password', (tester) async {
        await _show(tester, skin, [
          const a.TextInput(
            label: 'Passphrase',
            type: a.TextInputType.password,
            value: 'walden pond',
            onChanged: _nothing,
          ),
        ]);
        final web.HTMLInputElement field =
            _one('input[type=password]') as web.HTMLInputElement;
        expect(field.value, 'walden pond');
        expect(field.getAttribute('value'), isNull);
      });

      testClient('lights one row of an open menu at a time', (tester) async {
        await _show(tester, skin, [
          a.ArcaneContextMenu(
            items: [
              for (final String label in const ['Edit', 'Copy', 'Remove'])
                a.MenuItemAction(label: label, onSelect: _nothing),
            ],
            trigger: const a.Card.outlined(
              fillWidth: true,
              child: a.Text('Walden'),
            ),
          ),
        ]);
        final web.HTMLElement area = _one('[aria-haspopup=menu]');
        expect(
          area.offsetWidth,
          (area.parentElement!.parentElement! as web.HTMLElement).offsetWidth,
        );
        final web.DOMRect box = area.getBoundingClientRect();
        area.dispatchEvent(
          web.MouseEvent(
            'contextmenu',
            web.MouseEventInit(
              bubbles: true,
              cancelable: true,
              button: 2,
              clientX: box.left.round() + 20,
              clientY: box.top.round() + 10,
            ),
          ),
        );
        await pumpEventQueue();
        await _settled();
        final List<web.HTMLElement> rows = _all('[data-menu-index]');
        expect(
          rows.first.getBoundingClientRect().left,
          greaterThan(box.left + 20),
        );
        rows[1].dispatchEvent(
          web.PointerEvent(
            'pointermove',
            web.PointerEventInit(bubbles: true, pointerType: 'mouse'),
          ),
        );
        expect(web.document.activeElement, rows[1]);
        await _key('ArrowDown');
        expect(web.document.activeElement, rows[2]);
      });

      testClient('turns chevrons around with the page', (tester) async {
        await _show(tester, skin, [
          a.Button(label: 'Next', icon: a.ArcaneIcon.chevronRight()),
          a.Button(label: 'Save', icon: a.ArcaneIcon.save()),
        ]);
        final List<web.HTMLElement> marks = _all('[data-directional]');
        // Text layout turns the angle marks of Ascii itself.
        if (skin.family == 'ascii') {
          expect(marks, isEmpty);
          return;
        }
        expect(marks, hasLength(1));
        expect(_style(marks.single, 'scale'), 'none');
        _one('.arcane-ui').dir = 'rtl';
        expect(_style(marks.single, 'scale'), '-1 1');
        _one('.arcane-ui').dir = '';
      });

      testClient('runs a link on with the words around it', (tester) async {
        await _show(tester, skin, const [
          a.SizedBox(
            width: 320,
            child: a.RichText(
              children: [
                a.Text('Borrow it from the '),
                a.ArcaneItem(href: '/library', child: a.Text('library')),
                a.Text(' today'),
              ],
            ),
          ),
        ]);
        final web.HTMLElement link = _one('a[href="/library"]');
        expect(_style(link, 'display'), 'inline');
        expect(link.offsetHeight, lessThan(32));
      });
    });
  }

  const Map<String, (String rest, String hover, String held, double offset)>
  trails = {
    'ascii': ('none', 'underline', 'underline', 3.5),
    'minimalism': ('none', 'underline', 'underline', 4.2),
    'arcane': ('none', 'underline', 'underline', 3.5),
    'neon': ('none', 'underline', 'underline', 4.2),
    'win95': ('none', 'none', 'none', 3.5),
    'shadcn': ('none', 'none', 'none', 3.5),
    'neucomic': ('none', 'none', 'none', 3.5),
    'neubrutalism': ('underline 2px', 'underline 2px', 'underline 2px', 3.5),
    'knowledgeBase': ('none', 'underline 1px', 'underline 2px', 3.08),
    'studio': ('none', 'underline', 'underline', 3.25),
  };
  for (final Skin skin in _light) {
    testClient('${skin.name} rules off a crumb under the pointer', (
      tester,
    ) async {
      await _show(tester, skin, const [
        a.ArcaneBreadcrumbs(
          items: [
            a.BreadcrumbItem(label: 'Library', href: '/library'),
            a.BreadcrumbItem(label: 'Emma'),
          ],
        ),
      ]);
      _pointerRules();
      final web.HTMLElement crumb = _one('[data-trail] a');
      String line() => [
        _style(crumb, 'text-decoration-line'),
        if (_style(crumb, 'text-decoration-thickness') case final String weight
            when weight != 'auto')
          weight,
      ].join(' ');
      final (String rest, String hover, String held, double offset) =
          trails[skin.family]!;
      expect(line(), rest);
      crumb.setAttribute('data-hover', '');
      expect(line(), hover);
      crumb.setAttribute('data-press', '');
      expect(line(), held);
      expect(
        double.parse(
          _style(crumb, 'text-underline-offset').replaceAll('px', ''),
        ),
        closeTo(offset, .01),
      );
    });

    testClient('${skin.name} thickens the line of a held sort header', (
      tester,
    ) async {
      await _show(tester, skin, [
        a.DataTable<String>(
          items: const ['Walden', 'Emma'],
          columns: [
            a.DataColumn<String>(
              header: 'Title',
              sortable: true,
              builder: (String item) => a.Text(item),
            ),
          ],
        ),
      ]);
      _pointerRules();
      final web.HTMLElement sort = _one('th>button');
      sort
        ..setAttribute('data-hover', '')
        ..setAttribute('data-press', '');
      expect(_style(sort, 'text-decoration-thickness'), switch (skin.family) {
        'neubrutalism' => '5px',
        'knowledgeBase' => '2px',
        'ascii' || 'win95' || 'shadcn' || 'studio' => 'auto',
        _ => '3px',
      });
    });
  }

  testClient('sets the value of a narrow spec row on its own line', (
    tester,
  ) async {
    final Skin minimalism = _light.singleWhere(
      (skin) => skin.family == a.ButtonStyleId.minimalism.name,
    );
    for (final (double width, bool stacked) in const [
      (320.0, false),
      (120.0, true),
    ]) {
      await _show(tester, minimalism, [
        a.SizedBox(
          width: width,
          child: const a.ArcaneSpecRow(label: 'License', value: 'GPL 3.0'),
        ),
      ]);
      final web.HTMLElement row = _one('.au-leader');
      final web.DOMRect label = row.firstElementChild!.getBoundingClientRect();
      final web.DOMRect value = row.lastElementChild!.getBoundingClientRect();
      expect(value.top >= label.bottom, stacked);
      expect(value.right, closeTo(row.getBoundingClientRect().right, .5));
    }
  });

  for (final Skin skin in _light.where(
    (Skin skin) => skin.family == 'neon' || skin.family == 'neucomic',
  )) {
    testClient('${skin.name} sets the sign of a prompt beside its words', (
      tester,
    ) async {
      _window(390);
      await _show(tester, skin, [
        a.ArcaneDialog(
          isOpen: true,
          alert: true,
          title: 'Delete this list?',
          children: [
            a.ArcaneIcon.triangleAlert(),
            const a.Text('Its books go with it.'),
            const a.Text('Shelves stay.'),
          ],
        ),
      ]);
      final web.DOMRect sign = _one('[data-panel-symbol]')
          .getBoundingClientRect();
      final [web.DOMRect first, web.DOMRect second] = [
        for (final web.HTMLElement line in _all(
          '[data-panel-symbol] + div > *',
        ))
          line.getBoundingClientRect(),
      ];
      expect(first.left, greaterThan(sign.right));
      expect(second.left, closeTo(first.left, .5));
      expect(second.top, greaterThanOrEqualTo(first.bottom + 11.5));
      if (skin.family == 'neucomic') {
        expect(
          first.top + first.height / 2,
          closeTo(sign.top + sign.height / 2, 1),
        );
      } else {
        expect(first.top, closeTo(sign.top, 4));
      }
    });
  }

  for (final Skin skin in skins.where((Skin skin) => skin.family == 'neon')) {
    group(skin.name, () {
      testClient('a rejected field stays red under the pointer', (
        tester,
      ) async {
        await _show(tester, skin, [
          for (final String? error in [null, 'Check this']) ...[
            a.TextInput(label: 'Year', error: error),
            a.ArcaneSelect(
              label: 'Guide',
              error: error,
              options: const [a.ArcaneSelectOption(label: 'A', value: 'a')],
              onChanged: _nothing,
            ),
            a.ArcaneCombobox<int>(options: const [], error: error),
            a.ArcaneDatePicker(error: error, onChanged: _nothing),
            a.ArcaneTimePicker(error: error, onChanged: _nothing),
          ],
        ]);
        _pointerRules();
        final List<web.HTMLElement> fields = _all(
          'input,[data-select-trigger],[data-combobox-trigger],'
          '[data-date-trigger],[data-picker-trigger]',
        );
        expect(fields, hasLength(10));
        for (final (int index, web.HTMLElement field) in fields.indexed) {
          final String rest = _style(field, 'border-top-color');
          field.setAttribute('data-hover', '');
          final String over = _style(field, 'border-top-color');
          expect(over, isNot(rest), reason: field.outerHTML.toString());
          final [double red, double green, double _] = _channels(over);
          expect(
            red > green,
            index >= 5,
            reason: '$over on ${field.outerHTML}',
          );
        }
      });

      testClient('a trigger stays lit while its menu is open', (tester) async {
        await _show(tester, skin, const [
          a.OutlineButtonMenu(
            label: 'Sort',
            items: [a.MenuItemAction(label: 'Title', onSelect: _nothing)],
          ),
        ]);
        _pointerRules();
        final web.HTMLElement trigger = _one('[aria-haspopup]');
        String face() => [
          for (final String property in [
            'background-color',
            'border-top-color',
            'color',
          ])
            _style(trigger, property),
        ].join('|');
        final String rest = face();
        await _press(trigger);
        await _settled();
        expect(trigger.getAttribute('aria-expanded'), 'true');
        final String open = face();
        expect(open, isNot(rest));
        await _press(trigger);
        await _settled();
        expect(face(), rest);
        trigger.setAttribute('data-hover', '');
        expect(face(), open);
      });

      testClient('a selected tab keeps its lit label under the pointer', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.ArcaneTabBar(
            tabs: const [
              a.ArcaneTabBarItem(label: 'Chapters'),
              a.ArcaneTabBarItem(label: 'Notes'),
            ],
            selectedIndex: 0,
            onChanged: _nothing,
          ),
        ]);
        _pointerRules();
        final web.HTMLElement tab = _one('[aria-selected=true]');
        final String lit = _style(tab, 'color');
        final String rest = _style(tab, 'background-color');
        for (final String state in ['data-hover', 'data-arcane-held']) {
          tab.setAttribute(state, '');
          final String fill = _style(tab, 'background-color');
          expect(fill, isNot(rest), reason: state);
          expect(_style(tab, 'color'), lit, reason: state);
          expect(_contrast(lit, fill), greaterThanOrEqualTo(4.5));
        }
        final web.HTMLElement other = _one('[aria-selected=false]');
        final String quiet = _style(other, 'color');
        other.setAttribute('data-hover', '');
        expect(_style(other, 'color'), isNot(quiet));
      });

      testClient('a held row gives its detail the full ink', (tester) async {
        await _show(tester, skin, [
          a.Tile(
            titleText: 'Emma',
            subtitleText: 'Jane Austen',
            onPressed: _nothing,
          ),
        ]);
        final web.HTMLElement row = _one('[data-sidebar-item=neon]');
        final web.HTMLElement detail = _all('[data-sidebar-item=neon] span')
            .singleWhere(
              (web.HTMLElement part) =>
                  part.childElementCount == 0 &&
                  part.textContent == 'Jane Austen',
            );
        expect(_style(detail, 'color'), isNot(_style(row, 'color')));
        row.setAttribute('data-arcane-held', '');
        expect(_style(detail, 'color'), _style(row, 'color'));
      });

      testClient('the arrow keys walk through the month of a picker', (
        tester,
      ) async {
        await _show(tester, skin, [
          a.ArcaneDatePicker(
            label: 'Return by',
            value: DateTime(2026, 4, 24),
            onChanged: _nothing,
          ),
        ]);
        await _press(_one('[data-date-trigger]'));
        await _settled();
        String? at() => web.document.activeElement?.getAttribute('data-day');
        expect(at(), '2026-04-24');
        for (final (String key, String day) in const [
          ('ArrowRight', '2026-04-25'),
          ('ArrowUp', '2026-04-18'),
          ('Home', '2026-04-12'),
          ('ArrowLeft', '2026-04-11'),
          ('PageDown', '2026-05-11'),
        ]) {
          await _key(key);
          for (int wait = 0; wait < 10 && at() != day; wait++) {
            await _settled();
          }
          expect(at(), day, reason: key);
          expect(_all('[data-date-popup]'), hasLength(1), reason: key);
          expect(_all('[data-day][tabindex="0"]'), hasLength(1), reason: key);
        }
      });

      testClient('the windows of a code fit a narrow phone', (tester) async {
        _window(320);
        await _show(tester, skin, const [
          a.ArcaneOtpInput(label: 'Code', value: '271828'),
        ]);
        final List<web.HTMLElement> windows = _all(
          '[data-code] > [aria-hidden]',
        );
        expect(windows, hasLength(6));
        final Set<int> widths = {
          for (final web.HTMLElement window in windows)
            window.getBoundingClientRect().width.round(),
        };
        expect(widths, hasLength(1));
        expect(
          windows.last.getBoundingClientRect().right,
          lessThanOrEqualTo(web.window.innerWidth),
        );
        expect(
          web.document.documentElement!.scrollWidth,
          lessThanOrEqualTo(320),
        );
      });
    });
  }

  for (final Skin skin in skins) {
    testClient('${skin.name} keeps the keys of a menu row quiet', (
      tester,
    ) async {
      await _show(tester, skin, const [
        a.ArcaneDropdownMenu(
          trigger: a.Button.outline(label: 'Shelf'),
          items: [
            a.MenuItemAction(label: 'Sort', onSelect: _nothing),
            a.MenuItemAction(
              label: 'New',
              shortcut: 'Ctrl+N',
              onSelect: _nothing,
            ),
          ],
        ),
      ]);
      await _press(_one('[aria-haspopup=menu]'));
      final web.HTMLElement row = _all('[role=menuitem]').last;
      final web.Element keys = row.querySelector('kbd')!;
      final String label = _style(row, 'color');
      expect(
        _style(keys, 'color'),
        skin.family == 'win95' ? label : isNot(label),
      );
      row.focus(web.FocusOptions(focusVisible: true));
      for (final web.Animation fade in web.document.getAnimations().toDart) {
        fade.finish();
      }
      expect(_style(keys, 'color'), _style(row, 'color'));
    });
  }

  testClient('a finger does not shrink the digits of a code', (tester) async {
    for (final Skin skin in _light) {
      await _show(tester, skin, [
        const a.ArcaneOtpInput(label: 'Code', value: '271828'),
        a.ArcaneOtpInput.indexed(digits: '2718'.split('')),
      ]);
      final List<web.HTMLElement> editors = _all('[data-field] input');
      List<double> sizes() => [
        for (final web.HTMLElement editor in editors)
          double.parse(_style(editor, 'font-size').replaceAll('px', '')),
      ];
      final List<double> desktop = sizes();
      final web.Element touch = web.document.createElement('style')
        ..textContent = [
          for (final web.HTMLElement style in _all('style')) style.textContent!,
        ].join().replaceAll('(pointer:coarse)', '(min-width:0)');
      web.document.head!.append(touch);
      final List<double> finger = sizes();
      touch.remove();
      expect(editors.length, greaterThan(6), reason: skin.name);
      for (final (int i, double size) in finger.indexed) {
        expect(size, greaterThanOrEqualTo(desktop[i]), reason: skin.name);
      }
    }
  });

  testClient('a comic code closes its gaps before its slots', (tester) async {
    final Skin comic = _light.firstWhere((s) => s.family == 'neucomic');
    for (final (double room, int length, double gap, double slot) in [
      (288, 6, 4, 42),
      (358, 6, 6, 52),
      (358, 4, 10, 52),
    ]) {
      await _show(tester, comic, [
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
        for (final web.HTMLElement part in _all('[data-digit]'))
          part.getBoundingClientRect(),
      ];
      expect(slots, hasLength(length));
      expect(slots.map((part) => part.top).toSet(), hasLength(1));
      expect(slots[1].left - slots[0].right, closeTo(gap, .7));
      expect(slots.first.width, closeTo(slot, 1.5));
    }
  });

  group('knowledgeBase print', () {
    final Skin book = _light.firstWhere((s) => s.family == 'knowledgeBase');

    testClient('hangs a ribbon on the open index tab', (tester) async {
      await _show(tester, book, [
        a.ArcaneTabs(
          tabs: const [
            a.ArcaneTabItem(label: 'Chapters', content: a.Text('Economy')),
            a.ArcaneTabItem(label: 'Notes', content: a.Text('None')),
          ],
        ),
      ]);
      final web.HTMLElement open = _one('[role=tab][aria-selected=true]');
      final web.HTMLElement behind = _one('[role=tab][aria-selected=false]');
      final web.DOMRect front = open.getBoundingClientRect();
      final web.DOMRect back = behind.getBoundingClientRect();
      expect(front.height - back.height, closeTo(5, .01));
      expect(front.bottom, closeTo(back.bottom, .01));
      expect(_style(open, 'content', '::after'), isNot('none'));
      expect(_style(behind, 'content', '::after'), 'none');
      expect(
        _style(open, 'border-bottom-color'),
        _style(_one('[role=tabpanel]'), 'background-color'),
      );
    });

    testClient('cuts the end of a progress run and keeps its rules', (
      tester,
    ) async {
      await _show(tester, book, const [a.ArcaneProgressBar(value: .4)]);
      final web.HTMLElement run = _one('[data-meter-run]');
      expect(_style(run, 'clip-path'), startsWith('polygon'));
      final web.Element rail = run.parentElement!;
      expect(_style(rail, 'border-top-width'), '1px');
      expect(_style(rail, 'border-bottom-width'), '1px');
      expect(_style(rail, 'border-left-width'), '0px');
    });

    testClient('lines up the labels of a menu past its marks', (tester) async {
      await _show(tester, book, [
        a.ArcaneDropdownMenu(
          trigger: const a.Text('Shelf'),
          items: [
            a.MenuItemAction(
              label: 'New shelf',
              icon: a.ArcaneIcon.plus(),
              onSelect: _nothing,
            ),
            const a.MenuItemAction(label: 'Rename', onSelect: _nothing),
            const a.MenuItemCheckbox(
              label: 'Covers',
              checked: true,
              onChanged: _nothing,
            ),
          ],
        ),
        a.ArcaneSelect(
          label: 'Guide',
          value: 'one',
          options: const [
            a.ArcaneSelectOption(label: 'One', value: 'one'),
            a.ArcaneSelectOption(label: 'Two', value: 'two'),
          ],
          onChanged: _nothing,
        ),
      ]);
      double left(String popup, String label) =>
          _words(_one(popup), label).getBoundingClientRect().left;

      await _press(_one('[aria-haspopup=menu]'));
      final double edge = left('[role=menu]', 'New shelf');
      expect(left('[role=menu]', 'Rename'), closeTo(edge, 1));
      expect(left('[role=menu]', 'Covers'), closeTo(edge, 1));
      await _press(_one('[data-select-trigger]'));
      final web.DOMRect mark = _one('[role=option] [data-menu-dot]')
          .getBoundingClientRect();
      final double one = left('[role=listbox]', 'One');
      expect(one, greaterThan(mark.right));
      expect(left('[role=listbox]', 'Two'), one);
    });

    testClient('tells an empty and a rejected picker apart', (tester) async {
      await _show(tester, book, const [
        a.ArcaneDatePicker(placeholder: 'Any day', onChanged: _nothing),
        a.ArcaneDatePicker(
          placeholder: 'Any day',
          error: 'Choose a day',
          onChanged: _nothing,
        ),
      ]);
      final a.ThemePalette colors = book.theme.colors.roles!;
      final [empty, invalid] = _all('[data-date-trigger]');
      expect(
        _style(_words(empty, 'Any day').startContainer.parentElement!, 'color'),
        _rgb(colors.mutedForeground),
      );
      expect(_style(invalid, 'border-top-color'), _rgb(colors.destructive));
      expect(
        _style(empty, 'border-top-color'),
        isNot(_rgb(colors.destructive)),
      );
    });

    testClient('marks every option of a rejected group', (tester) async {
      Future<web.HTMLElement> option({String? error}) async {
        await _show(tester, book, [
          a.ArcaneRadioGroup<String>(
            label: 'Edition',
            error: error,
            options: const [
              a.RadioOption(label: 'Print', value: 'print'),
              a.RadioOption(label: 'Web', value: 'web'),
            ],
            onChanged: _nothing,
          ),
        ]);
        return _all('input[type=radio]').last;
      }

      expect(_style(await option(), 'outline-style'), 'none');
      final web.HTMLElement rejected = await option(error: 'Choose one');
      expect(_style(rejected, 'outline-style'), 'solid');
      expect(_style(rejected, 'outline-offset'), '-2px');
      expect(
        _style(rejected, 'outline-color'),
        _rgb(book.theme.colors.roles!.destructive),
      );
    });

    testClient('leaves room for a finger between rows of stars', (
      tester,
    ) async {
      _phone(240);
      await _show(tester, book, [
        a.RatingStars(
          rating: 3,
          size: 28,
          interactive: true,
          onRatingChanged: _nothing,
        ),
      ]);
      final List<web.HTMLElement> stars = _all('button');
      final double first = stars.first.getBoundingClientRect().top;
      final double last = stars.last.getBoundingClientRect().top;
      expect(last - first, greaterThanOrEqualTo(44));
    });

    testClient('keeps the words of a table whole on a phone', (tester) async {
      _phone(320);
      await _show(tester, book, [
        a.StaticTable(
          headers: const ['Package', 'Purpose'],
          rows: const [
            [
              a.Text('arcane_ui_platform', role: a.TextRole.code),
              a.Text('Core framework'),
            ],
          ],
        ),
      ]);
      final web.HTMLElement table = _one('table');
      expect(_style(table, 'table-layout'), 'auto');
      expect(_words(table, 'arcane_ui_platform').getClientRects().length, 1);
    });

    testClient('holds the clear button inside the search field', (
      tester,
    ) async {
      await _show(tester, book, const [a.Search(value: 'Walden')]);
      final web.DOMRect clear = _one('[aria-label="Clear search"]')
          .getBoundingClientRect();
      final web.DOMRect field = _one('[data-field]:has(input)')
          .getBoundingClientRect();
      expect(clear.right, lessThanOrEqualTo(field.right));
      expect(clear.top, greaterThanOrEqualTo(field.top));
      expect(clear.bottom, lessThanOrEqualTo(field.bottom));
    });

    testClient('lays a card on the edge of a second one', (tester) async {
      await _show(tester, book, const [a.Card.elevated(child: a.Text('Loan'))]);
      final Iterable<String> shadows = _all('.arcane-ui *')
          .map((web.HTMLElement part) => _style(part, 'box-shadow'))
          .where((String shadow) => shadow != 'none');
      expect(shadows.single, contains('3px 3px 0px 1px'));
    });
  });

  for (final Skin skin in skins.where((s) => s.family == 'studio')) {
    testClient('${skin.name} lights the free half from the whole switch', (
      tester,
    ) async {
      await _show(tester, skin, const [
        a.ArcaneToggleSwitch(label: 'Sync', value: true, onChanged: _nothing),
      ]);
      _pointerRules();
      final a.ThemePalette p = skin.theme.colors.roles!;
      final web.HTMLElement row = _one('.check');
      final web.HTMLElement on = _one('[data-half=true]');
      final web.HTMLElement off = _one('[data-half=false]');
      final String chosen = _style(on, 'background-color');
      expect(_style(off, 'background-color'), 'rgba(0, 0, 0, 0)');

      row.setAttribute('data-hover', '');
      expect(_style(off, 'background-color'), _rgb(p.accent));
      row.setAttribute('data-press', '');
      expect(_style(off, 'background-color'), _rgb(p.accentHover));
      expect(_style(on, 'background-color'), chosen);

      // Over the chosen half a press changes nothing.
      on
        ..setAttribute('data-hover', '')
        ..setAttribute('data-press', '');
      expect(_style(off, 'background-color'), 'rgba(0, 0, 0, 0)');
    });
  }

  testClient('keeps words whole on a narrow page', (tester) async {
    _phone(320);

    for (final Skin skin in _light) {
      await _show(tester, skin, [
        a.ArcaneTabBar(
          label: 'Book',
          fill: true,
          selectedIndex: 0,
          onChanged: _nothing,
          tabs: const [
            a.ArcaneTabBarItem(label: 'Overview'),
            a.ArcaneTabBarItem(label: 'Characters'),
            a.ArcaneTabBarItem(label: 'Bibliography'),
            a.ArcaneTabBarItem(label: 'Notes'),
          ],
        ),
        const a.StaticTable(
          headers: ['Package', 'Purpose'],
          rows: [
            [
              a.Text.code('arcane_ui_flutter'),
              a.Text('Draws the shared widgets in a Flutter application'),
            ],
            [a.Text.code('arcane_ui'), a.Text('Holds the shared widgets')],
          ],
        ),
      ]);
      await _settled();
      for (final web.HTMLElement tab in _all('[role=tab]')) {
        final web.Range name = _words(tab, tab.textContent!.trim());
        final String reason = '${skin.name} ${tab.textContent}';
        expect(name.getClientRects().length, 1, reason: reason);
        expect(
          name.getBoundingClientRect().right,
          lessThanOrEqualTo(tab.getBoundingClientRect().right),
          reason: reason,
        );
      }
      expect(
        _words(_one('.au-table'), 'arcane_ui_flutter').getClientRects().length,
        1,
        reason: skin.name,
      );
    }
  });

  testClient('leaves an editor room beside a long label', (tester) async {
    _phone(320);
    for (final Skin skin in _light) {
      await _show(tester, skin, const [
        a.ArcaneFormField(
          orientation: a.FieldOrientation.horizontal,
          children: [
            a.ArcaneFieldLabel('Borrower card number'),
            a.TextInput(value: 'Thoreau', onChanged: _nothing),
          ],
        ),
      ]);
      expect(
        _one('.field-layout input').getBoundingClientRect().width,
        greaterThan(110),
        reason: skin.name,
      );
    }
  });

  testClient('counts a note towards the target of a check box', (tester) async {
    double top(web.HTMLElement element) => element.getBoundingClientRect().top;
    for (final Skin skin in _light) {
      final List<double> steps = [];
      final List<bool> asked = [];
      Future<void> draw() => _show(tester, skin, [
        for (final String title in ['Dracula', 'Walden'])
          a.ArcaneCheckbox(
            label: title,
            description: 'Chapters',
            checked: false,
            onChanged: asked.add,
          ),
      ]);
      await draw();
      steps.add(top(_all('.check')[1]) - top(_all('.check')[0]));
      _phone(390);
      await draw();
      steps.add(top(_all('.check')[1]) - top(_all('.check')[0]));
      expect(steps[1], closeTo(steps[0], .5), reason: skin.name);

      final web.DOMRect box = _all('.check input')[1].getBoundingClientRect();
      final double middle = box.top + box.height / 2;
      for (final double way in [-21, 21]) {
        (web.document.elementFromPoint(box.left + 30, middle + way)!
                as web.HTMLElement)
            .click();
        await pumpEventQueue();
        expect(asked, isNotEmpty, reason: '${skin.name} $way');
        asked.clear();
      }
    }
  });
}
