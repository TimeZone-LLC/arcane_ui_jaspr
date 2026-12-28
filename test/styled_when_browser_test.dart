@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

/// Shows by its opacity whether a condition holds.
List<BoxStyle> _shows(BoxWhen when) => [
  const BoxStyle(opacity: .25),
  BoxStyle(on: [BoxOn(when, const BoxStyle(opacity: .75))]),
];

bool _holds(String id) =>
    web.window.getComputedStyle(one(id)).opacity == '0.75';

Future<void> _show(ClientTester tester, List<Widget> children) async {
  tester.pumpComponent(StyledApp(child: StyledBox(children: children)));
  await pumpEventQueue();
}

void main() {
  testClient('a state comes from the element or from what it is said to be', (
    tester,
  ) async {
    const Map<BoxState, (BoxSemantics, BoxSemantics)> said = {
      BoxState.disabled: (BoxSemantics(disabled: true), BoxSemantics()),
      BoxState.open: (
        BoxSemantics(expanded: true),
        BoxSemantics(expanded: false),
      ),
      BoxState.current: (
        BoxSemantics(current: BoxCurrent.location),
        BoxSemantics(),
      ),
      BoxState.selected: (
        BoxSemantics(selected: true),
        BoxSemantics(selected: false),
      ),
      BoxState.checked: (
        BoxSemantics(checked: true),
        BoxSemantics(checked: false),
      ),
      BoxState.invalid: (BoxSemantics(invalid: true), BoxSemantics()),
    };
    await _show(tester, [
      for (final MapEntry(:BoxState key, :value) in said.entries) ...[
        StyledBox(
          id: '${key.name}-on',
          styles: _shows(BoxIs(key)),
          semantics: value.$1,
        ),
        StyledBox(
          id: '${key.name}-off',
          styles: _shows(BoxIs(key)),
          semantics: value.$2,
        ),
      ],
      StyledBox(
        id: 'button',
        tag: BoxTag.button,
        disabled: true,
        styles: _shows(BoxWhen.disabled),
      ),
      StyledBox(
        id: 'details',
        tag: BoxTag.details,
        open: true,
        styles: _shows(BoxWhen.open),
      ),
    ]);
    for (final BoxState state in said.keys) {
      expect(_holds('${state.name}-on'), isTrue, reason: state.name);
      expect(_holds('${state.name}-off'), isFalse, reason: state.name);
    }
    expect(_holds('button'), isTrue);
    expect(_holds('details'), isTrue);
    one('details').removeAttribute('open');
    expect(_holds('details'), isFalse);
  });

  testClient('the focus shows on the box and on those around it', (
    tester,
  ) async {
    await _show(tester, [
      StyledBox(
        id: 'outer',
        styles: _shows(BoxWhen.focusWithin),
        children: [
          StyledBox(id: 'inner', tabIndex: 0, styles: _shows(BoxWhen.focused)),
        ],
      ),
    ]);
    expect(_holds('outer'), isFalse);
    expect(_holds('inner'), isFalse);
    one('inner').focus();
    expect(_holds('outer'), isTrue);
    expect(_holds('inner'), isTrue);
  });

  testClient('a box follows the state of a group inside or beside it', (
    tester,
  ) async {
    const BoxWhen inside = BoxWhen.inside('region', BoxState.open);
    const BoxWhen beside = BoxWhen.inside(
      'region',
      BoxState.open,
      of: 'places',
    );
    await _show(tester, [
      StyledBox(
        id: 'places',
        groups: const ['places'],
        styles: _shows(inside),
        children: [
          StyledBox(
            id: 'region',
            groups: const ['region'],
            semantics: const BoxSemantics(expanded: true),
            styles: _shows(inside),
          ),
          StyledBox(id: 'pin', styles: _shows(beside)),
        ],
      ),
      StyledBox(id: 'other', styles: _shows(beside)),
    ]);
    expect(_holds('places'), isTrue);
    expect(_holds('region'), isFalse);
    expect(_holds('pin'), isTrue);
    expect(_holds('other'), isFalse);
    one('region').setAttribute('aria-expanded', 'false');
    expect(_holds('places'), isFalse);
    expect(_holds('pin'), isFalse);
  });

  testClient('a box follows the state of a group around it', (tester) async {
    await _show(tester, [
      StyledBox(
        id: 'menu',
        groups: const ['menu', 'panel'],
        semantics: const BoxSemantics(expanded: true),
        styles: _shows(const BoxWhen.around('menu', BoxState.open)),
        children: [
          StyledBox(
            groups: const ['item'],
            children: [
              for (final String group in const ['menu', 'panel', 'item', 'pan'])
                StyledBox(
                  id: 'in-$group',
                  styles: _shows(BoxWhen.around(group, BoxState.open)),
                ),
            ],
          ),
        ],
      ),
      StyledBox(
        id: 'beside',
        styles: _shows(const BoxWhen.around('menu', BoxState.open)),
      ),
    ]);
    expect(_holds('in-menu'), isTrue);
    expect(_holds('in-panel'), isTrue);
    expect(_holds('in-item'), isFalse);
    expect(_holds('in-pan'), isFalse);
    expect(_holds('menu'), isFalse);
    expect(_holds('beside'), isFalse);
    one('menu').setAttribute('aria-expanded', 'false');
    expect(_holds('in-menu'), isFalse);
  });

  testClient('the width of the window decides, both limits included', (
    tester,
  ) async {
    windowSize(700, 400);
    await _show(tester, [
      for (final double width in const [699, 700, 701]) ...[
        StyledBox(
          id: 'least-${width.toInt()}',
          styles: _shows(BoxWhen.atLeast(width)),
        ),
        StyledBox(
          id: 'most-${width.toInt()}',
          styles: _shows(BoxWhen.atMost(width)),
        ),
      ],
    ]);
    expect(
      [
        for (final String id in const [
          'least-699',
          'least-700',
          'least-701',
          'most-699',
          'most-700',
          'most-701',
        ])
          if (_holds(id)) id,
      ],
      ['least-699', 'least-700', 'most-700', 'most-701'],
    );
    windowSize(500, 400);
    expect(_holds('least-699'), isFalse);
    expect(_holds('most-699'), isTrue);
  });

  testClient('the nearest container decides, or the one of that name', (
    tester,
  ) async {
    await _show(tester, [
      StyledBox(
        styles: const [BoxStyle(container: 'page', width: Length.px(500))],
        children: [
          StyledBox(
            styles: const [BoxStyle(container: '', width: Length.px(200))],
            children: [
              StyledBox(
                id: 'near',
                styles: _shows(const BoxWhen.boxAtLeast(Length.px(300))),
              ),
              StyledBox(
                id: 'near-most',
                styles: _shows(const BoxWhen.boxAtMost(Length.px(200))),
              ),
              StyledBox(
                id: 'named',
                styles: _shows(
                  const BoxWhen.boxAtLeast(Length.px(300), container: 'page'),
                ),
              ),
              StyledBox(
                id: 'not-named',
                styles: _shows(
                  const BoxWhen.not(
                    BoxWhen.boxAtLeast(Length.px(300), container: 'page'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ]);
    expect(_holds('near'), isFalse);
    expect(_holds('near-most'), isTrue);
    expect(_holds('named'), isTrue);
    expect(_holds('not-named'), isFalse);
  });

  testClient('conditions join in any nesting', (tester) async {
    windowSize(700, 400);
    const BoxWhen yes = BoxWhen.atLeast(600), no = BoxWhen.atLeast(800);
    const BoxWhen on = BoxWhen.selected, off = BoxWhen.checked;
    const BoxWhen near = BoxWhen.boxAtLeast(Length.px(100));
    const BoxWhen far = BoxWhen.boxAtLeast(Length.px(900));
    final bool isDark = web.window
        .matchMedia('(prefers-color-scheme: dark)')
        .matches;
    final Map<BoxWhen, bool> joined = {
      const BoxWhen.all([yes, on]): true,
      const BoxWhen.all([yes, off]): false,
      const BoxWhen.all([no, on]): false,
      const BoxWhen.all([yes, on, near]): true,
      const BoxWhen.all([yes, on, far]): false,
      const BoxWhen.any([no, on]): true,
      const BoxWhen.any([no, off]): false,
      const BoxWhen.any([far, off, yes]): true,
      const BoxWhen.not(BoxWhen.all([yes, on])): false,
      const BoxWhen.not(BoxWhen.all([yes, off])): true,
      const BoxWhen.not(BoxWhen.any([no, off])): true,
      const BoxWhen.not(BoxWhen.any([no, on])): false,
      const BoxWhen.not(BoxWhen.any([far, BoxWhen.not(near)])): true,
      const BoxWhen.all([
        BoxWhen.any([no, near]),
        BoxWhen.not(BoxWhen.any([off, far])),
        on,
      ]): true,
      const BoxWhen.not(BoxWhen.not(on)): true,
      const BoxWhen.not(BoxWhen.dark): !isDark,
      const BoxWhen.all([BoxWhen.not(BoxWhen.print), on]): true,
      const BoxWhen.any([BoxWhen.print, BoxWhen.forcedColors]): false,
      BoxWhen.scriptless: false,
      const BoxWhen.not(BoxWhen.scriptless): true,
    };
    await _show(tester, [
      StyledBox(
        styles: const [BoxStyle(container: '', width: Length.px(300))],
        children: [
          for (final (int i, BoxWhen condition) in joined.keys.indexed)
            StyledBox(
              id: 'when$i',
              semantics: const BoxSemantics(selected: true, checked: false),
              styles: _shows(condition),
            ),
        ],
      ),
    ]);
    expect([
      for (int i = 0; i < joined.length; i++) _holds('when$i'),
    ], joined.values);
  });

  testClient('a later layer wins over any condition before it', (tester) async {
    const BoxSemantics state = BoxSemantics(
      selected: true,
      invalid: true,
      expanded: true,
    );
    const BoxOn strong = BoxOn(
      BoxWhen.all([
        BoxWhen.selected,
        BoxWhen.invalid,
        BoxWhen.open,
        BoxWhen.not(BoxWhen.disabled),
      ]),
      BoxStyle(opacity: .5),
    );
    await _show(tester, const [
      StyledBox(
        id: 'plain-last',
        semantics: state,
        styles: [
          BoxStyle(opacity: .25, on: [strong]),
          BoxStyle(opacity: .75),
        ],
      ),
      StyledBox(
        id: 'weak-last',
        semantics: state,
        styles: [
          BoxStyle(
            on: [strong, BoxOn(BoxWhen.selected, BoxStyle(opacity: .75))],
          ),
        ],
      ),
      StyledBox(
        id: 'condition-over-fields',
        semantics: state,
        styles: [
          BoxStyle(
            opacity: .25,
            on: [BoxOn(BoxWhen.selected, BoxStyle(opacity: .75))],
          ),
        ],
      ),
    ]);
    expect(_holds('plain-last'), isTrue);
    expect(_holds('weak-last'), isTrue);
    expect(_holds('condition-over-fields'), isTrue);
  });

  testClient('the page shows the focus until a box has its own look for it', (
    tester,
  ) async {
    tester.pumpComponent(
      const StyledApp(
        child: StyledPage(
          style: BoxStyle(),
          focus: BoxStyle(opacity: .75),
          child: StyledBox(
            children: [
              StyledBox(
                id: 'page',
                tabIndex: 0,
                styles: [BoxStyle(opacity: .25)],
              ),
              StyledBox(
                id: 'own',
                tabIndex: 0,
                styles: [
                  BoxStyle(
                    opacity: .25,
                    on: [BoxOn(BoxWhen.focused, BoxStyle(opacity: .5))],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await pumpEventQueue();
    expect(_holds('page'), isFalse);
    one('page').focus();
    expect(_holds('page'), isTrue);
    one('own').focus();
    expect(web.window.getComputedStyle(one('own')).opacity, '0.5');
  });
}
