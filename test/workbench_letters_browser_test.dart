@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/finger.dart';
import 'support/live_page.dart';

double _lettersOf(web.Element box) => double.parse(
  web.window.getComputedStyle(box).fontSize.replaceAll('px', ''),
);

/// The size of the letters of every text on the page, in its order.
List<(String, double)> _letters() => [
  for (final web.HTMLElement box in all('.arcane-ui *'))
    if (box.checkVisibility())
      for (int i = 0; i < box.childNodes.length; i++)
        if (box.childNodes.item(i)! case final web.Node node
            when node.nodeType == 3 &&
                node.textContent!.contains(RegExp('[A-Za-z0-9]')))
          (node.textContent!.trim(), _lettersOf(box)),
];

/// The reader asks the browser for letters of [size] in place of 16 pixels.
Future<void> _reads(double size) async {
  final web.HTMLElement root = web.document.documentElement! as web.HTMLElement;
  root.style.fontSize = '${size}px';
  addTearDown(() => root.style.removeProperty('font-size'));
  await frames(3);
}

void _nothing([Object? _]) {}

void main() {
  testClient('the letters of the kit follow the text size of the browser', (
    tester,
  ) async {
    await Bench(
      tester,
      () => StyledBox(
        children: [
          const WorkBar(
            start: [
              WorkCount(12),
              WorkTools([WorkTool('Undo', onPressed: _nothing)]),
            ],
          ),
          WorkSearch(
            label: 'Search',
            value: 'a',
            matches: 3,
            onChanged: _nothing,
          ),
          WorkText(id: 'words', value: 'Lobby', onChanged: _nothing),
          WorkText(id: 'code', value: 'a = 1', code: true, onChanged: _nothing),
          WorkNumber(id: 'far', value: 4, unit: 'px', onChanged: _nothing),
          const WorkChoice<int>(
            options: [WorkOption(0, 'Low'), WorkOption(1, 'High')],
            value: 0,
            onChanged: _nothing,
          ),
          WorkProperties(
            children: [
              WorkGroup(
                label: 'Place',
                summary: '4 blocks',
                open: true,
                onToggle: _nothing,
                builder: () => const WorkProperties(
                  depth: 1,
                  children: [
                    WorkProperty(
                      label: 'Height',
                      note: 'Above the ground',
                      problem: 'Too high',
                      control: TextRun('4'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const WorkEmpty(title: 'No boards', reason: 'Add one'),
          const WorkLoading('Loads', detail: '2 of 3', after: Duration.zero),
          const StyledBox(
            id: 'foot',
            children: [
              WorkBar.footer(end: [TextRun('Saved')]),
            ],
          ),
        ],
      ),
    ).show();
    final List<(String, double)> before = _letters();
    final double foot = areaOf(one('foot')).height;
    expect(before.length, greaterThan(15));
    await _reads(32);
    final List<(String, double)> after = _letters();
    expect(
      [for (final (String text, _) in after) text],
      [for (final (String text, _) in before) text],
    );
    expect(after, [
      for (final (String text, double size) in before) (text, size * 2),
    ]);
    for (final String field in ['words', 'code', 'far']) {
      final web.Element box = one(field);
      expect(
        areaOf(box).height,
        greaterThanOrEqualTo(_lettersOf(box) * 1.25),
        reason: field,
      );
    }
    expect(areaOf(one('foot')).height, closeTo(foot * 2, 1));
  });

  testClient('a notice has one size of letters under a finger', (tester) async {
    windowSize(390, 700);
    useFinger();
    await Bench(
      tester,
      () => WorkNotices([
        WorkNotice(
          id: 'lost',
          tone: WorkTone.problem,
          text: 'Connection lost',
          actions: [
            WorkAction('Load again', _nothing),
            WorkAction('Keep mine', _nothing),
          ],
        ),
        const WorkNotice(id: 'old', tone: WorkTone.warning, text: 'Old'),
      ]),
    ).show();
    await until(() => all('[role=alert]').isNotEmpty);
    applyFingerRules();
    await frames(3);
    expect(_letters(), [
      ('Connection lost', 13),
      ('Load again', 13),
      ('Keep mine', 13),
      ('1 more', 13),
    ]);
  });

  testClient('an action of a notice that is at work keeps its place', (
    tester,
  ) async {
    bool busy = false, done = false;
    int runs = 0;
    final Bench bench = Bench(
      tester,
      () => WorkFrame(
        toolbar: const WorkBar(),
        notice: WorkNotices([
          if (!done)
            WorkNotice(
              id: 'changed',
              tone: WorkTone.warning,
              text: 'Not saved',
              actions: [
                WorkAction('Save', () => runs++, busy: busy),
                WorkAction('Show', _nothing),
              ],
            ),
        ]),
        content: const TextRun('Work'),
      ),
    );
    await bench.show();
    await until(() => all('[role=status] button').length == 2);
    web.HTMLElement save() => all('[role=status] button').first;
    save()
      ..focus()
      ..click();
    expect(runs, 1);
    final double width = areaOf(save()).width;
    await bench.change(() => busy = true);
    expect(save().getAttribute('aria-busy'), 'true');
    expect(save().textContent, 'Save');
    expect(areaOf(save()).width, width);
    save().click();
    expect(runs, 1);
    await bench.change(() => busy = false);
    expect(save().getAttribute('aria-busy'), isNull);
    save().click();
    expect(runs, 2);
    await bench.change(() => busy = true);
    await bench.change(() => done = true);
    await until(() => focused == WorkFrame.workId, reason: focused);
  });

  testClient('a prompt has the same strokes in every field', (tester) async {
    String text = '';
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        children: [
          for (final (String id, bool code, int lines) in [
            ('line', false, 1),
            ('lines', false, 4),
            ('code', true, 1),
          ])
            WorkText(
              id: id,
              value: text,
              code: code,
              maxLines: lines,
              placeholder: 'Any world',
              onChanged: _nothing,
            ),
          WorkNumber(
            id: 'number',
            value: null,
            placeholder: 'Any',
            onChanged: _nothing,
          ),
        ],
      ),
    );
    await bench.show();
    String strokes(String id) => web.window
        .getComputedStyle(one(id), '::placeholder')
        .getPropertyValue('-webkit-font-smoothing');
    for (final String id in ['number', 'line', 'lines', 'code']) {
      expect(strokes(id), 'antialiased', reason: id);
    }
    // Safari keeps the emoji of a text that is there.
    await bench.change(() => text = 'lobby');
    expect(strokes('line'), 'auto');
  });

  testClient('options have the letters of their field under a finger', (
    tester,
  ) async {
    windowSize(800, 900);
    useFinger();
    await Bench(
      tester,
      () => StyledBox(
        children: [
          const ArcaneSelect(
            options: [ArcaneSelectOption(label: 'Lobby', value: 'lobby')],
            value: 'lobby',
            onChanged: _nothing,
          ),
          const ArcaneCombobox<int>(
            options: [
              ComboboxOption(
                value: 0,
                label: 'English',
                description: 'Default',
              ),
            ],
            value: 0,
            onChanged: _nothing,
          ),
          WorkSuggest<int>(
            label: 'Tags',
            word: 'g',
            matches: const [WorkMatch(0, 'gold', note: 'A color')],
            onChosen: _nothing,
            builder: (onKey, semantics) => WorkText(
              id: 'suggest',
              value: 'g',
              onKey: onKey,
              semantics: semantics,
              onChanged: _nothing,
            ),
          ),
        ],
      ),
    ).show();
    for (final (String id, String words) in [
      ('[data-select-trigger]', 'Lobby'),
      ('[data-combobox-trigger]', 'English'),
      ('#suggest', 'gold'),
    ]) {
      final web.HTMLElement field = all(id).single;
      field
        ..focus()
        ..click();
      List<web.HTMLElement> shown() => [
        for (final web.HTMLElement option in all('[role=option]'))
          if (option.checkVisibility() && option.textContent!.contains(words))
            option,
      ];
      await until(() => shown().isNotEmpty, reason: id);
      applyFingerRules();
      await frames();
      final web.HTMLElement text = [
        shown().single,
        ...all('*', shown().single),
      ].lastWhere((box) => box.textContent == words);
      expect(_lettersOf(text), 16, reason: id);
      expect(_lettersOf(field), 16, reason: id);
      await key('Escape');
      await until(() => shown().isEmpty, reason: id);
    }
  });
}
