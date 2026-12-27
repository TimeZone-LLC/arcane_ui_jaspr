@TestOn('browser')
library;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr_test/client_test.dart';
import 'package:web/web.dart' as web;

import 'support/bench_page.dart';
import 'support/finger.dart';
import 'support/live_page.dart';

void main() {
  for (final int width in [390, 320]) {
    testClient('a toast keeps its icon beside its words at $width px', (
      tester,
    ) async {
      windowSize(width, 700);
      useFinger();
      final ToastManager toasts = ToastManager();
      addTearDown(toasts.dispose);
      await Bench(tester, () => ArcaneSonner(manager: toasts)).show();
      toasts.success(
        'Applied 1 file',
        duration: 0,
        action: ToastAction(label: 'Undo on the server', onPressed: () {}),
      );
      await frames(3);
      applyFingerRules();
      await frames(3);
      final web.DOMRect toast = areaOf(all('[data-alert]').single);
      final web.DOMRect mark = areaOf(
        all('[data-alert] [aria-hidden=true]').first,
      );
      final web.DOMRect words = areaOf(
        all('[data-alert] div')
            .lastWhere((box) => box.textContent == 'Applied 1 file'),
      );
      final List<web.DOMRect> buttons = [
        for (final web.HTMLElement button in all('[data-alert] button'))
          areaOf(button),
      ];
      expect(words.left, greaterThan(mark.right));
      expect(words.top, lessThan(mark.bottom));
      expect(words.height, lessThan(20), reason: 'One line is enough');
      expect(buttons, hasLength(2));
      expect(buttons.first.top, buttons.last.top);
      for (final web.DOMRect button in buttons) {
        expect(button.right, lessThan(toast.right));
        expect(button.bottom, lessThanOrEqualTo(toast.bottom));
        final bool beside = button.top < words.bottom;
        expect(beside, width == 390, reason: 'Under the words of a small one');
      }
    });
  }
}
