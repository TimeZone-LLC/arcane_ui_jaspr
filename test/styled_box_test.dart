@TestOn('vm')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart' show ArcaneApp;
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:html/dom.dart' as html;
import 'package:jaspr_test/server_test.dart';

Future<String> _body(ServerTester tester, Widget child) async {
  tester.pumpComponent(StyledApp(child: child));
  return (await tester.request('/')).body;
}

Future<html.Document> _page(ServerTester tester, Widget child) async {
  tester.pumpComponent(StyledApp(child: child));
  return (await tester.request('/')).document!;
}

/// The rules for boxes that the page brings, one string.
String _rules(html.Document page) => [
  for (final html.Element sheet in page.querySelectorAll('style[data-boxes]'))
    sheet.text,
].join();

/// What the page declares for [box], in the order of its rules. Its class
/// reads as `x`, and the marks that rank a selector are gone.
Future<String> _look(ServerTester tester, List<BoxStyle> styles) async {
  final html.Document page = await _page(tester, StyledBox(styles: styles));
  final String name = page.querySelector('div')!.className;
  final String css = _rules(page);
  return css
      .substring(css.indexOf('.$name'))
      .replaceAll(name, 'x')
      .replaceAll(RegExp(r':not\((#_)+\)'), '');
}

void main() {
  testServer('the sides of a line follow its direction', (tester) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          start: Length.px(4),
          padding: Insets.symmetric(horizontal: Length.px(9)),
          margin: Insets.only(end: Length.px(2)),
        ),
        BoxStyle(padding: Insets.only(start: Length.px(1))),
      ]),
      '.x{inset-inline-start:4px;margin-inline-end:2px;'
      'padding-right:9px;padding-left:9px;padding-inline-start:1px}',
    );
    expect(
      await _look(tester, const [
        BoxStyle(padding: Insets.only(start: Length.px(1))),
        BoxStyle(padding: Insets.zero),
      ]),
      '.x{padding:0}',
    );
  });

  testServer('letters have shadows of their own', (tester) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          cursor: BoxCursor.resizeFalling,
          textShadows: [Shade(Color(0xff000000), y: 1, blur: 2)],
        ),
      ]),
      '.x{text-shadow:0 1px 2px #000;cursor:nwse-resize}',
    );
  });

  testServer('a table says how it is sorted', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        semantics: BoxSemantics(
          role: BoxRole.columnHeader,
          sort: BoxSort.descending,
        ),
        moving: BoxStyle(left: Length.px(12)),
      ),
    );
    final html.Element box = page.querySelector('[role=columnheader]')!;
    expect(box.attributes['aria-sort'], 'descending');
    expect(box.attributes['style'], 'left: 12px');
    expect(_rules(page), isNot(contains('12px')));
  });

  testServer('a field can keep the font of the browser', (tester) async {
    expect(
      await _look(tester, const [
        BoxStyle(fonts: [BoxStyle.controlFont]),
      ]),
      '.x{font-family:revert}',
    );
  });

  testServer('a link says what its page is to this one', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        children: [
          StyledBox(tag: BoxTag.a, href: '/b', relation: 'next'),
          StyledBox(tag: BoxTag.a, href: '/c', relation: 'help', newTab: true),
        ],
      ),
    );
    expect(
      [for (final link in page.querySelectorAll('a')) link.attributes['rel']],
      ['next', 'help noopener noreferrer'],
    );
  });

  testServer('a combobox offers a list', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledField(semantics: BoxSemantics(role: BoxRole.combobox)),
    );
    expect(
      page.querySelector('input')!.attributes['aria-autocomplete'],
      'list',
    );
  });

  testServer('one class holds the look of a box', (tester) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          display: BoxDisplay.flex,
          padding: Insets.all(Length.px(24)),
          on: [
            BoxOn(
              BoxWhen.atLeast(768),
              BoxStyle(padding: Insets.all(Length.px(32))),
            ),
            BoxOn(BoxWhen.hovered, BoxStyle(opacity: .5)),
          ],
        ),
        BoxStyle(padding: Insets.only(top: Length.px(4))),
      ]),
      '.x{display:flex;padding:24px}'
      '@media (min-width:768px){.x{padding:32px}}'
      '.x:where(:hover){opacity:0.5}'
      '.x{padding-top:4px}',
    );
  });

  testServer('nothing but the element comes out of a box', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(children: [TextRun('Plans')]),
    );
    final html.Element box = page.querySelector('div')!;
    expect(box.outerHtml, '<div class="${box.className}">Plans</div>');
    expect(box.parent!.localName, 'body');
  });

  testServer('no line break shows up between words', (tester) async {
    final String body = await _body(
      tester,
      StyledBox(
        children: [
          for (int i = 0; i < 12; i++)
            StyledBox.text('part$i', styles: const [BoxStyle(weight: 700)]),
        ],
      ),
    );
    expect(body, contains('part0</span><span'));
    expect(body, isNot(matches(RegExp(r'</span>\s'))));
  });

  testServer('an app without boxes stays as it was', (tester) async {
    tester.pumpComponent(const ArcaneApp(child: Text('Library')));
    final html.Document page = (await tester.request('/')).document!;
    expect(page.querySelector('style'), isNull);
  });

  testServer('equal looks share one rule', (tester) async {
    final html.Document page = await _page(
      tester,
      StyledBox(
        children: [
          for (int i = 0; i < 3; i++)
            StyledBox(styles: [BoxStyle(width: Length.px(40.0 + i % 1))]),
        ],
      ),
    );
    expect('width:40px'.allMatches(_rules(page)), hasLength(1));
  });

  testServer('a box says what it is and what it does', (tester) async {
    final html.Document page = await _page(
      tester,
      StyledBox(
        children: [
          const StyledBox(
            tag: BoxTag.a,
            id: 'link',
            href: '/plans?a=1&b="2"',
            newTab: true,
            groups: ['card', 'link'],
            title: 'Plans',
          ),
          StyledBox(
            tag: BoxTag.button,
            tabIndex: -1,
            onTap: () {},
            semantics: const BoxSemantics(
              role: BoxRole.tab,
              label: 'Tab',
              labelledBy: 'a',
              describedBy: 'b',
              controls: 'c',
              activeChild: 'd',
              roleDescription: 'e',
              expanded: false,
              selected: true,
              pressed: false,
              checked: true,
              current: BoxCurrent.step,
              live: BoxLive.assertive,
              popup: BoxPopup.dialog,
              atomic: true,
              busy: true,
              invalid: true,
              modal: true,
              disabled: true,
              hidden: true,
            ),
          ),
          const StyledBox(tag: BoxTag.a, href: '/off', disabled: true),
          const StyledBox(inert: true),
          const StyledBox(tag: BoxTag.time, dateTime: '2026-01-02'),
          const StyledBox(tag: BoxTag.label, labelFor: 'mail'),
        ],
      ),
    );
    expect(
      [
        for (final html.Element box in page.querySelector('div')!.children)
          {
            for (final MapEntry(:key, :value) in box.attributes.entries)
              if (key != 'class') '$key': value,
          },
      ],
      [
        {
          'id': 'link',
          'href': '/plans?a=1&b="2"',
          'target': '_blank',
          'rel': 'noopener noreferrer',
          'data-group': 'card link',
          'title': 'Plans',
        },
        {
          'type': 'button',
          'tabindex': '-1',
          'role': 'tab',
          'aria-label': 'Tab',
          'aria-labelledby': 'a',
          'aria-describedby': 'b',
          'aria-controls': 'c',
          'aria-activedescendant': 'd',
          'aria-roledescription': 'e',
          'aria-expanded': 'false',
          'aria-selected': 'true',
          'aria-pressed': 'false',
          'aria-checked': 'true',
          'aria-current': 'step',
          'aria-live': 'assertive',
          'aria-haspopup': 'dialog',
          'aria-atomic': 'true',
          'aria-busy': 'true',
          'aria-invalid': 'true',
          'aria-modal': 'true',
          'aria-disabled': 'true',
          'aria-hidden': 'true',
        },
        {'aria-disabled': 'true'},
        {'inert': ''},
        {'datetime': '2026-01-02'},
        {'for': 'mail'},
      ],
    );
  });

  testServer('a cell can take the place of several', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        tag: BoxTag.table,
        children: [
          StyledBox(
            tag: BoxTag.tr,
            children: [
              StyledBox(tag: BoxTag.td, columnSpan: 2),
              StyledBox(tag: BoxTag.th, rowSpan: 3),
            ],
          ),
        ],
      ),
    );
    expect(page.querySelector('td')!.attributes, containsPair('colspan', '2'));
    expect(page.querySelector('th')!.attributes, containsPair('rowspan', '3'));
  });

  testServer('a picture keeps its place and names its files', (tester) async {
    final html.Document page = await _page(
      tester,
      StyledBox(
        children: [
          StyledImage(
            '/a b.png',
            alt: 'Rack',
            width: 320,
            height: 180.5,
            densities: [ImageDensity(2, '/a b@2x.png')],
            lazy: true,
            draggable: false,
          ),
          const StyledImage(
            '/c.png',
            alt: '',
            width: 1,
            height: 1,
            urgent: true,
          ),
          const StyledDrawing(['M0 0h9', 'M1 1v9'], size: 20, stroke: 1.5),
          const StyledImage('/d.png', alt: 'Shelf'),
        ],
      ),
    );
    final List<Map<String, String>> found = [
      for (final html.Element box in page.querySelectorAll('img,svg'))
        {
          for (final MapEntry(:key, :value) in box.attributes.entries)
            if (key != 'class') '$key': value,
        },
    ];
    expect(found, [
      {
        'width': '320',
        'height': '180.5',
        'alt': 'Rack',
        'loading': 'lazy',
        'decoding': 'async',
        'draggable': 'false',
        'srcset': '/a%20b.png 1x, /a%20b@2x.png 2x',
        'src': '/a b.png',
      },
      {
        'width': '1',
        'height': '1',
        'alt': '',
        'fetchpriority': 'high',
        'src': '/c.png',
      },
      {
        'width': '20',
        'height': '20',
        'viewBox': '0 0 24 24',
        'fill': 'none',
        'stroke': 'currentColor',
        'stroke-width': '1.5',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'round',
        'aria-hidden': 'true',
        'focusable': 'false',
      },
      {'alt': 'Shelf', 'src': '/d.png'},
    ]);
    expect(page.querySelectorAll('svg path'), hasLength(2));
  });

  testServer('the page and its boxes come with their rules in front', (
    tester,
  ) async {
    final html.Document page = await _page(
      tester,
      const StyledPage(
        style: BoxStyle(color: Color(0xff123456)),
        focus: BoxStyle(outlineGap: 2),
        child: StyledBox(
          tag: BoxTag.main,
          styles: [BoxStyle(width: Length.px(9))],
        ),
      ),
    );
    final List<html.Element> parts = page
        .querySelector('main')!
        .parent!
        .children;
    expect(
      [for (final html.Element part in parts) part.localName],
      ['style', 'style', 'main'],
    );
    final String dress = page.querySelector('style[data-page]')!.text;
    expect(dress, contains('body{color:#123456}'));
    expect(dress, contains(':focus-visible'));
    expect(_rules(page), contains('{width:9px}'));
  });

  testServer('a text cannot end the style element', (tester) async {
    final String body = await _body(
      tester,
      const StyledBox(
        styles: [
          BoxStyle(fonts: ['</style><b>'], area: 'a}</style>'),
        ],
      ),
    );
    expect('</style'.allMatches(body), hasLength(1));
  });
}
