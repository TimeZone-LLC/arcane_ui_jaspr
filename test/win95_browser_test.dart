@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

void _nothing([Object? _, Object? _]) {}

Future<void> _show(ClientTester tester, List<a.Widget> children) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(
        data: a.ArcaneTheme.win95,
        child: a.Collection(children: children),
      ),
    ),
  );
  await _settled();
}

/// Tabs and popups are placed in the frame after a change.
Future<void> _settled() async {
  await pumpEventQueue();
  for (int frame = 0; frame < 3; frame++) {
    final Completer<void> drawn = Completer<void>();
    web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
    await drawn.future;
  }
  await pumpEventQueue();
}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

List<web.HTMLElement> _all(String selector) {
  final web.NodeList found = web.document.querySelectorAll(selector);
  return <web.HTMLElement>[
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

String _style(web.Element element, String property) =>
    web.window.getComputedStyle(element).getPropertyValue(property);

/// Five tabs in two rows.
a.Widget _tabs(int index, {a.Key? key}) => a.Container(
  key: key,
  width: 260,
  child: a.ArcaneTabBar(
    selectedIndex: index,
    onChanged: _nothing,
    tabs: const <a.ArcaneTabBarItem>[
      a.ArcaneTabBarItem(label: 'Overview'),
      a.ArcaneTabBarItem(label: 'Chapters'),
      a.ArcaneTabBarItem(label: 'Notes'),
      a.ArcaneTabBarItem(label: 'Highlights'),
      a.ArcaneTabBarItem(label: 'Readers'),
    ],
  ),
);

void main() {
  testClient('gives the cross of a field 24px under a mouse', (tester) async {
    await _show(tester, [
      a.ArcaneDatePicker(
        label: 'Due',
        value: DateTime(2026, 9, 9),
        onChanged: _nothing,
      ),
      a.Search(value: 'emma', onChanged: _nothing),
    ]);
    final List<web.HTMLElement> crosses = _all('[data-well-clear]');
    expect(crosses, hasLength(2));
    for (final web.HTMLElement cross in crosses) {
      final web.DOMRect target = cross.getBoundingClientRect();
      expect(target.width, greaterThanOrEqualTo(24));
      expect(target.height, greaterThanOrEqualTo(24));
      final web.DOMRect face = cross.firstElementChild!.getBoundingClientRect();
      expect([face.width, target.right - face.right], [17, 0]);
    }
  });

  testClient('keeps a month with large text inside a small window', (
    tester,
  ) async {
    final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
    frame.style.setProperty('width', '320px', 'important');
    final web.HTMLElement root =
        web.document.documentElement! as web.HTMLElement;
    root.style.fontSize = '200%';
    final web.Element touch = web.document.createElement('style')
      ..textContent =
          '.arcane-ui{--touch:44px!important}*{scrollbar-width:none!important}';
    web.document.head!.append(touch);
    addTearDown(() {
      frame.style.removeProperty('width');
      root.style.removeProperty('font-size');
      touch.remove();
    });
    await _show(tester, [
      a.ArcaneDatePicker(
        label: 'Return by',
        value: DateTime(2026, 4, 24),
        onChanged: _nothing,
      ),
    ]);
    _one('[aria-haspopup]').click();
    await _settled();
    final web.HTMLElement popup = _one('[popover]');
    expect(popup.scrollWidth, lessThanOrEqualTo(popup.clientWidth));
  });

  testClient('the prompt of an empty picker turns white on navy with focus', (
    tester,
  ) async {
    await _show(tester, <a.Widget>[
      const a.ArcaneCombobox<int>(
        label: 'Shelf',
        options: <a.ComboboxOption<int>>[
          a.ComboboxOption<int>(value: 1, label: 'Fiction'),
        ],
      ),
      const a.ArcaneDatePicker(label: 'Return by', onChanged: _nothing),
      const a.ArcaneTimePicker(label: 'Opens', onChanged: _nothing),
    ]);
    final List<web.HTMLElement> triggers = _all(
      '[data-combobox-trigger],[data-date-trigger]',
    );
    expect(triggers, hasLength(3));
    for (final web.HTMLElement trigger in triggers) {
      final web.Element prompt = trigger.firstElementChild!;
      final String rest = _style(prompt, 'color');
      trigger.focus();
      expect(_style(prompt, 'color'), 'rgb(255, 255, 255)');
      expect(_style(prompt, 'background-color'), 'rgb(0, 0, 128)');
      trigger.blur();
      expect(_style(prompt, 'color'), rest);
    }
  });

  testClient('fits the rows of tabs to a font that loads late', (tester) async {
    await _show(tester, <a.Widget>[_tabs(0)]);
    List<int> widths() => <int>[
      for (final web.HTMLElement tab in _all('[role=tab]')) tab.offsetWidth,
    ];
    final List<int> early = widths();
    final web.Element font = web.document.createElement('style')
      ..textContent = '[data-tab] [data-caption]{letter-spacing:-1px}';
    web.document.head!.append(font);
    addTearDown(() => font.remove());
    web.document.fonts.dispatchEvent(web.Event('loadingdone'));
    await _settled();
    final List<int> late = widths();
    expect(late, isNot(early));
    await _show(tester, <a.Widget>[_tabs(0, key: const a.ValueKey<int>(1))]);
    expect(widths(), late);
  });

  testClient('keeps the row of the selected tab at its page', (tester) async {
    for (int index = 0; index < 5; index++) {
      await _show(tester, <a.Widget>[_tabs(index)]);
      final List<web.HTMLElement> found = _all('[role=tab]');
      double bottom(web.HTMLElement tab) => tab.getBoundingClientRect().bottom;
      final Set<int> rows = <int>{
        for (final web.HTMLElement tab in found)
          if (tab.ariaSelected != 'true') bottom(tab).round(),
      };
      expect(rows.length, greaterThan(1), reason: 'the tabs wrap');
      for (final web.HTMLElement tab in found) {
        expect(
          bottom(tab),
          lessThanOrEqualTo(bottom(found[index])),
          reason: '${tab.textContent} with tab $index selected',
        );
      }
    }
  });

  testClient('sinks one cell for each digit of a code', (tester) async {
    await _show(tester, <a.Widget>[
      a.ArcaneOtpInput(label: 'Empty', length: 6, onChanged: _nothing),
      a.ArcaneOtpInput(
        label: 'Code',
        length: 4,
        value: '27',
        onChanged: _nothing,
      ),
    ]);
    final List<web.HTMLElement> codes = _all('[data-code=win95]');
    List<web.HTMLElement> cells(web.HTMLElement code) => <web.HTMLElement>[
      for (int i = 0; i < code.children.length; i++)
        if (code.children.item(i)! as web.HTMLElement case final part
            when part.localName == 'span' &&
                !part.hasAttribute('data-code-caret'))
          part,
    ];
    expect(codes.map((code) => cells(code).length), <int>[6, 4]);
    for (final web.HTMLElement code in codes) {
      final web.HTMLElement editor =
          code.querySelector('input')! as web.HTMLElement;
      expect(editor.hasAttribute('placeholder'), isFalse);
      expect(_style(cells(code).first, 'box-shadow'), isNot('none'));
    }
    final web.HTMLElement caret =
        codes.last.querySelector('[data-code-caret]')! as web.HTMLElement;
    expect(
      caret.getBoundingClientRect().left,
      closeTo(cells(codes.last)[2].getBoundingClientRect().left, 1),
      reason: 'the third digit is next',
    );
  });

  testClient('frames a rejected choice, date and time in red', (tester) async {
    await _show(tester, <a.Widget>[
      const a.ArcaneCombobox<String>(
        id: 'lender',
        label: 'Lender',
        options: <a.ComboboxOption<String>>[
          a.ComboboxOption<String>(value: 'emma', label: 'Emma'),
        ],
        error: 'Choose a lender',
        onChanged: _nothing,
      ),
      const a.ArcaneDatePicker(
        id: 'started',
        label: 'Started',
        error: 'Choose a day',
        onChanged: _nothing,
      ),
      const a.ArcaneTimePicker(
        id: 'quiet',
        label: 'Quiet hours',
        error: 'Choose a time',
        onChanged: _nothing,
      ),
    ]);
    final List<web.HTMLElement> rejected = _all('[aria-invalid=true]');
    expect(rejected, hasLength(3));
    for (final web.HTMLElement field in rejected) {
      final String? note = field.getAttribute('aria-describedby');
      expect(
        web.document.getElementById(note!)?.textContent,
        startsWith('Choose a'),
      );
    }
  });

  testClient('stands a box beside the title it belongs to', (tester) async {
    final web.Element touch = web.document.createElement('style')
      ..textContent = '.arcane-ui{--touch:44px!important}';
    web.document.head!.append(touch);
    addTearDown(() => touch.remove());
    await _show(tester, <a.Widget>[
      a.ArcaneFormField(
        orientation: a.FieldOrientation.horizontal,
        children: <a.Widget>[
          a.ArcaneCheckbox(checked: true, onChanged: _nothing),
          const a.ArcaneFieldContent(
            children: <a.Widget>[
              a.ArcaneFieldTitle('Remind me'),
              a.ArcaneFieldDescription('Two days before the book is due'),
            ],
          ),
        ],
      ),
    ]);
    final web.DOMRect box = _one('input').getBoundingClientRect();
    final web.HTMLElement title = _all('.arcane-ui *')
        .lastWhere((part) => part.textContent == 'Remind me');
    final web.DOMRect words = title.getBoundingClientRect();
    expect(words.left - box.right, inInclusiveRange(6, 16));
    expect(
      (box.top + box.bottom) / 2,
      closeTo((words.top + words.bottom) / 2, 2),
    );
    final web.DOMRect reach = _one('.check').getBoundingClientRect();
    expect(reach.width, greaterThanOrEqualTo(44));
    expect(reach.height, greaterThanOrEqualTo(44));
    expect(
      _one(
        '.check',
      ).contains(web.document.elementFromPoint(reach.right - 2, words.top + 4)),
      isTrue,
      reason: 'the title does not cover the target',
    );
  });

  testClient('puts the focus dots of a choice around its words', (
    tester,
  ) async {
    await _show(tester, const <a.Widget>[
      a.Checkbox(label: 'Unread only', value: false, onChanged: _nothing),
      a.Checkbox(
        label: 'On loan',
        description: 'Books of the city library',
        value: false,
        onChanged: _nothing,
      ),
      a.ToggleSwitch(label: 'Alarm', value: false, onChanged: _nothing),
      a.ToggleSwitch(
        label: 'Sounds',
        labelLeft: true,
        value: false,
        onChanged: _nothing,
      ),
    ]);
    for (final (int i, String words) in <String>[
      'Unread only',
      'On loan',
      'Alarm',
      'Sounds',
    ].indexed) {
      final web.HTMLElement input = _all('input')[i]..focus();
      expect(input.matches(':focus-visible'), isTrue);
      expect(_style(input, 'outline-style'), 'none', reason: words);
      final web.Element label = _all('.check')[i].querySelector('span')!;
      expect(label.textContent, startsWith(words));
      expect(_style(label, 'outline-style'), 'dotted', reason: words);
    }
  });

  testClient('puts the focus dots of a bare box around the box', (
    tester,
  ) async {
    await _show(tester, const <a.Widget>[
      a.Checkbox(
        label: '',
        ariaLabel: 'Pick all',
        value: false,
        onChanged: _nothing,
      ),
    ]);
    final web.HTMLElement input = _one('input')..focus();
    expect(_style(input, 'outline-style'), 'dotted');
  });

  testClient('keeps the button of an open panel down', (tester) async {
    a.Widget panel(bool open) => a.ArcanePopover(
      trigger: const a.Button(label: 'Page width', onPressed: _nothing),
      content: const a.Text('Narrow'),
      isOpen: open,
      onOpenChange: _nothing,
    );
    await _show(tester, <a.Widget>[panel(false)]);
    final String raised = _style(_one('button'), 'box-shadow');
    await _show(tester, <a.Widget>[panel(true)]);
    expect(_one('button').getAttribute('aria-expanded'), 'true');
    expect(_style(_one('button'), 'box-shadow'), isNot(raised));
  });

  testClient('gives the page bar a thumb with a bevel', (tester) async {
    await _show(tester, const <a.Widget>[a.Text('Library')]);
    final String sheet = _all('style')
        .map((style) => style.textContent)
        .join('\n');
    final String page = RegExp(
      r'html:has\(:is\(body,body>main\)>\.arcane-ui\[data-page-bar="win95[^"]*"\]\)\{([^}]*)\}',
    ).firstMatch(sheet)![1]!;
    expect(page, contains('--bevel-window:'));
    expect(page, contains('--edge'));
    expect(
      sheet,
      matches(RegExp(r'::-webkit-scrollbar-button\{display:block;')),
    );
  });
}
