@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

/// A theme that names no family of its own.
const a.ArcaneTheme _harbor = a.ArcaneTheme(
  'Harbor',
  columns: a.ArcaneTheme.grid,
  radius: 10,
  controls: a.ControlConfig(heightMd: 46, fontSize: 17, paddingX: 18),
);

Future<void> _show(
  ClientTester tester,
  a.Widget child, {
  a.ArcaneTheme theme = _harbor,
}) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(data: theme, child: child),
    ),
  );
  await pumpEventQueue();
}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

String _style(web.Element element, String property) =>
    web.window.getComputedStyle(element).getPropertyValue(property);

void main() {
  testClient('frames the editor together with its marks', (tester) async {
    await _show(
      tester,
      a.TextInput(
        label: 'Page',
        value: '86',
        prefix: a.ArcaneIcon.book(),
        suffix: const a.Text.bodySmall('of 420'),
        onChanged: (String value) {},
      ),
    );
    final web.HTMLElement frame = _one('[data-frame]');
    final web.HTMLElement input = _one('[data-frame]>input');
    expect(frame.offsetHeight, 46);
    expect(_style(frame, 'border-top-left-radius'), '10px');
    expect(_style(frame, 'border-top-width'), '1px');
    expect(_style(input, 'border-top-width'), '0px');
    expect(_style(input, 'font-size'), '17px');
    expect(frame.children.length, 3);
    final String rest = _style(frame, 'outline-style');
    frame.click();
    expect(web.document.activeElement, input);
    expect(_style(frame, 'outline-style'), isNot(rest));
    expect(_style(input, 'outline-style'), 'none');
  });

  testClient('puts one clear button inside a search field', (tester) async {
    await _show(tester, const a.Search(label: 'Find a book', value: 'emma'));
    final web.NodeList buttons = web.document.querySelectorAll(
      '[aria-label="Clear search"]',
    );
    expect(buttons.length, 1);
    final web.HTMLElement button = buttons.item(0)! as web.HTMLElement;
    final web.DOMRect frame = _one('[data-frame]').getBoundingClientRect();
    final web.DOMRect box = button.getBoundingClientRect();
    expect(box.right, lessThan(frame.right));
    expect(box.top, greaterThan(frame.top));
    expect(box.bottom, lessThan(frame.bottom));
  });

  testClient('ends the target of a text link with its words', (tester) async {
    const a.Widget words = a.Text('Read the guide');
    await _show(
      tester,
      a.Collection(
        children: <a.Widget>[
          a.ArcaneItem(href: '/guide', child: words),
          a.ArcaneItem(
            href: '/guide',
            child: a.Container(child: words),
          ),
        ],
      ),
    );
    final web.NodeList links = web.document.querySelectorAll('a[href]');
    final web.HTMLElement text = links.item(0)! as web.HTMLElement;
    final web.HTMLElement box = links.item(1)! as web.HTMLElement;
    expect(text.offsetWidth, lessThan(text.parentElement!.clientWidth));
    expect(box.offsetWidth, box.parentElement!.clientWidth);
  });

  testClient('rounds only the inner corners of a side sheet', (tester) async {
    await _show(
      tester,
      const a.ArcaneSheet(
        isOpen: true,
        position: a.SheetPosition.end,
        title: 'Shelf',
        child: a.Text('Walden'),
      ),
      theme: a.ArcaneTheme.arcane,
    );
    final web.HTMLElement sheet = _one('[data-panel-kind=sheet]');
    expect(_style(sheet, 'border-top-left-radius'), isNot('0px'));
    expect(_style(sheet, 'border-bottom-left-radius'), isNot('0px'));
    expect(_style(sheet, 'border-top-right-radius'), '0px');
    expect(_style(sheet, 'border-bottom-right-radius'), '0px');
  });

  testClient('leaves the frame to the browser in high contrast', (
    tester,
  ) async {
    await _show(
      tester,
      a.TextInput(label: 'Page', prefix: a.ArcaneIcon.book()),
      theme: _harbor.preferences(highContrast: true),
    );
    expect(web.document.querySelector('[data-frame]'), isNull);
    expect(_style(_one('input'), 'border-top-width'), isNot('0px'));
  });

  testClient('gives every table the same rows in high contrast', (
    tester,
  ) async {
    for (final a.ArcaneTheme preset in <a.ArcaneTheme>[
      _harbor,
      a.ArcaneTheme.win95,
    ]) {
      await _show(
        tester,
        a.DataTable<String>(
          items: const <String>['Walden'],
          columns: <a.DataColumn<String>>[
            a.DataColumn<String>(
              header: 'Title',
              sortable: true,
              builder: (String item) => a.Text(item),
            ),
          ],
        ),
        theme: preset.preferences(highContrast: true),
      );
      for (final String cell in <String>['th', 'td']) {
        expect(
          _style(_one(cell), 'padding'),
          '8px',
          reason: '${preset.name} $cell',
        );
      }
    }
  });

  testClient('keeps the elbow of an Ascii branch in high contrast', (
    tester,
  ) async {
    Future<double> elbow({required bool highContrast}) async {
      await _show(
        tester,
        const a.ArcaneDisclosure(
          summary: a.Text('Part one'),
          open: true,
          child: a.Text('Walden'),
        ),
        theme: a.ArcaneTheme.ascii.preferences(highContrast: highContrast),
      );
      final web.HTMLElement line = _one('[data-disclosure-branch]');
      expect(_style(line, 'border-bottom-width'), isNot('0px'));
      return line.getBoundingClientRect().height;
    }

    expect(await elbow(highContrast: true), await elbow(highContrast: false));
  });

  testClient('marks an invalid picker in high contrast', (tester) async {
    await _show(
      tester,
      a.Collection(
        children: <a.Widget>[
          a.ArcaneTimePicker(label: 'Opens', onChanged: (a.TimeOfDay? time) {}),
          a.ArcaneTimePicker(
            label: 'Closes',
            error: 'Choose a later time',
            onChanged: (a.TimeOfDay? time) {},
          ),
        ],
      ),
      theme: _harbor.preferences(highContrast: true),
    );
    final web.HTMLElement valid = _one('[aria-label^=Opens]');
    final web.HTMLElement invalid = _one('[aria-label^=Closes]');
    expect(_style(valid, 'box-shadow'), 'none');
    expect(_style(invalid, 'box-shadow'), isNot('none'));
    expect(
      _style(invalid, 'border-top-color'),
      isNot(_style(valid, 'border-top-color')),
    );
  });
}
