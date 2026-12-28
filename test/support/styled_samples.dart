import 'package:arcane_ui/arcane_ui.dart';

const BoxStyle _card = BoxStyle(
  display: BoxDisplay.flex,
  padding: Insets.all(Length.px(12)),
  on: [BoxOn(BoxWhen.hovered, BoxStyle(opacity: .5))],
  animation: BoxAnimation([
    BoxFrame(0, BoxStyle(opacity: 0)),
    BoxFrame(1, BoxStyle(opacity: 1)),
  ], duration: Duration(minutes: 1)),
);
const BoxStyle _wide = BoxStyle(width: Length.px(77));

/// Pages that a server sends and a browser then takes over.
final Map<String, Widget Function()> styledSamples = {
  'boxes': () => const StyledBox(
    id: 'card',
    styles: [_card],
    children: [
      StyledBox(
        tag: BoxTag.h1,
        styles: [BoxStyle(weight: 700)],
        children: [TextRun('Plans & "prices" <1>')],
      ),
      StyledDrawing(['M4 4h16']),
      StyledImage('data:,', alt: '', width: 4, height: 4),
      StyledBox(tag: BoxTag.pre, children: [TextRun('\none\n  two')]),
    ],
  ),
  'page': () => const StyledPage(
    style: BoxStyle(color: Color(0xff102030), background: Color(0xfffafafa)),
    selection: BoxStyle(color: Color(0xffffffff)),
    child: StyledBox(id: 'card', styles: [_wide]),
  ),
  'counter': () => const _Counter(),
  'field': () => const _Search(),
  'answers': () => const _Answers(),
  'pieces': () => const StyledBox(
    id: 'card',
    styles: [
      BoxStyle(
        height: Length.px(40),
        overflowY: BoxOverflow.auto,
        containsHeight: true,
        scrollFade: ScrollFade(12),
        before: BoxPiece(BoxStyle(opacity: .5), text: '\u00b7'),
        on: [BoxOn(BoxWhen.hovered, BoxStyle(after: BoxPiece(BoxStyle())))],
      ),
      BoxStyle(container: 'card'),
    ],
    children: [
      StyledDrawing(
        ['M0 0h4v4z'],
        circles: [DrawingCircle(8, 8, 6)],
        gridHeight: 12,
        stroke: 0,
        ends: DrawingEnds.flat,
        corners: DrawingCorners.cut,
        fill: TextInk(),
      ),
      StyledBox(
        tag: BoxTag.button,
        semantics: BoxSemantics(role: BoxRole.checkbox, mixed: true),
      ),
    ],
  ),
  'dialog': () => const StyledBox(
    id: 'dialog',
    tag: BoxTag.dialog,
    children: [TextRun('Picture')],
  ),
  'details': () => const StyledBox(
    id: 'more',
    tag: BoxTag.details,
    children: [
      StyledBox(tag: BoxTag.summary, children: [TextRun('More')]),
      _Counter(),
    ],
  ),
};

/// Takes a look that no server has sent after a click.
class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int count = 0;
  @override
  Widget build(BuildContext context) => StyledBox(
    id: 'counter',
    tag: BoxTag.button,
    onTap: () => setState(() => count++),
    styles: [_card, if (count > 0) _wide],
    children: [TextRun('$count')],
  );
}

/// Repeats what the reader types.
class _Search extends StatefulWidget {
  const _Search();
  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  String text = 'first';
  bool focused = false;
  @override
  Widget build(BuildContext context) => StyledBox(
    children: [
      StyledField(
        id: 'field',
        value: text,
        placeholder: 'Search',
        placeholderStyle: const BoxStyle(opacity: .5),
        onChanged: (next) => setState(() => text = next),
        onFocus: (next) => setState(() => focused = next),
      ),
      StyledBox(id: 'heard', children: [TextRun('$focused $text')]),
    ],
  );
}

/// Repeats what the reader writes on several lines and picks from a list.
class _Answers extends StatefulWidget {
  const _Answers();
  @override
  State<_Answers> createState() => _AnswersState();
}

class _AnswersState extends State<_Answers> {
  String note = '\none\ntwo';
  String? room;
  @override
  Widget build(BuildContext context) => StyledBox(
    children: [
      StyledField(
        id: 'note',
        lines: 3,
        value: note,
        onChanged: (next) => setState(() => note = next),
      ),
      StyledSelect(
        id: 'room',
        items: const [SelectItem('1'), SelectItem('2')],
        value: room,
        placeholder: 'Room',
        onChanged: (next) => setState(() => room = next),
      ),
      StyledSelect(
        id: 'full',
        items: const [SelectItem('1'), SelectItem('2')],
        value: '1',
        onChanged: (next) => setState(() => note = 'asked for $next'),
      ),
      const StyledSelect(id: 'gone', items: [SelectItem('1')], value: '9'),
      StyledBox(id: 'heard', children: [TextRun('$room: $note')]),
    ],
  );
}
