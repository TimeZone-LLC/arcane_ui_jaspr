@TestOn('vm')
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:html/dom.dart';
import 'package:jaspr_test/server_test.dart';

import 'support/skins.dart';

Future<Document> _page(
  ServerTester tester,
  a.ArcaneTheme theme,
  List<a.Widget> children,
) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(
        data: theme,
        child: a.Collection(children: children),
      ),
    ),
  );
  return (await tester.request('/')).document!;
}

/// The declarations of a style attribute, by property.
Map<String, String> _css(Element element) => {
  for (final String line in (element.attributes['style'] ?? '').split('; '))
    if (line.indexOf(':') case final int colon when colon > 0)
      line.substring(0, colon): line.substring(colon + 1).trim(),
};

String _sheet(Document page) =>
    page.querySelectorAll('style').map((style) => style.text).join('\n');

void _nothing([Object? _, Object? _]) {}

const List<a.ComponentSize> _sizes = [
  a.ComponentSize.sm,
  a.ComponentSize.md,
  a.ComponentSize.lg,
];

void main() {
  testServer('character art takes the ink of the accent as text', (
    tester,
  ) async {
    for (final a.ArcaneTheme preset in a.ArcaneTheme.presets) {
      for (final bool dark in <bool>[false, true]) {
        final a.ArcaneTheme theme = preset.preferences(dark: dark);
        final Document page = await _page(tester, theme, const [
          a.AsciiArt('::'),
          a.Text('Read', color: a.TextColor.accent),
        ]);
        String ink(String words) => _css(
          page
              .querySelectorAll('[style]')
              .lastWhere(
                (Element part) =>
                    part.text.trim() == words &&
                    _css(part).containsKey('color'),
              ),
        )['color']!;
        expect(ink('::'), ink('Read'), reason: '${preset.name} $dark');
      }
    }
  });

  testServer('draws a ruled border without sides', (tester) async {
    final Document page = await _page(tester, skins.first.theme, const [
      a.Container(
        decoration: a.BoxDecoration(
          border: a.Border.ruled(
            color: a.Color(0xff101014),
            foot: a.Color(0xffb9b5ac),
            width: 2,
          ),
        ),
        child: a.Text('Walden'),
      ),
    ]);
    final Map<String, String> box = page
        .querySelectorAll('.arcane-ui div')
        .map(_css)
        .singleWhere((css) => css.containsKey('border-top'));
    expect(box['border-top'], startsWith('2.0px solid'));
    expect(box['border-bottom'], startsWith('1px solid'));
    expect(box['border'], isNull);
  });

  testServer('keeps a stored password out of the page', (tester) async {
    final Document page = await _page(tester, skins.first.theme, const [
      a.TextInput(
        label: 'Passphrase',
        type: a.TextInputType.password,
        value: 'walden pond',
        onChanged: _nothing,
      ),
    ]);
    expect(page.querySelector('input[type=password]'), isNotNull);
    expect(page.outerHtml, isNot(contains('walden pond')));
  });

  testServer('runs one rule under a Minimalism field and its marks', (
    tester,
  ) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        a.TextInput(
          label: 'Page',
          prefix: a.ArcaneIcon.search(),
          suffix: const a.Text('of 420'),
          onChanged: _nothing,
        ),
      ]);
      final Element? frame = page.querySelector('[data-frame]');
      expect(
        frame != null && _css(frame).containsKey('--field-line'),
        skin.family == 'minimalism',
        reason: skin.name,
      );
    }
  });

  testServer('names only faces that ship with the adapter', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, const [
        a.Text.pageTitle('Library'),
        a.Text.code('main'),
      ]);
      final String html = page.outerHtml;
      expect(
        html,
        isNot(matches(RegExp('Akzidenz|ITC ?Avant|Helvetica|Arial'))),
        reason: skin.name,
      );
      final Map<String, String> root = _css(page.querySelector('.arcane-ui')!);
      for (final String kind in ['sans', 'heading', 'control', 'mono']) {
        final List<String> stack = root['--font-$kind']!.split(', ');
        expect(
          stack[1],
          '"Arcane ${stack.first.replaceAll('"', '')}"',
          reason: '${skin.name}: a host face comes before the bundled one',
        );
      }
    }
  });

  testServer('ships every font file it names and its notice', (tester) async {
    final String sheet = _sheet(
      await _page(tester, skins.first.theme, const [a.Text('Library')]),
    );
    final Set<String> named = {
      for (final RegExpMatch match in RegExp(
        r'url\(packages/arcane_ui_jaspr/fonts/([^)]+)\)',
      ).allMatches(sheet))
        match[1]!,
    };
    final Set<String> shipped = {
      for (final FileSystemEntity file in Directory('lib/fonts').listSync())
        if (file.path.endsWith('.woff2')) file.uri.pathSegments.last,
    };
    expect(named, shipped);
    final String notices = File('lib/fonts/NOTICES.txt').readAsStringSync();
    for (final RegExpMatch match in RegExp(
      'font-family:"Arcane ([^"]+)"',
    ).allMatches(sheet)) {
      expect(notices, contains(match[1]!));
    }
  });

  testServer('sets the whole family again for a nested theme', (tester) async {
    final a.ArcaneTheme inner = skins
        .firstWhere((skin) => skin.family == 'win95')
        .theme;
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        a.Theme(data: inner, child: const a.Text('Inside')),
      ]);
      final List<Map<String, String>> roots = page
          .querySelectorAll('.arcane-ui')
          .map(_css)
          .toList();
      expect(roots, hasLength(2));
      final Set<String> shared = {
        for (final String key in roots.first.keys)
          // Only components of the same family read these.
          if (!key.startsWith('--choice-') &&
              !key.startsWith('--comic-') &&
              !key.startsWith('--studio-'))
            key,
      };
      expect(roots.last.keys, containsAll(shared), reason: skin.name);
      expect(roots.first.values, everyElement(isNotEmpty), reason: skin.name);
      expect(
        roots.first.keys,
        containsAll([
          '--pick',
          '--autofill',
          '--backdrop',
          'caret-color',
          '--bar-thumb',
          '--bar-flat',
          '--mark-calendar',
          '--mark-clock',
          '--mark-clear',
          '--mark-spin',
          '--part',
          '--c-off',
          '--c-mark',
          '--note-ink',
        ]),
      );
    }
  });

  testServer('gives every family its own scrollbar and marks', (tester) async {
    final Map<String, String> looks = {};
    for (final Skin skin in skins) {
      final Map<String, String> root = _css(
        (await _page(tester, skin.theme, const [
          a.Text('Library'),
        ])).querySelector('.arcane-ui')!,
      );
      looks[skin.name] = [
        for (final MapEntry<String, String>(:key, :value) in root.entries)
          if (key.startsWith('--bar') || key.startsWith('--c-')) value,
      ].join('|');
    }
    expect(looks.values.toSet(), hasLength(skins.length));
  });

  testServer('sends a style sheet a browser can read', (tester) async {
    final String sheet = _sheet(
      await _page(tester, skins.first.theme, const [a.Text('Library')]),
    );
    expect(sheet, contains(' > '));
    expect(sheet, isNot(matches('&(gt|lt|amp|quot);')));
  });

  testServer('themes the bar of a page only for its own root', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, const [
        a.Text('Library'),
      ]);
      final String name = page
          .querySelector('.arcane-ui')!
          .attributes['data-page-bar']!;
      expect(name, startsWith(skin.family));
      expect(
        _sheet(page),
        contains(
          'html:has(:is(body,body>main)>.arcane-ui[data-page-bar="$name"]){',
        ),
      );
    }
  });

  testServer('draws every kind of button with the family face', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        for (final a.ButtonVariant variant in a.ButtonVariant.values)
          for (final a.ButtonSize size in a.ButtonSize.values) ...[
            a.Button(
              label: 'Open',
              variant: variant,
              size: size,
              onPressed: _nothing,
            ),
            a.Button(
              icon: a.ArcaneIcon.plus(),
              semanticLabel: 'Add',
              variant: variant,
              size: size,
              onPressed: _nothing,
            ),
          ],
        const a.Button(label: 'Saving', loading: true),
        const a.Button(label: 'Closed', disabled: true),
        a.Button(label: 'A long label', truncate: true, onPressed: _nothing),
      ]);
      final List<Element> buttons = page.querySelectorAll('button');
      expect(buttons, hasLength(greaterThan(60)));
      for (final Element button in buttons) {
        expect(
          button.attributes['data-button-style'],
          skin.family,
          reason: '${skin.name}: ${button.outerHtml}',
        );
      }
    }
  });

  testServer('draws bare text in a button as its label', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        a.Button.ghost(onPressed: _nothing, child: const a.Text('Shelf')),
        a.Button.ghost(
          onPressed: _nothing,
          child: const a.Text('Shelf', color: a.TextColor.accent),
        ),
      ]);
      final List<Element> buttons = page.querySelectorAll('button');
      expect(buttons.first.text, contains('Shelf'), reason: skin.name);
      expect(
        buttons.first
            .querySelectorAll('span')
            .where(
              (child) => child.attributes['style']?.contains('color') == true,
            ),
        isEmpty,
        reason: '${skin.name}: the label inherits the ink of each state',
      );
      expect(
        buttons.last.children.where((child) => child.text == 'Shelf'),
        hasLength(1),
      );
    }
  });

  testServer('draws every checkbox, radio and switch', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        for (final a.ComponentSize size in _sizes)
          for (final bool on in [false, true]) ...[
            a.ArcaneCheckbox(
              label: 'Read',
              size: size,
              checked: on,
              onChanged: _nothing,
            ),
            a.ArcaneToggleSwitch(
              label: 'Lend',
              size: size,
              value: on,
              onChanged: _nothing,
            ),
          ],
        a.Checkbox(label: 'Read', value: true, onChanged: _nothing),
        a.ToggleSwitch(label: 'Lend', value: true, onChanged: _nothing),
        const a.ArcaneCheckbox(label: 'Locked', checked: true, disabled: true),
        for (final a.RadioGroupVariant variant in a.RadioGroupVariant.values)
          a.ArcaneRadioGroup<int>(
            label: 'Order',
            variant: variant,
            value: 0,
            options: const [
              a.RadioOption(value: 0, label: 'Title', description: 'A to Z'),
              a.RadioOption(value: 1, label: 'Author', disabled: true),
            ],
            onChanged: _nothing,
          ),
        a.DataTable<String>(
          label: 'Books',
          items: const ['Walden', 'Dracula'],
          selectable: true,
          rowLabel: (String title) => title,
          columns: [
            a.DataColumn(
              header: 'Title',
              builder: (String title) => a.Text(title),
            ),
          ],
        ),
      ]);
      final List<Element> inputs = page.querySelectorAll(
        'input[type=checkbox],input[type=radio]',
      );
      expect(inputs, hasLength(greaterThan(18)));
      for (final Element input in inputs) {
        expect(
          input.attributes['data-choice'],
          skin.family,
          reason: '${skin.name}: ${input.outerHtml}',
        );
      }
    }
  });

  testServer('draws every slider with the family rail and grip', (
    tester,
  ) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        for (final a.ComponentSize size in _sizes)
          a.ArcaneSlider(
            label: 'Size',
            value: 4,
            size: size,
            onChanged: _nothing,
          ),
        a.Slider(label: 'Size', value: 4, max: 9, onChanged: _nothing),
        const a.ArcaneSlider(label: 'Locked', value: 4, disabled: true),
        a.ArcaneSlider(
          label: 'Hours',
          max: 6,
          step: 1,
          showSteps: true,
          value: 3,
          onChanged: _nothing,
        ),
        a.ArcaneSlider.range(
          label: 'Published',
          min: 0,
          max: 9,
          minValue: 2,
          maxValue: 5,
          onRangeChanged: _nothing,
        ),
      ]);
      final List<Element> ranges = page.querySelectorAll('input[type=range]');
      expect(ranges, hasLength(8));
      for (final Element range in ranges) {
        final Element meter = range.parent!;
        expect(meter.attributes['data-meter'], skin.family, reason: skin.name);
        expect(meter.querySelectorAll('.meter-rail'), hasLength(1));
        expect(
          meter.querySelectorAll('.meter-thumb'),
          hasLength(meter.querySelectorAll('input').length),
        );
      }
    }
  });

  testServer('draws plain and measured progress without the browser bar', (
    tester,
  ) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, const [
        a.ProgressBar(value: .4),
        a.ArcaneProgressBar(value: 40, label: 'Read'),
      ]);
      expect(page.querySelectorAll('progress'), isEmpty, reason: skin.name);
      expect(page.querySelectorAll('[role=progressbar]'), hasLength(2));
    }
  });

  testServer('keeps gauges visible when the system picks the colors', (
    tester,
  ) async {
    for (final Skin skin in skins) {
      final Document page = await _page(
        tester,
        skin.theme.preferences(highContrast: true),
        [
          const a.ArcaneProgressBar(value: .4, label: 'Read'),
          const a.ArcaneCircularProgress(value: .4, label: 'Shelf'),
          const a.ArcaneLoadingSpinner(label: 'Loading'),
        ],
      );
      final List<Element> gauges = page.querySelectorAll('[data-gauge]');
      expect(gauges, hasLength(3), reason: skin.name);
      for (final Element gauge in gauges) {
        expect(_css(gauge).keys, containsAll(['--gauge', '--gauge-rest']));
        expect(_css(gauge)['background'], contains('var(--gauge-rest)'));
      }
      expect(
        _sheet(page),
        contains('--gauge:CanvasText!important;--gauge-rest:Canvas!important'),
      );
    }
  });

  testServer('sets a caption between two rules', (tester) async {
    for (final Skin skin in skins) {
      final Element rule = (await _page(tester, skin.theme, const [
        a.ArcaneSeparator.withLabel(label: 'Part two'),
      ])).querySelector('[data-separator]')!;
      expect(rule.children, hasLength(3), reason: skin.name);
      expect(rule.children[1].text, 'Part two');
      expect(_css(rule)['flex-direction'] ?? 'row', 'row');
      expect(
        _css(rule.children[1])['color'] == _css(rule)['color'],
        !const {'neucomic', 'neubrutalism'}.contains(skin.family),
        reason: skin.name,
      );
    }
  });

  testServer('a caption stands between the plain rules of Ascii', (
    tester,
  ) async {
    for (final Skin skin in skins.where((s) => s.family == 'ascii')) {
      final Document page = await _page(tester, skin.theme, const [
        a.ArcaneSeparator(),
        a.ArcaneSeparator.withLabel(label: 'Part two'),
      ]);
      final [Element plain, Element captioned] = page.querySelectorAll(
        '[data-separator]',
      );
      final String? line = _css(plain)['border-block-start'];
      expect(line, isNotNull);
      for (final Element side in [
        captioned.children.first,
        captioned.children.last,
      ]) {
        expect(_css(side)['border-block-start'], line, reason: skin.name);
        expect(side.text, isEmpty);
      }
    }
  });

  testServer('draws an open command list with the family parts', (
    tester,
  ) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        a.ArcaneCommand(
          isOpen: true,
          onClose: _nothing,
          groups: const [
            a.CommandGroup(
              heading: 'Lists',
              items: [
                a.CommandItem(label: 'New list', onSelect: _nothing),
                a.CommandItem(label: 'Archive', disabled: true),
              ],
            ),
          ],
        ),
      ]);
      expect(
        page
            .querySelectorAll('[data-command-style]')
            .map((panel) => panel.attributes['data-command-style']),
        [skin.family],
      );
      expect(page.querySelectorAll('[data-command-item]'), hasLength(2));
    }
  });

  testServer('marks field states on the control', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        for (final a.ComponentSize size in _sizes)
          a.TextInput(label: 'Title', size: size, onChanged: _nothing),
        const a.TextInput(label: 'Year', error: 'Enter four digits'),
        const a.TextInput(label: 'Shelf', value: 'Archived', disabled: true),
        const a.TextInput(label: 'Package', value: 'a', readOnly: true),
        a.TextArea(label: 'Notes', onChanged: _nothing),
        const a.ArcaneOtpInput.fourDigit(
          label: 'Code',
          value: '00',
          error: 'No match',
        ),
      ]);
      final List<Element> fields = page.querySelectorAll('input,textarea');
      expect(fields, hasLength(greaterThanOrEqualTo(8)));
      for (final Element field in fields) {
        Element? frame = field;
        while (frame != null && !frame.attributes.containsKey('data-field')) {
          frame = frame.parent;
        }
        expect(
          frame?.attributes['data-field'],
          skin.family,
          reason: '${skin.name}: ${field.outerHtml}',
        );
      }
      expect(
        page.querySelectorAll('[aria-invalid=true]'),
        hasLength(greaterThanOrEqualTo(2)),
      );
      expect(page.querySelectorAll('.field-note[role=alert]'), hasLength(2));
      expect(page.querySelectorAll('input[disabled]'), hasLength(1));
      expect(page.querySelectorAll('input[readonly]'), hasLength(1));
    }
  });

  testServer('ties the error of a picker to its trigger', (tester) async {
    for (final (String name, a.ArcaneTheme theme) in [
      for (final Skin skin in skins) (skin.name, skin.theme),
      (
        'High contrast',
        a.ArcaneTheme.presets.first.preferences(highContrast: true),
      ),
    ]) {
      for (final String? id in [null, 'field']) {
        final List<(String, a.Widget)> pickers = [
          (
            'Choose a time after 20:00',
            a.ArcaneTimePicker(
              id: id,
              error: 'Choose a time after 20:00',
              onChanged: _nothing,
            ),
          ),
          (
            'Choose an earlier day',
            a.ArcaneDatePicker(
              id: id,
              error: 'Choose an earlier day',
              onChanged: _nothing,
            ),
          ),
          (
            'Pick a library',
            a.ArcaneCombobox<String>(
              id: id,
              error: 'Pick a library',
              options: const [],
              onChanged: _nothing,
            ),
          ),
          (
            'Pick a target',
            a.ArcaneSelectDialog<String>(
              id: id,
              error: 'Pick a target',
              options: const [],
              onToggle: _nothing,
            ),
          ),
        ];
        for (final (String error, a.Widget picker) in pickers) {
          final String reason = '$name, id $id: $error';
          final Document page = await _page(tester, theme, [picker]);
          final Element trigger = page.querySelector('[aria-haspopup]')!;
          expect(trigger.attributes['aria-invalid'], 'true', reason: reason);
          final String? note = trigger.attributes['aria-describedby'];
          expect(note, isNotNull, reason: reason);
          expect(page.getElementById(note!)?.text, error, reason: reason);
        }
      }
    }
  });

  testServer('names a picker after the form field around it', (tester) async {
    const List<a.ComboboxOption<int>> options = [
      a.ComboboxOption<int>(value: 1, label: 'Emma'),
    ];
    final DateTime day = DateTime(2026, 4, 24);
    for (final Skin(:String name, :a.ArcaneTheme theme) in skins) {
      final Map<String, a.Widget Function(String? error)> pickers = {
        'Emma': (error) => a.ArcaneCombobox<int>(
          value: 1,
          error: error,
          options: options,
          onChanged: _nothing,
        ),
        'Select...': (error) => a.ArcaneSelectDialog<int>(
          id: 'targets',
          error: error,
          options: options,
          onToggle: _nothing,
        ),
        'Apr 24, 2026': (error) =>
            a.ArcaneDatePicker(value: day, error: error, onChanged: _nothing),
        '08:30 AM': (error) => a.ArcaneTimePicker(
          value: const a.TimeOfDay(hour: 8, minute: 30),
          error: error,
          onChanged: _nothing,
        ),
      };
      for (final MapEntry(key: String value, value: build) in pickers.entries) {
        for (final String? own in [null, 'Gone']) {
          final String reason = '$name: $value, $own';
          final Document page = await _page(tester, theme, [
            a.ArcaneFormField(
              disabled: own == null,
              children: [
                const a.ArcaneFieldLabel('Next book'),
                build(own),
                const a.ArcaneFieldDescription('Pick one'),
                const a.ArcaneFieldError('Sold out'),
              ],
            ),
          ]);
          final Element trigger = page.querySelector('[aria-haspopup]')!;
          final Element label = page.querySelector('label')!;
          expect(label.attributes['for'], trigger.id, reason: reason);
          expect(
            trigger.attributes['aria-label'],
            'Next book, $value',
            reason: reason,
          );
          expect(trigger.attributes['aria-invalid'], 'true', reason: reason);
          expect(
            trigger.attributes.containsKey('disabled'),
            own == null,
            reason: reason,
          );
          expect(
            [
              for (final String id
                  in trigger.attributes['aria-describedby']!.split(' '))
                page.getElementById(id)?.text,
            ],
            ['Pick one', 'Sold out', ?own],
            reason: reason,
          );
        }
      }
    }
  });

  testServer('hands the date input of a browser to its form field', (
    tester,
  ) async {
    final Document page = await _page(tester, a.ArcaneTheme.studio, [
      a.ArcaneFormField(
        disabled: true,
        children: [
          const a.ArcaneFieldLabel('Return by'),
          a.DatePicker(
            value: DateTime(2026, 4, 24),
            label: 'Day',
            onChanged: _nothing,
          ),
          const a.ArcaneFieldError('Too late'),
        ],
      ),
    ]);
    final Element input = page.querySelector('input[type=date]')!;
    expect(
      page.querySelectorAll('label').map((Element e) => e.attributes['for']),
      [input.id, input.id],
    );
    expect(input.attributes['aria-invalid'], 'true');
    expect(input.attributes.containsKey('disabled'), isTrue);
    expect(
      page.getElementById(input.attributes['aria-describedby']!)?.text,
      'Too late',
    );
  });

  testServer('describes a select dialog by its help', (tester) async {
    for (final Skin(:String name, :a.ArcaneTheme theme) in skins) {
      for (final String? id in [null, 'targets']) {
        final Document page = await _page(tester, theme, [
          a.ArcaneSelectDialog<int>(
            id: id,
            label: 'Targets',
            helperText: 'Pick every target',
            options: const [],
            onToggle: _nothing,
          ),
        ]);
        final Element trigger = page.querySelector('[aria-haspopup]')!;
        final String? note = trigger.attributes['aria-describedby'];
        expect(note, isNotNull, reason: '$name, $id');
        expect(page.getElementById(note!)?.text, 'Pick every target');
        expect(trigger.attributes.containsKey('aria-invalid'), isFalse);
      }
    }
  });

  testServer('leaves room for the message of a rejected picker', (
    tester,
  ) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, const [
        a.ArcaneCombobox<int>(options: [], error: 'Pick a zone'),
        a.ArcaneDatePicker(error: 'Pick a day'),
        a.ArcaneCombobox<int>(options: []),
        a.ArcaneDatePicker(),
      ]);
      expect(
        page
            .querySelectorAll('[data-combobox-trigger],[data-date-trigger]')
            .map((Element trigger) => trigger.attributes['aria-invalid']),
        ['true', 'true', null, null],
        reason: skin.name,
      );
      final List<Element> notes = page.querySelectorAll('[role=alert]');
      expect(notes.map((Element note) => note.text.trim()), [
        'Pick a zone',
        'Pick a day',
      ]);
      for (final Element note in notes) {
        final Map<String, String> stack = _css(note.parent!);
        expect(stack['display'], 'flex', reason: skin.name);
        expect(stack['flex-direction'], 'column', reason: skin.name);
        expect(
          double.parse(stack['gap']!.replaceAll('px', '')),
          greaterThanOrEqualTo(math.min(6, skin.theme.controls.labelGap)),
          reason: skin.name,
        );
      }
    }
  });

  testServer('restyles each part a browser adds to an input', (tester) async {
    final String sheet = _sheet(
      await _page(tester, skins.first.theme, const [a.Text('Library')]),
    );
    for (final String part in [
      '::selection',
      '::-webkit-scrollbar-thumb',
      'scrollbar-color',
      ':autofill',
      '::-webkit-search-cancel-button',
      '::-webkit-inner-spin-button',
      '::-webkit-calendar-picker-indicator',
      '::file-selector-button',
      '::-webkit-color-swatch',
      '::-moz-range-thumb',
      '::-webkit-slider-thumb',
    ]) {
      expect(sheet, contains(part));
    }
  });

  testServer('keeps a figure whole and hides drawn text', (tester) async {
    final List<Element> texts = (await _page(tester, skins.first.theme, const [
      a.Text('1,854'),
      a.Text('Eighteen chapters'),
      a.Text('+---+', selectable: false),
    ])).querySelectorAll('.arcane-ui span,.arcane-ui p');
    expect(_css(texts[0])['white-space'], 'nowrap');
    expect(_css(texts[1])['white-space'], isNull);
    expect(texts[1].attributes['aria-hidden'], isNull);
    expect(texts[2].attributes['aria-hidden'], 'true');
  });

  testServer('stretches a button across an expanded cell', (tester) async {
    final Element button = (await _page(tester, skins.first.theme, [
      a.Row(
        children: [
          a.Expanded(
            child: a.Button(label: 'Mark as read', onPressed: _nothing),
          ),
        ],
      ),
    ])).querySelector('button')!;
    expect(_css(button.parent!)['display'], 'grid');
  });

  testServer('draws bar menus without a skin in high contrast', (tester) async {
    for (final a.ArcaneTheme preset in a.ArcaneTheme.presets) {
      final Document page = await _page(
        tester,
        preset.preferences(highContrast: true),
        const [
          a.ArcaneMenubar(
            menus: [a.ArcaneMenubarMenu(label: 'File', items: [])],
          ),
          a.ArcaneMegaMenu(label: 'Packages', sections: []),
          a.ArcaneNavDropdown(
            label: 'Guides',
            width: 280,
            content: a.Text('Themes'),
          ),
        ],
      );
      for (final String label in ['File', 'Packages', 'Guides']) {
        expect(
          page.querySelectorAll('button').map((button) => button.text),
          contains(contains(label)),
          reason: preset.name,
        );
      }
      final List<Element> bar = page.querySelectorAll(
        '[data-menubar-trigger],[data-nav-trigger]:not([data-nav-trigger=win95])',
      );
      expect(bar, isNotEmpty, reason: preset.name);
      for (final Element trigger in bar) {
        final Map<String, String> css = _css(trigger);
        // Without colors the house family is the plain look, and NeuComic
        // frames its menu names like its other buttons.
        if (const [
          a.ButtonStyleId.arcane,
          a.ButtonStyleId.neucomic,
        ].contains(preset.controls.buttonStyle)) {
          expect(css, isNot(contains('--trigger-fill')), reason: preset.name);
          expect(css['color'], isNot(css['background']));
          continue;
        }
        expect(css, contains('--trigger-fill'), reason: preset.name);
        expect(css['--trigger-fill'], isNot(css['--trigger-ink']));
      }
      final Iterable<String?> edges = page
          .querySelectorAll('button')
          .map((Element button) => _css(button)['border']);
      if (preset.controls.buttonStyle == a.ButtonStyleId.neucomic) {
        expect(edges.toSet(), hasLength(1));
      }
      // The access key of a Win95 menu keeps its line.
      if (preset.controls.buttonStyle == a.ButtonStyleId.win95) {
        expect(page.querySelector('[data-menubar-trigger=win95]'), isNotNull);
      }
    }
  });

  testServer('keeps the icons of ShadCN badges at one size', (tester) async {
    for (final a.IconSize size in a.IconSize.values) {
      final Document page = await _page(tester, a.ArcaneTheme.shadcn, [
        a.ArcaneStatusBadge.outline(
          'Draft',
          icon: a.ArcaneIcon.pencil(size: size),
        ),
      ]);
      expect(
        _css(page.querySelector('[data-badge] > [aria-hidden]')!)['font-size'],
        matches(RegExp(r'^calc\(12(\.0)? \* ')),
        reason: size.name,
      );
    }
  });

  testServer('sizes the text of controls against the page', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        const a.TextInput(label: 'Title', helperText: 'On the spine'),
        const a.ArcaneSelect(
          label: 'Shelf',
          options: [a.ArcaneSelectOption(label: 'Home', value: 'home')],
        ),
        const a.ArcaneToggleButton(label: 'Bold', value: true),
        const a.ArcaneSlider(label: 'Size', value: 40),
        const a.ArcaneCalendar(),
      ]);
      for (final Element part in page.querySelectorAll(
        'label,input,button,select',
      )) {
        expect(
          _css(part)['font-size'] ?? '1rem',
          isNot(matches(RegExp(r'^[0-9.]+px$'))),
          reason: '${skin.name}: ${part.outerHtml}',
        );
      }
    }
  });

  testServer('sets a printed page along rules', (tester) async {
    for (final Skin skin in skins.where((s) => s.family == 'knowledgeBase')) {
      final Document page = await _page(tester, skin.theme, [
        const a.ArcaneSeparator(),
        const a.ArcaneSeparator.subtle(),
        const a.ArcaneSeparator(label: 'Part two'),
        a.ArcaneToggleGroup(
          joined: true,
          value: 'left',
          items: const [
            a.ToggleGroupItem(value: 'left', child: a.Text('Left')),
            a.ToggleGroupItem(value: 'right', child: a.Text('Right')),
          ],
          onChanged: _nothing,
        ),
        a.Button.primary(label: 'Save', onPressed: _nothing),
        a.Button.outline(label: 'Cancel', onPressed: _nothing),
        const a.ArcaneProgressBar(value: .4),
      ]);
      expect(page.querySelectorAll('[data-lozenge]'), hasLength(1));
      final Element caption = page
          .querySelectorAll('span')
          .lastWhere((span) => span.text == 'Part two');
      expect(caption.outerHtml, contains('font-variant-caps: small-caps'));
      expect(page.querySelectorAll('[data-toggle][data-joined]'), hasLength(2));
      expect(
        page.querySelectorAll('[data-inlay]').map((button) => button.text),
        ['Save'],
      );
      expect(page.querySelectorAll('[data-meter-run=marker]'), hasLength(1));
    }
  });

  testServer('uses no native tooltip', (tester) async {
    for (final Skin skin in skins) {
      final Document page = await _page(tester, skin.theme, [
        a.ArcaneTooltip(
          text: 'Saved',
          child: a.Button(label: 'Save', onPressed: _nothing),
        ),
        a.Tooltip(
          message: 'Eighteen chapters',
          child: a.Button(label: 'Walden', onPressed: _nothing),
        ),
      ]);
      expect(page.querySelectorAll('body [title]'), isEmpty);
    }
  });
}
