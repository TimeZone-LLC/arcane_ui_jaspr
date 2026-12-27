@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/live_page.dart';

final RegExp _number = RegExp(r'[\d.]+');

/// The color that [text] says, over [under] if it lets something through.
int _tone(String text, [int under = 0xffffffff]) {
  final List<double> parts = [
    for (final RegExpMatch one in _number.allMatches(text))
      double.parse(one[0]!),
  ];
  // A mixed color counts from 0 to 1.
  final double most = text.startsWith('color(') ? 1 : 255;
  final double alpha = parts.length > 3 ? parts[3] : 1;
  int tone = 0xff;
  for (int i = 0; i < 3; i++) {
    final int below = under >> (16 - 8 * i) & 0xff;
    final double own = parts[i] / most * 0xff;
    tone = tone << 8 | (own * alpha + below * (1 - alpha)).round();
  }
  return tone;
}

String _ink(web.Element box, [String part = '']) =>
    web.window.getComputedStyle(box, part).color;

/// The ground that the selected letters of [box] have, on [ground].
int _picked(web.Element box, int ground) => _tone(
  web.window.getComputedStyle(box, '::selection').backgroundColor,
  ground,
);

/// The colors of the drawn letters of the caret field around [text].
Set<String> _letters(web.Element text) {
  final web.NodeList drawn = text.parentElement!.querySelectorAll(
    '.ab-caret-ink,.ab-caret-ink span',
  );
  return {
    for (int i = 0; i < drawn.length; i++) _ink(drawn.item(i)! as web.Element),
  };
}

const String _code = '''
{
  "name": "Ash", // the owner
  "level": 12,
  "open": true
}''';

Widget _fields() => Column(
  children: [
    const WorkText(
      id: 'words',
      label: 'Wood',
      value: 'Ash wood',
      onChanged: _none,
    ),
    const TextInput(id: 'plain', value: 'Ash wood', onChanged: _none),
    WorkCode(
      id: 'code',
      label: 'Code',
      text: _code,
      coloring: jsonColoring,
      onChanged: _none,
    ),
    StyledBox.text('Ash wood', id: 'page'),
  ],
);

void _none(String _) {}

web.Element _text(String id) {
  final web.Element box = web.document.getElementById(id)!;
  return box.matches('input,textarea')
      ? box
      : box.querySelector('input,textarea') ?? box;
}

void main() {
  for (final bool dark in [false, true]) {
    for (final WorkAccent accent in [WorkAccent.purple, WorkAccent.pink]) {
      testClient('selected letters are readable, dark: $dark, '
          '${accent == WorkAccent.pink ? 'pink' : 'purple'}', (tester) async {
        final ArcaneTheme theme = workbenchTheme(
          'Bench',
          accent,
        ).preferences(dark: dark);
        final WorkColors c = WorkColors(theme);
        tester.pumpComponent(
          ArcaneApp(
            child: WorkPage(theme: theme, child: _fields()),
          ),
        );
        await frames(4);
        for (final String id in ['words', 'code']) {
          final web.Element text = _text(id);
          final int ground = _picked(text, c.editor.value);
          expect(ground, c.selected.value, reason: id);
          final Set<String> letters = _letters(text);
          expect(letters.length, id == 'code' ? greaterThan(3) : 1);
          for (final String letter in letters) {
            expect(
              contrastRatio(_tone(letter), ground),
              greaterThanOrEqualTo(4.5),
              reason: '$letter in $id',
            );
          }
        }
        for (final String id in ['plain', 'page']) {
          final web.Element text = _text(id);
          expect(_picked(text, 0), c.selected.value, reason: id);
          expect(_tone(_ink(text, '::selection')), c.ink.value, reason: id);
        }
      });
    }
  }

  testClient('selected letters of a caret field are readable in each family', (
    tester,
  ) async {
    late void Function(VoidCallback) set;
    ArcaneTheme theme = ArcaneTheme.shadcn;
    tester.pumpComponent(
      ArcaneApp(
        child: Live(
          () => Theme(
            data: theme,
            child: const CaretField(id: 'field', text: 'Ash wood'),
          ),
          (hand) => set = hand,
        ),
      ),
    );
    for (final ArcaneTheme family in [
      ArcaneTheme.shadcn,
      ArcaneTheme.arcane,
      ArcaneTheme.minimalism,
      ArcaneTheme.win95,
      ArcaneTheme.neubrutalism,
      ArcaneTheme.neuComic,
      ArcaneTheme.ascii,
      ArcaneTheme.neon,
      ArcaneTheme.knowledgeBase,
      ArcaneTheme.studio,
    ]) {
      for (final bool dark in [false, true]) {
        set(() => theme = family.preferences(dark: dark));
        await frames(4);
        final web.Element text = _text('field');
        final int ground = 0xff000000 | theme.colors.background;
        for (final String letter in _letters(text)) {
          expect(
            contrastRatio(_tone(letter), _picked(text, ground)),
            greaterThanOrEqualTo(4.5),
            reason: '${family.name}, dark: $dark',
          );
        }
      }
    }
  });
}
