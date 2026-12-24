import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr/jaspr.dart' as h;

/// The window of a page that a server draws, which is none.
class HostWindow implements PageWindow, PageScroll {
  final h.AppBinding _binding;
  HostWindow(this._binding);

  void route(PageRoutes? routes) {}
  void dispose() {}

  @override
  Uri get address {
    final String base = _binding.basePath;
    return Uri.parse(
      '${base.endsWith('/') ? base.substring(0, base.length - 1) : base}'
      '${_binding.currentUrl}',
    );
  }

  @override
  double get width => 0;
  @override
  double get height => 0;
  @override
  double get x => 0;
  @override
  double get y => 0;
  @override
  double get maxX => 0;
  @override
  double get maxY => 0;
  @override
  bool get hovers => false;
  final List<KeyHandler> keys = const [];
  @override
  VoidCallback onKey(KeyHandler handler) => () {};
  @override
  bool get hasFocus => false;
  @override
  bool get showsFocus => false;
  @override
  PageScroll get scroll => this;
  @override
  PageScroll? scrollOf(String id) => null;
  @override
  BoxArea? areaOf(String id) => null;
  @override
  String? recall(String name) => null;
  @override
  Future<bool> copy(String text) async => false;

  @override
  void moveTo({double? x, double? y, bool smooth = false}) {}
  @override
  void reveal(String id, {bool smooth = false, bool nearest = false}) {}
  @override
  void focus(String id, {bool scrolls = true}) {}
  @override
  void moveFocus(List<String> ids, int step, {bool wraps = false}) {}
  @override
  void holdScroll(bool held) {}
  @override
  void open(String href) {}
  @override
  void rename(String href) {}
  @override
  void afterBuild(VoidCallback callback) {}
  @override
  void remember(String name, String? value) {}

  @override
  VoidCallback follow(VoidCallback onScroll) => _nothing;
  @override
  VoidCallback watch(String id, ValueChanged<bool> onSight) => _nothing;
  @override
  VoidCallback everyFrame(ValueChanged<Duration> onFrame) => _nothing;
  @override
  VoidCallback onResize(VoidCallback callback) => _nothing;
}

void _nothing() {}

/// The events with which a box follows a pointer. A server sends none.
Map<String, h.EventCallback> pointerEvents(StyledBox box) => const {};
