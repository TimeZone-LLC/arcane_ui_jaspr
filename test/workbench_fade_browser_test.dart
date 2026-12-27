@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/live_page.dart';

/// Makes the rules hold for a person who asks for less motion.
void _wantLessMotion() {
  void visit(web.CSSRuleList rules) {
    for (int i = 0; i < rules.length; i++) {
      final web.CSSRule rule = rules.item(i)!;
      if (rule.isA<web.CSSMediaRule>()) {
        final web.MediaList media = (rule as web.CSSMediaRule).media;
        media.mediaText = media.mediaText
            .replaceAll('(prefers-reduced-motion: reduce)', '(min-width: 0px)')
            .replaceAll(
              '(prefers-reduced-motion: no-preference)',
              '(max-width: 0px)',
            );
      }
      if (rule.isA<web.CSSGroupingRule>()) {
        visit((rule as web.CSSGroupingRule).cssRules);
      }
    }
  }

  final web.StyleSheetList sheets = web.document.styleSheets;
  for (int i = 0; i < sheets.length; i++) {
    visit(sheets.item(i)!.cssRules);
  }
}

/// What the movement [name] starts with.
String? _start(String name) {
  final web.StyleSheetList sheets = web.document.styleSheets;
  for (int i = 0; i < sheets.length; i++) {
    final web.CSSRuleList rules = sheets.item(i)!.cssRules;
    for (int j = 0; j < rules.length; j++) {
      final web.CSSRule rule = rules.item(j)!;
      if (!rule.isA<web.CSSKeyframesRule>()) continue;
      final web.CSSKeyframesRule frames = rule as web.CSSKeyframesRule;
      if (frames.name != name) continue;
      return frames.cssRules.item(0)!.cssText;
    }
  }
  return null;
}

/// How long what floats over the page takes to appear, or null if it is there
/// at once.
String? _fade() {
  final web.HTMLElement popup = all(':popover-open').last;
  for (final web.Element? box in [popup, popup.firstElementChild]) {
    final web.CSSStyleDeclaration style = web.window.getComputedStyle(box!);
    if (style.animationName != 'none' && style.animationDuration != '0s') {
      expect(_start(style.animationName), contains('opacity: 0;'));
      return style.animationDuration;
    }
  }
  return null;
}

void main() {
  final Map<String, (Widget, void Function())> parts = {
    'a menu': (
      ArcaneDropdownMenu(
        trigger: const Button(id: 'menu', label: 'Menu'),
        items: [MenuItemAction(label: 'Copy', onSelect: () {})],
      ),
      () => one('menu').click(),
    ),
    'a select': (
      ArcaneSelect(
        id: 'select',
        options: const [
          ArcaneSelectOption(value: 's', label: 'Small'),
          ArcaneSelectOption(value: 'l', label: 'Large'),
        ],
        onChanged: (_) {},
      ),
      () => one('select').click(),
    ),
    'a searched list': (
      ArcaneCombobox<int>(
        id: 'item',
        options: const [ComboboxOption(value: 1, label: 'Acacia')],
        onChanged: (_) {},
      ),
      () => one('item-trigger').click(),
    ),
    'a month': (
      ArcaneDatePicker(label: 'Return by', onChanged: (_) {}),
      () => all('[data-date-trigger]').first.click(),
    ),
    'a popover': (
      WorkPopover(
        label: 'Grid',
        trigger: const Button(id: 'popover', label: 'Grid'),
        builder: (_) => const Text('Lines'),
      ),
      () => one('popover').click(),
    ),
    'a tip': (
      const Button(id: 'tip', label: 'Save', tooltip: 'Keeps the page'),
      () => point('pointerenter', 0, 0, box: one('tip')),
    ),
    'a list of words': (
      WorkSuggest<String>(
        label: 'Tags',
        word: '',
        matches: const [WorkMatch('oak', 'oak'), WorkMatch('elm', 'elm')],
        onChosen: (_) {},
        builder: (onKey, says) =>
            StyledField(id: 'words', onKey: onKey, semantics: says),
      ),
      () => one('words').focus(),
    ),
    'a color': (
      WorkColor(
        label: 'Glow',
        value: const Color(0xff336699),
        onChanged: (_) {},
      ),
      () => all('button[aria-haspopup=dialog]').first.click(),
    ),
  };
  for (final MapEntry(key: name, value: (part, open)) in parts.entries) {
    testClient('$name appears in 120 ms, or at once for less motion', (
      tester,
    ) async {
      await Bench(tester, () => part).show();
      open();
      await until(() => all(':popover-open').isNotEmpty);
      expect(_fade(), '0.12s');
      _wantLessMotion();
      expect(_fade(), isNull);
    });
  }
}
