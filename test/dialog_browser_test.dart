@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/skins.dart';

final List<Skin> _light = [
  for (final Skin skin in skins)
    if (skin.name.endsWith('light')) skin,
];

void _nothing([Object? _, Object? _]) {}

web.HTMLElement _one(String selector) =>
    web.document.querySelector(selector)! as web.HTMLElement;

List<web.HTMLElement> _editors() {
  final web.NodeList found = web.document.querySelectorAll(
    '.arcane-ui :is(input,textarea)',
  );
  return [
    for (int i = 0; i < found.length; i++) found.item(i)! as web.HTMLElement,
  ];
}

String _style(web.Element element, String property) =>
    web.window.getComputedStyle(element).getPropertyValue(property);

Future<void> _frame() {
  final Completer<void> drawn = Completer<void>();
  web.window.requestAnimationFrame(((JSNumber _) => drawn.complete()).toJS);
  return drawn.future;
}

Future<void> _settled() async {
  for (int frame = 0; frame < 3; frame++) {
    await _frame();
  }
  await pumpEventQueue();
}

Future<void> _show(ClientTester tester, Skin skin, a.Widget child) async {
  tester.pumpComponent(
    ArcaneApp(
      child: a.Theme(data: skin.theme, child: child),
    ),
  );
  await _settled();
}

void _window(int width, int height) {
  final web.HTMLElement frame = web.window.frameElement! as web.HTMLElement;
  frame.style.setProperty('width', '${width}px', 'important');
  frame.style.setProperty('height', '${height}px', 'important');
  addTearDown(() {
    frame.style.removeProperty('width');
    frame.style.removeProperty('height');
  });
}

