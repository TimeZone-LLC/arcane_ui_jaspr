import 'package:arcane_ui/arcane_ui.dart' show StyledBox, VoidCallback;
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:web/web.dart' as web;

/// The controls that the Tab key passes over right now, and what each says of
/// itself.
final Map<web.Element, String?> _passed = {};

/// Leads the Tab key past what is in a box with [StyledBox.tabPasses].
///
/// A browser knows no such thing, and a screen reader reads `inert` as not
/// there. So the controls stop being stops only while the browser looks for
/// the next one.
VoidCallback leadTabs() {
  final List<VoidCallback> ends = [
    listen(web.window, 'keydown', (web.Event event) {
      if ((event as web.KeyboardEvent).key != 'Tab') return;
      _restore();
      final web.NodeList found = web.document.querySelectorAll(
        '[data-tab-passes] :is(a[href],button,input,select,textarea,summary,'
        '[tabindex]):not([tabindex^="-"])',
      );
      for (int i = 0; i < found.length; i++) {
        final web.Element control = found.item(i)! as web.Element;
        _passed[control] = control.getAttribute('tabindex');
        control.setAttribute('tabindex', '-1');
      }
    }, capture: true),
    // One of these follows, whether the focus goes on, stays or leaves the page.
    for (final String after in const ['focusin', 'keyup', 'blur'])
      listen(web.window, after, (_) => _restore(), capture: true),
  ];
  return () {
    _restore();
    for (final VoidCallback end in ends) {
      end();
    }
  };
}

void _restore() {
  _passed
    ..forEach((web.Element control, String? own) {
      own == null
          ? control.removeAttribute('tabindex')
          : control.setAttribute('tabindex', own);
    })
    ..clear();
}
