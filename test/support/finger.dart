import 'dart:js_interop';

import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

/// Gives the page a finger, which asks for 44 pixels and for scrollbars that
/// take no room.
void useFinger() {
  final web.Element touch = web.document.createElement('style')
    ..textContent =
        '.arcane-ui{--touch:44px!important}*{scrollbar-width:none!important}';
  web.document.head!.append(touch);
  addTearDown(() => touch.remove());
}

/// Makes the rules for a finger hold that the boxes on the page have by now.
void applyFingerRules() {
  void visit(web.CSSRuleList rules) {
    for (int i = 0; i < rules.length; i++) {
      final web.CSSRule rule = rules.item(i)!;
      if (rule.isA<web.CSSMediaRule>()) {
        final web.MediaList media = (rule as web.CSSMediaRule).media;
        if (media.mediaText.contains('coarse')) {
          media.mediaText = media.mediaText.replaceAll(
            '(pointer: coarse)',
            '(min-width: 0px)',
          );
        }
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
