import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

/// Lets the page believe that a finger is all there is. Call it before the
/// first build.
void useTouch() {
  final JSObject window = web.window as JSObject;
  if (window.has('_media')) return;
  final JSAny? real = window['matchMedia'];
  window['matchMedia'] = ((JSString query) {
    final String asked = query.toDart.replaceAll(' ', '');
    if (asked.contains('hover:hover')) {
      return web.window.callMethod<JSAny>('_media'.toJS, 'not all'.toJS);
    }
    return web.window.callMethod<JSAny>('_media'.toJS, query);
  }).toJS;
  window['_media'] = real;
  addTearDown(() {
    window
      ..['matchMedia'] = real
      ..delete('_media'.toJS);
  });
}

/// Turns the rules for a finger on. Call it again after new styles came.
void touchRules() {
  final web.StyleSheetList sheets = web.document.styleSheets;
  for (int i = 0; i < sheets.length; i++) {
    _turnOn(sheets.item(i)!.cssRules);
  }
}

void _turnOn(web.CSSRuleList rules) {
  for (int i = 0; i < rules.length; i++) {
    final web.CSSRule rule = rules.item(i)!;
    if (!rule.isA<web.CSSMediaRule>()) continue;
    final web.CSSMediaRule media = rule as web.CSSMediaRule;
    media.media.mediaText = media.media.mediaText.replaceAll(
      '(pointer: coarse)',
      '(min-width: 0px)',
    );
    _turnOn(media.cssRules);
  }
}
