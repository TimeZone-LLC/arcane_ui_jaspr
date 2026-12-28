import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:universal_web/web.dart' as web;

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
  BoxArea get area => const BoxArea(0, 0, 0, 0);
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
  @override
  bool get isApple => false;
  @override
  bool get takesFiles => false;
  @override
  PageFullScreen get fullScreen => const NoFullScreen();
  final List<KeyHandler> keys = const [];
  @override
  VoidCallback onKey(KeyHandler handler) => () {};
  @override
  bool get hasFocus => false;
  @override
  bool holdsFocus(String id) => false;
  @override
  bool get showsFocus => false;
  @override
  PageScroll get scroll => this;
  @override
  PageScroll? scrollOf(String id) => null;
  @override
  PageScroll scrollAround(String id) => this;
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
  void focus(String id, {bool scrolls = true, bool selects = true}) {}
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
  @override
  VoidCallback onSize(String id, VoidCallback callback) => _nothing;
  @override
  VoidCallback onFiles({
    required ValueChanged<bool> onHover,
    required ValueChanged<List<PageFile>> onDrop,
  }) => _nothing;
}

void _nothing() {}

/// The events with which a box follows a pointer. A server sends none.
Map<String, h.EventCallback> pointerEvents(StyledBox box) => const {};

/// The events with which a pointer asks a box for its menu.
Map<String, h.EventCallback> menuEvents(ValueChanged<PointerSpot> onMenu) =>
    const {};
void askByKey(web.Event event, ValueChanged<PointerSpot> onMenu) {}

/// What a browser tells about a key. A server has none.
const bool isApple = false, isCovered = false;
bool takesText(web.EventTarget? target) => false;
String? placeOf(web.KeyboardEvent press) => null;
void keepSpaceDown() {}
