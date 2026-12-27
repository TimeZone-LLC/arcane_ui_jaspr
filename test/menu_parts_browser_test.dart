@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart' show WorkKeyNames;
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/finger.dart';
import 'support/live_page.dart';

void _nothing([Object? _]) {}

web.HTMLElement? get _held => web.document.activeElement as web.HTMLElement?;

web.Element get _menu => all('[role=menu]').first;

MenuItemRadio _theme(String name, {bool chosen = false}) => MenuItemRadio(
  label: name,
  group: 'theme',
  value: name,
  selected: chosen,
  description: 'The $name one',
  onChanged: _nothing,
);

Future<void> _open(String id) async {
  one(id).click();
  await until(() => all('[role=menu]').isNotEmpty, reason: 'It never opened');
  await frames(3);
}

void main() {
  testClient('a menu of radios should start at the checked one', (
    ClientTester tester,
  ) async {
    await Bench(
      tester,
      () => ArcaneDropdownMenu(
        trigger: const Button(id: 'theme', label: 'Theme'),
        items: <ArcaneMenuItem>[
          _theme('Light'),
          _theme('Dark', chosen: true),
          _theme('System'),
        ],
      ),
    ).show();
    await _open('theme');
    expect(_held!.getAttribute('aria-label'), 'Dark');
    expect(_held!.textContent, contains('The Dark one'));
  });

  testClient('a menu should tell why nothing in it can be chosen', (
    ClientTester tester,
  ) async {
    int chosen = 0;
    await Bench(
      tester,
      () => ArcaneDropdownMenu(
        trigger: const Button(id: 'more', label: 'More'),
        items: <ArcaneMenuItem>[
          const MenuItemAction(label: 'Rename', disabled: true),
          MenuItemAction(
            label: 'Delete',
            disabled: true,
            description: 'The server is off',
            onSelect: () => chosen++,
          ),
        ],
      ),
    ).show();
    await _open('more');
    expect(_held!.getAttribute('aria-label'), 'Delete');
    expect(_held!.getAttribute('aria-disabled'), 'true');
    _held!.click();
    await frames();
    expect(chosen, 0);
    expect(all('[role=menu]'), hasLength(1));
    await key('ArrowDown');
    expect(_held!.getAttribute('aria-label'), 'Delete');
    await key('Escape');
    expect(all('[role=menu]'), isEmpty);
    expect(_held!.id, 'more');
  });

  testClient('a menu at a point should need no trigger and no room', (
    ClientTester tester,
  ) async {
    windowSize(1000, 700);
    PointerSpot? spot;
    late final Bench bench;
    bench = Bench(
      tester,
      () => StyledBox(
        styles: const <BoxStyle>[
          BoxStyle(
            display: BoxDisplay.flex,
            direction: FlexDirection.column,
            rowGap: Length.px(20),
          ),
        ],
        children: <Widget>[
          const Button(id: 'above', label: 'Above', onPressed: _nothing),
          ArcaneDropdownMenu(
            menuLabel: 'Stage',
            at: spot,
            isOpen: spot != null,
            onOpenChange: (bool open) {
              if (!open) bench.change(() => spot = null);
            },
            items: const <ArcaneMenuItem>[
              MenuItemAction(label: 'Fit', onSelect: _nothing),
            ],
          ),
          const Button(id: 'below', label: 'Below', onPressed: _nothing),
        ],
      ),
    );
    await bench.show();
    double between() => areaOf(one('below')).top - areaOf(one('above')).bottom;
    expect(between(), 20);
    one('above').focus();
    await bench.change(
      () => spot = const PointerSpot(400, 300, at: Duration.zero),
    );
    await until(() => _held?.getAttribute('aria-label') == 'Fit');
    expect(between(), 20);
    expect(areaOf(_menu).left, closeTo(400, 1));
    expect(areaOf(_menu).top, closeTo(300, 8));
    expect(areaOf(_menu).width, lessThan(300));
    expect(_menu.getAttribute('aria-label'), 'Stage');
    await key('Escape');
    await frames(3);
    expect(all('[role=menu]'), isEmpty);
    expect(_held!.id, 'above');
  });

  for (final bool mirrored in <bool>[false, true]) {
    testClient('a menu should share the far edge of its trigger when '
        '${mirrored ? 'mirrored' : 'plain'}', (ClientTester tester) async {
      windowSize(1000, 700);
      await Bench(
        tester,
        () => const StyledBox(
          styles: <BoxStyle>[
            BoxStyle(display: BoxDisplay.flex, justify: BoxAlign.center),
          ],
          children: <Widget>[
            ArcaneDropdownMenu(
              trigger: Button(id: 'more', label: 'More'),
              alignment: DropdownAlignment.right,
              items: <ArcaneMenuItem>[
                MenuItemAction(label: 'A long entry', onSelect: _nothing),
              ],
            ),
          ],
        ),
      ).show(mirrored: mirrored);
      await _open('more');
      final web.DOMRect menu = areaOf(_menu), trigger = areaOf(one('more'));
      expect(menu.width, greaterThan(trigger.width + 20));
      if (mirrored) {
        expect(menu.left, closeTo(trigger.left, 1));
      } else {
        expect(menu.right, closeTo(trigger.right, 1));
      }
    });
  }

  testClient('the way out of a submenu should take its own words', (
    ClientTester tester,
  ) async {
    useFinger();
    windowSize(390, 700);
    await Bench(
      tester,
      () => const ArcaneDropdownMenu(
        trigger: Button(id: 'more', label: 'Mehr'),
        items: <ArcaneMenuItem>[
          MenuItemSubmenu(
            label: 'Ansicht',
            backLabel: 'Zurück',
            children: <ArcaneMenuItem>[
              MenuItemAction(label: 'Raster', onSelect: _nothing),
            ],
          ),
        ],
      ),
    ).show();
    await _open('more');
    _held!.click();
    await frames(3);
    expect(all('[data-menu-index="-1"]').single.ariaLabel, 'Zurück');
  });

  testClient('a menu should name its keys as the computer does', (
    ClientTester tester,
  ) async {
    await Bench(
      tester,
      () => WorkKeyNames(
        names: const {'Ctrl': 'Strg'},
        child: ArcaneDropdownMenu(
          trigger: const Button(id: 'more', label: 'More'),
          items: <ArcaneMenuItem>[
            const MenuItemAction(
              label: 'Copy',
              shortcut: 'Mod+D',
              onSelect: _nothing,
            ),
            const MenuItemCheckbox(
              label: 'Up',
              shortcut: 'Alt+Up',
              checked: false,
              onChanged: _nothing,
            ),
            const MenuItemAction(
              label: 'World',
              shortcut: 'Offline',
              onSelect: _nothing,
            ),
          ],
        ),
      ),
    ).show();
    List<String?> keys() => [
      for (final web.HTMLElement key in all('kbd', _menu)) key.textContent,
    ];
    final bool isApple = web.window.navigator.platform.contains('Mac');
    await _open('more');
    expect(
      keys(),
      isApple
          ? ['Cmd+D', 'Option+Up', 'Offline']
          : ['Strg+D', 'Alt+Up', 'Offline'],
    );
    await key('Escape');
    await until(() => all('[role=menu]').isEmpty, reason: 'It stays open');

    _withoutMouse();
    await _open('more');
    expect(keys(), ['Offline']);
  });
}

/// Lets the page think that nothing can rest over a control.
void _withoutMouse() {
  final JSObject window = web.window as JSObject;
  final JSFunction real = window['matchMedia']! as JSFunction;
  window['matchMedia'] = ((String query) {
    if (query == '(hover:hover)') return JSObject()..['matches'] = false.toJS;
    return real.callAsFunction(window, query.toJS)! as JSObject;
  }).toJS;
  addTearDown(() => window['matchMedia'] = real);
}
