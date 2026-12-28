@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

const Color _red = Color(0xffff0000);
const Color _blue = Color(0x800000ff);
const Insets _edges = Insets.only(
  top: Length.px(1),
  right: Length.px(2),
  bottom: Length.px(3),
  left: Length.px(4),
);
const LinearFill _fade = LinearFill(90, [ColorStop(_red), ColorStop(_blue)]);

/// Each field of a style, by itself, and what a browser makes of it. The
/// browsers write some values in other ways, which stand behind a `|`.
const Map<String, (BoxStyle, Map<String, String>)> _fields = {
  'display': (BoxStyle(display: .inlineBlock), {'display': 'inline-block'}),
  'hidden display': (BoxStyle(display: .none), {'display': 'none'}),
  'handed on display': (BoxStyle(display: .contents), {'display': 'contents'}),
  'direction': (
    BoxStyle(direction: .columnReverse),
    {'flex-direction': 'column-reverse'},
  ),
  'wrap': (BoxStyle(wrap: true), {'flex-wrap': 'wrap'}),
  'align': (BoxStyle(align: .baseline), {'align-items': 'baseline'}),
  'justify': (
    BoxStyle(justify: .spaceBetween),
    {'justify-content': 'space-between'},
  ),
  'alignContent': (
    BoxStyle(alignContent: .spaceEvenly),
    {'align-content': 'space-evenly'},
  ),
  'justifyItems': (
    BoxStyle(justifyItems: .center),
    {'justify-items': 'center'},
  ),
  'alignSelf': (BoxStyle(alignSelf: .end), {'align-self': 'flex-end|flow-end'}),
  'justifySelf': (
    BoxStyle(justifySelf: .start),
    {'justify-self': 'flex-start|flow-start'},
  ),
  'gaps': (
    BoxStyle(rowGap: .px(3), columnGap: .em(1)),
    {'row-gap': '3px', 'column-gap': '10px'},
  ),
  'grow': (BoxStyle(grow: 2.5), {'flex-grow': '2.5', 'flex-shrink': '1'}),
  'shrink': (BoxStyle(shrink: 0), {'flex-shrink': '0'}),
  'basis': (BoxStyle(basis: .percent(25)), {'flex-basis': '25%'}),
  'order': (BoxStyle(order: -1), {'order': '-1'}),
  'columns': (
    BoxStyle(
      display: .grid,
      columns: [
        .sized(.px(40)),
        .share(1),
        .share(2, min: .px(200)),
      ],
    ),
    {'grid-template-columns': '40px 120px 240px'},
  ),
  'columns that stay empty': (
    BoxStyle(display: .grid, columns: [.fitting(.px(150), keepsEmpty: true)]),
    {'grid-template-columns': '200px 200px'},
  ),
  'rows': (
    BoxStyle(display: .grid, rows: [.sized(.px(8)), .between(.px(9), .auto)]),
    {'grid-template-rows': '8px 9px'},
  ),
  'areas': (
    BoxStyle(display: .grid, areas: ['a b', 'c c']),
    {'grid-template-areas': '"a b" "c c"'},
  ),
  'area': (BoxStyle(area: '2nd cell'), {'grid-area': r'\32 nd\ cell'}),
  'column': (
    BoxStyle(column: .at(2, 3)),
    {'grid-column-start': '2', 'grid-column-end': 'span 3'},
  ),
  'row': (BoxStyle(row: .full), {'grid-row-start': '1', 'grid-row-end': '-1'}),
  'fillByColumn': (BoxStyle(fillByColumn: true), {'grid-auto-flow': 'column'}),
  'autoColumns': (
    BoxStyle(autoColumns: .sized(.px(70))),
    {'grid-auto-columns': '70px'},
  ),
  'autoRows': (
    BoxStyle(autoRows: .sized(.minContent)),
    {'grid-auto-rows': 'min-content'},
  ),
  'newspaperColumns': (BoxStyle(newspaperColumns: 3), {'column-count': '3'}),
  'keepWhole': (BoxStyle(keepWhole: true), {'break-inside': 'avoid'}),
  'position': (
    BoxStyle(position: .sticky, top: .px(1), right: .px(2), bottom: .px(3)),
    {
      'position': 'sticky',
      'top': '1px',
      'right': '2px',
      'bottom': '3px',
      'left': 'auto',
    },
  ),
  'left and layer': (
    BoxStyle(position: .relative, left: .px(-5), layer: 7),
    {'left': '-5px', 'z-index': '7'},
  ),
  'size': (
    BoxStyle(
      width: .sum([.percent(50), .px(-20)]),
      height: .clamp(.px(10), .vw(100), .px(33)),
    ),
    {'width': '180px', 'height': '33px'},
  ),
  'least and most': (
    BoxStyle(
      minWidth: .px(11),
      minHeight: .rem(1),
      maxWidth: .min([.px(300), .percent(90)]),
      maxHeight: .none,
    ),
    {
      'min-width': '11px',
      'min-height': '16px',
      'max-width': 'min(300px, 90%)',
      'max-height': 'none',
    },
  ),
  'aspectRatio': (
    BoxStyle(width: .px(40), aspectRatio: 16 / 10),
    {'height': '25px', 'aspect-ratio': '8 / 5'},
  ),
  'margin': (
    BoxStyle(margin: _edges),
    {
      'margin-top': '1px',
      'margin-right': '2px',
      'margin-bottom': '3px',
      'margin-left': '4px',
    },
  ),
  'one margin': (
    BoxStyle(margin: .only(left: .px(9))),
    {'margin-top': '0px', 'margin-left': '9px'},
  ),
  'padding': (BoxStyle(padding: _edges), {'padding': '1px 2px 3px 4px'}),
  'overflow': (
    BoxStyle(overflowX: .auto, overflowY: .hidden),
    {'overflow-x': 'auto', 'overflow-y': 'hidden'},
  ),
  'scrollbars': (BoxStyle(scrollbars: false), {'scrollbar-width': 'none'}),
  'holdsScrollX': (
    BoxStyle(holdsScrollX: true),
    {'overscroll-behavior': 'contain auto'},
  ),
  'holdsScrollY': (
    BoxStyle(holdsScrollY: true),
    {'overscroll-behavior': 'auto contain'},
  ),
  'anchorsScroll': (
    BoxStyle(anchorsScroll: false),
    {'overflow-anchor': 'none'},
  ),
  'scrollMargin': (
    BoxStyle(scrollMargin: _edges),
    {'scroll-margin': '1px 2px 3px 4px'},
  ),
  'scrollPadding': (
    BoxStyle(scrollPadding: .symmetric(vertical: .px(5))),
    {'scroll-padding-top': '5px', 'scroll-padding-left': 'auto'},
  ),
  'background': (
    BoxStyle(background: _blue),
    {'background-color': 'rgba(0, 0, 255, 0.5)'},
  ),
  'tint': (
    BoxStyle(background: Tint(0x102030, .07)),
    {'background-color': 'rgba(16, 32, 48, 0.07)'},
  ),
  'fills': (
    BoxStyle(
      fills: [
        _fade,
        PictureFill(
          'data:,a"b',
          place: FillPlace(
            width: .px(12),
            x: .percent(100),
            repeat: false,
            pinned: true,
          ),
        ),
      ],
    ),
    {
      'background-image': 'linear-gradient(90deg, rgb(255, 0, 0), rgba(0, 0, 255, 0.5)), url("data:,a\\"b")',
      'background-position': '0px 0px, 100% 0px',
      'background-size': 'auto, 12px|auto, 12px auto',
      'background-repeat': 'repeat, no-repeat',
      'background-attachment': 'scroll, fixed',
    },
  ),
  'groundReach': (
    BoxStyle(groundReach: .padding),
    {'background-clip': 'padding-box'},
  ),
  'round fill': (
    BoxStyle(
      fills: [
        RadialFill(
          [ColorStop(_red, .px(1)), ColorStop(_blue, .percent(70))],
          circle: false,
          x: .percent(20),
          y: .zero,
          width: .px(30),
          height: .px(40),
          place: .cover(),
        ),
      ],
    ),
    {
      'background-image': 'radial-gradient(30px 40px at 20% 0px, rgb(255, 0, 0) 1px, rgba(0, 0, 255, 0.5) 70%)',
      'background-size': 'cover',
      'background-position': '50% 50%',
    },
  ),
  'border': (
    BoxStyle(
      border: .only(top: BoxLine(1, _red), bottom: BoxLine(3, _blue, .dashed)),
    ),
    {
      'border-top': '1px solid rgb(255, 0, 0)',
      'border-bottom': '3px dashed rgba(0, 0, 255, 0.5)',
      'border-left-width': '0px',
      'border-right-width': '0px',
    },
  ),
  'corners': (
    BoxStyle(
      corners: .only(topLeft: .px(1), bottomRight: .percent(50)),
    ),
    {
      'border-top-left-radius': '1px',
      'border-top-right-radius': '0px',
      'border-bottom-right-radius': '50%',
      'border-bottom-left-radius': '0px',
    },
  ),
  'shadows': (
    BoxStyle(
      shadows: [
        Shade(_red, y: 2, blur: 4),
        Shade(_blue, spread: 1, inset: true),
      ],
    ),
    {
      'box-shadow': 'rgb(255, 0, 0) 0px 2px 4px 0px, rgba(0, 0, 255, 0.5) 0px 0px 0px 1px inset',
    },
  ),
  'outline': (
    BoxStyle(outline: BoxLine(2, _red), outlineGap: -3),
    {
      'outline-width': '2px',
      'outline-style': 'solid',
      'outline-color': 'rgb(255, 0, 0)',
      'outline-offset': '-3px',
    },
  ),
  'opacity': (BoxStyle(opacity: .4), {'opacity': '0.4'}),
  'visible': (BoxStyle(visible: false), {'visibility': 'hidden'}),
  'filter': (
    BoxStyle(filter: BoxFilter(blur: 2, brightness: 1.5, grayscale: 1)),
    {'filter': 'blur(2px) brightness(1.5) grayscale(1)'},
  ),
  'backdrop': (
    BoxStyle(backdrop: BoxFilter(contrast: .5, saturation: 2)),
    {'backdrop-filter': 'contrast(0.5) saturate(2)'},
  ),
  'mask': (
    BoxStyle(mask: [_fade, _fade]),
    {
      'mask-composite': 'intersect|intersect, intersect',
      'mask-repeat': 'repeat|repeat, repeat',
    },
  ),
  'blend': (BoxStyle(blend: .multiply), {'mix-blend-mode': 'multiply'}),
  'scrollFade': (
    BoxStyle(scrollFade: ScrollFade(12)),
    {
      'mask-image':
          'linear-gradient(rgb(0, 0, 0) calc(100% - 12px), rgb(0, 0, 0))|'
          'linear-gradient(rgb(0, 0, 0) calc(100% - 12px), rgba(0, 0, 0, 0))',
      'animation-timeline': 'scroll(self)',
    },
  ),
  'transform': (
    BoxStyle(
      transform: [
        Shift(x: .px(5)),
        Zoom(2),
      ],
    ),
    {'transform': 'matrix(2, 0, 0, 2, 5, 0)'},
  ),
  'turn': (
    BoxStyle(transform: [Turn(90), Zoom.axes(1, 3)]),
    {'transform': 'matrix(0, 1, -3, 0, 0, 0)'},
  ),
  'shift': (
    BoxStyle(
      shift: Shift(x: .percent(-50), y: .px(4)),
    ),
    {'translate': '-50% 4px'},
  ),
  'pivot': (
    BoxStyle(width: .px(40), height: .px(20), pivot: .bottomRight),
    {'transform-origin': '40px 20px'},
  ),
  'clipped': (BoxStyle(clipped: true), {'clip-path': 'inset(50%)'}),
  'clip': (
    BoxStyle(clip: .inset(.only(right: .px(4)))),
    {'clip-path': 'inset(0px 4px 0px 0px)'},
  ),
  'cut corners': (
    BoxStyle(
      clip: .polygon([Shift(), Shift(x: .full), Shift(y: .px(9))]),
    ),
    {'clip-path': 'polygon(0px 0px, 100% 0px, 0px 9px)'},
  ),
  'fit': (
    BoxStyle(
      fit: .cover,
      fitPoint: Shift(x: .percent(10), y: .px(3)),
    ),
    {'object-fit': 'cover', 'object-position': '10% 3px'},
  ),
  'color': (BoxStyle(color: _red), {'color': 'rgb(255, 0, 0)'}),
  'fonts': (
    BoxStyle(fonts: ['Source Serif 4', 'serif']),
    {'font-family': '"Source Serif 4", serif'},
  ),
  'fontSize': (BoxStyle(fontSize: .rem(1.125)), {'font-size': '18px'}),
  'weight': (BoxStyle(weight: 650), {'font-weight': '650'}),
  'slant': (BoxStyle(slant: .italic), {'font-style': 'italic'}),
  'leading': (BoxStyle(leading: 1.5), {'line-height': '15px'}),
  'lineHeight': (BoxStyle(lineHeight: .em(2)), {'line-height': '20px'}),
  'tracking': (BoxStyle(tracking: .em(-.02)), {'letter-spacing': '-0.2px'}),
  'tabularFigures': (
    BoxStyle(tabularFigures: true),
    {'font-variant-numeric': 'tabular-nums'},
  ),
  'textAlign': (BoxStyle(textAlign: .end), {'text-align': 'end'}),
  'textTransform': (
    BoxStyle(textTransform: .uppercase),
    {'text-transform': 'uppercase'},
  ),
  'whiteSpace': (BoxStyle(whiteSpace: .preWrap), {'white-space': 'pre-wrap'}),
  'lineFilling': (
    BoxStyle(lineFilling: .balance, whiteSpace: .normal),
    {'white-space-collapse': 'collapse', 'text-wrap-mode': 'wrap'},
  ),
  'balance': (BoxStyle(lineFilling: .balance), {'text-wrap-style': 'balance'}),
  'wordBreaking': (
    BoxStyle(wordBreaking: .anywhere),
    {'overflow-wrap': 'anywhere'},
  ),
  'ellipsis': (BoxStyle(ellipsis: true), {'text-overflow': 'ellipsis'}),
  'maxLines': (
    BoxStyle(maxLines: 2),
    {'-webkit-line-clamp': '2', 'overflow': 'hidden'},
  ),
  'decoration': (
    BoxStyle(
      decoration: .underline,
      decorationColor: _red,
      decorationGap: .px(3),
      decorationWidth: 2,
    ),
    {
      'text-decoration-line': 'underline',
      'text-decoration-color': 'rgb(255, 0, 0)',
      'text-underline-offset': '3px',
      'text-decoration-thickness': '2px',
    },
  ),
  'lineSeat': (BoxStyle(lineSeat: .middle), {'vertical-align': 'middle'}),
  'raised': (BoxStyle(lineSeat: .raised), {'vertical-align': 'super'}),
  'cursor': (BoxStyle(cursor: .zoomIn), {'cursor': 'zoom-in'}),
  'textPicking': (BoxStyle(textPicking: .none), {'user-select': 'none'}),
  'catchesPointer': (
    BoxStyle(catchesPointer: false),
    {'pointer-events': 'none'},
  ),
  'keepsColors': (BoxStyle(keepsColors: true), {'forced-color-adjust': 'none'}),
  'touchPanning': (
    BoxStyle(touchPanning: .vertical),
    {'touch-action': 'pan-y pinch-zoom'},
  ),
  'transitions': (
    BoxStyle(
      transitions: [
        BoxTransition(
          [.color, .shift],
          duration: Duration(milliseconds: 150),
          curve: .linear,
        ),
        BoxTransition(
          [.opacity],
          duration: Duration(seconds: 1),
          delay: Duration(milliseconds: 20),
        ),
      ],
    ),
    {
      'transition-property': 'color, translate, opacity',
      'transition-duration': '0.15s, 0.15s, 1s',
      'transition-delay': '0s, 0s, 0.02s',
      'transition-timing-function': 'linear, linear, ease',
    },
  ),
  'animation': (
    BoxStyle(
      animation: BoxAnimation(
        [BoxFrame(0, BoxStyle(opacity: 0)), BoxFrame(1, BoxStyle(opacity: 1))],
        duration: Duration(seconds: 100),
        delay: Duration(seconds: 50),
        curve: .easeIn,
        count: null,
        alternates: true,
        holdsStart: true,
        holdsEnd: true,
      ),
    ),
    {
      'animation-duration': '100s',
      'animation-delay': '50s',
      'animation-iteration-count': 'infinite',
      'animation-direction': 'alternate',
      'animation-fill-mode': 'both',
      'animation-timing-function': 'cubic-bezier(0.42, 0, 1, 1)',
      'opacity': '0',
    },
  ),
  'scrolled animation': (
    BoxStyle(
      animation: BoxAnimation([
        BoxFrame(0, BoxStyle(opacity: 0)),
      ], entry: EntryRange(0, .6)),
    ),
    {
      'animation-timeline': 'view()',
      'animation-range-start': 'entry 0%|entry',
      'animation-range-end': 'entry 60%',
    },
  ),
  'fold': (
    BoxStyle(fold: BoxFold(Duration(milliseconds: 200))),
    {'interpolate-size': 'allow-keywords'},
  ),
  'container': (
    BoxStyle(container: 'card'),
    {'container-type': 'inline-size', 'container-name': 'card'},
  ),
  'nameless container': (
    BoxStyle(container: ''),
    {'container-type': 'inline-size', 'container-name': 'none'},
  ),
  'containsHeight': (
    BoxStyle(container: 'card', containsHeight: true),
    {'container-type': 'size', 'container-name': 'card'},
  ),
  'tableLines': (
    BoxStyle(tableLines: .collapse),
    {'border-collapse': 'collapse'},
  ),
  'fixedColumns': (BoxStyle(fixedColumns: true), {'table-layout': 'fixed'}),
};

String _value(String id, String property) =>
    web.window.getComputedStyle(one(id)).getPropertyValue(property);

void main() {
  testClient('a browser takes the value of every field', (tester) async {
    tester.pumpComponent(
      StyledApp(
        child: StyledBox(
          styles: const [
            BoxStyle(position: .relative, width: .px(400), fontSize: .px(10)),
          ],
          children: [
            for (final (int i, (BoxStyle, Map<String, String>) field)
                in _fields.values.indexed)
              StyledBox(id: 'field$i', styles: [field.$1]),
          ],
        ),
      ),
    );
    await pumpEventQueue();
    final List<String> wrong = [];
    for (final (int i, MapEntry(:key, :value)) in _fields.entries.indexed) {
      value.$2.forEach((property, wanted) {
        final String found = _value('field$i', property);
        if (!wanted.split('|').contains(found))
          wrong.add('$key: $property is $found');
      });
    }
    expect(wrong, isEmpty);
  });
}