/// Gives the page a finger, which asks for 44 pixels and for scrollbars that
/// take no room.
void _finger() {
  final web.Element touch = web.document.createElement('style')
    ..textContent =
        '.arcane-ui{--touch:44px!important}*{scrollbar-width:none!important}';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

/// Draws the page in the theme that the test chooses.
class _Themed extends a.StatefulWidget {
  final Skin skin;
  final a.Widget child;
  const _Themed(this.skin, this.child);

  @override
  a.State<_Themed> createState() => _ThemedState();
}

class _ThemedState extends a.State<_Themed> {
  static late _ThemedState latest;
  late Skin skin = widget.skin;

  Future<void> change(Skin next) async {
    setState(() => skin = next);
    await _settled();
  }

  @override
  void initState() {
    super.initState();
    latest = this;
  }

  @override
  a.Widget build(a.BuildContext context) =>
      a.Theme(data: skin.theme, child: widget.child);
}

/// A button that opens a prompt.
class _Prompt extends a.StatefulWidget {
  const _Prompt();

  @override
  a.State<_Prompt> createState() => _PromptState();
}

class _PromptState extends a.State<_Prompt> {
  bool open = false;

  void _set(bool value) => setState(() => open = value);

  @override
  a.Widget build(a.BuildContext context) => a.Collection(
    children: [
      a.Button(label: 'Rename', onPressed: () => _set(true)),
      a.DialogText(
        title: 'Rename list',
        isOpen: open,
        onConfirm: (_) => _set(false),
        onCancel: () => _set(false),
      ),
    ],
  );
}

/// A dialog with a part that asks where it is while it is drawn, as a field
/// with colored text does.
class _Measured extends a.StatefulWidget {
  const _Measured();

  @override
  a.State<_Measured> createState() => _MeasuredState();
}

class _MeasuredState extends a.State<_Measured> {
  bool open = false;

  void _set(bool value) => setState(() => open = value);

  @override
  a.Widget build(a.BuildContext context) => a.Collection(
    children: [
      a.Button(label: 'Find', onPressed: () => _set(true)),
      a.ArcaneDialog(
        title: 'Find',
        isOpen: open,
        onClose: () => _set(false),
        child: a.Builder(
          builder: (a.BuildContext context) {
            web.document.body!.getBoundingClientRect();
            return a.Text(context.theme.name);
          },
        ),
      ),
    ],
  );
}

const a.Widget _rename = a.DialogText(
  title: 'Rename list',
  isOpen: true,
  onConfirm: _nothing,
  onCancel: _nothing,
);

final Map<String, a.Widget> _dialogs = {
  'a prompt': _rename,
  'a day': a.DialogDate(
    title: 'Return day',
    value: DateTime(2026, 4, 24),
    isOpen: true,
    onConfirm: _nothing,
    onCancel: _nothing,
  ),
  'a sheet': const a.ArcaneSheet.end(
    isOpen: true,
    title: 'Filters',
    onClose: _nothing,
    child: a.Text('Longest book'),
  ),
};

/// Whether the words of [element] take part of a line more than it has.
bool _cut(web.Element element) => element.scrollWidth > element.clientWidth + 1;

void main() {
  for (final Skin skin in _light) {
    group(skin.name, () {
      testClient('a prompt opens in its field', (tester) async {
        await _show(tester, skin, _rename);
        expect(web.document.activeElement, _one('dialog input'));
      });

      testClient('gives the focus back to a button that a press left out', (
        tester,
      ) async {
        await _show(tester, skin, const _Prompt());
        final web.HTMLElement button = _one('button');
        // Safari does not focus a button under the pointer.
        button.dispatchEvent(
          web.PointerEvent('pointerdown', web.PointerEventInit(bubbles: true)),
        );
        expect(web.document.activeElement, web.document.body);
        button.click();
        await _settled();
        _one(
          'dialog',
        ).dispatchEvent(web.Event('cancel', web.EventInit(cancelable: true)));
        await _settled();
        expect(web.document.querySelector('dialog[open]'), isNull);
        expect(web.document.activeElement, button);
      });

      testClient('keeps typed words and the focus in every theme', (
        tester,
      ) async {
        tester.pumpComponent(ArcaneApp(child: _Themed(skin, _rename)));
        await _settled();
        final web.HTMLInputElement field =
            _one('dialog input') as web.HTMLInputElement;
        field.value = 'Winter';
        field.dispatchEvent(
          web.InputEvent('input', web.InputEventInit(bubbles: true)),
        );
        for (final Skin next in [
          for (final Skin next in _light)
            if (next != skin) next,
          skin,
        ]) {
          await _ThemedState.latest.change(next);
          final web.HTMLInputElement shown =
              _one('dialog input') as web.HTMLInputElement;
          expect(shown.value, 'Winter', reason: next.name);
          expect(web.document.activeElement, shown, reason: next.name);
        }
      });

      testClient('keeps its editors through other themes and back', (
        tester,
      ) async {
        tester.pumpComponent(
          ArcaneApp(
            child: _Themed(
              skin,
              const a.Collection(
                children: [
                  a.TextInput(label: 'Title'),
                  a.TextArea(label: 'Notes'),
                  a.ArcaneOtpInput(label: 'Code', length: 4, value: '31'),
                ],
              ),
            ),
          ),
        );
        await _settled();
        final [title, notes, ...] = _editors();
        (title as web.HTMLInputElement).value = 'Winter';
        (notes as web.HTMLTextAreaElement).value = 'Snow';
        notes.focus();
        for (final Skin other in _light) {
          for (final Skin next in [other, skin]) {
            await _ThemedState.latest.change(next);
            final String reason = '${other.name}, then ${next.name}';
            final [first, second, ...code] = _editors();
            expect([first, second], [title, notes], reason: reason);
            expect([title.value, notes.value], ['Winter', 'Snow']);
            expect(web.document.activeElement, notes, reason: reason);
            expect(
              [for (final e in code) (e as web.HTMLInputElement).value].join(),
              '31',
              reason: reason,
            );
          }
        }
      });

      testClient('keeps the focus in a month in every theme', (tester) async {
        tester.pumpComponent(
          ArcaneApp(child: _Themed(skin, _dialogs['a day']!)),
        );
        await _settled();
        for (final Skin next in _light) {
          await _ThemedState.latest.change(next);
          expect(
            _one('dialog').contains(web.document.activeElement),
            isTrue,
            reason: next.name,
          );
        }
      });

      testClient('a month keeps its width in a small window with large text', (
        tester,
      ) async {
        _window(390, 844);
        final web.HTMLElement root =
            web.document.documentElement! as web.HTMLElement;
        root.style.fontSize = '200%';
        addTearDown(() => root.style.removeProperty('font-size'));
        await _show(tester, skin, _dialogs['a day']!);
        await _settled();
        final Set<int> widths = <int>{};
        for (int frame = 0; frame < 12; frame++) {
          await _frame();
          widths.add(_one('dialog').clientWidth);
        }
        expect(widths, hasLength(1));
      });

      for (final MapEntry<String, a.Widget>(key: name, value: dialog)
          in _dialogs.entries) {
        for (final bool finger in [true, false]) {
          testClient('$name fits a small window with large text and '
              '${finger ? 'a finger' : 'a mouse'}', (tester) async {
            _window(390, 844);
            if (finger) _finger();
            final web.HTMLElement root =
                web.document.documentElement! as web.HTMLElement;
            root.style.fontSize = '200%';
            addTearDown(() => root.style.removeProperty('font-size'));
            await _show(tester, skin, dialog);
            await web.document.fonts.ready.toDart;
            await _settled();
            final web.HTMLElement panel = _one('dialog');
            final web.NodeList parts = panel.querySelectorAll('*');
            expect(_cut(panel), isFalse);
            for (int i = 0; i < parts.length; i++) {
              final web.Element part = parts.item(i)! as web.Element;
              if (const {
                'auto',
                'scroll',
              }.contains(_style(part, 'overflow-x'))) {
                expect(_cut(part), isFalse, reason: part.outerHTML.toString());
              }
            }
          });
        }
      }
    });
  }

  Skin family(String name) => _light.firstWhere((skin) => skin.family == name);

  for (final (String name, String size, String weight) in const [
    ('studio', '14px', '600'),
    ('neubrutalism', '22px', '700'),
  ]) {
    testClient('$name names a drawer like its other panels', (tester) async {
      await _show(
        tester,
        family(name),
        const a.ArcaneDrawer.left(
          isOpen: true,
          header: a.Text.heading3('Filters'),
          onClose: _nothing,
          child: a.Text('Unread only'),
        ),
      );
      final web.HTMLElement title = _one('dialog [data-panel-title]');
      expect(title.textContent, 'Filters');
      expect(_style(title, 'font-size'), size);
      expect(_style(title, 'font-weight'), weight);
    });
  }

  for (final (String name, String size, String weight) in const [
    ('arcane', '14px', '600'),
    ('neon', '13px', '600'),
    ('knowledgeBase', '14px', '600'),
    ('minimalism', '12px', '500'),
  ]) {
    testClient('$name sets the button of a palette in the type of buttons', (
      tester,
    ) async {
      await _show(
        tester,
        family(name),
        const a.ArcaneCommand(
          isOpen: true,
          onClose: _nothing,
          groups: [
            a.CommandGroup(
              heading: 'Lists',
              items: [a.CommandItem(label: 'New list', onSelect: _nothing)],
            ),
          ],
        ),
      );
      final web.NodeList buttons = _one('dialog').querySelectorAll('button');
      final web.Element close = [
        for (int i = 0; i < buttons.length; i++)
          buttons.item(i)! as web.Element,
      ].firstWhere((button) => button.textContent == 'Close');
      expect(_style(close, 'font-weight'), weight);
      expect(_style(close, 'font-size'), size);
    });
  }

  testClient('an open dialog stays still while the colors change', (
    tester,
  ) async {
    final List<Skin> modes = <Skin>[
      for (final Skin skin in skins)
        if (skin.name.startsWith('Studio')) skin,
    ];
    expect(modes, hasLength(2));
    int openings = 0;
    final JSFunction count = ((web.AnimationEvent event) {
      if (event.animationName == 'arcane-panel-in') openings++;
    }).toJS;
    web.document.addEventListener('animationstart', count);
    addTearDown(
      () => web.document.removeEventListener('animationstart', count),
    );
    tester.pumpComponent(
      ArcaneApp(child: _Themed(modes.first, const _Measured())),
    );
    await _settled();
    _one('button').click();
    await _settled();
    expect(openings, 1);
    await _ThemedState.latest.change(modes.last);
    await _ThemedState.latest.change(modes.first);
    await _settled();
    expect(openings, 1);
    final web.HTMLElement dialog = _one('dialog[open]');
    expect(dialog.matches(':modal'), isTrue);
    dialog.dispatchEvent(web.Event('cancel', web.EventInit(cancelable: true)));
    await _settled();
    expect(web.document.querySelector('dialog[open]'), isNull);
    _one('button').click();
    await _settled();
    expect(_one('dialog[open]').matches(':modal'), isTrue);
    expect(openings, 2);
  });

  testClient('a comic close box ends with the fields', (tester) async {
    _window(390, 844);
    await _show(
      tester,
      family('neucomic'),
      const a.ArcaneDialog(
        isOpen: true,
        title: 'Edit book',
        onClose: _nothing,
        child: a.TextInput(label: 'Title', onChanged: _nothing),
      ),
    );
    final web.HTMLElement close = _one('[data-panel-close]');
    expect((close.offsetWidth, close.offsetHeight), (36, 36));
    expect(
      close.getBoundingClientRect().right,
      closeTo(_one('dialog input').getBoundingClientRect().right, 4),
    );
  });
}
