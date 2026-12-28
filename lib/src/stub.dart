import 'dart:convert';

import 'package:universal_web/web.dart' as web;

import 'package:jaspr/dom.dart' as dom;
import 'package:arcane_ui/arcane_ui.dart';
import 'package:jaspr/jaspr.dart' as h;

PlatformServices services() => PlatformServices();
const bool isApple = false, hovers = true;
RouteHistory history() => MemoryHistory();
Future<bool> confirm(String title, String message) async => false;
void notify(String message) {}
VoidCallback watchAppearance(ValueChanged<SystemAppearance> onChange) => () {};
VoidCallback watchViewport(void Function(double top, double bottom) onChange) =>
    () {};
VoidCallback observe(h.BuildContext c, ValueChanged<BoxConstraints> resize) =>
    () {};
VoidCallback fitHeading(
  h.BuildContext c, {
  required double size,
  required String font,
  required bool fixed,
  required bool oneLine,
  required ValueChanged<double> report,
}) => () {};
VoidCallback watchMotionVisibility(
  h.BuildContext context,
  ValueChanged<bool> update, {
  VoidCallback? onReduced,
}) => () {};
VoidCallback watchCssAnimation(
  h.BuildContext context,
  ValueChanged<bool> update,
) => () {};
VoidCallback animate(
  h.BuildContext c,
  AsciiField Function() field,
  AsciiMotionSettings Function() motionSettings,
) => () {};
void preserveInputs(h.BuildContext c) {}

class PanelController {
  bool get shows => false;
  void sync(h.BuildContext context, Panel panel) {}
  void close(Panel panel) {}
}

VoidCallback sampleSignal(
  h.BuildContext context,
  ValueChanged<double> advance, {
  int minIntervalMs = 100,
  VoidCallback? onReduced,
}) => () {};

void focusFirst(h.BuildContext context) {}
void focusEditor(h.BuildContext context) {}
String? shownText(h.GlobalKey field) => null;
String fieldText(h.BuildContext context) => '';
String textOf(web.Event event) => '';
bool hasFocus(h.BuildContext context) => false;
void replaceText(h.BuildContext context, String text) {}
void writeChoice(h.BuildContext context, int index) {}
VoidCallback openOver(h.BuildContext context, {VoidCallback? before}) => () {};
void writeValue(
  h.BuildContext context,
  String value, {
  bool onlyIfEmpty = false,
}) {}

// Jaspr indents literal newlines in formatted HTML. Escape the entire value
// before substituting numeric line feeds to preserve the user's indentation.
h.Component multilineText(String value) {
  final escaped = const HtmlEscape(HtmlEscapeMode.element).convert(value);
  final lines = escaped.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  // HTML parsers discard the first line feed immediately inside a textarea.
  final content = lines.startsWith('\n') ? '\n$lines' : lines;
  return dom.RawText(content.replaceAll('\n', '&#10;'));
}

void focusMenu(
  h.BuildContext context,
  int? index, {
  int level = 0,
  bool fromTop = false,
}) {}
VoidCallback? heldFocus() => null;
({double x, double y})? spotIn(h.BuildContext context, PointerSpot spot) =>
    null;
void focusRow(web.HTMLElement row) {}
void turnMenubar(h.BuildContext context, int step, {required bool open}) {}
void focusField(web.Event event) {}
VoidCallback holdFocus() => () {};
VoidCallback watchPresses() => () {};
bool cascadesMenus() => false;
Map<String, String> popupSize(String id, {bool fitted = false}) => const {};
VoidCallback anchorMenu(
  h.BuildContext context,
  DropdownAlignment alignment,
  VoidCallback dismiss, {
  ({double x, double y})? origin,
  ArcaneHoverCard? floating,
  VoidCallback? onEscape,
}) => () {};

({double x, double y})? menuOrigin(web.MouseEvent event) => null;

web.HTMLElement? relatedFocus(web.FocusEvent event) => null;

bool imageComplete(h.BuildContext context) => false;

bool brokenAvatar(h.BuildContext context) => false;

double resizeCoordinate(web.PointerEvent event, bool horizontal) => 0;

VoidCallback rememberScroll(h.BuildContext context, String id) => () {};

void focusFloating(h.BuildContext context, bool popup) {}
void leaveFloating(h.BuildContext context) {}

void paintCarousel(h.BuildContext context, CarouselTrack track) {}

void stackTabs(h.BuildContext context) {}

VoidCallback watchTabs(h.BuildContext context) => () {};

VoidCallback revealTab(h.BuildContext context) => () {};

VoidCallback observeGallery(
  h.BuildContext context,
  void Function(List<double>, bool) resize,
) => () {};

void syncTableCheckbox(h.BuildContext context, bool? value) {}

double? setVirtualOffset(h.BuildContext context, double offset) => null;
void reveal(h.BuildContext context) {}

class RuleSheet {
  RuleSheet(String name);
  String? take(h.BuildContext context) => null;
  void add(String rule) {}
  void write(String css) {}
  void dispose() {}
}

String? sentText(h.BuildContext context, String tag) => null;
String? sentChoice(h.BuildContext context) => null;
bool? sentOpen(h.BuildContext context) => null;
bool isOpen(h.BuildContext context) => false;
VoidCallback watchKeys(void Function(web.Event event) onKey) => () {};
