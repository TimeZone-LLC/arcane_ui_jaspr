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

  testServer('a box mixes with what is behind it and is cut to a shape', (
    tester,
  ) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          blend: BoxBlend.multiply,
          clip: BoxClip.inset(Insets.only(bottom: Length.full)),
          transitions: [
            BoxTransition([
              BoxChange.clip,
              BoxChange.left,
            ], duration: Duration(milliseconds: 200)),
          ],
          on: [
            BoxOn(BoxWhen.open, BoxStyle(clip: BoxClip.inset(Insets.zero))),
            BoxOn(
              BoxWhen.print,
              BoxStyle(
                clip: BoxClip.polygon([
                  Shift(),
                  Shift(x: Length.full),
                  Shift(x: Length.px(4), y: Length.px(9)),
                ]),
              ),
            ),
          ],
        ),
        BoxStyle(clipped: true, clip: BoxClip.none),
      ]),
      '.x{mix-blend-mode:multiply;clip-path:inset(0 0 100%);'
      'transition:clip-path 0.2s,left 0.2s}'
      '.x:where(:is([open],[aria-expanded=true])){clip-path:inset(0)}'
      '@media print{.x{clip-path:polygon(0 0,100% 0,4px 9px)}}'
      '.x{clip-path:none}',
    );
  });

  testServer('a box measures itself for the lengths inside', (tester) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          container: 'room',
          containsHeight: true,
          width: Length.min([
            Length.cqw(100),
            Length.times(Length.cqh(100), 1.6),
          ]),
          on: [BoxOn(BoxWhen.hovered, BoxStyle(containsHeight: false))],
        ),
      ]),
      '.x{width:min(100cqw, (100cqh * 1.6));container:room / size}'
      '.x:where(:hover){container-type:inline-size}',
    );
  });

  testServer('a box with a name still measures its height', (tester) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          containsHeight: true,
          on: [BoxOn(BoxWhen.hovered, BoxStyle(opacity: .5))],
        ),
        BoxStyle(container: 'room'),
      ]),
      '.x{container-type:size}'
      '.x:where(:hover){opacity:0.5}'
      '.x{container:room / inline-size}'
      '.x{container-type:size}',
    );
  });

  testServer('a line has a height of its own or one of its letters', (
    tester,
  ) async {
    expect(
      await _look(tester, const [
        BoxStyle(leading: 1.5),
        BoxStyle(lineHeight: Length.px(20)),
      ]),
      '.x{line-height:20px}',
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

  testServer('a drawing has the shape and the lines that it asks for', (
    tester,
  ) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        children: [
          StyledDrawing(
            ['M6 1 0 5'],
            grid: 12,
            gridHeight: 14,
            width: 10,
            height: 12,
            stroke: 0,
            fill: TextInk(),
          ),
          StyledDrawing(
            ['M1 1 11 11'],
            grid: 12,
            size: 8,
            stroke: 1.8,
            ends: DrawingEnds.flat,
            corners: DrawingCorners.sharp,
          ),
        ],
      ),
    );
    final List<String> looks = [
      for (final html.Element box in page.querySelectorAll('svg'))
        [
          for (final String name in const [
            'width',
            'height',
            'viewBox',
            'fill',
            'stroke',
            'stroke-width',
            'stroke-linecap',
            'stroke-linejoin',
          ])
            box.attributes[name],
        ].join('|'),
    ];
    expect(looks, [
      '10|12|0 0 12 14|currentColor|null|null|null|null',
      '8|8|0 0 12 12|none|currentColor|1.8|butt|miter',
    ]);
  });

  testServer('the circles of a drawing lie under its paths', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledDrawing(
        ['M12.5 12.5 19 19'],
        circles: [DrawingCircle(8, 8, 6), DrawingCircle(8, 8, 1.5)],
        grid: 20,
      ),
    );
    expect(
      page.querySelector('svg')!.innerHtml.replaceAll(RegExp(r'\s+'), ' '),
      [
        '<circle cx="8" cy="8" r="6"></circle>',
        '<circle cx="8" cy="8" r="1.5"></circle>',
        '<path d="M12.5 12.5 19 19"></path>',
      ].join(),
    );
  });

  testServer('words stand above and below their line', (tester) async {
    expect(
      await _look(tester, const [BoxStyle(lineSeat: LineSeat.raised)]),
      '.x{vertical-align:super}',
    );
    expect(
      await _look(tester, const [BoxStyle(lineSeat: LineSeat.lowered)]),
      '.x{vertical-align:sub}',
    );
  });

  testServer('the current one of several says of what', (tester) async {
    final html.Document page = await _page(
      tester,
      StyledBox(
        children: [
          for (final BoxCurrent current in BoxCurrent.values)
            StyledBox(
              tag: BoxTag.b,
              semantics: BoxSemantics(current: current),
            ),
        ],
      ),
    );
    expect(
      [
        for (final html.Element box in page.querySelectorAll('b'))
          box.attributes['aria-current'],
      ],
      ['page', 'location', 'step', 'true'],
    );
  });

  testServer('a field takes several lines', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledField(
        lines: 4,
        value: 'One\n  <two>',
        name: 'note',
        placeholder: 'Write',
        semantics: BoxSemantics(label: 'Note', invalid: true),
      ),
    );
    final html.Element field = page.querySelector('textarea')!;
    expect(field.text, 'One\n  <two>');
    expect(
      {
        for (final MapEntry(:key, :value) in field.attributes.entries)
          if (key != 'class') '$key': value,
      },
      {
        'rows': '4',
        'name': 'note',
        'placeholder': 'Write',
        'aria-label': 'Note',
        'aria-invalid': 'true',
      },
    );
    expect(_rules(page), contains(':where(textarea)'));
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
    // A family without an italic face slants its upright one, as Flutter does.
    expect(dress, contains('font-synthesis:style;'));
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

  testServer('a box draws a piece before and after its children', (
    tester,
  ) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          position: BoxPosition.relative,
          before: BoxPiece(BoxStyle(opacity: .3), text: '"/" '),
          after: BoxPiece(
            BoxStyle(
              width: Length.px(2),
              on: [BoxOn(BoxWhen.current, BoxStyle(width: Length.px(9)))],
            ),
          ),
        ),
        BoxStyle(
          on: [
            BoxOn(
              BoxWhen.hovered,
              BoxStyle(before: BoxPiece(BoxStyle(opacity: 1))),
            ),
          ],
        ),
      ]),
      '.x{position:relative}'
      r'.x::before{content:"\22 /\22  ";content:"\22 /\22  " / "";'
      'box-sizing:border-box;opacity:0.3}'
      '.x:where(:hover)::before{opacity:1}'
      '.x::after{content:"";box-sizing:border-box;width:2px}'
      '.x:where([aria-current]:not([aria-current=false]))::after{width:9px}',
    );
  });

  testServer('a piece is there under each condition that brings it', (
    tester,
  ) async {
    const BoxPiece bare = BoxPiece(BoxStyle(opacity: .5));
    const BoxStyle states = BoxStyle(
      on: [
        BoxOn(
          BoxWhen.hovered,
          BoxStyle(before: BoxPiece(BoxStyle(), text: 'A')),
        ),
        BoxOn(BoxWhen.focusWithin, BoxStyle(before: bare)),
      ],
    );
    const String empty = '{content:"";box-sizing:border-box}';
    expect(
      await _look(tester, const [states]),
      '.x:where(:focus-within)::before$empty'
      '.x:where(:hover)::before'
      '{content:"A";content:"A" / "";box-sizing:border-box}'
      '.x:where(:focus-within)::before{opacity:0.5}',
    );
    expect(
      await _look(tester, const [BoxStyle(before: bare), states]),
      '.x::before{content:"";box-sizing:border-box;opacity:0.5}'
      '.x:where(:hover)::before{content:"A";content:"A" / ""}'
      '.x:where(:focus-within)::before{opacity:0.5}',
    );
  });

  testServer('the end of a box fades until it has scrolled there', (
    tester,
  ) async {
    final String css = await _look(tester, const [
      BoxStyle(
        scrollFade: ScrollFade(56),
        on: [BoxOn(BoxWhen.focusWithin, BoxStyle(scrollFade: ScrollFade.none))],
      ),
    ]);
    expect(css, contains('mask-image:linear-gradient(#000 calc(100% - 56px)'));
    expect(css, contains('animation-timeline:scroll(self)'));
    expect(
      css,
      contains(':where(:focus-within){mask-image:none;animation:none}'),
    );
  });

  testServer('a fade takes the place of a mask, and a later style its own', (
    tester,
  ) async {
    const BoxStyle dots = BoxStyle(
      mask: [
        PictureFill(
          'dots.png',
          place: FillPlace(width: Length.px(8), repeat: false),
        ),
      ],
    );
    const BoxStyle spin = BoxStyle(
      animation: BoxAnimation([
        BoxFrame(1, BoxStyle(opacity: 0)),
      ], duration: Duration(seconds: 1)),
    );
    BoxStyle hovered(BoxStyle style) =>
        BoxStyle(on: [BoxOn(BoxWhen.hovered, style)]);
    const BoxStyle fade = BoxStyle(scrollFade: ScrollFade(40));
    expect(
      await _look(tester, [dots, hovered(fade)]),
      contains(
        '.x:where(:hover){mask-size:auto;mask-repeat:repeat;'
        'mask-image:linear-gradient(',
      ),
    );
    expect(
      await _look(tester, [fade, hovered(dots)]),
      allOf(
        contains('.x:where(:hover){mask-image:url("dots.png");'),
        contains('mask-repeat:no-repeat;animation:none}'),
      ),
    );
    expect(
      await _look(tester, [fade, hovered(spin)]),
      contains('.x:where(:hover){mask-image:none;animation:ab-'),
    );
    expect(
      await _look(tester, [fade, hovered(const BoxStyle(opacity: .5))]),
      endsWith('.x:where(:hover){opacity:0.5}'),
    );
  });

  testServer('a ground stays inside its border', (tester) async {
    expect(
      await _look(tester, const [
        BoxStyle(
          background: Color(0xff102030),
          groundReach: BoxReach.padding,
          cursor: BoxCursor.zoomOut,
          display: BoxDisplay.contents,
        ),
      ]),
      '.x{display:contents;background-color:#102030;'
      'background-clip:padding-box;cursor:zoom-out}',
    );
  });

  testServer('a list of choices starts with what is chosen', (tester) async {
    final html.Document page = await _page(
      tester,
      StyledBox(
        children: [
          for (final String? value in const [null, '2'])
            StyledSelect(
              items: const [
                SelectItem('1'),
                SelectItem('2', text: 'Two'),
                SelectItem('3', disabled: true),
              ],
              value: value,
              placeholder: 'Choose',
              name: 'count',
              groups: const ['over'],
              semantics: const BoxSemantics(label: 'Count'),
              styles: const [BoxStyle(opacity: 0)],
            ),
        ],
      ),
    );
    final List<html.Element> lists = page.querySelectorAll('select');
    expect(lists.first.attributes, containsPair('aria-label', 'Count'));
    expect(lists.first.attributes, containsPair('data-group', 'over'));
    expect(
      [
        for (final html.Element list in lists)
          [
            for (final html.Element option in list.children)
              '${option.attributes['value']}=${option.text}'
                  '${option.attributes.containsKey('selected') ? '*' : ''}'
                  '${option.attributes.containsKey('disabled') ? '-' : ''}',
          ].join(' '),
      ],
      ['=Choose*- 1=1 2=Two 3=3-', '1=1 2=Two* 3=3-'],
    );
  });

  testServer('a list without what is chosen shows nothing of it', (
    tester,
  ) async {
    final html.Document page = await _page(
      tester,
      const StyledSelect(
        items: [
          SelectItem('1'),
          SelectItem('1', text: 'Again'),
        ],
        value: '7',
        placeholder: 'Choose',
      ),
    );
    final html.Element list = page.querySelector('select')!;
    expect(
      [for (final html.Element option in list.children) option.text],
      ['', '1', 'Again'],
    );
    expect(list.querySelectorAll('[selected]').single, list.children.first);
  });

  testServer('boxes say what they stand at and which keys they take', (
    tester,
  ) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        tag: BoxTag.search,
        children: [
          StyledBox(
            tag: BoxTag.button,
            semantics: BoxSemantics(
              role: BoxRole.checkbox,
              checked: true,
              mixed: true,
            ),
          ),
          StyledBox(
            tag: BoxTag.button,
            semantics: BoxSemantics(
              role: BoxRole.toggle,
              checked: false,
              keys: 'ArrowLeft Delete',
            ),
          ),
          StyledBox(tag: BoxTag.s, children: [TextRun('12')]),
        ],
      ),
    );
    expect(
      [
        for (final html.Element box in page.querySelector('search')!.children)
          [
            box.localName,
            for (final String name in const [
              'role',
              'aria-checked',
              'aria-keyshortcuts',
            ])
              box.attributes[name],
          ].join('|'),
      ],
      [
        'button|checkbox|mixed|null',
        'button|switch|false|ArrowLeft Delete',
        's|null|null|null',
      ],
    );
  });

  testServer('a dialog waits for the app that opens it', (tester) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        tag: BoxTag.dialog,
        semantics: BoxSemantics(label: 'Picture'),
        children: [TextRun('One')],
      ),
    );
    final html.Element dialog = page.querySelector('dialog')!;
    expect(dialog.attributes.containsKey('open'), isFalse);
    expect(dialog.attributes, containsPair('aria-label', 'Picture'));
    expect(_rules(page), contains('dialog:not([open])'));
  });

  testServer('pictures, drawings and fields carry the names of their groups', (
    tester,
  ) async {
    final html.Document page = await _page(
      tester,
      const StyledBox(
        children: [
          StyledImage(
            '/a.png',
            alt: '',
            id: 'cover',
            groups: ['cover', 'on'],
            moving: BoxStyle(shift: Shift(x: Length.px(4))),
          ),
          StyledDrawing(['M0 0h1'], groups: ['tick']),
          StyledField(
            groups: ['ask'],
            maxLength: 60,
            keypad: FieldKeypad.address,
          ),
        ],
      ),
    );
    final html.Element image = page.querySelector('img')!;
    expect(image.id, 'cover');
    expect(image.attributes['data-group'], 'cover on');
    expect(image.attributes['style'], contains('translate: 4px'));
    expect(page.querySelector('svg')!.attributes['data-group'], 'tick');
    final html.Element field = page.querySelector('input')!;
    expect(field.attributes['data-group'], 'ask');
    expect(field.attributes['maxlength'], '60');
    expect(field.attributes['inputmode'], 'url');
  });

  testServer('a page keeps the room of its bar and spares motion', (
    tester,
  ) async {
    final html.Document page = await _page(
      tester,
      const StyledPage(
        style: BoxStyle(
          color: Color(0xff123456),
          scrollPadding: Insets.only(top: Length.px(80)),
        ),
        scrollbar: PageScrollbar(
          thumb: Color(0xff444444),
          track: Color(0x00000000),
          keepsRoom: true,
        ),
        sparesMotion: true,
        child: StyledBox(),
      ),
    );
    final String dress = page.querySelector('style[data-page]')!.text;
    expect(dress, contains('scrollbar-gutter:stable'));
    expect(dress, contains('html{scroll-padding-top:80px}'));
    expect(dress, contains('body{color:#123456}'));
    expect(
      dress,
      contains(
        '@media (prefers-reduced-motion:reduce)'
        '{*,::before,::after{transition:none!important}}',
      ),
    );
  });
}
