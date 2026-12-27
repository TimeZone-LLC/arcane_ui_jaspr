@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/finger.dart';
import 'support/live_page.dart';

List<web.HTMLElement> get _options => all('[role=radio]');

bool _overlap(web.DOMRect a, web.DOMRect b) =>
    a.left < b.right - .5 &&
    b.left < a.right - .5 &&
    a.top < b.bottom - .5 &&
    b.top < a.bottom - .5;

WorkChoice<int> _choice({ValueChanged<int>? onChanged}) => WorkChoice<int>(
  id: 'when',
  label: 'When',
  value: 0,
  options: const [
    WorkOption(0, 'On join'),
    WorkOption(1, 'On leave'),
    WorkOption(2, 'Never'),
  ],
  onChanged: onChanged ?? (_) {},
);

void _hover(web.HTMLElement part) =>
    part.dispatchEvent(web.PointerEvent('pointerenter'));

StyledBox _line(double width, List<Widget> children) => StyledBox(
  id: 'line',
  styles: [
    const BoxStyle(display: BoxDisplay.flex, columnGap: Length.px(6)),
    BoxStyle(width: Length.px(width)),
  ],
  children: children,
);

void main() {
  testClient('a choice in a dialog that grows open keeps its options', (
    tester,
  ) async {
    bool open = false;
    final Bench bench = Bench(
      tester,
      () => ArcaneDialog(
        isOpen: open,
        title: 'Skin',
        onClose: () {},
        children: [
          StyledBox(
            styles: const [BoxStyle(display: BoxDisplay.flex)],
            children: [_choice()],
          ),
        ],
      ),
    );
    await bench.show();
    await bench.change(() => open = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(_options, hasLength(3));
  });

  testClient('a choice gives up some of its air before it is a select', (
    tester,
  ) async {
    double width = 600;
    final Bench bench = Bench(
      tester,
      () => _line(width, [
        const StyledBox(
          id: 'beside',
          styles: [BoxStyle(width: Length.px(200), shrink: 0)],
        ),
        _choice(),
      ]),
    );
    await bench.show();
    final double full = areaOf(one('when')).width;
    await bench.change(() => width = 206 + full - 16);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(_options, hasLength(3));
    final web.DOMRect line = areaOf(one('line'));
    for (final web.HTMLElement option in _options) {
      expect(areaOf(option).right, lessThanOrEqualTo(line.right));
      expect(option.scrollWidth, lessThanOrEqualTo(option.clientWidth));
    }
    await bench.change(() => width = 206 + full - 60);
    await until(() => _options.isEmpty);
    await bench.change(() => width = 600);
    await until(() => _options.length == 3);
    expect(areaOf(one('when')).width, closeTo(full, .5));
  });

  testClient('a finger has 44 pixels in every field of a row', (tester) async {
    useFinger();
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        children: [
          _choice(),
          WorkNumber(id: 'count', value: 2, onChanged: (_) {}),
          WorkSearch(
            id: 'find',
            label: 'Search',
            value: 'a',
            onChanged: (_) {},
          ),
        ],
      ),
    );
    await bench.show();
    applyFingerRules();
    await frames(3);
    expect(areaOf(all('[role=radiogroup]').single).height, 44);
    for (final web.HTMLElement field in [
      ..._options,
      one('count'),
      one('find'),
    ]) {
      final web.DOMRect area = areaOf(field);
      expect(area.height, 44, reason: field.id);
      expect(
        web.document.elementFromPoint(area.left + 5, area.top + .5),
        field,
      );
    }
    expect(areaOf(one('count').parentElement!).height, 44);
  });

  testClient('a finger finds a switch as high as a field in a row', (
    tester,
  ) async {
    useFinger();
    await Bench(
      tester,
      () => StyledBox(
        styles: const [BoxStyle(width: Length.px(360))],
        children: [
          WorkProperties(
            children: [
              WorkProperty(
                id: 'plain',
                label: 'Creepers',
                control: ToggleSwitch(
                  value: true,
                  label: '',
                  ariaLabel: 'Creepers',
                  onChanged: (_) {},
                ),
              ),
              WorkProperty(
                id: 'field',
                label: 'Max health',
                control: WorkNumber(value: 20, onChanged: (_) {}),
              ),
            ],
          ),
        ],
      ),
    ).show();
    applyFingerRules();
    await frames(3);
    expect(areaOf(all('.check').single).height, 44);
    expect(areaOf(one('plain')).height, areaOf(one('field')).height);
    expect(
      web.window.getComputedStyle(all('[data-half]').first).fontSize,
      '16px',
    );
  });

  testClient('numbers beside each other share the room', (tester) async {
    final Bench bench = Bench(
      tester,
      () => _line(200, [
        for (final String name in ['x', 'y', 'z'])
          WorkNumber(id: name, value: 1, label: name, onChanged: (_) {}),
      ]),
    );
    await bench.show();
    final web.DOMRect line = areaOf(one('line'));
    expect(
      areaOf(one('z').parentElement!).right,
      lessThanOrEqualTo(line.right),
    );
    expect(areaOf(one('x').parentElement!).height, 28);
  });

  testClient('a select is as high as the fields beside it', (tester) async {
    final Bench bench = Bench(
      tester,
      () => _line(300, [
        WorkNumber(id: 'number', value: 1, label: 'Speed', onChanged: (_) {}),
        ArcaneSelect(
          id: 'select',
          ariaLabel: 'Order',
          value: 'a',
          options: const [ArcaneSelectOption(label: 'Name', value: 'a')],
          onChanged: (_) {},
        ),
      ]),
    );
    await bench.show();
    expect(
      areaOf(one('select')).height,
      areaOf(one('number').parentElement!).height,
    );
  });

  testClient('a long name in a select stays in one line and has a tip', (
    tester,
  ) async {
    const String long = 'Mining and building in the northern mountains';
    String? value = long;
    // Each control may shrink no further than its content does.
    StyledBox cell(Widget control) => _line(160, [
      StyledBox(styles: const [BoxStyle(grow: 1)], children: [control]),
      const StyledBox(styles: [BoxStyle(width: Length.px(20), shrink: 0)]),
    ]);
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        children: [
          cell(
            ArcaneSelect(
              id: 'select',
              ariaLabel: 'Preset',
              fullWidth: true,
              placeholder: 'Choose what the players do',
              value: value,
              options: const [
                ArcaneSelectOption(label: long, value: long),
                ArcaneSelectOption(label: 'Short', value: 'Short'),
              ],
              onChanged: (_) {},
            ),
          ),
          cell(
            ArcaneCombobox<String>(
              id: 'search',
              ariaLabel: 'Preset',
              placeholder: 'Choose what the players do',
              value: value,
              options: const [
                ComboboxOption<String>(label: long, value: long),
                ComboboxOption<String>(label: 'Short', value: 'Short'),
              ],
              onChanged: (_) {},
            ),
          ),
        ],
      ),
    );
    await bench.show();
    const List<String> ids = ['select', 'search-trigger'];
    for (final String id in ids) {
      expect(areaOf(one(id)).width, lessThanOrEqualTo(134), reason: id);
      final web.HTMLElement words = all('span', one(id)).first;
      expect(words.textContent, long, reason: id);
      _hover(words);
      expect(words.title, long, reason: id);
    }
    final List<double> high = [
      for (final String id in ids) areaOf(one(id)).height,
    ];
    await bench.change(() => value = 'Short');
    for (final (int i, String id) in ids.indexed) {
      expect(areaOf(one(id)).height, high[i], reason: id);
      final web.HTMLElement words = all('span', one(id)).first;
      _hover(words);
      expect(words.title, isEmpty, reason: id);
    }

    // No list has the words of a prompt, so it shows them all.
    await bench.change(() => value = null);
    for (final (int i, String id) in ids.indexed) {
      expect(areaOf(one(id)).height, greaterThan(high[i]), reason: id);
      expect(one(id).scrollHeight, one(id).clientHeight, reason: id);
    }
  });

  testClient('a control stays in its cell of a setting', (tester) async {
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        styles: const [BoxStyle(width: Length.px(320))],
        children: [
          WorkProperties(
            children: [
              WorkProperty(
                label: 'Items',
                control: const StyledBox(
                  id: 'wide',
                  styles: [BoxStyle(width: Length.px(600))],
                  children: [TextRun('wide')],
                ),
                tools: [
                  IconButton(
                    id: 'more',
                    icon: ArcaneIcon.plus(),
                    tooltip: 'More',
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
    await bench.show();
    final web.DOMRect more = areaOf(one('more'));
    for (final double x in [more.left, more.right + 2]) {
      expect(
        web.document.elementFromPoint(x, more.top + 10)?.id,
        isNot('wide'),
      );
    }
    expect(areaOf(one('wide')).right, greaterThan(more.right));
  });

  testClient('the mark with the tip leaves the buttons beside it alone', (
    tester,
  ) async {
    useFinger();
    bool mirrored = false;
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        styles: const [BoxStyle(width: Length.px(360))],
        children: [
          WorkProperties(
            children: [
              WorkProperty(
                label: 'Max health',
                tip: 'Half hearts',
                onReset: () {},
                control: WorkNumber(value: 20, onChanged: (_) {}),
              ),
            ],
          ),
        ],
      ),
    );
    for (mirrored in [false, true]) {
      await bench.show(mirrored: mirrored);
      applyFingerRules();
      await frames(3);
      final web.DOMRect tip = areaOf(all('[role=note]').single);
      final web.DOMRect reset = areaOf(
        all('button[aria-label^="Reset"]').single,
      );
      expect((tip.width, tip.height), (44, 44));
      expect(reset.width, greaterThanOrEqualTo(44));
      expect(_overlap(tip, reset), isFalse);
    }
  });

  testClient('three numbers arrive in three fields at once', (tester) async {
    final List<double?> place = [1, 2, 3];
    late final Bench bench;
    bench = Bench(
      tester,
      () => _line(300, [
        for (final (int i, String letter) in ['X', 'Y', 'Z'].indexed)
          WorkNumber(
            id: letter,
            label: 'Place $letter',
            letter: letter,
            value: place[i],
            onChanged: (value) => bench.change(() => place[i] = value),
            onPaste: (text) {
              final List<String> words = text.split(' ');
              if (words.length != 3) return false;
              bench.change(() {
                for (int i = 0; i < 3; i++) {
                  place[i] = WorkNumber.read(words[i]);
                }
              });
              return true;
            },
          ),
      ]),
    );
    await bench.show();
    final web.HTMLInputElement field = one('Y') as web.HTMLInputElement;
    expect(field.parentElement!.textContent, 'Y');
    expect(field.getAttribute('aria-label'), 'Place Y');
    field.focus();
    expect(await _paste(field, '12 64.5 -8'), isTrue);
    expect(place, [12, 64.5, -8]);
    expect(
      [
        for (final String id in ['X', 'Y', 'Z']) _value(id),
      ],
      ['12', '64.5', '-8'],
    );
    expect(await _paste(field, '7'), isFalse);
  });

  testClient('a group takes a new name in its place', (tester) async {
    String name = 'Flight';
    bool open = true;
    int made = 0;
    late final Bench bench;
    bench = Bench(
      tester,
      () => WorkGroup(
        id: 'group',
        label: name,
        open: open,
        onToggle: (next) => bench.change(() => open = next),
        onRename: (next) => bench.change(() => name = next),
        builder: () => _Counted(() => made++),
      ),
    );
    await bench.show();
    one('group').focus();
    expect(await key('F2'), isTrue);
    await frames(3);
    final web.HTMLInputElement field =
        web.document.activeElement! as web.HTMLInputElement;
    expect((field.value, field.getAttribute('aria-label')), ('Flight', 'Name'));
    field.value = 'Fall';
    field.dispatchEvent(
      web.InputEvent('input', web.InputEventInit(bubbles: true)),
    );
    expect(await key('Enter'), isTrue);
    await frames(3);
    expect((name, open, focused, made), ('Fall', true, 'group', 1));
    expect(one('group').textContent, endsWith('Fall'));
  });

  testClient('a flat text has no frame until it is used', (tester) async {
    final Bench bench = Bench(
      tester,
      () => WorkText(
        id: 'text',
        label: 'Description',
        value: 'Falls slowly',
        flat: true,
        onChanged: (_) {},
      ),
    );
    await bench.show();
    final web.HTMLElement frame =
        one('text').closest('.ab-caret')! as web.HTMLElement;
    String line() =>
        web.window.getComputedStyle(frame).getPropertyValue('border-top-color');
    final double height = areaOf(frame).height;
    expect(line(), 'rgba(0, 0, 0, 0)');
    one('text').focus();
    await frames(20);
    expect(line(), isNot('rgba(0, 0, 0, 0)'));
    expect(areaOf(frame).height, height);
  });

  testClient('an option that is off says why', (tester) async {
    int value = 0;
    late final Bench bench;
    bench = Bench(
      tester,
      () => WorkChoice<int>(
        id: 'mode',
        label: 'Mode',
        value: value,
        options: const [
          WorkOption(0, 'Off'),
          WorkOption(1, 'On', disabledBecause: 'Needs Folia'),
          WorkOption(2, 'Auto'),
        ],
        onChanged: (next) => bench.change(() => value = next),
      ),
    );
    await bench.show();
    _options.first.focus();
    expect(await key('ArrowRight'), isTrue);
    await frames(3);
    final web.Element on = web.document.activeElement!;
    expect((on.textContent, on.getAttribute('aria-disabled')), ('On', 'true'));
    expect(value, 0);
    final String? described = on.getAttribute('aria-describedby');
    expect(one(described!).textContent, 'Needs Folia');
    (on as web.HTMLElement).click();
    await frames();
    expect(value, 0);
    await key('ArrowRight');
    expect(value, 2);
  });
}

String _value(String id) => (one(id) as web.HTMLInputElement).value;

/// Pastes [text] and returns whether the page took it.
Future<bool> _paste(web.HTMLElement field, String text) async {
  final web.ClipboardEvent event = web.ClipboardEvent(
    'paste',
    web.ClipboardEventInit(
      clipboardData: web.DataTransfer()..setData('text/plain', text),
      bubbles: true,
      cancelable: true,
    ),
  );
  field.dispatchEvent(event);
  await frames(3);
  return event.defaultPrevented;
}

/// Tells when it is made.
class _Counted extends StatefulWidget {
  final VoidCallback onMade;
  const _Counted(this.onMade);
  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState extends State<_Counted> {
  @override
  void initState() {
    super.initState();
    widget.onMade();
  }

  @override
  Widget build(BuildContext context) => const TextRun('inside');
}
