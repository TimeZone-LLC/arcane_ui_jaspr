import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:jaspr/jaspr.dart' as h;
import 'package:universal_web/web.dart' as web;

/// The letters of a caret field in the page of a server, which stay as they
/// were sent.
class CaretEditor {
  CaretEditor({
    required bool Function(web.Event event) onKey,
    required a.ValueChanged<a.CaretText> report,
    required a.TypedText typed,
    required String Function(a.Color color) tone,
  });

  String? get text => null;
  void attach(h.BuildContext context, a.CaretField field) {}
  void update(a.CaretField field, {required bool takes}) {}
  void dispose() {}
}
