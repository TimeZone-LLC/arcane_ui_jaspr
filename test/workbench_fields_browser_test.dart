@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/finger.dart';
import 'support/live_page.dart';

List<web.DOMRect> _rects(web.Range range) {
  final web.DOMRectList found = range.getClientRects();
  return [for (int i = 0; i < found.length; i++) found.item(i)!];
}

web.HTMLElement _role(String role) => all('[role=$role]').single;
String _value(String id) => (one(id) as web.HTMLInputElement).value;

/// Types over the whole field, as a keyboard does.
Future<void> _type(String id, String text) async {
  one(id).focus();
  final web.Element box = one(id);
  if (box.isA<web.HTMLInputElement>()) {
    (box as web.HTMLInputElement).select();
  } else {
    (box as web.HTMLTextAreaElement).select();
  }
  web.document.execCommand('insertText', false, text);
  await frames();
}

Future<void> _leave() async {
  (web.document.activeElement! as web.HTMLElement).blur();
  await frames(3);
}

void main() {
  testClient('a number shows its problem and lets go of it', (tester) async {
    double? value = 24;
    String? problem;
    late final Bench bench;
    bench = Bench(
      tester,
      () => WorkProperty(
        label: 'Text size',
        controlId: 'size',
        problem: problem,
        lit: value,
        control: WorkNumber(
          id: 'size',
          value: value,
          min: 8,
          max: 64,
          unit: 'px',
          onProblem: (next) => bench.change(() => problem = next),
          onChanged: (next) => bench.change(() => value = next),
        ),
      ),
    );
    await bench.show();
    final web.HTMLElement field = one('size');
    expect(field.getAttribute('aria-label'), 'Text size');
    expect(field.getAttribute('aria-valuetext'), '24 px');
    expect(areaOf(field.parentElement!).height, 28);

    await _type('size', '99');
    expect(problem, 'At most 64');
    expect(_value('size'), '99');
    expect(field.getAttribute('aria-invalid'), 'true');
    expect(one('size-problem').textContent, problem);
    expect(field.getAttribute('aria-describedby'), 'size-problem');
    await _leave();
    expect((_value('size'), problem, value), ('24', null, 24));

    field.focus();
    expect(await key('ArrowUp', shift: true), isTrue);
    expect((_value('size'), value), ('34', 34));
    field.dispatchEvent(
      web.WheelEvent(
        'wheel',
        web.WheelEventInit(deltaY: 100, bubbles: true, cancelable: true),
      ),
    );
    await frames();
    expect(value, 34);
  });

  testClient('a problem of a setting marks every kind of field', (
    tester,
  ) async {
    const List<ArcaneSelectOption> rules = [
      ArcaneSelectOption(label: 'All', value: 'all'),
      ArcaneSelectOption(label: 'None', value: 'none'),
    ];
    // Each with what a screen reader hears it from and what has the edge.
    final Map<Widget, (String heard, String edged)> fields = {
      WorkNumber(id: 'field', value: 2, onChanged: (_) {}): (
        '#field',
        'div:has(>#field)',
      ),
      WorkText(id: 'field', value: 'a', onChanged: (_) {}): (
        '#field',
        'div:has(>div>#field)',
      ),
      WorkColor(id: 'field', value: const Color(0xff336699), onChanged: (_) {}):
          ('#field', 'div:has(>#field)'),
      WorkChoice<int>(
        value: 0,
        options: const [WorkOption(0, 'On join'), WorkOption(1, 'Never')],
        onChanged: (_) {},
      ): (
        '[role=radiogroup]',
        '[role=radiogroup]',
      ),
      TextInput(id: 'field', value: 'a', onChanged: (_) {}): (
        '#field',
        '#field',
      ),
      StyledBox(
        children: [ArcaneSelect(id: 'field', options: rules, value: 'all')],
      ): (
        '#field',
        '#field',
      ),
      const StyledBox(
        children: [ToggleSwitch(id: 'field', value: true, label: '')],
      ): (
        '#field',
        '[data-switch]',
      ),
      ArcaneCombobox<String>(
        triggerId: 'field',
        options: const [ComboboxOption(label: 'All', value: 'all')],
        value: 'all',
        onChanged: (_) {},
      ): (
        '#field',
        '#field',
      ),
      ArcaneDatePicker(value: null, onChanged: (_) {}): (
        '[aria-haspopup=dialog]',
        '[aria-haspopup=dialog]',
      ),
    };
    for (final MapEntry(key: Widget field, value: (String heard, String edged))
        in fields.entries) {
      String? problem;
      final Bench bench = Bench(
        tester,
        () => WorkProperty(
          label: 'Rule',
          controlId: 'field',
          problem: problem,
          control: field,
        ),
      );
      await bench.show();
      final String name = '${field.runtimeType}';
      web.HTMLElement one(String selector) => all(selector).first;
      expect(one(heard).getAttribute('aria-invalid'), isNull, reason: name);
      one(heard).focus();
      final web.Element? reached = web.document.activeElement;
      await bench.change(() => problem = 'Not allowed');
      expect(one(heard).getAttribute('aria-invalid'), 'true', reason: name);
      expect(
        one(heard)
            .getAttribute('aria-describedby')!
            .split(' ')
            .where((String id) => id == 'field-problem'),
        hasLength(1),
        reason: name,
      );
      expect(web.document.activeElement, reached, reason: name);
      final web.CSSStyleDeclaration look = web.window.getComputedStyle(
        one(edged),
      );
      final String red = web.window
          .getComputedStyle(one('#field-problem'))
          .color;
      expect(
        '${look.borderTopColor} ${look.boxShadow}',
        contains(red),
        reason: name,
      );
      await bench.change(() => problem = null);
      expect(one(heard).getAttribute('aria-invalid'), isNull, reason: name);
    }
  });

  testClient('a number without an end names its value', (tester) async {
    await Bench(
      tester,
      () => WorkNumber(
        id: 'size',
        value: 5,
        min: 1,
        unit: 's',
        onChanged: (_) {},
      ),
    ).show();
    final web.HTMLElement field = one('size');
    expect(field.getAttribute('aria-valuenow'), '5');
    expect(field.getAttribute('aria-valuemin'), '1');
    expect(field.hasAttribute('aria-valuemax'), isFalse);
    expect(field.getAttribute('aria-valuetext'), '5 s');
  });

  testClient('a setting lights once for a new value and not for none', (
    tester,
  ) async {
    int? value = 1;
    final Bench bench = Bench(
      tester,
      () => WorkProperty(
        id: 'row',
        label: 'Size',
        lit: value,
        control: const SizedBox.shrink(),
      ),
    );
    await bench.show();
    int lights() =>
        one('row')
            .getAnimations(web.GetAnimationsOptions(subtree: true))
            .toDart
            .length;
    final double height = areaOf(one('row')).height;
    expect(lights(), 0);
    await bench.change(() => value = 2);
    expect(lights(), 1);
    expect(areaOf(one('row')).height, height);
    await until(() => lights() == 0);
    await bench.change(() => value = null);
    expect(lights(), 0);
  });

  testClient('the name of a setting keeps its words whole', (tester) async {
    windowSize(1200, 700);
    double width = 700;
    String label = 'Text size';
    late final Bench bench;
    bench = Bench(
      tester,
      () => StyledBox(
        styles: [BoxStyle(width: Length.px(width))],
        children: [
          WorkProperties(
            children: [
              WorkProperty(
                id: 'row',
                label: label,
                tip: 'How large it is.',
                changed: true,
                onReset: () {},
                control: WorkText(id: 'field', value: 'a', onChanged: (_) {}),
              ),
            ],
          ),
        ],
      ),
    );
    await bench.show();
    web.HTMLElement name() => all('span', one('row')).firstWhere(
      (box) => box.childElementCount == 0 && box.textContent == label,
    );

    web.Element frame() => one('field').parentElement!.parentElement!;

    /// The lines that each word of the name stands on.
    List<int> lines() {
      final web.Node text = name().firstChild!;
      return [
        for (final RegExpMatch word in RegExp(r'\S+').allMatches(label))
          {
            for (final web.DOMRect part in _rects(
              web.document.createRange()
                ..setStart(text, word.start)
                ..setEnd(text, word.end),
            ))
              part.top.round(),
          }.length,
      ];
    }

    // Name and control share the row two to three, and the marks follow the
    // name.
    final web.DOMRect row = areaOf(one('row'));
    expect(
      areaOf(frame()).left - row.left,
      closeTo(12 + (row.width - 34) * .4 + 10, 1),
    );
    final web.HTMLElement tip = all('[role=note]', one('row')).single;
    expect(areaOf(tip).left - areaOf(name()).right, closeTo(4, 1));
    expect(
      areaOf(tip).top + areaOf(tip).height / 2,
      closeTo(row.top + row.height / 2, 1),
    );

    for (final (double wide, String words) in [
      (360, 'Benachrichtigungs einstellung'),
      (360, 'Schaltflächenbeschriftung'),
      (330, 'Hauptmenüschaltflächenbeschriftung zeigen'),
      (290, 'Hauptmenüschaltflächenbeschriftung zeigen'),
    ]) {
      await bench.change(() => (width, label) = (wide, words));
      expect(lines(), everyElement(1), reason: '$words at $wide');
      final web.DOMRect whole = areaOf(one('row'));
      for (final web.HTMLElement part in all('*', one('row'))) {
        expect(areaOf(part).right, lessThanOrEqualTo(whole.right + .5));
      }
      expect(areaOf(frame()).width, greaterThanOrEqualTo(140));
    }
    // Only a word that is wider than the whole row breaks.
    await bench.change(() => label = 'Hauptmenü' * 6);
    expect(lines().single, greaterThan(1));
    expect(areaOf(name()).right, lessThanOrEqualTo(areaOf(one('row')).right));
  });

  testClient('tools stand beside the first line of a tall control', (
    tester,
  ) async {
    late final Bench bench;
    bool tall = false;
    bench = Bench(
      tester,
      () => WorkProperty(
        label: 'Icon',
        control: StyledBox(
          children: [
            WorkText(id: 'field', value: 'a', onChanged: (_) {}),
            if (tall)
              const StyledBox(styles: [BoxStyle(height: Length.px(60))]),
          ],
        ),
        tools: [
          IconButton(
            icon: ArcaneIcon.trash2(),
            tooltip: 'Delete',
            size: ButtonSize.iconSm,
            onPressed: () {},
          ),
        ],
      ),
    );
    await bench.show();
    double middle(web.Element box) => areaOf(box).top + areaOf(box).height / 2;
    void expectBeside() => expect(
      middle(all('[aria-label=Delete]').single),
      closeTo(middle(one('field').parentElement!), .6),
    );
    expectBeside();
    await bench.change(() => tall = true);
    expectBeside();
  });

  testClient('a choice moves its focus with the arrow keys', (tester) async {
    String value = 'left';
    late final Bench bench;
    bench = Bench(
      tester,
      () => StyledBox(
        styles: const [BoxStyle(width: Length.px(300))],
        children: [
          WorkChoice<String>(
            id: 'side',
            label: 'Side',
            value: value,
            options: const [
              WorkOption('left', 'Left'),
              WorkOption('middle', 'Middle'),
              WorkOption('right', 'Right'),
            ],
            onChanged: (next) => bench.change(() => value = next),
          ),
        ],
      ),
    );
    await bench.show(mirrored: true);
    expect(_role('radiogroup').getAttribute('aria-label'), 'Side');
    expect(areaOf(_role('radiogroup')).height, 28);
    one('side-0').focus();
    await key('ArrowLeft');
    expect((value, focused), ('middle', 'side-1'));
    expect(all('[role=radio][aria-checked=true]').single.id, 'side-1');
    expect(all('[role=radio][tabindex="0"]').single.id, 'side-1');
  });

  testClient('a choice and a switch show the chosen one alike', (tester) async {
    await Bench(
      tester,
      () => StyledBox(
        children: [
          WorkChoice<int>(
            id: 'side',
            value: 0,
            options: const [WorkOption(0, 'Left'), WorkOption(1, 'Right')],
            onChanged: (_) {},
          ),
          ToggleSwitch(value: true, label: '', onChanged: (_) {}),
        ],
      ),
    ).show();
    (String, String) colors(String selector) {
      final web.CSSStyleDeclaration style = web.window.getComputedStyle(
        all(selector).first,
      );
      return (style.backgroundColor, style.color);
    }

    final (String, String) chosen = colors('[data-half=true]');
    expect(colors('#side-0 span'), chosen);
    expect(colors('#side-1 span'), isNot(chosen));
    one('side-0').focus();
    await key('ArrowRight');
    await key('ArrowLeft');
    final web.CSSStyleDeclaration focused = web.window.getComputedStyle(
      one('side-0'),
    );
    expect(focused.outlineColor, chosen.$2);
  });

  testClient('a choice of icons is one stop of the Tab key', (tester) async {
    final Bench bench = Bench(
      tester,
      () => WorkChoice<int>(
        label: 'Side',
        value: 1,
        iconsOnly: true,
        options: const [
          WorkOption(0, 'Left', icon: ArcaneIcon.textAlignStart),
          WorkOption(1, 'Right', icon: ArcaneIcon.textAlignEnd),
        ],
        onChanged: (_) {},
      ),
    );
    await bench.show();
    final web.HTMLElement stop = all('[tabindex="0"]').single;
    expect(stop.getAttribute('aria-label'), 'Right');
    expect(all('[aria-description]'), isEmpty);
  });

  testClient('controls of one row have the same letters under a finger', (
    tester,
  ) async {
    void nothing([Object? _]) {}
    windowSize(1200, 700);
    final Map<String, (Widget, String)> controls = {
      'button': (
        Button(label: 'Preset', size: ButtonSize.sm, onPressed: nothing),
        'button',
      ),
      'large button': (Button(label: 'Save', onPressed: nothing), 'button'),
      'menu': (
        ArcaneDropdownMenu(
          trigger: const Button(label: 'Sort', size: ButtonSize.sm),
          items: [MenuItemAction(label: 'Name', onSelect: nothing)],
        ),
        'button',
      ),
      'select': (
        ArcaneSelect(
          options: const [ArcaneSelectOption(label: 'All', value: 'all')],
          value: 'all',
          onChanged: nothing,
        ),
        '[data-select-trigger]',
      ),
      'combobox': (
        ArcaneCombobox<int>(
          options: const [ComboboxOption(value: 0, label: 'English')],
          value: 0,
          onChanged: nothing,
        ),
        '[data-combobox-trigger]',
      ),
      'date': (ArcaneDatePicker(onChanged: nothing), 'button'),
      'text': (TextInput(value: 'Text', onChanged: nothing), 'input'),
      'switch': (
        ToggleSwitch(value: true, label: '', onChanged: nothing),
        '[data-half]',
      ),
      'toggles': (
        ArcaneToggleGroup(
          items: [ToggleGroupItem.text('a', label: 'All')],
          value: 'a',
          onChanged: nothing,
        ),
        'button',
      ),
      'choice': (
        WorkChoice<int>(
          options: const [WorkOption(0, 'One'), WorkOption(1, 'Two')],
          value: 0,
          onChanged: nothing,
        ),
        '[role=radio] span',
      ),
      'tool': (
        WorkToolButton(
          WorkTool(
            'Run',
            icon: ArcaneIcon.play,
            words: true,
            onPressed: nothing,
          ),
        ),
        'button',
      ),
      'search': (
        WorkSearch(label: 'Search', value: '', onChanged: nothing),
        'input',
      ),
      'field': (WorkText(value: 'a', onChanged: nothing), 'input'),
    };
    await Bench(
      tester,
      () => StyledBox(
        children: [
          for (final MapEntry(:String key, :(Widget, String) value)
              in controls.entries)
            StyledBox(id: key, children: [value.$1]),
          ArcaneAlert.info(
            message: 'Saved',
            action: Button(
              id: 'message',
              label: 'Show',
              size: ButtonSize.sm,
              onPressed: nothing,
            ),
          ),
          StyledBox(
            tag: BoxTag.footer,
            children: [
              WorkBar.footer(
                end: [
                  Button(
                    id: 'foot',
                    label: 'Keys',
                    size: ButtonSize.sm,
                    onPressed: nothing,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ).show();
    useFinger();
    applyFingerRules();
    await frames(3);
    String letters(web.Element box) =>
        web.window.getComputedStyle(box).fontSize;
    expect(
      {
        for (final MapEntry(:String key, :(Widget, String) value)
            in controls.entries)
          key: letters(all(value.$2, one(key)).first),
      },
      {for (final String key in controls.keys) key: '16px'},
    );
    for (final (String id, String size) in [
      ('foot', '12px'),
      ('message', '13px'),
    ]) {
      expect(letters(one(id)), size, reason: 'as the words beside $id');
    }
  });

  testClient('a choice is a select while its words have no room', (
    tester,
  ) async {
    double width = 400;
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        styles: [BoxStyle(width: Length.px(width))],
        children: [
          WorkChoice<int>(
            id: 'when',
            label: 'When',
            value: 0,
            options: const [
              WorkOption(0, 'When the player joins'),
              WorkOption(1, 'When a command runs'),
            ],
            onChanged: (_) {},
          ),
        ],
      ),
    );
    await bench.show();
    expect(all('[role=radio]'), hasLength(2));
    await bench.change(() => width = 160);
    await until(() => all('[role=radio]').isEmpty);
    expect(areaOf(one('when')).width, lessThanOrEqualTo(160));
    expect(one('when').textContent, contains('When the player joins'));
    await bench.change(() => width = 400);
    await until(() => all('[role=radio]').length == 2);
  });

  testClient('the picker of a color opens beside it and gives back the focus', (
    tester,
  ) async {
    Color? value = const Color(0xffffaa00);
    int settled = 0;
    late final Bench bench;
    bench = Bench(
      tester,
      () => WorkProperty(
        label: 'Glow',
        controlId: 'glow',
        control: WorkColor(
          id: 'glow',
          value: value,
          swatches: const [WorkSwatch(Color(0xff55ffff), 'Aqua')],
          onSettled: () => settled++,
          onChanged: (next) => bench.change(() => value = next),
        ),
      ),
    );
    await bench.show();
    final web.HTMLElement swatch = all('button').first;
    expect(swatch.getAttribute('aria-label'), 'Glow: Choose a color');
    click(swatch.id);
    await until(() => focused.endsWith('-area'));
    final web.DOMRect picker = areaOf(_role('dialog'));
    expect(picker.top, greaterThanOrEqualTo(areaOf(swatch).bottom));

    await key('ArrowLeft');
    expect(WorkColor.write(value!), '#FFAB03');
    expect(settled, 1);
    expect(
      web.document.activeElement!.getAttribute('aria-valuetext'),
      'Saturation 99%, brightness 100%',
    );

    final web.HTMLElement area = one(focused);
    final web.DOMRect plane = areaOf(area);
    point('pointerdown', plane.left + 1, plane.bottom - 1, box: area);
    point('pointermove', plane.left - 40, plane.bottom + 40, box: area);
    point('pointerup', plane.left - 40, plane.bottom + 40, box: area);
    await frames(3);
    expect(value!.value, 0xff000000);
    expect(settled, 2);
    expect(_value('glow'), '#000000');

    // Black has kept the hue that it came from.
    await key('PageUp');
    await key('End');
    expect(_hueOf(value!), closeTo(40, 3));

    click(all('[aria-label="Aqua, #55FFFF"]').single.closestId);
    await frames();
    expect(value!.value, 0xff55ffff);
    expect(await key('Escape'), isTrue);
    await frames(3);
    expect(all('[role=dialog]'), isEmpty);
    expect(focused, swatch.id);
  });

  testClient('suggestions stay with the caret and in the window', (
    tester,
  ) async {
    String text = '';
    final CaretControl control = CaretControl();
    late final Bench bench;
    String word() => text.split(' ').last;
    bench = Bench(
      tester,
      () => StyledBox(
        styles: const [
          BoxStyle(
            position: BoxPosition.fixed,
            right: Length.zero,
            bottom: Length.zero,
            width: Length.px(200),
          ),
        ],
        children: [
          WorkSuggest<String>(
            label: 'Tags',
            word: word(),
            at: () => control.area,
            matches: [
              if (word().startsWith('<'))
                for (final String tag in ['<gold>', '<green>', '<gray>'])
                  if (tag.startsWith(word()))
                    WorkMatch(tag, tag, note: 'A color'),
            ],
            onChosen: (tag) {
              final CaretText now = control.value!;
              control.edit(
                now.replace(now.caret - word().length, now.caret, tag),
              );
            },
            builder: (onKey, semantics) => WorkText(
              id: 'title',
              label: 'Title',
              value: text,
              control: control,
              onKey: onKey,
              semantics: semantics,
              onChanged: (next) => bench.change(() => text = next),
            ),
          ),
        ],
      ),
    );
    await bench.show();
    await _type('title', 'say it all to <g');
    await until(() => all('[role=option]').length == 3);
    await frames(3);
    final web.DOMRect list = areaOf(_role('listbox'));
    expect(list.right, lessThanOrEqualTo(web.window.innerWidth));
    expect(list.bottom, lessThanOrEqualTo(control.area!.top));
    expect(_role('status').textContent, '3 matches');
    expect(
      one('title').getAttribute('aria-activedescendant'),
      all('[role=option]').first.id,
    );
    expect(await key('ArrowDown'), isTrue);
    expect(await key('Enter'), isTrue);
    await frames(3);
    expect(text, 'say it all to <green>');
    expect(all('[role=option]'), isEmpty);
    expect(focused, 'title');
  });

  testClient('a value that arrives later leaves the letters in their order', (
    tester,
  ) async {
    final Map<String, String> texts = {
      for (final String id in ['words', 'lines', 'search', 'input']) id: 'a',
    };
    int builds = 0;
    late final Bench bench;
    // The app draws at once and holds the text only once it is stored.
    void Function(String) late(String id) => (next) {
      bench.change(() => builds++);
      Timer(
        const Duration(milliseconds: 60),
        () => bench.change(() => texts[id] = next),
      );
    };
    bench = Bench(
      tester,
      () => StyledBox(
        children: [
          WorkText(
            id: 'words',
            value: texts['words']!,
            onChanged: late('words'),
          ),
          WorkText(
            id: 'lines',
            value: texts['lines']!,
            maxLines: 3,
            onChanged: late('lines'),
          ),
          WorkSearch(
            id: 'search',
            label: 'Search',
            value: texts['search']!,
            onChanged: late('search'),
          ),
          TextInput(
            id: 'input',
            value: texts['input']!,
            onChanged: late('input'),
          ),
        ],
      ),
    );
    await bench.show();
    String shown(String id) {
      final web.HTMLElement box = one(id);
      return box.isA<web.HTMLInputElement>()
          ? (box as web.HTMLInputElement).value
          : (box as web.HTMLTextAreaElement).value;
    }

    for (final String id in texts.keys) {
      await _type(id, 'a');
      for (final String letter in 'bcdefg'.split('')) {
        web.document.execCommand('insertText', false, letter);
        await frames();
      }
      expect(shown(id), 'abcdefg', reason: id);
      await until(() => texts[id] == 'abcdefg', reason: id);
      await frames(3);
      expect(shown(id), 'abcdefg', reason: id);
    }
    expect(builds, greaterThan(20));
  });

  testClient('a chosen word stays while the app stores it', (tester) async {
    String text = '';
    final CaretControl control = CaretControl();
    late final Bench bench;
    bench = Bench(
      tester,
      () => WorkSuggest<String>(
        label: 'Tags',
        word: control.value?.text ?? text,
        matches: const [WorkMatch('gold', 'gold'), WorkMatch('gray', 'gray')],
        onChosen: (tag) => control.edit(control.value!.replace(0, 1, tag)),
        builder: (onKey, semantics) => WorkText(
          id: 'title',
          value: text,
          control: control,
          onKey: onKey,
          semantics: semantics,
          onChanged: (next) {
            bench.change(() {});
            Timer(
              const Duration(milliseconds: 60),
              () => bench.change(() => text = next),
            );
          },
        ),
      ),
    );
    await bench.show();
    await _type('title', 'g');
    await until(() => all('[role=option]').length == 2);
    expect(await key('Enter'), isTrue);
    await frames(1);
    expect(_value('title'), 'gold');
    web.document.execCommand('insertText', false, ' x');
    await frames();
    expect(_value('title'), 'gold x');
    await until(() => text == 'gold x');
    await frames(3);
    expect(_value('title'), 'gold x');
  });

  testClient('a press in the suggestions keeps the focus in the field', (
    tester,
  ) async {
    String text = 'd';
    late final Bench bench;
    bench = Bench(
      tester,
      () => WorkSuggest<String>(
        label: 'Items',
        word: text,
        matches: const [WorkMatch('stone', 'Stone'), WorkMatch('dirt', 'Dirt')],
        onChosen: (one) => bench.change(() => text = one),
        builder: (onKey, semantics) => WorkText(
          id: 'item',
          label: 'Item',
          value: text,
          onKey: onKey,
          semantics: semantics,
          onChanged: (next) => bench.change(() => text = next),
        ),
      ),
    );
    await bench.show();
    one('item').focus();
    await until(() => all('[role=option]').length == 2);
    expect(one('item').getAttribute('role'), 'combobox');
    final web.HTMLElement row = all('[role=option]').last;
    final web.MouseEvent down = web.MouseEvent(
      'mousedown',
      web.MouseEventInit(bubbles: true, cancelable: true),
    );
    row.dispatchEvent(down);
    expect(down.defaultPrevented, isTrue);
    click(row.id);
    await frames(3);
    expect(text, 'dirt');
    expect(all('[role=option]'), isEmpty);
  });

  testClient('code is indented with Tab until Escape lets go of it', (
    tester,
  ) async {
    String text = '{\n"a": 1\n}';
    final CaretControl control = CaretControl();
    late final Bench bench;
    bench = Bench(
      tester,
      () => WorkCode(
        id: 'code',
        label: 'Source',
        text: text,
        control: control,
        coloring: jsonColoring,
        maxLines: 8,
        problems: const [WorkProblem.at('Not a number', line: 2, column: 6)],
        onChanged: (next) => bench.change(() => text = next),
      ),
    );
    await bench.show(mirrored: true);
    control.goTo(2);
    await frames();
    expect(focused, 'code');
    expect(await key('Tab'), isTrue);
    expect(text, '{\n  "a": 1\n}');
    expect(await key('Escape'), isTrue);
    expect(await key('Tab'), isFalse);

    // Always from the left, with the numbers before the text.
    final web.DOMRect side = areaOf(all('.ab-caret-side').single);
    expect(side.left, lessThan(control.areaAt(0)!.left));
    expect(all('.ab-caret-side [data-flag]').single.textContent, '2');
    final String said = one('code')
        .getAttribute('aria-describedby')!
        .split(' ')
        .map((id) {
          return web.document.getElementById(id)?.textContent ?? '';
        })
        .join(' ');
    expect(said, contains('Press Escape and then Tab'));

    web.document.execCommand('undo');
    await frames(3);
    expect(text, '{\n"a": 1\n}');
  });

  testClient('a search in code marks and counts what it finds', (tester) async {
    final String text = [
      for (int i = 0; i < 300; i++) i % 100 == 50 ? 'here' : 'line',
    ].join('\n');
    final CaretControl control = CaretControl();
    final Bench bench = Bench(
      tester,
      () => StyledBox(
        styles: const [
          BoxStyle(
            display: BoxDisplay.flex,
            direction: FlexDirection.column,
            height: Length.px(200),
          ),
        ],
        children: [
          WorkCode(
            id: 'code',
            label: 'Source',
            text: text,
            control: control,
            readOnly: true,
            onChanged: (_) {},
          ),
        ],
      ),
    );
    await bench.show();
    one('code').focus();
    expect(await key('f', control: true), isTrue);
    await until(() => focused.endsWith('-find'));
    await _type(focused, 'HERE');
    final web.HTMLElement search = _role('search');
    expect(search.textContent, contains('1 of 3'));
    expect(control.value!.line, 50);
    await key('Enter');
    await until(() => control.area != null);
    expect(control.value!.line, 150);
    expect(search.textContent, contains('2 of 3'));
    expect(focused, endsWith('-find'));
    await key('Escape');
    await until(() => focused == 'code');
    expect(control.value!.selected, 'here');
  });
}

extension on web.HTMLElement {
  /// The id of the box, which gets one if it had none.
  String get closestId => id.isEmpty ? id = 'found' : id;
}

/// The hue of a color between red and yellow.
double _hueOf(Color color) =>
    (color.green - color.blue) / (color.red - color.blue) * 60;
