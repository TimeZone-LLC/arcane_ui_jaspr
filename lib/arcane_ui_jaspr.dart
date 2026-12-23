import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui/label_face.dart';
import 'package:arcane_ui/meter_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/tab_face.dart';
import 'package:arcane_ui/menu_face.dart';
import 'package:arcane_ui/alert_face.dart';
import 'package:arcane_ui/calendar_face.dart';
import 'package:arcane_ui/display_face.dart';
import 'package:arcane_ui/picker_face.dart';
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui/sidebar_face.dart';
import 'package:arcane_ui/card_face.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/pagination_face.dart';
import 'package:arcane_ui/printed_arrows.dart';
import 'package:arcane_ui/resize_face.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui/toggle_face.dart';
import 'package:jaspr/jaspr.dart' as h;
import 'package:jaspr/dom.dart' as dom;
import 'package:universal_web/web.dart' as web;
import 'package:arcane_ui_jaspr/src/stub.dart'
    if (dart.library.js_interop) 'package:arcane_ui_jaspr/src/browser.dart'
    as browser;

part 'src/fonts.dart';
part 'src/style_sheet.dart';
part 'src/family.dart';
part 'src/heading.dart';
part 'src/families/plain.dart';
part 'src/families/arcane.dart';
part 'src/families/shadcn.dart';
part 'src/families/studio.dart';
part 'src/families/studio_css.dart';
part 'src/families/ascii.dart';
part 'src/families/ascii_frame.dart';
part 'src/families/minimalism.dart';
part 'src/families/neon.dart';
part 'src/families/neubrutalism.dart';
part 'src/families/neucomic.dart';
part 'src/families/comic_print.dart';
part 'src/families/comic_css.dart';
part 'src/families/comic_fields.dart';
part 'src/families/comic_states.dart';
part 'src/families/win95.dart';
part 'src/families/knowledge_base.dart';
part 'src/avatar.dart';
part 'src/labels.dart';
part 'src/pixels.dart';
part 'src/links.dart';
part 'src/meters.dart';
part 'src/sliders.dart';
part 'src/alert.dart';
part 'src/breadcrumbs.dart';
part 'src/structure.dart';
part 'src/tables.dart';
part 'src/resizable.dart';
part 'src/screens.dart';
part 'src/gestures.dart';
part 'src/interactions.dart';
part 'src/choices.dart';
part 'src/command.dart';
part 'src/calendar.dart';
part 'src/sidebar.dart';
part 'src/card_face.dart';
part 'src/pagination.dart';
part 'src/disclosure.dart';
part 'src/dialog_face.dart';
part 'src/combobox.dart';
part 'src/date_popup.dart';
part 'src/toggle.dart';
part 'src/tabs.dart';
part 'src/fields.dart';
part 'src/select_popup.dart';
part 'src/floating.dart';
part 'src/gallery.dart';
part 'src/flexi_cards.dart';
part 'src/card_image.dart';
part 'src/carousel.dart';
part 'src/slot_counter.dart';
part 'src/minimalism.dart';
part 'src/menu.dart';
part 'src/menu_classic.dart';
part 'src/menu_print.dart';
part 'src/menu_skin.dart';
part 'src/otp.dart';
part 'src/nav_dropdown.dart';
part 'src/toast.dart';

a.SlotRegistry<h.Component> webSlots() => a.SlotRegistry<h.Component>();
a.PlatformServices webServices() => browser.services();

class ArcaneApp extends h.StatefulComponent {
  final a.Widget child;
  final a.PlatformServices? services;
  final a.SlotRegistry<h.Component>? slots;

  /// CSS classes for infinite carousel tracks, selected by shared string key.
  /// Use the same mapping on the server and during hydration.
  final Map<String, String> carouselTrackClasses;
  const ArcaneApp({
    required this.child,
    this.services,
    this.slots,
    this.carouselTrackClasses = const {},
    super.key,
  });
  @override
  h.State<ArcaneApp> createState() => _AppState();
}

class _AppState extends h.State<ArcaneApp> {
  @override
  void initState() {
    super.initState();
    if (h.kIsWeb) context.binding.addPostFrameCallback(styles.settle);
    browser.preserveInputs(context);
  }

  int _groups = 0;
  late final history = browser.history();
  late final services = component.services ?? webServices();
  late final _Styles styles = _Styles(
    _Families.of(context),
    counting: h.kIsWeb,
  );
  @override
  h.Component build(h.BuildContext context) => _StyleScope(
    styles,
    child: _Viewport(
      _Host(
        services,
        component.slots,
        component.carouselTrackClasses,
        () => 'arcane-group-${_groups++}',
      ).render(a.Routes(history: history, child: component.child)),
    ),
  );

  @override
  void dispose() {
    styles.dispose();
    super.dispose();
  }
}

// Only fixed overlays subscribe. Ordinary screen state stays mounted as the
// browser moves the visual viewport around the active editor.
class _Viewport extends h.StatefulComponent {
  final h.Component child;
  const _Viewport(this.child);
  @override
  h.State<_Viewport> createState() => _ViewportState();
}

class _ViewportState extends h.State<_Viewport> {
  double top = 0, bottom = 0;
  a.VoidCallback? stop, stopAppearance, stopPresses;
  a.SystemAppearance appearance = a.defaultAppearance;

  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      stopPresses = browser.watchPresses();
      stopAppearance = browser.watchAppearance((value) {
        if (!mounted || value == appearance) return;
        setState(() => appearance = value);
      });
      stop = browser.watchViewport((above, below) {
        if (!mounted || (above == top && below == bottom)) return;
        setState(() {
          top = above;
          bottom = below;
        });
      });
    });
  }

  @override
  h.Component build(h.BuildContext context) => _Appearance(
    appearance,
    child: _ViewInsets(top, bottom, child: component.child),
  );

  @override
  void dispose() {
    stop?.call();
    stopAppearance?.call();
    stopPresses?.call();
    super.dispose();
  }
}

class _Appearance extends h.InheritedComponent {
  final a.SystemAppearance value;
  const _Appearance(this.value, {required super.child});

  @override
  bool updateShouldNotify(_Appearance oldComponent) =>
      value != oldComponent.value;
}

class _ViewInsets extends h.InheritedComponent {
  final double top, bottom;
  const _ViewInsets(this.top, this.bottom, {required super.child});

  static _ViewInsets of(h.BuildContext context) =>
      context.dependOnInheritedComponentOfExactType<_ViewInsets>()!;

  @override
  bool updateShouldNotify(_ViewInsets oldComponent) =>
      top != oldComponent.top || bottom != oldComponent.bottom;
}

class _Scope extends h.InheritedModel<Type> {
  final a.InheritedWidget value;
  const _Scope(this.value, {required super.child});
  @override
  bool isSupportedAspect(Object aspect) => aspect == value.runtimeType;
  @override
  bool updateShouldNotify(_Scope oldComponent) =>
      value.runtimeType != oldComponent.value.runtimeType ||
      value.updateShouldNotify(oldComponent.value);
  @override
  bool updateShouldNotifyDependent(
    _Scope oldComponent,
    Set<Type> dependencies,
  ) =>
      dependencies.contains(value.runtimeType) &&
      updateShouldNotify(oldComponent);
}

a.BuildContext _context(h.BuildContext c, _Host host) => a.BuildContext(
  (type) {
    final scope = h.InheritedModel.inheritFrom<_Scope>(c, aspect: type);
    return scope?.value.runtimeType == type ? scope?.value : null;
  },
  reveal: () => browser.reveal(c),
  isServer: !h.kIsWeb,
  readAppearance: () =>
      c.dependOnInheritedComponentOfExactType<_Appearance>()?.value ??
      a.defaultAppearance,
  services: host.services,
  confirm: browser.confirm,
  notify: browser.notify,
);

class _Host {
  final a.PlatformServices services;
  final a.SlotRegistry<h.Component>? slots;
  final String Function() groupName;
  final Map<String, String> carouselTrackClasses;
  _Host(this.services, this.slots, this.carouselTrackClasses, this.groupName);

  // One node per widget object, so an unchanged child keeps what it built.
  final Expando<_Node> _nodes = Expando<_Node>();
  h.Component render(a.Widget node) => _nodes[node] ??= _Node(
    this,
    node,
    key: node.key == null ? null : h.ValueKey(node.key),
  );
}

class _Node extends h.StatelessComponent {
  final _Host host;
  final a.Widget node;
  const _Node(this.host, this.node, {super.key});

  // Jaspr matches siblings by type, and one adapter type would match them all.
  @override
  Type get runtimeType => node.runtimeType;

  @override
  h.Component build(h.BuildContext context) {
    final w = node;
    final c = _context(context, host);
    if (w is a.StatefulWidget) return _Mounted(host, w);
    if (w is a.CardCarousel &&
        w.height == null &&
        w.children.every(
          (child) =>
              child is a.Card &&
              !child.fillWidth &&
              CardFace.resolve(c.theme, child) != null,
        )) {
      return _cardCarousel(w, host);
    }
    if (w is DatePickerControl &&
        w.trigger.face != null &&
        c.theme.colors.roles != null) {
      return _DatePopup(w, host, c.theme);
    }
    if (w is ComboboxControl &&
        w.trigger.face != null &&
        c.theme.colors.roles != null) {
      return _Combobox(w, host, c.theme);
    }
    if (w is PickerControl) return _pickerField(w, host);
    if (w is a.StatelessWidget) {
      final built = c.guard(
        () => switch (w) {
          a.ArcaneToggleButton() || a.ArcaneToggleGroup() => renderToggle(w, c),
          _ => w.build(c),
        },
      );
      if (w is a.ArcaneDialog &&
          built is a.Panel &&
          w.child is! a.CommandRegion &&
          c.theme.colors.roles != null) {
        return _Panel(
          built,
          host.render(built.content),
          built.entrance(c.theme),
          face: _DialogFace(w, c.theme, host),
        );
      }
      if (w is a.ArcaneMenubar) {
        return _el(
          'div',
          attrs: {'data-menubar': ''},
          css: _bare,
          children: [host.render(built)],
        );
      }
      return host.render(built);
    }
    if (w is a.InheritedWidget) {
      final scope = _Scope(w, child: host.render(w.child));
      if (w is a.Theme) return themeElement(w.data, scope);
      if (w is CalendarPopup) {
        return _el('div', attrs: {'data-month': ''}, children: [scope]);
      }
      return scope;
    }
    if (w is a.PlatformSlot) {
      return host.slots?.build(w, host.render) ?? host.render(w.fallback);
    }
    return _primitive(w, host, c, context);
  }
}

/// A child inside an element of its parent. It still matches by its own type.
class _Slot extends h.StatelessComponent {
  final a.Widget node;
  final h.Component child;
  _Slot(this.node, this.child)
    : super(key: node.key == null ? null : h.ValueKey(node.key));

  @override
  Type get runtimeType => node.runtimeType;

  @override
  h.Component build(h.BuildContext context) => child;
}

class _Mounted extends h.StatefulComponent {
  final _Host host;
  final a.StatefulWidget node;
  const _Mounted(this.host, this.node);
  @override
  h.State<_Mounted> createState() => _MountedState();
}

class _MountedState extends h.State<_Mounted> {
  late final a.StateBinding binding;
  @override
  void initState() {
    super.initState();
    binding = a.StateBinding(
      component.node,
      _context(context, component.host),
      setState,
    );
  }

  @override
  void didUpdateComponent(_Mounted oldComponent) {
    super.didUpdateComponent(oldComponent);
    binding.update(component.node);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    binding.state.didChangeDependencies();
  }

  @override
  h.Component build(h.BuildContext context) =>
      component.host.render(binding.build());
  @override
  void dispose() {
    binding.dispose();
    super.dispose();
  }
}

String _color(int color) =>
    '#${(color & 0xffffff).toRadixString(16).padLeft(6, '0')}${(color >>> 24).toRadixString(16).padLeft(2, '0')}';
String _distribution(String name) => switch (name) {
  'spaceBetween' => 'space-between',
  'spaceAround' => 'space-around',
  'spaceEvenly' => 'space-evenly',
  'start' => 'flex-start',
  'end' => 'flex-end',
  _ => name,
};

Map<String, String> _alignment(a.Alignment value) => {
  'display': 'grid',
  'align-items': ['start', 'center', 'end'][value.index ~/ 3],
  'justify-items': ['start', 'center', 'end'][value.index % 3],
};

bool _plainClick(web.MouseEvent click) =>
    !click.defaultPrevented &&
    !click.ctrlKey &&
    !click.metaKey &&
    !click.shiftKey &&
    !click.altKey &&
    click.button == 0;

h.EventCallback _localNavigation(Uri uri, a.ValueChanged<Uri> navigate) {
  return (event) {
    if (!_plainClick(event as web.MouseEvent)) return;
    event.preventDefault();
    navigate(uri);
  };
}

String _px(num value) => value.isInfinite ? '100%' : '${value}px';

/// Type sizes follow the font size the reader sets in the browser.
String _rem(double pixels) => '${pixels / 16}rem';
String _insets(a.EdgeInsets p) =>
    [p.top, p.right, p.bottom, p.left].map(_px).join(' ');
h.Component _el(
  String tag, {
  Map<String, String>? css,
  Map<String, String>? attrs,
  Map<String, h.EventCallback>? events,
  List<h.Component>? children,
  String? classes,
  h.Key? key,
}) => h.Component.element(
  tag: tag,
  classes: classes,
  attributes: attrs,
  events: events,
  styles: css == null ? null : dom.Styles(raw: css),
  children: children,
  key: key,
);

/// A server escapes text, and a style element would read `&gt;` as written.
h.Component _styleSheet(String css) => _el(
  'style',
  children: [h.kIsWeb ? h.Component.text(css) : dom.RawText(css)],
);

String _textTag(a.TextRole role, {bool heading = false}) => switch (role) {
  a.TextRole.title => 'h1',
  a.TextRole.section => 'h2',
  a.TextRole.subsection => 'h3',
  a.TextRole.minorHeading => 'h4',
  a.TextRole.code => 'code',
  a.TextRole.paragraph => 'p',
  a.TextRole.inline => heading ? 'h2' : 'span',
};

h.Component _motionElement(
  String tag, {
  required String? animation,
  required Map<String, String> css,
  Map<String, String>? attrs,
  List<h.Component>? children,
}) {
  h.Component element(bool visible) => _el(
    tag,
    classes: animation,
    css: css,
    attrs: visible ? {...?attrs, 'data-motion-visible': ''} : attrs,
    children: children,
  );
  if (!h.kIsWeb) return element(false);
  // Changing reduced motion must not replace the underlying DOM node.
  return _VisibleMotion(element, animation, key: h.ValueKey(tag));
}

class _VisibleMotion extends h.StatefulComponent {
  final h.Component Function(bool visible) element;
  final String? animation;
  const _VisibleMotion(this.element, this.animation, {super.key});
  @override
  h.State<_VisibleMotion> createState() => _VisibleMotionState();
}

class _VisibleMotionState extends h.State<_VisibleMotion> {
  a.VoidCallback? stop;
  // Keep visibility in the rendered attributes. A parent rebuild can clear a
  // DOM-only flag without changing the intersection or waking the observer.
  bool visible = false;

  @override
  void initState() {
    super.initState();
    _observe();
  }

  @override
  void didUpdateComponent(_VisibleMotion oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.animation == component.animation) return;
    visible = false;
    stop?.call();
    stop = null;
    _observe();
  }

  void _observe() {
    if (component.animation == null) return;
    context.binding.addPostFrameCallback(() {
      if (mounted && component.animation != null) {
        stop ??= browser.watchCssAnimation(context, (active) {
          if (mounted && visible != active) setState(() => visible = active);
        });
      }
    });
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) => component.element(visible);
}

String _duration(Duration value) => value.inMicroseconds % 1000 == 0
    ? '${value.inMilliseconds}ms'
    : '${value.inMicroseconds / 1000}ms';

String _timing(a.MotionTiming value) =>
    '${_duration(value.duration)} ${value.easing.css}';

Map<String, String> _controlStyle(a.ButtonSize size) {
  final token = switch (size) {
    a.ButtonSize.sm || a.ButtonSize.iconSm => 'sm',
    a.ButtonSize.md || a.ButtonSize.iconMd => 'md',
    a.ButtonSize.lg || a.ButtonSize.iconLg => 'lg',
  };
  return {
    'min-height': 'var(--control-height-$token)',
    'padding': '6px var(--control-padding-x)',
    'font-size': 'var(--control-font-size)',
  };
}

h.Component themeElement(a.ArcaneTheme t, h.Component child) {
  final p = t.colors;
  final timing = t.transitions;
  final a.FontConfig fonts = t.typefaces;
  final a.FieldFace? field = t.fieldFace(a.ButtonSize.md);
  final ({String name, String css}) page = _pageBar(t);
  h.Component element(List<h.Component> sheets) => _el(
    'div',
    classes: 'arcane-ui',
    attrs: {'data-page-bar': page.name},
    events: {..._touchEvents, ..._calendarEvents},
    css: {
      ..._interactionStyle(t),
      ..._FamilyLook.of(t).tokens,
      ..._ChoiceLook.of(t, _ChoiceKind.check).tokens,
      'color-scheme': _isDark(p) ? 'dark' : 'light',
      '--font-sans': _family(t.font),
      '--font-heading': _family(fonts.headingOrSans),
      '--font-control': _family(fonts.controlOrSans),
      '--font-mono': _family(fonts.mono),
      '--ink': _color(p.ink),
      '--danger': _color(a.ComicPrint.of(t)?.alarm ?? _danger(p)),
      '--surface': _color(p.surface),
      '--accent': _color(p.accent),
      '--muted': _color(p.muted),
      '--radius': _px(t.radius),
      '--target': _px(t.targetSize),
      ..._edgeTokens(t),
      if (_isStudio(t)) 'line-height': '${Skin(t).denseLeading}',
      // Lines of bitmap type fall between pixels unless each is a whole number.
      if (a.isBitmapFace(t.font)) ...{
        'line-height': '${20 / 14}',
        // Smoothing on macOS blurs the pixels of a label that starts between
        // two of them.
        '-webkit-font-smoothing': 'none',
      },
      '--house-line': _color(t.borderColor),
      '--house-lift':
          p.roles != null && t.controls.buttonStyle == a.ButtonStyleId.arcane
          ? _shadows(Skin(t).lift(floating: true))
          : 'none',
      '--ring': _color(p.focusRing),
      '--motion': _duration(timing.base.duration),
      '--easing': timing.base.easing.css,
      '--transition-fast': _timing(timing.fast),
      '--transition': _timing(timing.base),
      '--transition-slow': _timing(timing.slow),
      '--transition-slower': _timing(timing.slower),
      '--control-height-sm': _px(t.controlHeight(a.ButtonSize.sm)),
      '--control-height-md': _px(t.controlHeight(a.ButtonSize.md)),
      '--control-height-lg': _px(t.controlHeight(a.ButtonSize.lg)),
      '--control-padding-x': _px(t.controls.paddingX),
      '--control-font-size': _rem(t.controls.fontSize),
      '--control-label-gap': _px(t.controls.labelGap),
      '--group-label-size': _rem(field?.formLabelSize ?? t.bodySize),
      '--group-label-weight': '${field?.formLabelWeight ?? 600}',
      '--group-label-font': _family(field?.labelFont ?? t.font),
      '--note-size': _rem(field?.descriptionSize ?? 14),
      '--note-weight': '${field?.descriptionWeight ?? 400}',
      '--note-ink': _color(field?.descriptionInk ?? p.muted),
      '--note-style': field?.descriptionItalic == true ? 'italic' : 'normal',
      '--note-line': field?.classic == true ? '${16 / 14}' : '1.5',
      'font-family': _family(t.font),
      'font-size': _rem(t.bodySize),
      'font-variant-numeric': switch (t.controls.buttonStyle) {
        a.ButtonStyleId.minimalism => 'tabular-nums',
        a.ButtonStyleId.knowledgeBase => 'oldstyle-nums',
        // Syne defaults to old style figures, so 0 reads as an o.
        a.ButtonStyleId.neubrutalism => 'lining-nums',
        _ => 'normal',
      },
      'color': _color(p.ink),
      'background': _color(p.background),
    },
    children: [...sheets, child],
  );
  return _ThemeRoot(t.controls.buttonStyle, page.css, element);
}

const String _artFont = 'var(--font-art)';

/// Type drawn without smoothing shows a seam between cells of a broken width,
/// so this rounds the size down to a whole pixel for each column.
String _wholeCells(String size) =>
    'calc(round(down,$size*1233/2048,1px)*2048/1233)';

/// Text without one letter or digit is a drawing, such as a rule or a frame.
final RegExp _wordy = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// One figure, which reads as two when it breaks.
final RegExp _figure = RegExp(
  r'^\p{Sc}?[\d.,:]{1,12}[%\p{L}]{0,2}$',
  unicode: true,
);

/// Words in a wrapping row. They go below the mark where they get less than
/// [room] beside it.
Map<String, String> _besideMark(String room) => {
  'flex': '1 1 $room',
  // WebKit holds them at a basis of min-content under a limit of max-content.
  'max-width': 'fit-content',
};

/// A cell that gives its child the whole box and no more. Under a row of 1fr,
/// WebKit drops a flex child to its content when that content changes.
const Map<String, String> _filledCell = {
  'display': 'grid',
  'grid-template': 'minmax(0,auto) / minmax(0,1fr)',
};

/// A shrink-wrapped column renders as inline-flex. This isolates it from the
/// line box around it, so short labels retain their own leading.
Map<String, String> _shrunkCell(a.Widget? child) => switch (child) {
  a.Column(
    mainAxisSize: a.MainAxisSize.min,
    :final a.CrossAxisAlignment effectiveCrossAxisAlignment,
  )
      when effectiveCrossAxisAlignment != a.CrossAxisAlignment.stretch =>
    const {
      'display': 'grid',
      'grid-template-columns': 'minmax(0,1fr)',
      'justify-items': 'start',
    },
  _ => const {},
};

const _css = """
.arcane-ui{min-height:100dvh;line-height:1.45;overflow-wrap:anywhere}
.arcane-ui [data-column-probe]::after{content:" . .";font-size:1px;word-spacing:99999px;white-space:normal}
.arcane-ui *{box-sizing:border-box;min-width:0}
/* An expanded child fills the part of a bounded box that it was given. A
   scroll area gets that height through the space around it. */
@property --outset-y{syntax:"<length>";inherits:false;initial-value:0px}
.arcane-ui :is(.arcane-bounded-column,.arcane-bounded-row,.arcane-expanded)>*>.arcane-expanded>*{height:calc(100% - var(--outset-y))}
.arcane-ui .arcane-expanded>:has(>.scroll-area:only-child){display:grid;grid-template:minmax(0,1fr)/minmax(0,1fr)}
/* When the grid reaches its 160 by 56 cell limit, distribute the space
   between glyphs so pointer coordinates still line up with the artwork. */
.arcane-ui pre[data-scene]{
  container-type:size;contain:strict;--scene-scale:1;
  text-align:left;direction:ltr;letter-spacing:0;white-space:pre;user-select:none
}
/* Isolate frequent glyph paints only while the scene is visible and moving. */
.arcane-ui pre[data-scene][data-animating]{will-change:transform}
.arcane-ui pre[data-sampling=compact]{--scene-scale:1.4}
.arcane-ui pre[data-sampling=compact]>span{transform:scale(var(--scene-scale));transform-origin:top left}
.arcane-ui pre[data-scene]>span{
  letter-spacing:max(0px,calc(100cqw / 160 / var(--scene-scale) - 1ch));
  line-height:max(12px,calc(100cqh / 56 / var(--scene-scale)));
}
.arcane-ui pre[data-backdrop]>span{
  letter-spacing:0;line-height:calc(100cqh / var(--scene-rows,12));
  transform:none
}
.arcane-ui button,.arcane-ui input,.arcane-ui select,.arcane-ui textarea{font:inherit;min-height:var(--target);max-width:100%;color:var(--ink);background:var(--surface);border:1px solid var(--muted);border-radius:var(--radius);padding:8px 14px;accent-color:var(--accent)}
.arcane-ui select{white-space:normal}
.arcane-ui input::placeholder,.arcane-ui textarea::placeholder{color:var(--muted);opacity:1}
.arcane-ui a[href]{cursor:pointer}
:where(.arcane-ui :is(a[href],div[role=button])){border-radius:var(--link-radius)}
.arcane-ui button{cursor:pointer;font-weight:600;appearance:none}
@media (prefers-reduced-motion:no-preference){
.arcane-ui dialog[open][data-panel-motion]{animation:arcane-panel-in var(--panel-motion)}
.arcane-ui dialog[open][data-panel-motion]::backdrop{animation:arcane-backdrop-in var(--panel-motion)}
}
@keyframes arcane-panel-in{from{opacity:0;transform:scale(.96)}to{opacity:1;transform:scale(1)}}
@keyframes arcane-backdrop-in{from{opacity:0}to{opacity:1}}
.arcane-ui button:disabled{cursor:default;opacity:.6}
.arcane-ui :focus-visible{outline:var(--control-focus);outline-offset:var(--control-focus-offset)}
/* These colors flatten every fill, so an outline marks a button and a choice, and a gauge names its own colors. */
@media (forced-colors:active){
.arcane-ui :is(button,a):where([data-arcane-control]:not([data-arcane-control=ghost],[data-arcane-control=link])){outline:1px solid;outline-offset:-1px}
.arcane-ui :is([aria-selected=true],[aria-current],[aria-pressed=true],[data-sidebar-selected]){outline:2px solid Highlight;outline-offset:-2px}
.arcane-ui [aria-invalid=true]{outline:3px double;outline-offset:1px}
.arcane-ui button:is([aria-pressed=true],[data-tab][aria-selected=true]){forced-color-adjust:none;background:Highlight!important}
.arcane-ui button:is([aria-pressed=true],[data-tab][aria-selected=true]),.arcane-ui button:is([aria-pressed=true],[data-tab][aria-selected=true]) *{color:HighlightText!important}
.arcane-ui [data-gauge]{--gauge:CanvasText!important;--gauge-rest:Canvas!important;--gauge-line:CanvasText!important;outline:1px solid CanvasText;outline-offset:-1px}
.arcane-ui [data-gauge]>*{forced-color-adjust:auto}
.arcane-ui :is([data-gauge],[data-meter-run]){forced-color-adjust:none}
.arcane-ui [data-skeleton]{outline:1px solid GrayText;outline-offset:-1px}
.arcane-ui :focus-visible{outline:2px solid Highlight!important;outline-offset:2px!important}
}
/* The place of an open popup and its offset are kept in script. */
.arcane-ui [popover]{overflow-anchor:none}
.arcane-ui .field-layout{display:grid;gap:var(--control-label-gap,8px);align-items:start}
.arcane-ui .field-layout:is([data-baseline],:has(.check)){align-items:baseline}
.arcane-ui [data-orientation=horizontal]>.field-layout:has(> :nth-child(2)){grid-template-columns:min(var(--label-width),var(--label-limit,48%)) minmax(0,1fr)}
@container (min-width:28rem){.arcane-ui [data-orientation=responsive]>.field-layout:has(> :nth-child(2)){grid-template-columns:min(var(--label-width),var(--label-limit,48%)) minmax(0,1fr)}}
@container (min-width:28rem){.arcane-ui .definition-row{grid-template-columns:var(--key-width) minmax(0,1fr)}}
.arcane-ui [data-item-link=ascii]>span{text-underline-offset:.25em}
.arcane-ui [data-item-link=neucomic]>span{text-underline-offset:3px;text-decoration-thickness:2px!important}
.arcane-ui [data-item-link=shadcn]>span{text-underline-offset:4px}
.arcane-ui [data-item-link=shadcn]:hover>span{text-decoration-color:currentColor!important}
.arcane-ui label{display:flex;flex-direction:column;gap:6px}
@media (forced-colors:none){
.arcane-ui .arcane-progress{appearance:none;border:none;background:var(--progress-track);color:var(--progress-ink)}
.arcane-ui .arcane-progress::-webkit-progress-bar{background:var(--progress-track)}
.arcane-ui .arcane-progress::-webkit-progress-value{background:var(--progress-ink)}
.arcane-ui .arcane-progress::-moz-progress-bar{background:var(--progress-ink)}
}
.arcane-ui .scroll-area[data-bars=hidden]{scrollbar-width:none}
.arcane-ui .scroll-area[data-bars=hidden]::-webkit-scrollbar{display:none}
.arcane-ui .scroll-area:focus-visible{outline-offset:-3px}
.arcane-ui .grid{display:grid;grid-template-columns:repeat(var(--compact),minmax(0,1fr))}
@container (min-width:600px){.arcane-ui .grid{grid-template-columns:repeat(var(--medium),minmax(0,1fr))}}
@container (min-width:1024px){.arcane-ui .grid{grid-template-columns:repeat(var(--expanded),minmax(0,1fr))}}
@container (min-width:1440px){.arcane-ui .grid{grid-template-columns:repeat(var(--wide),minmax(0,1fr))}}
.arcane-ui [data-motif]::before{content:attr(data-motif)}
@media (prefers-reduced-motion:no-preference){
@keyframes arcane-motif-swap{50%{content:attr(data-alternate)}}
@keyframes arcane-motif-fade{from{opacity:.4}to{opacity:1}}
/* Composite the two animated corners together, separate from the sample. */
.arcane-ui .arcane-motif>[data-motif]{animation:arcane-motif-fade calc(4s / var(--motif-speed)) steps(6) infinite alternate}
.arcane-ui .arcane-motif>[data-motif]::before{animation:arcane-motif-swap calc(5s / var(--motif-speed)) steps(1) infinite}
.arcane-ui .arcane-motif>[data-reverse]{animation-delay:calc(-4s / var(--motif-speed))}
.arcane-ui .arcane-motif>[data-reverse]::before{animation-delay:calc(-2.5s / var(--motif-speed))}
.arcane-ui .arcane-motif:not([data-motion-visible])>[data-motif],.arcane-ui .arcane-motif:not([data-motion-visible])>[data-motif]::before{animation-play-state:paused}
}
@keyframes arcane-pulse{from{opacity:var(--skeleton-from,1)}to{opacity:var(--skeleton-to,.5)}}
.arcane-ui .arcane-pulse{animation:arcane-pulse 2s ease-in-out infinite}
@keyframes arcane-avatar-pulse{50%{transform:scale(.85)}}
.arcane-ui .arcane-pulse:where([data-avatar-badge]){animation-name:arcane-avatar-pulse}
.arcane-ui [data-directional]:dir(rtl){scale:-1 1}
@keyframes arcane-spin{to{transform:rotate(1turn)}}
.arcane-ui .busy-spinner{animation:arcane-spin .75s linear infinite}
@keyframes arcane-busy{from{transform:translateX(0)}to{transform:translateX(calc(150% * var(--flow,1)))}}
.arcane-ui .busy-bar{animation:arcane-busy 1.2s ease-in-out infinite alternate}
.arcane-ui :is(.busy-bar,.busy-spinner,.arcane-pulse):not([data-motion-visible]){animation-play-state:paused}
@media (prefers-reduced-motion:reduce){.arcane-ui [data-flexi-card]{transition:none!important;transform:none!important}.arcane-ui button{transition:none}.arcane-ui .busy-bar,.arcane-ui .busy-spinner,.arcane-ui .arcane-pulse{animation:none}}
""";

Map<String, String> _edges(a.Border border) {
  final String line =
      '${_px(border.width)} ${border.dashed ? 'dashed' : 'solid'} ${_color(border.color.value)}';
  final a.Color? foot = border.foot;
  return foot == null
      ? {'border': line}
      : {
          'border-top': line,
          'border-bottom': '1px solid ${_color(foot.value)}',
        };
}

Map<String, String> _textStyle(a.TextStyle s) => {
  if (s.color != null) 'color': _color(s.color!.value),
  if (s.backgroundColor != null)
    'background-color': _color(s.backgroundColor!.value),
  if (s.fontSize != null) 'font-size': _rem(s.fontSize!),
  if (s.fontWeight != null) 'font-weight': '${s.fontWeight!.value}',
  if (s.fontFamily != null || s.fontFamilyFallback != null)
    'font-family': _families([?s.fontFamily, ...?s.fontFamilyFallback]),
  // The cell face has no lowercase.
  if (s.fontFamily == 'ArcaneCells') 'text-transform': 'uppercase',
  if (s.height != null) 'line-height': s.height == 0 ? 'normal' : '${s.height}',
  if (s.letterSpacing != null) 'letter-spacing': _px(s.letterSpacing!),
  if (s.wordSpacing != null) 'word-spacing': _px(s.wordSpacing!),
  if (s.tabularFigures case final tabular?)
    'font-variant-numeric': tabular ? 'tabular-nums' : 'normal',
  if (s.smallCaps case final caps?)
    'font-variant-caps': caps ? 'small-caps' : 'normal',
  if (s.decoration != null)
    'text-decoration': s.decoration == a.TextDecoration.lineThrough
        ? 'line-through'
        : s.decoration!.name,
  if (s.decorationStyle case final a.TextDecorationStyle line?) ...{
    'text-decoration-style': line.name,
    'text-underline-offset': '.2em',
  },
  if (s.decorationColor != null)
    'text-decoration-color': _color(s.decorationColor!.value),
  if (s.decorationThickness case final double line?) ...{
    'text-decoration-thickness': _px(line),
    'text-underline-offset': _px(line + 1),
  },
  if (s.fontStyle != null) 'font-style': s.fontStyle!.name,
  if (s.overflow != null)
    'text-overflow': s.overflow == a.TextOverflow.ellipsis
        ? 'ellipsis'
        : 'clip',
};

h.Component _primitive(
  a.Widget w,
  _Host host,
  a.BuildContext c,
  h.BuildContext context,
) {
  final render = host.render;
  final t = c.theme, p = t.colors;
  const text = h.Component.text;
  h.Component marked(
    a.Widget? child,
    String? classes,
    Map<String, String> css,
  ) => _el(
    'div',
    classes: classes,
    css: css,
    children: [if (child != null) render(child)],
  );
  h.Component box(a.Widget? child, Map<String, String> css) =>
      marked(child, null, css);
  // A box of a definite height, which its column or row hands on to its
  // expanded children.
  h.Component filled(a.Widget? child, Map<String, String> css) => marked(
    child,
    switch (child) {
      a.Flex(mainAxisSize: a.MainAxisSize.max, :final effectiveDirection) =>
        'arcane-bounded-${effectiveDirection.axis == a.Axis.vertical ? 'column' : 'row'}',
      _ => null,
    },
    {...css, ..._filledCell},
  );
  if (w is a.ProseTable) return _proseTable(w, host, t);
  if (w is a.LayoutBuilder) return _Layout(host, w);
  if (w is CalendarWeekdays) {
    final double? lead = w.lead;
    return _el(
      'div',
      css: {
        'display': 'grid',
        'grid-template-columns':
            '${lead == null ? '' : '${_px(lead)} '}repeat(7,minmax(0,1fr))',
        'gap': _px(w.effectiveSpacing),
        'opacity': '${w.opacity}',
      },
      children: w.children.map(render).toList(),
    );
  }
  if (w is a.Flex) {
    // A compact column can shrink vertically while its children stretch or
    // center in the whole width. Inline flex would also shrink its width to
    // the intrinsic content size.
    final direction = w.effectiveDirection;
    final cross = w.effectiveCrossAxisAlignment;
    final stretchWidth =
        direction.axis == a.Axis.vertical &&
        cross != a.CrossAxisAlignment.start;
    return _el(
      'div',
      css: {
        'display': w.mainAxisSize == a.MainAxisSize.min && !stretchWidth
            ? 'inline-flex'
            : 'flex',
        // An inline flex baseline taken from a zero-height toast host
        // otherwise reserves a full line above the first visible control.
        if (w.mainAxisSize == a.MainAxisSize.min && !stretchWidth)
          'vertical-align': 'top',
        'flex-direction': direction.css,
        if (w is a.MarkRow) 'flex-wrap': 'wrap',
        'gap': _px(w.effectiveSpacing),
        'align-items': cross.css,
        'justify-content': w.effectiveMainAxisAlignment.css,
      },
      children: w is a.MarkRow
          ? [
              render(w.mark),
              box(w.words, {
                ..._besideMark('${w.room}em'),
                if (w.mainAxisSize == a.MainAxisSize.min)
                  ..._shrunkCell(w.words),
              }),
            ]
          : w.children.map(render).toList(),
    );
  }
  if (w is a.Flexible) {
    final child = w.child;
    final bool tight = w.fit == a.FlexFit.tight && w.flex > 0;
    return marked(w.child, tight ? 'arcane-expanded' : null, {
      'flex': tight ? '${w.flex} 1 0%' : '0 ${w.flex} auto',
      'min-width': '0',
      'min-height': '0',
      // A button keeps its own width in a block, so give it a cell to fill.
      if (tight && child is a.Button) ...{
        'display': 'grid',
        'grid-template-columns': 'minmax(0,1fr)',
      },
      if (w.fit == a.FlexFit.loose) ..._shrunkCell(child),
    });
  }
  if (w is a.Wrap) {
    return _el(
      'div',
      css: {
        'display': 'flex',
        'align-items': a.ButtonGroup.stretches(w)
            ? 'stretch'
            : _distribution(w.crossAxisAlignment.name),
        'justify-content': _distribution(w.alignment.name),
        'align-content': _distribution(w.runAlignment.name),
        'flex-wrap': 'wrap',
        if (w.direction == a.Axis.vertical) 'height': '100%',
        'flex-direction': w.direction == a.Axis.horizontal
            ? (w.reverse ? 'row-reverse' : 'row')
            : (w.reverse ? 'column-reverse' : 'column'),
        'column-gap': _px(
          w.direction == a.Axis.horizontal ? w.spacing : w.runSpacing,
        ),
        'row-gap': switch (w.children.firstOrNull) {
          // Wrapped keys keep the room of a finger between their rows.
          final ToggleFace key =>
            'max(${_px(w.runSpacing)},var(--touch,0px) - ${_px(key.faceHeight)})',
          _ => _px(w.direction == a.Axis.horizontal ? w.runSpacing : w.spacing),
        },
      },
      children: w.children.map(render).toList(),
    );
  }
  if (w is a.Stack) {
    return _el(
      'div',
      css: {
        'display': 'grid',
        'position': 'relative',
        if (w.clipOverflow != null)
          'overflow': w.clipOverflow! ? 'hidden' : 'visible',
      },
      children: [
        for (final item in w.children)
          _Slot(
            item,
            _el(
              'div',
              // A positioned layer must not consume pointer events outside
              // its own box when placed over an interactive sibling.
              css: item is a.Positioned
                  ? {'display': 'contents'}
                  // Paint in Stack order alongside absolute decorations.
                  // Otherwise an earlier positioned background hides text
                  // and tables while the layout still reports visible bounds.
                  : {'grid-area': '1/1', 'position': 'relative'},
              children: [render(item)],
            ),
          ),
      ],
    );
  }
  if (w is a.Positioned) {
    // Pass a definite height to the child, including empty bevel strips.
    final bool bounded =
        w.height != null || (w.top != null && w.bottom != null);
    return (bounded ? filled : box)(w.child, {
      'position': 'absolute',
      if (w.left != null) 'left': _px(w.left!),
      if (w.right != null) 'right': _px(w.right!),
      if (w.top != null) 'top': _px(w.top!),
      if (w.bottom != null) 'bottom': _px(w.bottom!),
      if (w.width != null) 'width': _px(w.width!),
      if (w.height != null) 'height': _px(w.height!),
    });
  }
  if (w is a.Align) {
    return box(w.child, _alignment(w.alignment));
  }
  if (w is a.AspectRatio) {
    // A single stretch track passes the ratio's bounds to the child, as
    // Flutter's AspectRatio does, even for intrinsically sized media.
    return filled(w.child, {
      'aspect-ratio': '${w.aspectRatio}',
      if (w is a.ArcaneAspectRatio) ...{
        'overflow': 'hidden',
        if (w.clipRadius(t) case final radius?) 'border-radius': _px(radius),
      },
      'place-items': 'stretch',
      'min-height': '0',
    });
  }
  if (w is a.Container) {
    final b = w.constraints;
    final decoration = w.decoration;
    final background = w.color ?? decoration?.color;
    final border = decoration?.border;
    final shadows = decoration?.boxShadow;
    final child = w.child;
    final autoMargin = switch (child) {
      a.ArcaneBox() => child.margin?.insets is a.AutoMargin,
      a.Container() => child.margin is a.AutoMargin,
      _ => false,
    };
    String side(double size) => switch (w) {
      a.ChartColumn() => _rem(size),
      _ when child is a.ArcaneGlyph || child is a.Icon => _markSize(size, t),
      _ => _px(size),
    };
    // A definite height lets a row align its children, and a column divide
    // what is left among its expanded ones.
    final bool boundedFlex =
        w.alignment == null &&
        (w.height?.isFinite ?? false) &&
        child is a.Flex &&
        child.mainAxisSize == a.MainAxisSize.max;
    return (boundedFlex ? filled : box)(w.child, {
      // A bare ArcaneApp can render without a Theme stylesheet.
      if (border != null || w.padding != null) 'box-sizing': 'border-box',
      if (w.padding != null) 'padding': _insets(w.padding!),
      if (w.margin case final a.AutoMargin margin)
        'margin': margin.vertical
            ? (margin.horizontal ? 'auto' : 'auto 0')
            : '0 auto ${_px(margin.bottom)}'
      else if (w.margin case final a.EdgeInsets margin?) ...{
        'margin': _insets(margin),
        if (margin.top + margin.bottom case final double outset
            when outset != 0)
          '--outset-y': _px(outset),
      },
      if (w.width != null) 'width': side(w.width!),
      if (w.height != null) 'height': side(w.height!),
      if (background != null) 'background': _color(background.value),
      if (decoration is ComicDecoration) ...{
        ..._comicBox(decoration),
        if (decoration.turn != 0) ...{
          'rotate': '${decoration.turn}deg',
          'transform-origin': 'left center',
        },
      },
      if (decoration?.borderRadius != null)
        'border-radius': _px(decoration!.borderRadius!.resolve(t)),
      if (border != null && decoration is! ComicDecoration) ..._edges(border),
      if (shadows != null && shadows.isNotEmpty)
        'box-shadow': shadows
            .map(
              (s) =>
                  '${_px(s.offsetX)} ${_px(s.offsetY)} ${_px(s.blurRadius)} ${_px(s.spreadRadius)} ${_color(s.color.value)}',
            )
            .join(', '),
      // Keep compact collections out of the parent's text line box. Its
      // leading would otherwise enlarge short labels inside a border.
      if (w.alignment == null &&
          ((child is a.Collection && !child.fillWidth) ||
              (w.height != null && (child is a.Align || autoMargin))))
        'display': 'grid',
      if (w.alignment != null) ..._alignment(w.alignment!),
      if (b != null) ...{
        'min-width': _px(b.minWidth),
        'min-height': _px(b.minHeight),
        if (b.maxWidth.isFinite) 'max-width': _px(b.maxWidth),
        if (b.maxHeight.isFinite) 'max-height': _px(b.maxHeight),
      },
    });
  }
  if (w is a.SafeArea) {
    return box(w.child, {
      'padding': 'env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)',
    });
  }
  if (w is a.ArcaneNavDropdown) return _NavDropdown(w, host, t);
  if (w is a.GalleryBoard) return _GalleryBoard(w, host);
  if (w is a.GalleryRegion) {
    return _el(
      'section',
      attrs: {'aria-label': w.label, 'id': ?w.id},
      children: [render(w.child)],
    );
  }
  if (w is a.GalleryGrip) return _GalleryGrip(w, host);
  if (w is a.MinimalismWidget) {
    final child = _minimalism(w, t, host);
    if (c.dependOnInheritedWidgetOfExactType<a.Theme>() != null) return child;
    // An embedded component can be mounted outside a Theme or ScreenFrame.
    // Give it the default tokens without imposing a page-sized background.
    return _el(
      'div',
      classes: 'arcane-ui',
      css: {
        'min-height': '0',
        '--ink': _color(p.ink),
        '--muted': _color(p.muted),
        'color': _color(p.ink),
        'font-family': _family(t.font),
      },
      children: [_styleSheet(_minimalismCss), child],
    );
  }
  if (w is a.FlexiCardRun) return _flexiCards(w, t, host);
  if (w is a.ArcaneSlotCounterRow) {
    if (w.counters.isEmpty) return render(const a.SizedBox.shrink());
    final run = _el(
      'div',
      css: {
        'display': 'flex',
        'align-items': 'flex-start',
        'justify-content': _distribution(w.justifyContent.name),
        'gap': _px(w.gap),
        if (w.wrap)
          'flex-wrap': 'wrap'
        else ...{
          'width': 'max-content',
          'min-width': '100%',
        },
      },
      children: [
        for (final counter in w.counters)
          _el(
            'div',
            key: counter.key == null ? null : h.ValueKey(counter.key),
            css: {'flex': '0 0 auto', if (w.wrap) 'max-width': '100%'},
            children: [render(counter)],
          ),
      ],
    );
    // Keep both ends reachable even when a centered run is wider than its viewport.
    return w.wrap
        ? run
        : _el(
            'div',
            css: {'min-width': '0', 'overflow-x': 'auto'},
            children: [run],
          );
  }
  if (w is a.ArcaneSlotCounter) {
    return _SlotCounter(w, t, host, key: h.ValueKey(w.simulation));
  }
  if (w is a.CarouselTrack) return _Carousel(w, host);
  if (w is a.CarouselRegion) {
    return _el(
      'section',
      attrs: {'aria-label': w.label, 'aria-roledescription': 'carousel'},
      events: {
        'pointerenter': (event) {
          if ((event as web.PointerEvent).pointerType == 'mouse') {
            w.onHover(true);
          }
        },
        'pointerleave': (_) => w.onHover(false),
        'focusin': (_) => w.onFocus(true),
        'focusout': (event) {
          final next = browser.relatedFocus(event as web.FocusEvent);
          if (next == null ||
              !(event.currentTarget as web.Element).contains(next)) {
            w.onFocus(false);
          }
        },
      },
      children: [render(w.child)],
    );
  }
  if (w is a.FloatingSurface) {
    return _Floating(
      w,
      host,
      t,
      a.ArcaneFieldScope.maybeOf(c)?.disabled ?? false,
    );
  }
  if (w is a.OnHover) {
    return _el(
      'div',
      events: {
        'mouseenter': (_) => w.action(true),
        'mouseleave': (_) => w.action(false),
      },
      children: [render(w.child)],
    );
  }
  if (w is a.OnGesture) {
    return _Gesture(
      w,
      render(w.child),
      a.ArcaneFieldScope.maybeOf(c)?.disabled ?? false,
      _familyName(t),
    );
  }
  if (w is a.ScreenFrame) {
    final frame = _screen(w.screen, host);
    return c.dependOnInheritedWidgetOfExactType<a.Theme>() == null
        ? themeElement(t, frame)
        : frame;
  }
  if (w is a.ArcaneItem) {
    final uri = a.linkDestination(w.href);
    if (uri == null) return render(w.child);
    return _itemLink(w, uri, t, render);
  }
  if (w is a.CommandRegion) {
    return _el(
      'div',
      attrs: {'data-command-style': _familyName(t)},
      events: {
        'keydown': (event) {
          final key = event as web.KeyboardEvent;
          if (key.isComposing || key.ctrlKey || key.altKey || key.metaKey) {
            return;
          }
          final step = switch (key.key) {
            _ when key.shiftKey => 0,
            'ArrowDown' => 1,
            'ArrowUp' => -1,
            _ => 0,
          };
          final root = event.currentTarget as web.Element;
          if (step == 0) {
            // Letters typed on a command go on in the search field.
            if (key.key == 'Backspace' ||
                key.key.length == 1 && key.key != ' ') {
              (root.querySelector('input') as web.HTMLElement?)?.focus();
            }
            return;
          }
          final nodes = root.querySelectorAll('input:enabled,button:enabled');
          for (var i = 0; i < nodes.length; i++) {
            if (nodes.item(i) != event.target) continue;
            event.preventDefault();
            browser.focusRow(
              nodes.item((i + step) % nodes.length) as web.HTMLElement,
            );
            break;
          }
        },
      },
      children: [_commandContents(w, t, host, render)],
    );
  }
  if (w is a.BreadcrumbTrail) return _breadcrumbs(w, host, t);
  if (w is a.NavigationRegion) {
    return _el(
      'nav',
      attrs: {'aria-label': w.label},
      css: {
        if (w.width != null) 'width': _px(w.width!),
        'max-width': '100%',
        if (w.rightSide) 'margin-left': 'auto',
      },
      children: [render(w.child)],
    );
  }
  if (w is a.NavigationAction) {
    if (w.tooltip case final String tip?) {
      return render(
        a.ArcaneTooltip(
          text: tip,
          child: a.NavigationAction(
            button: w.button,
            location: w.location,
            tabStop: w.tabStop,
            external: w.external,
            selected: w.selected,
            expanded: w.expanded,
          ),
        ),
      );
    }
    return _button(
      w.button,
      t,
      host,
      location: w.location,
      formContext: c,
      attributes: w.attributes,
      row: w.button.fullWidth,
    );
  }
  if (w is a.ArcaneTabBar) return _TabBar(w, host, t);
  if (w is a.ArcaneScrollArea) {
    final frame = w.frame(t);
    final a.ButtonStyleId family = t.controls.buttonStyle;
    // A caller that names a size or a color takes over that part of the bar.
    final _ScrollLook look = _FamilyLook.of(t).scroll;
    final double? bar = switch (w.scrollbarStyle) {
      _ when frame?.well == true => null,
      a.ScrollbarStyle.default_
          when family == a.ButtonStyleId.ascii ||
              family == a.ButtonStyleId.neubrutalism ||
              family == a.ButtonStyleId.neucomic ||
              family == a.ButtonStyleId.studio =>
        null,
      a.ScrollbarStyle.thin
          when w.scrollbarSize == 8 && family != a.ButtonStyleId.ascii =>
        switch (family) {
          a.ButtonStyleId.neucomic => 12,
          a.ButtonStyleId.studio => 6,
          _ => null,
        },
      // The margins of the family stand beside a thumb of the full width.
      a.ScrollbarStyle.default_ => math.max(
        look.size,
        w.thickness + 2 * look.inset,
      ),
      _ => w.thickness,
    };
    final int? thumb = w.thumbColor?.value, track = w.trackColor?.value;
    final overflow = w.scrollbar == a.ScrollbarVisibility.always
        ? 'scroll'
        : 'auto';
    final area = _el(
      'div',
      classes: 'scroll-area',
      attrs: {
        'tabindex': '0',
        'data-bars': w.scrollbar.name,
        'data-scroll': _familyName(t),
        if (w.label != null) ...{'role': 'region', 'aria-label': w.label!},
      },
      css: {
        if (w.width != null) 'width': _px(w.width!),
        if (w.height != null) 'height': _px(w.height!),
        'max-width': w.maxWidth == null
            ? '100%'
            : 'min(100%,${_px(w.maxWidth!)})',
        if (w.maxHeight != null) 'max-height': _px(w.maxHeight!),
        if (w.padding != null) 'padding': _insets(w.padding!),
        // Keep portrait shadows inside the clip without moving the group
        // or reducing the width available to the scrollable stack.
        if (w is a.AvatarGroupViewport && w.paintOutset > 0) ...{
          'box-sizing': 'content-box',
          'padding': _px(w.paintOutset),
          'margin': _px(-w.paintOutset),
        },
        if (frame != null) ...{
          'box-sizing': 'border-box',
          'scrollbar-gutter': 'stable',
          'background': _color(frame.fill),
          if (frame.well)
            ..._wellFrame
          else
            'border': '${_px(frame.border)} solid ${_color(frame.edge)}',
          'border-radius': _px(frame.radius),
          'padding': _insets(frame.padding),
          if (frame.depth > 0)
            'box-shadow':
                '${_px(frame.depth)} ${_px(frame.depth)} ${_color(frame.edge)}',
        },
        'overflow-y': w.vertical ? overflow : 'hidden',
        'overflow-x': w.horizontal ? overflow : 'hidden',
        if (bar != null) ...{
          '--bar': _px(bar),
          // A comic bar keeps its ink frame while there is room for it.
          if (w.scrollbarStyle != a.ScrollbarStyle.default_ &&
              (family != a.ButtonStyleId.neucomic || bar < 10))
            '--bar-inset': '0 solid transparent',
          // A thin bar has no room for the framed well around the thumb.
          if (family == a.ButtonStyleId.neubrutalism ||
              family == a.ButtonStyleId.neucomic && bar < 10) ...{
            '--bar-well': 'none',
            '--bar-floor': 'none',
          },
          if (family == a.ButtonStyleId.neucomic && bar < 10)
            '--bar-track': 'transparent',
          if (family == a.ButtonStyleId.neubrutalism) ...{
            '--bar-thumb': 'var(--ink)',
            '--bar-hover': 'var(--ink)',
          },
        } else if (p.roles != null && family == a.ButtonStyleId.arcane) ...{
          '--bar': _px(w.scrollbarSize),
          '--bar-inset': '1px solid transparent',
        },
        if (thumb != null) ...{
          '--bar-thumb': _color(thumb),
          '--bar-hover': _color(thumb),
          '--bar-shadow': 'none',
        },
        if (track != null) ...{
          '--bar-track': _color(track),
          '--bar-row': 'initial',
        },
        if (thumb != null || track != null)
          '--bar-flat':
              '${_color(thumb ?? p.muted)} ${track == null ? 'transparent' : _color(track)}',
      },
      children: [
        // Without a width of its own a row would wrap instead of scrolling.
        if (w.horizontal)
          _el(
            'div',
            css: {'width': 'max-content', 'min-width': '100%'},
            children: [render(w.child)],
          )
        else
          render(w.child),
      ],
    );
    final id = w.scrollPersistenceId;
    return id == null ? area : _ScrollMemory(id, area);
  }
  if (w is a.SingleChildScrollView) {
    if (w.scrollDirection == a.Axis.vertical) {
      return box(w.child, {'overflow-y': 'auto'});
    }
    // Like a horizontal Flutter viewport, let the child take its natural
    // width. Otherwise the browser wraps code before it can scroll.
    return _el(
      'div',
      classes: 'au-scroll-x',
      css: {'overflow-x': 'auto'},
      children: [
        box(w.child, {'width': 'max-content', 'min-width': '100%'}),
      ],
    );
  }
  if (w is a.ListView) return _VirtualList(w, host);
  if (w is a.ArcaneDirection) {
    return _el(
      'div',
      attrs: {'dir': w.value.name},
      children: [render(a.Collection(gap: 0, children: w.children))],
    );
  }
  if (w is a.ArcanePage) {
    // A page may stand in a narrow pane of a wide window.
    return _el(
      w.standalone ? 'main' : 'section',
      attrs: {
        'id': ?w.id,
        'aria-label': w.semanticLabel ?? w.title,
        'data-arcane-page-width': w.width.name,
        'data-arcane-page-standalone': w.standalone.toString(),
      },
      css: {
        'width': '100%',
        if (w.width.maxWidth.isFinite) 'max-width': _rem(w.width.maxWidth),
        'margin-inline': 'auto',
        'padding-inline': switch (w.width) {
          a.ArcanePageWidth.full => '0',
          a.ArcanePageWidth.media => 'clamp(.5rem,1.5%,1.5rem)',
          _ => 'clamp(1rem,4%,3rem)',
        },
        'padding-block': w.standalone
            ? 'clamp(1.25rem,3%,3rem)'
            : 'clamp(.75rem,2%,1.5rem)',
      },
      children: [render(w.content)],
    );
  }
  if (w is a.ResizableLayout) return _resizable(w, host, t);
  if (w is a.DataTableView) return _dataTable(w, host, t);
  if (w is a.StaticTable) return _table(w, host, t);
  if (w is a.KeyValueTable) return _keyValues(w, host, t);
  if (w is a.LeaderRow) return _leaderRow(w, host);
  if (w is a.Carpet) {
    return _el(
      'div',
      css: {
        'display': 'grid',
        'gap': _px(w.gap),
        'grid-template-columns':
            'repeat(auto-fit,minmax(min(100%, ${_px(w.minItemWidth)}),1fr))',
      },
      children: w.children.map(render).toList(),
    );
  }
  if (w is a.ResponsiveGrid) {
    final cols = w.columns ?? t.columns;
    return _el(
      'div',
      css: {'container-type': 'inline-size', 'width': '100%'},
      children: [
        _el(
          'div',
          classes: 'grid',
          css: {
            'gap': _px(w.spacing),
            for (final width in [320, 600, 1024, 1440])
              '--${a.WidthClass.at(width.toDouble()).name}':
                  '${cols.at(width.toDouble())}',
          },
          children: w.children.map(render).toList(),
        ),
      ],
    );
  }
  if (w is a.RichText) {
    return _el(
      _textTag(w.role),
      css: {
        if (w.role != a.TextRole.inline) 'margin': '0',
        if (w.styled(t) case final a.TextStyle style?) ..._textStyle(style),
      },
      children: [
        for (final a.Widget run in w.children)
          if (run is a.ArcaneItem)
            if (a.linkDestination(run.href) case final Uri uri)
              _itemLink(run, uri, t, render, inline: true)
            else
              render(run.child)
          else
            render(run is a.Text ? codeChip(run, t) ?? run : run),
      ],
    );
  }
  if (w is a.Text) {
    final style = w.resolve(t);
    final tag = _textTag(w.role, heading: w.heading);
    final double pixels = style.fontSize ?? 0;
    final bool oneLine = w.maxLines == 1 || !w.wrap;
    final Map<String, String> attributes = {
      if (w.excludeSemantics || !w.selectable && !_wordy.hasMatch(w.data))
        'aria-hidden': 'true',
    };
    final Map<String, String> css = {
      'margin': '0',
      ..._textStyle(style),
      if (w is a.TextSpan && w.decorated) ...{
        if (w.padding != null) 'padding': _insets(w.padding!),
        if (w.border case final edge?) ..._edges(edge),
        'border-radius': _px(w.borderRadius),
      },
      if (w.textAlign != null) 'text-align': w.textAlign!.name,
      if (!w.selectable) 'user-select': 'none',
      if (w.whiteSpace != null)
        'white-space': switch (w.whiteSpace!) {
          a.WhiteSpace.preWrap => 'pre-wrap',
          a.WhiteSpace.preLine => 'pre-line',
          a.WhiteSpace.breakSpaces => 'break-spaces',
          _ => w.whiteSpace!.name,
        },
      if (oneLine) ...{
        'display': 'inline-block',
        'max-width': '100%',
        if (w.whiteSpace != a.WhiteSpace.pre) 'white-space': 'nowrap',
        'overflow': style.overflow == a.TextOverflow.visible
            ? 'visible'
            : 'hidden',
      } else if (_figure.hasMatch(w.displayed))
        'white-space': 'nowrap'
      else if (w.maxLines != null) ...{
        'display': '-webkit-box',
        '-webkit-line-clamp': '${w.maxLines}',
        '-webkit-box-orient': 'vertical',
        'overflow': 'hidden',
      },
    };
    if (w.heading && pixels > 20 && w.whiteSpace != a.WhiteSpace.pre) {
      return _Heading(
        tag: tag,
        words: w.displayed,
        align: w.textAlign,
        size: pixels,
        font: style.fontFamily ?? t.font,
        fixed: w.style?.fontSize != null,
        oneLine: oneLine,
        attributes: attributes,
        css: {
          ...css,
          if (style.letterSpacing case final double spacing?)
            'letter-spacing': '${spacing / pixels}em',
        },
      );
    }
    return _el(
      tag,
      attrs: attributes,
      css: css,
      children: [
        if (w.ownDirection)
          _el('bdi', children: [text(w.displayed)])
        else
          _words(w.displayed, style.fontFamily ?? t.font, w.textAlign),
      ],
    );
  }
  if (w is a.ArcaneCheckList) {
    if (w.items.isEmpty) return text('');
    return _el(
      'ul',
      // Explicit list role keeps list semantics in WebKit without bullets.
      attrs: {'role': 'list'},
      css: {
        'display': 'flex',
        'flex-direction': 'column',
        'align-items': (w.alignItems ?? a.CrossAxisAlignment.start)
            .forAxis(a.Axis.vertical)
            .css,
        'gap': _px(w.listGap ?? 12),
        'list-style': 'none',
        'padding': '0',
        'margin': '0',
      },
      children: [
        for (final row in w.rows)
          _el(
            'li',
            css: {'max-width': '100%', 'min-width': '0'},
            children: [render(row)],
          ),
      ],
    );
  }
  if (w is a.ListMarker) {
    final size = _rem(w.size);
    final String? cell = w.glyph.cell(t);
    final PixelIcon? drawing = PixelIcon.forCharacter(t, w.glyph.character);
    final Map<String, String> glyphType = {
      if (cell == null) 'font-family': 'ArcaneLucide',
      // A character takes the size of the words it marks.
      'font-size':
          '${w.size * switch ((cell != null, w.circular || w.fill != null)) {
                (true, true) => 7 / 9,
                (true, false) => 2 / 3,
                (false, true) => .65,
                (false, false) => .85,
              } / 16}rem',
      'font-weight': 'normal',
      'line-height': '1',
    };
    final bool lined =
        t.controls.buttonStyle == a.ButtonStyleId.knowledgeBase && !w.circular;
    return _el(
      'span',
      attrs: {
        if (w.label == null)
          'aria-hidden': 'true'
        else ...{
          'role': 'img',
          'aria-label': w.label!,
        },
        if (w.glyph.turns(t)) 'data-directional': '',
      },
      css: {
        'display': 'inline-flex',
        'align-items': 'center',
        'justify-content': 'center',
        'flex-shrink': '0',
        'box-sizing': 'border-box',
        cell == null ? 'width' : 'min-width': size,
        // As tall as the first line of the words beside it.
        'height': lined ? 'max($size,1lh)' : size,
        if (!lined) ...glyphType,
        'color': _color(w.color.value),
        if (w.fill case final a.Color fill) ...{
          'background': _color(fill.value),
          'border': '2px solid ${_color(w.line!.value)}',
        },
        if (w.circular && cell == null && drawing == null) ...{
          'border': '1px solid currentColor',
          'border-radius': '50%',
        },
      },
      children: [
        if (drawing != null)
          _pixelGlyph(drawing, 16)
        else if (_penned(t, w.glyph))
          _penMark({
            'width': glyphType['font-size']!,
            'height': glyphType['font-size']!,
          })
        else if (lined)
          _el('span', css: glyphType, children: [text(w.glyph.character)])
        else
          text(
            cell == null
                ? w.glyph.character
                : w.circular
                ? '[$cell]'
                : cell,
          ),
      ],
    );
  }
  if (w is a.ArcaneGlyph) return _glyph(w, t);
  if (w is InkStars) return _inkStars(w, a.ComicPrint.of(t)!);
  if (w is a.Icon) {
    if (w.catalogueSize case final a.IconSize size?) {
      if (PixelIcon.forCharacter(t, w.glyph) case final PixelIcon icon?) {
        return _pixelGlyph(
          icon,
          size.pixels,
          directional: w.catalogue!.turns(t),
          label: w.label.isEmpty ? null : w.label,
        );
      }
    }
    final tint = w.tint;
    final ink = tint?.withAlpha(255).value ?? w.color?.resolve(p);
    final cell = w.catalogue?.cell(t);
    final bool turns = w.catalogue?.turns(t) ?? false;
    return _el(
      'span',
      attrs: {
        'data-arcane-icon': '',
        if (turns) 'data-directional': '',
        if (w.label.isEmpty)
          'aria-hidden': 'true'
        else ...{
          'role': 'img',
          'aria-label': w.label,
        },
      },
      css: {
        if (w.catalogueSize != null && cell == null) ...{
          'font-family': 'ArcaneLucide',
          'font-weight': 'normal',
          'line-height': '1',
          // Only a box can be mirrored.
          if (turns) 'display': 'inline-block',
        } else if (t.controls.buttonStyle == a.ButtonStyleId.ascii) ...{
          'display': 'inline-grid',
          'place-items': 'center',
          'width': 'fit-content',
          'min-width': '1em',
          'line-height': '1',
          'user-select': 'none',
        } else if (t.controls.buttonStyle == a.ButtonStyleId.shadcn)
          'line-height': '1',
        if (w.size != null)
          'font-size': _markSize(a.crispSize(t.font, w.size!), t),
        if (ink != null) 'color': _color(ink),
        // Composite the rasterized glyph as a whole, as the original
        // empty-state icon wrapper does.
        if (tint != null && tint.alpha < 255) 'opacity': '${tint.opacity}',
      },
      children: [text(cell ?? w.glyph)],
    );
  }
  if (w is a.ArcaneSkeleton) return _skeleton(w, t);
  if (w is a.ArcaneSeparator) return _separator(w, t, host);
  if (w is a.ArcaneAvatar) return _avatar(w, t);
  if (w is a.ArcaneAvatarBadge) return _avatarBadge(w, t);
  if (w is a.Image) {
    return _el(
      'img',
      css: {
        'display': 'block',
        if (w.effectiveWidth != null) 'width': _px(w.effectiveWidth!),
        if (w.height != null) 'height': _px(w.height!),
        'max-width': '100%',
        if (w.cover)
          'object-fit': 'cover'
        else if (w.bytes != null)
          'object-fit': 'contain',
      },
      attrs: {
        'alt': w.alt,
        'src': w.src ?? 'data:image/png;base64,${base64Encode(w.bytes!)}',
      },
    );
  }
  if (w is a.CardImage) return _CardImage(w);
  if (w is a.Card) {
    final style = CardFace.resolve(t, w);
    final destination = w.destination;
    final local =
        destination != null && !destination.hasScheme && w.onNavigate != null;
    final interactive = destination != null || w.onTap != null;
    final borderWidth = w.outlineWidth(t);
    final feedback = interactive ? w.feedbackChild : null;
    h.Component card(bool showing, Map<String, h.EventCallback> events) => _el(
      destination != null
          ? 'a'
          : w.onTap == null
          ? 'section'
          : 'button',
      attrs: {
        if (style != null) 'data-card-style': style.style.name,
        if (style?.framed == true && !w.castsShadow) 'data-flat': '',
        if (w.onTap != null) 'type': 'button',
        if (interactive) 'data-arcane-control': 'card',
        if (interactive &&
            style != null &&
            style.brutal &&
            style.shadows.isNotEmpty)
          'data-slab': '',
        if (feedback != null) 'data-custom-feedback': '',
        if (w.currentPage) 'aria-current': 'page',
        if (w.pressed != null) 'aria-pressed': '${w.pressed}',
        'aria-label': ?w.ariaLabel,
        if (destination != null) 'href': destination.toString(),
        if (destination != null && w.isExternal && !local) ...{
          'target': '_blank',
          'rel': 'noopener noreferrer',
        },
      },
      css: {
        // A button shrinks to its content, but a picture fills the room it has.
        if (w.fillWidth ||
            w.onTap != null && _pictured([?w.child, ...?w.children]))
          'width': '100%',
        'max-width': '100%',
        'background': _color(w.background(p)),
        // Even a zero-width themed border retains its color for CSS transitions.
        'border': w.border && w.variant != a.CardVariant.ghost
            ? '${borderWidth}px solid ${_color(w.borderColor?.value ?? t.borderColor)}'
            : 'none',
        'border-radius': _px(w.borderRadius ?? t.radius),
        if (w.clipContent) 'overflow': 'clip',
        if (interactive) ...{
          'color': _color(p.ink),
          'text-decoration': 'none',
          // A button centers its content, and a taller row stretches the card.
          if (w.onTap != null) ...{
            'display': 'grid',
            'grid-template-columns': 'minmax(0,1fr)',
            if (w.child is! a.Align) 'align-content': 'start',
          } else
            'display': 'block',
          'text-align': 'start',
          'cursor': 'pointer',
          'font': 'inherit',
        },
        'padding': _insets(w.padding ?? a.EdgeInsets.all(t.gap * 1.5)),
        if (w.castsShadow && t.elevation > 0)
          (interactive ? '--card-shadow' : 'box-shadow'):
              '0 0 ${t.shadowBlur}px ${t.shadowSpread}px ${_color(t.shadowColor)}',
        if (style != null) ..._cardStyle(style, w, interactive),
        if (feedback != null && !t.reducedMotion)
          '--feedback-offset': _px(
            showing ? w.feedbackOffset : w.restingOffset,
          ),
        if (w.child is a.Align) 'display': 'grid',
      },
      events: {
        if (local) 'click': _localNavigation(destination, w.onNavigate!),
        if (w.onTap != null) 'click': (_) => w.onTap!(),
        ...events,
      },
      children: [
        if (style?.framed == true) _cellOverlay(),
        render(showing ? feedback!() : style?.content(w) ?? w.content),
      ],
    );
    return feedback == null ? card(false, const {}) : _FeedbackCard(card);
  }
  if (w is a.ArcaneFieldSet) {
    final legend = w.legend;
    return _el(
      'fieldset',
      attrs: {if (w.disabled) 'disabled': ''},
      css: {
        'margin': '0',
        if (legend != null && _grouped(t))
          ..._groupBox
        else ...{
          'padding': '0',
          'border': '0',
        },
        'min-inline-size': '0',
      },
      children: [if (legend != null) render(legend), render(w.content)],
    );
  }
  if (w is a.ArcaneFieldLegend) {
    final (:double size, :int weight) = w.lettering(t);
    final a.FieldFace? face = t.fieldFace(a.ButtonSize.md);
    return _el(
      'legend',
      css: {
        'font-size': _grouped(t) ? '1em' : _rem(size),
        'font-weight': '$weight',
        if (face != null) 'font-family': _family(face.labelFont),
        if (_grouped(t))
          ..._groupLegend
        else ...{
          'padding': '0',
          'margin-bottom': '8px',
        },
        'max-width': '100%',
      },
      children: [text(w.text)],
    );
  }
  if (w is a.ArcaneFormField) {
    return _WithId(host, (id, _) => render(w.scope(id)));
  }
  if (w is a.FieldLayout) {
    final scope = a.ArcaneFieldScope.maybeOf(c);
    final grouped = scope?.grouped == true;
    final a.FieldFace? face = t.fieldFace(a.ButtonSize.md);
    final bool styled = face != null;
    return _el(
      grouped ? 'fieldset' : 'div',
      attrs: {
        'role': 'group',
        'data-orientation': w.orientation.name,
        if (grouped && scope?.disabled == true) 'disabled': '',
      },
      css: {
        'container-type': 'inline-size',
        // Inline containment hides the field's preferred width from a
        // shrink-wrapped parent, such as a centered component preview.
        'contain-intrinsic-inline-size': '32rem',
        'max-width': '100%',
        if (grouped) ...{
          'margin': '0',
          'border': 'none',
          'padding': '0',
          'min-width': '0',
        },
      },
      children: [
        _el(
          'div',
          classes: 'field-layout',
          attrs: {
            if (w.baseline) 'data-baseline': '',
            if (styled && w.labelWidth == null)
              'data-auto-label': t.controls.buttonStyle.name,
          },
          css: {
            '--label-width': w.labelWidth != null
                ? _px(w.labelWidth!)
                : styled
                ? 'calc(50% + 12px)'
                : '32%',
            if (styled && w.labelWidth == null) '--label-limit': '55%',
            if (styled)
              'gap':
                  '${_px(face.arcane || face.classic || face.shadcn || face.studio ? face.labelGap : 12)} 12px',
          },
          children: [if (w.label != null) render(w.label!), render(w.content)],
        ),
      ],
    );
  }
  if (w is a.ArcaneFieldLabel) {
    final scope = a.ArcaneFieldScope.maybeOf(c);
    final groupLabel = identical(scope?.label, w) ? scope?.groupLabelId : null;
    final target = w.forId ?? scope?.controlId;
    final face = t.fieldFace(a.ButtonSize.md);
    return _el(
      'div',
      css: {
        'display': 'flex',
        'flex-wrap': 'wrap',
        'gap': '6px',
        'align-items': 'center',
      },
      children: [
        _el(
          groupLabel == null ? 'label' : 'span',
          attrs: {if (groupLabel != null) 'id': groupLabel else 'for': ?target},
          css: {
            'flex-direction': 'row',
            'font-weight': '${face?.formLabelWeight ?? 600}',
            if (face != null) ...{
              'font-family': _family(face.labelFont),
              'font-size': _rem(face.formLabelSize),
              'line-height': '${face.formLabelHeight}',
            },
          },
          children: [
            if (w.text != null) text(w.text!) else render(w.child!),
            if (w.required)
              _el(
                'span',
                attrs: {'aria-hidden': 'true'},
                css: {'flex': 'none'},
                children: [text('*')],
              ),
          ],
        ),
        ...w.trailing.map(render),
      ],
    );
  }
  if (w is a.ArcaneFieldDescription) {
    return _el(
      'div',
      classes: 'field-note',
      attrs: {'id': ?a.ArcaneFieldScope.maybeOf(c)?.idOf(w) ?? w.id},
      children: [if (w.text != null) text(w.text!) else render(w.child!)],
    );
  }
  if (w is a.ArcaneFieldError) {
    if (!w.hasContent) return const h.Component.fragment([]);
    final messages = w.messages;
    return _el(
      'div',
      classes: 'field-note',
      attrs: {
        'role': 'alert',
        'id': ?a.ArcaneFieldScope.maybeOf(c)?.idOf(w) ?? w.id,
      },
      children: [
        if (w.child != null)
          render(w.child!)
        else if (messages.length == 1)
          text(messages.single)
        else
          _el(
            'ul',
            css: {'margin': '0', 'padding-inline-start': '1.25em'},
            children: [
              for (final message in messages)
                _el('li', children: [text(message)]),
            ],
          ),
      ],
    );
  }
  if (w is a.ArcaneStatusBadge) {
    final face = LabelFace.badge(t, w);
    if (face != null) return _themedBadge(w, face, t, render);
    final colors = w.resolve(p);
    return _el(
      'span',
      attrs: {'data-badge': w.variant.name},
      css: {
        'display': 'inline-flex',
        'align-items': 'center',
        'width': 'fit-content',
        'max-width': '100%',
        'gap': '.45em',
        'padding': '.25em .6em',
        'font-size': _rem(w.fontSize),
        'font-weight': '600',
        'background': _color(colors.background),
        'color': _color(colors.label),
        'border': '1px solid ${_color(colors.border)}',
        'border-radius': _px(math.min(6, t.radius)),
      },
      children: [
        if (w.icon != null)
          render(w.icon!)
        else if (w.hasDot)
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            css: {
              'width': '.5em',
              'height': '.5em',
              'flex': 'none',
              'border-radius': '50%',
              'background': _color(colors.mark),
            },
          ),
        _el('span', children: [text(w.label)]),
      ],
    );
  }
  if (w is a.ToastStack) return _toastStack(w, host, _ViewInsets.of(context));
  if (w is a.ToastSurface) return _Toast(w, render(w.content), t.reducedMotion);
  if (w is a.AlertBody) {
    final face = AlertFace.resolve(t, w);
    if (face != null) return _themedAlert(w, face, render);
    final alert = w.alert,
        colors = alert.resolve(p),
        mark = alert.mark,
        actions = w.actions;
    return _el(
      'div',
      attrs: {'data-alert': alert.variant.name},
      css: {
        'display': 'grid',
        'gap': '10px',
        'padding': '12px',
        'color': _color(colors.label),
        'background': _color(colors.background),
        'border': '1px solid ${_color(colors.border)}',
        'border-radius': _px(t.radius),
      },
      children: [
        _el(
          'div',
          attrs: {
            'role': alert.urgent ? 'alert' : 'status',
            'aria-atomic': 'true',
          },
          css: {'display': 'flex', 'gap': '10px', 'align-items': 'flex-start'},
          children: [
            if (mark != null)
              _el(
                'span',
                css: {'color': _color(colors.mark), 'flex': 'none'},
                children: [render(mark)],
              ),
            _el(
              'div',
              children: [
                if (alert.title != null)
                  _el('strong', children: [text(alert.title!)]),
                if (alert.message != null)
                  _el('div', children: [text(alert.message!)]),
                if (alert.child != null) render(alert.child!),
              ],
            ),
          ],
        ),
        if (actions.isNotEmpty)
          render(a.Wrap(spacing: 8, runSpacing: 8, children: actions)),
      ],
    );
  }
  if (w is a.HeldContent) return _Held(w.slot, render(w.child));
  if (w is a.DisclosureContent) {
    if (t.controls.buttonStyle == a.ButtonStyleId.ascii && w.showTreeLines) {
      return _asciiBranch(render(w.child), p.roles?.border ?? p.muted);
    }
    // The branch indents only the first line of an inline label. Nested
    // panels still need the full inset along their entire left edge.
    final inline = w.showTreeLines && w.child is a.Text;
    return _el(
      'div',
      css: {
        'min-width': '0',
        'display': 'grid',
        if (w.showTreeLines) ...{
          'position': 'relative',
          'padding-inline-start': inline ? '.5rem' : '1.5rem',
          if (inline) 'text-indent': '1rem',
        },
      },
      children: [
        render(w.child),
        if (w.showTreeLines)
          _el(
            'span',
            attrs: {'aria-hidden': 'true', 'data-disclosure-branch': ''},
            css: {
              'position': 'absolute',
              'inset-inline-start': '.5rem',
              // Center the one-pixel rule, matching the native branch.
              'top': 'calc(50% - .5px)',
              'width': '.75rem',
              'height': '1px',
              'background': _color(p.roles?.border ?? p.muted),
              'pointer-events': 'none',
            },
          ),
      ],
    );
  }
  if (w is a.DisclosureTrigger) {
    if (w.face != null) return _disclosureTrigger(w, t, render);
    return _el(
      'button',
      attrs: {'type': 'button', 'aria-expanded': '${w.expanded}'},
      events: {'click': (_) => w.onPressed()},
      css: {
        'display': 'flex',
        'align-items': 'center',
        'justify-content': 'space-between',
        'gap': '8px',
        'width': '100%',
        'text-align': 'start',
        'color': 'var(--ink)',
        ..._plainDisclosure(w.variant),
      },
      children: [
        render(w.summary),
        if (w.showChevron)
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            css: {
              'font-size': _px(t.icons.size),
              'color': _color(w.chevronInk(p)),
              'flex': 'none',
            },
            children: [text(w.expanded ? t.icons.collapse : t.icons.expand)],
          ),
      ],
    );
  }
  if (w is a.ControlGroup) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return _el(
      'div',
      attrs: {
        'role': 'group',
        ..._fieldAttributes(scope, w.id),
        if (scope?.groupLabelId == null) 'aria-label': ?w.label,
      },
      children: [render(w.child)],
    );
  }
  if (w is a.ArcaneRadioGroup) return _RadioGroup(w, host);
  if (w is a.ArcaneDropdownMenu) return _Menu(w, host, t);
  if (w is a.Button) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final Map<String, String> attributes = w is a.ChoiceTrigger
        ? _pickerAttributes(
            scope,
            w,
            c.dependOnInheritedWidgetOfExactType<_NoteScope>()?.id,
          )
        : _fieldAttributes(scope, w.id);
    if (w is a.ChoiceTrigger && w.face != null) {
      return _pickerTrigger(w, w.face!, t, attributes);
    }
    final destination = scope?.disabled == true ? null : w.destination;
    return _button(
      w,
      t,
      host,
      location: destination,
      attributes: attributes,
      disabled: scope?.disabled == true,
      formContext: c,
    );
  }
  if (w is a.SliderTrack) return _SliderTrack(w, c);
  if (w is a.ArcaneLoadingSpinner) {
    final face = MeterFace.spinner(t, w);
    if (face != null) return _meterSpinner(w, face);
    final ink = _color(w.color?.value ?? p.progressInk(p.accent));
    final track = _color(p.progressTrack);
    final stroke = _px(math.min(w.diameter / 8, 3));
    return _motionElement(
      'span',
      attrs: {'role': 'status', 'aria-label': w.label, 'data-gauge': ''},
      animation: t.reducedMotion ? null : 'busy-spinner',
      css: {
        '--gauge': ink,
        '--gauge-rest': track,
        'display': 'inline-block',
        'width': _px(w.diameter),
        'max-width': '100%',
        'align-self': 'center',
        'aspect-ratio': '1',
        'border-radius': '50%',
        'background': 'conic-gradient(var(--gauge) 270deg,var(--gauge-rest) 0)',
        'mask':
            'radial-gradient(closest-side, transparent calc(100% - $stroke), black calc(100% - $stroke))',
      },
    );
  }
  if (w is a.ArcaneKbd) {
    final face = LabelFace.keycap(t, w);
    if (face != null) return _themedShortcut(w, face);
    return _el(
      'span',
      attrs: {'role': 'group', 'aria-label': w.label},
      css: {
        'display': 'inline-flex',
        'flex-wrap': 'wrap',
        'align-items': 'center',
        'gap': '6px 5px',
        'font-size': _rem(w.fontSize),
        'font-family': 'var(--font-mono)',
        'overflow-wrap': 'anywhere',
      },
      children: [
        for (final (i, key) in w.parts.indexed) ...[
          if (i > 0 && w.separator.isNotEmpty)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              children: [text(w.separator)],
            ),
          _el(
            'kbd',
            attrs: {'aria-hidden': 'true'},
            css: {
              'font': 'inherit',
              'padding': '3px 6px',
              'border-radius': _px(math.min(t.radius, 5)),
              if (w.variant != a.KbdStyle.outline)
                'background': _color(p.background),
              if (w.variant != a.KbdStyle.flat)
                'border': '1px solid var(--muted)',
              if (w.variant == a.KbdStyle.raised)
                'box-shadow': '0 2px var(--muted)',
            },
            children: [text(key)],
          ),
        ],
      ],
    );
  }
  if (w is a.ProgressBar) {
    if (MeterBar.of(t, w) case final bar?) return render(bar);
  }
  if (w is MeterBar) return _meterBar(w);
  if (w is a.ArcaneCircularProgress) {
    final face = MeterFace.circle(t, w);
    if (face != null) return _meterCircle(w, face);
    final color = _color(w.fillColor?.value ?? p.progressInk(p.accent));
    final track = _color(w.trackColor?.value ?? p.progressTrack);
    final String Function(double) side = w.showPercentage ? _rem : _px;
    return _el(
      'div',
      attrs: {
        'role': 'progressbar',
        'aria-label': w.label ?? 'Progress',
        'aria-valuenow': '${(w.amount * 100).round()}',
        'data-gauge': '',
      },
      css: {
        '--gauge': color,
        '--gauge-rest': track,
        'display': 'grid',
        'place-items': 'center',
        'margin': 'auto',
        'width': side(w.size),
        'max-width': '100%',
        'aspect-ratio': '1',
        'padding': side(w.strokeWidth),
        'border-radius': '50%',
        'background':
            'conic-gradient(var(--gauge) ${w.amount * 360}deg,var(--gauge-rest) 0)',
      },
      children: [
        _el(
          'span',
          css: {
            'background': 'var(--surface)',
            'width': '100%',
            'height': '100%',
            'border-radius': '50%',
            'display': 'grid',
            'place-items': 'center',
            'font-size': _rem(math.min(16, w.size / 5)),
          },
          children: [if (w.showPercentage) text(w.percentage)],
        ),
      ],
    );
  }
  if (w is a.ProgressBar) {
    if (w.indeterminate || w.height != null || w.trackColor != null) {
      return _el(
        'div',
        attrs: {
          'role': 'progressbar',
          'aria-label': w.label,
          if (w.indeterminate)
            'aria-busy': 'true'
          else
            'aria-valuenow': '${(w.value * 100).round()}',
          'data-gauge': '',
        },
        css: {
          '--gauge': _color(w.indicatorColor ?? p.progressInk(p.accent)),
          '--gauge-rest': _color(w.trackColor ?? p.progressTrack),
          'width': '100%',
          'overflow': 'hidden',
          'height': _px(w.height ?? 8),
          'border-radius': 'var(--radius)',
          'background': 'var(--gauge-rest)',
        },
        children: [
          _motionElement(
            'div',
            animation: w.indeterminate && !t.reducedMotion ? 'busy-bar' : null,
            attrs: const {'data-meter-run': ''},
            css: {
              'width': w.indeterminate ? '40%' : '${w.value * 100}%',
              'height': '100%',
              if (t.controls.buttonStyle == a.ButtonStyleId.shadcn)
                'border-radius': 'inherit',
              'background': 'var(--gauge)',
            },
          ),
        ],
      );
    }
    return _el(
      'progress',
      attrs: {
        'class': 'arcane-progress',
        'value': '${w.value}',
        'max': '1',
        'aria-label': w.label,
      },
      css: {
        'width': '100%',
        '--progress-ink': _color(w.indicatorColor ?? p.progressInk(p.accent)),
        '--progress-track': _color(p.progressTrack),
      },
    );
  }
  if (w is a.OtpSlots) {
    return _otpSlots(w, host, t, a.ArcaneFieldScope.forControl(c, w));
  }
  if (w is a.TextInput) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final a.FieldAction? action = a.FieldAction.of(c);
    return _WithId(host, (fallback, key) {
      final control = _Control(
        scope,
        w.id ?? fallback,
        w.error,
        helper: w.helperText,
      );
      final multiline = w is a.TextArea;
      final face = w.borderless
          ? null
          : t.fieldFace(
              w.size.buttonSize,
              multiline: multiline,
              labelMetrics: w.labelMetrics,
            );
      final bool code =
          w is a.OtpField &&
          face != null &&
          (face.classic || face.shadcn || face.studio || face.neon);
      final bool alone = w.prefix == null && w.suffix == null;
      final bool frames = face != null && !face.ascii && !multiline;
      // The printed frame takes a cell on each side of a multiline editor.
      final String room = multiline && face?.ascii == true
          ? 'calc(100% - ${_px(2 * _cellWidth)})'
          : '100%';
      final field = _Editor(
        multiline ? 'textarea' : 'input',
        key,
        css: {
          if (multiline) 'resize': w.disabled ? 'none' : w.resize.name,
          if (w is a.OtpField)
            'letter-spacing': face?.ascii == true ? '1ch' : '.25em',
          if (w.borderless) 'font-family': 'var(--font-control)',
          if (w.fullWidth) 'width': room,
          if (face == null)
            ..._controlStyle(w.size.buttonSize)
          else
            ..._fieldStyle(face),
          // A rule under each digit still to come.
          if (w is a.OtpField && face?.ascii == true) ...{
            'direction': 'ltr',
            'background':
                'repeating-linear-gradient(90deg,var(--muted) 0 1ch,transparent 0 2ch) '
                '0 calc(50% + .68rem)/${w.length * 2 - 1}ch 1.5px no-repeat content-box',
          },
          if (w.borderless) ...{
            'border': 'none',
            'padding': '0',
            'background': 'transparent',
            'min-height': '0',
            'height': 'auto',
          },
          if (code)
            ..._codeEditor(face, w.length)
          else if (frames && !alone)
            ..._frameEditor(face),
          if (multiline) ...{
            if (w.minWidth != null)
              'min-width': 'min($room, ${_px(w.minWidth!)})',
            if (w.maxWidth != null)
              'max-width': 'min(100%, ${_px(w.maxWidth!)})',
            if (w.minHeight != null)
              'min-height':
                  'max(var(--control-height-md, var(--target)), ${_px(w.minHeight!)})',
            if (w.maxHeight != null) 'max-height': _px(w.maxHeight!),
          },
        },
        attrs: {
          if (multiline) ...{
            'rows': '${w.rows}',
            if (w.cols != null) 'cols': '${w.cols}',
          } else ...{
            'type': w.type.name,
            if (w is a.OtpField) ...{
              'inputmode': 'numeric',
              'autocomplete': 'one-time-code',
              'pattern': '[0-9]{${w.length}}',
            } else if (w.value != null && w.type != a.TextInputType.password)
              'value': w.value!,
          },
          if (w.autofocus && !w.disabled) 'autofocus': '',
          if (w.name != null) 'name': w.name!,
          // The form name stands in for a label, never over one.
          if (w.label == null && scope?.label == null) 'aria-label': ?w.name,
          if (w.placeholder != null && !code) 'placeholder': w.placeholder!,
          if (w.disabled || control.disabled) 'disabled': '',
          if (w.required) 'required': '',
          if (w.readOnly) 'readonly': '',
          ...control.attributes,
        },
        events: {
          'input': (e) {
            if (w.disabled || control.disabled || w.readOnly) return;
            if (multiline) {
              w.onChanged?.call((e.target as web.HTMLTextAreaElement).value);
              return;
            }
            final input = e.target as web.HTMLInputElement;
            if (w is a.OtpField) {
              final digits = a.OtpField.normalize(input.value, w.length);
              if (digits != input.value) {
                final before = input.value.substring(
                  0,
                  input.selectionStart ?? input.value.length,
                );
                final offset = a.OtpField.normalize(before, w.length).length;
                input.value = digits;
                input.setSelectionRange(offset, offset);
              }
            }
            if (code && face.classic) _followCodeCaret(e);
            w.onChanged?.call(input.value);
          },
          'focus': (_) => w.onFocus?.call(),
          'blur': (_) => w.onBlur?.call(),
          if (code && face.classic) ...{
            'keyup': _followCodeCaret,
            'click': _followCodeCaret,
          },
          if (!multiline)
            'keydown': (e) {
              if ((e as web.KeyboardEvent).key == 'Enter' &&
                  !e.isComposing &&
                  w.onSubmitted != null) {
                // Submission may synchronously focus another dialog's first
                // button. Do not also activate it with the same key.
                e.preventDefault();
                w.onSubmitted!.call((e.target as web.HTMLInputElement).value);
              }
            },
        },
        children: multiline ? [browser.multilineText(w.value ?? '')] : null,
      );
      // Secrets stay out of the markup and arrive with the client.
      final bool secret = w is a.OtpField || w.type == a.TextInputType.password;
      return _Editable(
        w.value,
        hydrateValue: secret,
        controlled: secret && w.value != null,
        autofocus: w.autofocus && !w.disabled && !control.disabled,
        control.wrap(
          w.label,
          code
              ? _codeFrame(face, w, field)
              : multiline || w is a.OtpField
              ? field
              : frames
              ? _fieldFrame(
                  face,
                  t,
                  render,
                  lead: w.prefix,
                  tail: w.suffix,
                  editor: field,
                )
              : _el(
                  'span',
                  attrs: {if (!alone) 'data-parts': ''},
                  css: alone
                      ? _bare
                      : {
                          ..._grownMarks,
                          'display': 'flex',
                          'gap': '8px',
                          'align-items': 'center',
                        },
                  children: [
                    if (w.prefix != null) render(w.prefix!),
                    _Kept(
                      _el(
                        'span',
                        css: alone ? _bare : {'flex': '1', 'display': 'grid'},
                        children: [field],
                      ),
                    ),
                    if (w.suffix != null) render(w.suffix!),
                  ],
                ),
          face: face,
          fullWidth: w.fullWidth && action?.width.isFinite != true,
          maxWidth: multiline ? w.maxWidth : null,
          beside: action == null
              ? null
              : (h.Component editor) => _el(
                  'div',
                  attrs: {
                    'data-field-action': action.width.isFinite ? '' : 'fill',
                  },
                  css: {
                    'gap': _px(action.gap),
                    if (action.width.isFinite)
                      '--editor-width': _px(action.width),
                  },
                  children: [
                    _el('div', children: [editor]),
                    if (action.action case final a.Widget beside)
                      render(beside),
                  ],
                ),
        ),
      );
    });
  }
  if (w is a.Checkbox) {
    final scope = a.ArcaneFieldScope.forControl(c, w);
    final isSwitch = w is a.ToggleSwitch;
    final labelFirst = isSwitch && w.labelLeft;
    final SegmentFace? segments = isSwitch ? SegmentFace.resolve(t, w) : null;
    final _ChoiceLook look = _ChoiceLook.of(
      t,
      isSwitch ? _ChoiceKind.toggle : _ChoiceKind.check,
      w.size,
      w.color,
    );
    return _WithId(host, (fallback, _) {
      final control = _Control(
        scope,
        w.id ?? fallback,
        null,
        helper: w.description,
        invalid: isSwitch && w.invalid,
        describedBy: isSwitch ? w.describedBy : null,
      );
      final change = control.disabled ? null : w.onChanged;
      final inlineHelp = !isSwitch && w.description != null;
      final h.Component input = _el(
        'input',
        attrs: {
          ...control.attributes,
          'type': 'checkbox',
          if (isSwitch) 'role': 'switch',
          'data-choice': _familyName(t),
          if (w.ariaLabel != null)
            'aria-label': w.ariaLabel!
          else if (inlineHelp && w.label.isNotEmpty)
            'aria-label': w.label
          else if (w.label.isEmpty && scope?.label == null)
            'aria-label': ?w.group,
          if (w.group != null) 'name': w.group!,
          if (w.itemValue != null) 'value': w.itemValue!,
          // Jaspr writes the live property in the browser. In server HTML
          // even checked="false" would turn the checkbox on.
          if (h.kIsWeb || w.value) 'checked': '${w.value}',
          if (change == null) 'disabled': '',
        },
        // Forced colors leave the control to the browser.
        css: {'accent-color': _color(w.color.ink(p))},
        events: {
          'change': (e) {
            final input = e.target as web.HTMLInputElement;
            final requested = input.checked;
            input.checked = w.value;
            change?.call(requested);
          },
        },
      );
      final h.Component? words = !inlineHelp && w.label.isEmpty
          ? null
          : _el(
              'span',
              children: [
                text(w.label),
                if (inlineHelp)
                  _el(
                    'small',
                    classes: 'field-note',
                    attrs: {'id': '${control.id}-help'},
                    children: [text(w.description!)],
                  ),
              ],
            );
      final label = _el(
        'label',
        classes: 'check',
        attrs: {'for': control.id, if (scope?.leads ?? false) 'data-leads': ''},
        css: {
          ...look.label,
          if (_grouped(t) && (scope?.leads ?? false)) 'line-height': '20px',
        },
        children: [
          if (labelFirst) ?words,
          if (segments == null) input else _studioSwitch(segments, input),
          if (!labelFirst) ?words,
        ],
      );
      return inlineHelp || w.description == null
          ? label
          : control.wrap(null, label);
    });
  }

  if (w is a.Slider) {
    return _SliderTrack(
      a.SliderTrack(
        a.ArcaneSlider(
          value: w.value,
          min: w.min,
          max: w.max,
          ariaLabel: w.label,
          disabled: w.onChanged == null,
          onChanged: w.onChanged,
        ),
      ),
      c,
    );
  }
  if (w is a.ArcaneSelect) {
    final face = t.fieldFace(
      w.size.buttonSize,
      select: true,
      scenePicker: w is a.AsciiSceneSelect,
      labelMetrics: w.labelMetrics,
    );
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return _WithId(host, (fallback, _) {
      final control = _Control(
        scope,
        w.id ?? fallback,
        w.error,
        invalid: w.invalid,
        describedBy: w.describedBy,
      );
      return control.wrap(
        w.label,
        _SelectField(w, control, face).menu(host, t),
        face: face,
        fullWidth: w.fullWidth,
      );
    });
  }
  if (w is a.DatePicker) {
    final a.FieldFace? face = t.fieldFace(a.ButtonSize.md);
    final scope = a.ArcaneFieldScope.forControl(c, w);
    return _WithId(host, (id, _) {
      final control = _Control(scope, id, null);
      return control.wrap(
        w.label,
        face: face,
        fullWidth: true,
        _el(
          'input',
          css: {
            'width': '100%',
            if (face == null)
              ..._controlStyle(a.ButtonSize.md)
            else
              ..._fieldStyle(face),
          },
          attrs: {
            ...control.attributes,
            if (control.disabled) 'disabled': '',
            'type': 'date',
            'value': w.value.toIso8601String().split('T').first,
          },
          events: {
            'change': (e) {
              final value = DateTime.tryParse(
                (e.target as web.HTMLInputElement).value,
              );
              if (value != null) w.onChanged(value);
            },
          },
        ),
      );
    });
  }
  if (w is a.Tooltip) {
    return render(a.ArcaneTooltip(text: w.message, child: w.child));
  }
  if (w is a.Panel) return _Panel(w, render(w.content), w.entrance(t));
  if (w is a.AsciiText) {
    final motion = a.AsciiMotionScope.of(c);
    final animate = w.animated && motion.enabled;
    return _Decode(
      w.text,
      animate ? motion.intensity : 0,
      style: w.style,
      key: h.ValueKey((w.text, animate)),
    );
  }
  if (w is a.AsciiArt) {
    final bool classic = _grouped(t);
    if (w.lettering case final letters?) {
      final String size =
          'min(${letters.maximumSize}px,${100 * letters.widthFactor / letters.columns}cqi)';
      return _el(
        'h1',
        attrs: {'aria-label': w.label!},
        css: {
          'margin': '0',
          'padding': '0',
          'width': '100%',
          'max-width': '100%',
          'container-type': 'inline-size',
          'text-align': 'center',
          'font': 'normal 1rem/1 $_artFont',
          'letter-spacing': '0',
          'word-spacing': '0',
          'white-space': 'pre',
          'direction': 'ltr',
          'overflow': 'hidden',
          'user-select': 'none',
        },
        children: [
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            css: {
              'display': 'block',
              'font-size': classic ? _wholeCells(size) : size,
              'line-height': classic
                  ? 'round(${letters.lineHeight}em,1px)'
                  : '${letters.lineHeight}',
              // Cover the hairlines between blocks of a fractional width.
              if (!classic) '-webkit-text-stroke': '.5px',
            },
            children: [
              for (final (y, row) in letters.rows.indexed)
                _el(
                  'span',
                  css: {
                    'display': 'block',
                    if (y == letters.rows.length - 1) 'opacity': '.62',
                  },
                  children: [
                    for (final (i, run) in row.indexed)
                      _el(
                        'span',
                        css: {
                          'color': _color(
                            letters.inks[i % letters.inks.length],
                          ),
                        },
                        children: [text(run)],
                      ),
                  ],
                ),
            ],
          ),
        ],
      );
    }
    final columns =
        w.picture?.columns ??
        w.text
            .split('\n')
            .fold<int>(1, (n, line) => math.max(n, line.runes.length));
    final fit = w.heading || w.picture != null;
    final meter = w.showcase && w.percent != null;
    final size = w.heading ? 14 : 12;
    final attributes = <String, String>{
      if (w.label == null) 'aria-hidden': 'true' else 'aria-label': w.label!,
      // A fallback monospace font can make the meter wider than its frame.
      if (w.label != null && !fit && !w.clip) 'tabindex': '0',
      if (w.percent != null) ...{
        'role': 'meter',
        'aria-valuemin': '0',
        'aria-valuemax': '100',
        'aria-valuenow': '${w.percent}',
      } else if (w.label != null && !w.heading)
        'role': 'img',
    };
    return _el(
      w.heading ? 'h1' : 'pre',
      attrs: attributes,
      css: {
        'margin': '0',
        'white-space': 'pre',
        'overflow': fit || w.clip ? 'hidden' : 'auto',
        if (fit) ...{'container-type': 'inline-size', 'width': '100%'},
        if (w.picture != null) ...{
          'display': 'flex',
          'justify-content': 'center',
        },
        'max-width': '100%',
        'font': meter
            ? '16px/1 $_artFont'
            : w.heading
            ? 'bold 14px/1 $_artFont'
            : '${classic ? _wholeCells('.75rem') : '.75rem'}/1.18 $_artFont',
        'color': _color(
          meter
              ? w.palette.green
              : w.picture == null
              ? p.accentInk
              : w.palette.foreground,
        ),
        if (w.picture != null) 'background': _color(w.palette.background),
      },
      children: [
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {
            if (w.showcase && w.picture != null) ...{
              'font-size':
                  'min(18px, ${164 / columns}cqi, ${65 / w.picture!.rows}svh)',
              'line-height': '1.15',
            } else ...{
              if (fit) 'font-size': 'min(${size}px, ${156 / columns}cqi)',
              if (w.picture != null) 'line-height': '1',
            },
          },
          children: [
            if (w.picture == null)
              text(w.text)
            else
              for (final (color, run) in w.colors)
                _el(
                  'span',
                  css: {'color': _color(color)},
                  children: [text(run)],
                ),
          ],
        ),
      ],
    );
  }
  if (w is a.AsciiFrame) {
    final dotted = w.style == a.AsciiFrameStyle.dotted;
    final diagonal = w.style == a.AsciiFrameStyle.diagonal;
    final palette = w.palette ?? t.colors.roles;
    final primary = _color(palette?.primary ?? t.colors.accent);
    final secondary = _color(palette?.accentForeground ?? t.colors.ink);
    final motion = a.AsciiMotionScope.of(c);
    final alternate = motion.enabled ? w.alternateMotif : null;
    final bool cells = w.cells(t);
    final (double horizontal, double vertical) = w.insets(t);
    return _motionElement(
      'div',
      animation: dotted && motion.enabled ? 'arcane-rail' : null,
      attrs: {if (dotted) 'data-ascii-dotted': ''},
      css: {
        'position': 'relative',
        'padding': '${_px(vertical)} ${_px(horizontal)}',
        if (dotted) ...{
          '--frame-primary': primary,
          '--frame-secondary': secondary,
          '--rail-speed': '${motion.intensity}',
          '--frame-mark': _color(palette?.warning ?? t.colors.accent),
        } else if (!cells && !diagonal && w.style != a.AsciiFrameStyle.corners)
          'border': w.style == a.AsciiFrameStyle.heavy
              ? '3px double var(--muted)'
              : '1px solid var(--muted)',
      },
      children: [
        if (w.motif case final art?)
          _motionElement(
            'div',
            animation: alternate == null ? null : 'arcane-motif',
            attrs: {'aria-hidden': 'true'},
            css: {
              'position': 'absolute',
              'inset': '0',
              'pointer-events': 'none',
              'user-select': 'none',
              if (alternate != null) '--motif-speed': '${motion.intensity}',
            },
            children: [
              for (final reverse in [false, true])
                _el(
                  'span',
                  attrs: {
                    if (alternate != null) ...{
                      'data-motif': art,
                      'data-alternate': alternate,
                      if (reverse) 'data-reverse': '',
                    },
                  },
                  css: {
                    'position': 'absolute',
                    (reverse ? 'right' : 'left'): 'calc(1rem + 1ch)',
                    (reverse ? 'bottom' : 'top'): 'calc(1rem + 1ch)',
                    'font': 'normal .8rem/1.5 $_artFont',
                    'white-space': 'pre',
                    'color': reverse ? primary : secondary,
                    'opacity': '.56',
                    if (reverse) 'transform': 'rotate(180deg)',
                  },
                  children: [if (alternate == null) text(art)],
                ),
            ],
          ),
        // Dotted frames can gain or lose their corner art on resize.
        // Keep the content mounted when its preceding sibling changes.
        if (dotted || w.motif != null)
          _el(
            'div',
            key: const h.ValueKey('ascii-frame-content'),
            css: {'position': 'relative'},
            children: [render(w.child)],
          )
        else
          render(w.child),
        if (cells)
          _cellOverlay({
            if (w.style == a.AsciiFrameStyle.heavy)
              '--frame': 'var(--cells-twin)'
            else if (w.style == a.AsciiFrameStyle.field)
              '--frame': _fieldMask(_Mark.tick),
            if (!dotted)
              'color': _color(
                w.cornerColor?.value ?? palette?.border ?? t.colors.muted,
              ),
          })
        else if (dotted)
          _frameEdges()
        else
          for (final (index, glyph) in w.corners.indexed)
            if (glyph.isNotEmpty)
              _el(
                'span',
                attrs: {'aria-hidden': 'true'},
                css: {
                  'position': 'absolute',
                  'font': '${_px(w.cornerSize)}/1 $_artFont',
                  'user-select': 'none',
                  'pointer-events': 'none',
                  'color': w.cornerColor == null
                      ? (diagonal ? secondary : 'var(--muted)')
                      : _color(w.cornerColor!.value),
                  (index.isEven ? 'left' : 'right'): '0',
                  (index < 2 ? 'top' : 'bottom'): '0',
                },
                children: [text(glyph)],
              ),
      ],
    );
  }
  if (w is a.AsciiSignal) {
    return _Signal(w, a.AsciiMotionScope.of(c), host);
  }
  if (w is a.AsciiField) {
    final scene = _Scene(w.under(t), a.AsciiMotionScope.of(c));
    if (w.child == null) {
      return w.fitGrid
          ? _el(
              'div',
              css: {'container-type': 'inline-size'},
              children: [scene],
            )
          : scene;
    }
    return _el(
      'div',
      css: {'position': 'relative', 'container-type': 'inline-size'},
      children: [
        scene,
        _el(
          'div',
          css: {
            'position': 'absolute',
            'inset': '0',
            'display': 'grid',
            'place-items': 'center',
          },
          children: [render(w.child!)],
        ),
      ],
    );
  }
  throw UnsupportedError('Missing Jaspr renderer for ${w.runtimeType}');
}

class _Layout extends h.StatefulComponent {
  final _Host host;
  final a.LayoutBuilder node;
  const _Layout(this.host, this.node);
  @override
  h.State<_Layout> createState() => _LayoutState();
}

class _LayoutState extends h.State<_Layout> {
  var bounds = const a.BoxConstraints(maxWidth: 320, maxHeight: 640);
  a.VoidCallback? stop;
  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (mounted) {
        stop = browser.observe(context, (b) {
          if (!mounted ||
              (bounds.touch == b.touch &&
                  bounds.viewportWidth == b.viewportWidth &&
                  bounds.maxWidth == b.maxWidth &&
                  bounds.maxHeight == b.maxHeight &&
                  bounds.keyboardInset == b.keyboardInset &&
                  bounds.textScale == b.textScale)) {
            return;
          }
          setState(() => bounds = b);
        });
      }
    });
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final c = _context(context, component.host);
    return _el(
      'div',
      css: {'width': '100%'},
      children: [
        component.host.render(c.guard(() => component.node.builder(c, bounds))),
      ],
    );
  }
}

class _VirtualList extends h.StatefulComponent {
  final a.ListView list;
  final _Host host;
  const _VirtualList(this.list, this.host);
  @override
  h.State<_VirtualList> createState() => _VirtualState();
}

class _VirtualState extends h.State<_VirtualList> {
  late double offset;
  bool initialShift = false;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    final list = component.list;
    offset = list.clampOffset(list.scrollTop);
    // Before hydration there is no DOM scroll position. Shift the bounded
    // window so a restored list has visible rows in the static document.
    initialShift = offset != 0;
    if (initialShift) sync();
  }

  void sync({bool report = false}) {
    if (!h.kIsWeb) return;
    final ticket = ++revision;
    context.binding.addPostFrameCallback(() {
      if (!mounted || ticket != revision) return;
      final list = component.list;
      final actual = browser.setVirtualOffset(context, offset);
      if (actual == null) return;
      final next = list.clampOffset(actual);
      if (initialShift ||
          list.visibleRange(next) != list.visibleRange(offset)) {
        setState(() {
          initialShift = false;
          offset = next;
        });
      } else {
        offset = next;
      }
      if (report) list.onScroll?.call(next);
    });
  }

  @override
  void didUpdateComponent(_VirtualList oldComponent) {
    super.didUpdateComponent(oldComponent);
    final list = component.list;
    final requested = list.scrollTop != oldComponent.list.scrollTop;
    final next = list.clampOffset(requested ? list.scrollTop : offset);
    if (next == offset) return;
    offset = next;
    sync(report: !requested);
  }

  @override
  h.Component build(h.BuildContext context) {
    final list = component.list;
    final c = _context(context, component.host);
    final (start, end) = list.visibleRange(offset);
    return _el(
      'div',
      attrs: {'tabindex': '0', 'role': 'list'},
      css: {
        'height': _px(list.height),
        'overflow': 'auto',
        'overflow-anchor': 'none',
        'flex-shrink': '0',
      },
      events: {
        'scroll': (e) {
          final next = list.clampOffset(
            (e.target as web.Element).scrollTop.toDouble(),
          );
          if (next == offset) return;
          revision++;
          if (initialShift ||
              list.visibleRange(next) != list.visibleRange(offset)) {
            setState(() {
              initialShift = false;
              offset = next;
            });
          } else {
            offset = next;
          }
          list.onScroll?.call(next);
        },
      },
      children: [
        _el(
          'div',
          css: {
            'position': 'relative',
            if (initialShift) 'top': _px(-offset),
            'height': _px(list.itemExtent * list.itemCount),
          },
          children: [
            for (var i = start; i < end; i++)
              _el(
                'div',
                key: h.ValueKey(i),
                attrs: {
                  'role': 'listitem',
                  'aria-setsize': '${list.itemCount}',
                  'aria-posinset': '${i + 1}',
                },
                css: {
                  'position': 'absolute',
                  'top': _px(i * list.itemExtent),
                  'height': _px(list.itemExtent),
                  'width': '100%',
                },
                children: [component.host.render(list.itemBuilder(c, i))],
              ),
          ],
        ),
      ],
    );
  }
}

class _Signal extends h.StatefulComponent {
  final a.AsciiSignal signal;
  final a.AsciiMotionSettings motion;
  final _Host host;
  const _Signal(this.signal, this.motion, this.host);
  @override
  h.State<_Signal> createState() => _SignalState();
}

class _SignalState extends h.State<_Signal> {
  late a.SignalSeries series = a.SignalSeries(component.signal);
  a.VoidCallback? stop;
  void start() {
    stop?.call();
    if (!component.motion.enabled) return;
    context.binding.addPostFrameCallback(() {
      if (!mounted || !component.motion.enabled) return;
      stop?.call();
      stop = browser.sampleSignal(context, (seconds) {
        if (!mounted || !component.motion.enabled) return;
        setState(
          () => series.advance(
            component.signal,
            seconds * component.motion.intensity,
          ),
        );
      });
    });
  }

  @override
  void initState() {
    super.initState();
    start();
  }

  @override
  void didUpdateComponent(_Signal oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.signal.columns != component.signal.columns) {
      series = a.SignalSeries(component.signal);
    }
    if (oldComponent.motion.enabled != component.motion.enabled) {
      start();
    }
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) => _el(
    'div',
    children: [component.host.render(series.plot(component.signal))],
  );
}

class _Scene extends h.StatefulComponent {
  final a.AsciiField field;
  final a.AsciiMotionSettings motion;
  const _Scene(this.field, this.motion);
  @override
  h.State<_Scene> createState() => _SceneState();
}

class _SceneState extends h.State<_Scene> {
  a.VoidCallback? stop;
  @override
  void initState() {
    super.initState();
    start();
  }

  @override
  void didUpdateComponent(_Scene oldComponent) {
    super.didUpdateComponent(oldComponent);
    // A backdrop observes its parent so controls can share the hit area.
    if (oldComponent.field.controller != component.field.controller ||
        (oldComponent.field.child == null) != (component.field.child == null) ||
        oldComponent.field.usesFittedGrid != component.field.usesFittedGrid) {
      stop?.call();
      start();
    }
  }

  void start() {
    context.binding.addPostFrameCallback(() {
      if (mounted) {
        stop?.call();
        stop = browser.animate(
          context,
          () => component.field,
          () => component.motion,
        );
      }
    });
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final w = component.field;
    final palette = w.palette;
    final dark =
        palette == a.AsciiPalette.deepSpace || palette.name.endsWith('Dark');
    // Retain opacity on the plane itself. Flattening it against the paper
    // color changes antialiased glyphs where two planes overlap.
    String ink(int plane) {
      if (plane == 12) return _color(palette.foreground);
      final tone = (plane >= 13 ? plane - 13 : plane) % 6;
      if (tone == 5 && dark) {
        return 'color-mix(in srgb,${_color(palette.foreground)} 71%,${_color(palette.background)})';
      }
      return _color(palette.ink(tone));
    }

    // This drawing stands in the box until the scene comes into view.
    final int rows = w.usesFittedGrid
        ? 12
        : (w.height / 12).floor().clamp(4, 56);
    final layers = a.AsciiGrid(
      36,
      rows,
      seed: w.seed,
    ).layers(w.effect, 0, glyphs: w.glyphs, density: w.density);
    return _el(
      'pre',
      attrs: {
        if (w.usesFittedGrid) 'data-backdrop': '',
        'data-scene':
            '${w.effect.name}-${w.glyphs.name}-${w.speed}-${w.strength}-${w.child != null}-${w.density}-${w.seed}-${w.interaction.name}-${w.palette.name}-${!component.motion.enabled}-${component.motion.intensity}',
        if (w.label == null)
          'aria-hidden': 'true'
        else ...{
          'role': 'img',
          'aria-label': w.label!,
        },
      },
      css: {
        'height': _px(w.height),
        'margin': '0',
        'overflow': 'hidden',
        'background': _color(w.palette.background),
        'position': 'relative',
        'font': '12px/12px $_artFont',
        if (w.usesFittedGrid) ...{
          'font-size': 'calc(165.9cqw / var(--scene-cols,36))',
          'line-height': '1',
        },
      },
      children: [
        for (final (index, layer) in layers.indexed)
          _el(
            'span',
            css: {
              'position': 'absolute',
              'inset': '0',
              'color': ink(index),
              if (index >= 13)
                'opacity': dark ? '.14' : '.18'
              else if (index >= 6 && index < 12)
                'opacity': dark ? '.48' : '.66',
            },
            children: [h.Component.text(layer.isEmpty ? ' ' : layer)],
          ),
      ],
    );
  }
}

class _Panel extends h.StatefulComponent {
  final a.Panel panel;
  final h.Component child;
  final a.MotionTiming timing;
  final _DialogFace? face;
  const _Panel(this.panel, this.child, this.timing, {this.face});
  @override
  h.State<_Panel> createState() => _PanelState();
}

// Serialize the parsed lengths only. Every percentage in a height formula
// must use the area left by the visual viewport, including nested sums.
String _panelLength(a.PanelExtent extent, {String? available}) {
  String child(a.PanelExtent input) =>
      _panelLength(input, available: available);
  final value = extent.value.abs();
  final terms = extent.operands;
  String sum() {
    final result = StringBuffer('calc(')..write(child(terms.first));
    for (final term in terms.skip(1)) {
      result.write(term.value.isNegative ? ' - ' : ' + ');
      result.write(child(term));
    }
    return '$result)';
  }

  return switch (extent.unit) {
    a.PanelUnit.pixels => _px(value),
    a.PanelUnit.fraction =>
      available == null ? '${value * 100}%' : 'calc(($available) * $value)',
    a.PanelUnit.rem => '${value}rem',
    a.PanelUnit.sum => sum(),
    a.PanelUnit.minimum => 'min(${terms.map(child).join(", ")})',
    a.PanelUnit.maximum => 'max(${terms.map(child).join(", ")})',
    a.PanelUnit.clamp => 'clamp(${terms.map(child).join(", ")})',
    final unit => '${value * 100}${unit.name}',
  };
}

class _PanelState extends h.State<_Panel> {
  final controller = browser.PanelController();

  @override
  void dispose() {
    controller.close(component.panel);
    super.dispose();
  }

  void sync() => context.binding.addPostFrameCallback(() {
    if (mounted) controller.sync(context, component.panel);
  });
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reconcile the browser-owned open attribute after a viewport update,
    // including panels whose shared widget did not change.
    sync();
  }

  @override
  void didUpdateComponent(_Panel oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (component.panel.isOpen || oldComponent.panel.isOpen) sync();
  }

  @override
  h.Component build(h.BuildContext context) {
    final panel = component.panel;
    final face = component.face;
    final center = panel.placement == a.PanelPlacement.center;
    final month = CalendarPopup.within(panel.content);
    final area = _ViewInsets.of(context);
    final available = '100% - ${_px(area.top + area.bottom)}';
    final height = panel.height;
    return _el(
      'dialog',
      attrs: {
        'id': ?panel.id,
        if (component.timing.duration > Duration.zero) 'data-panel-motion': '',
        'aria-label': panel.label,
        if (panel.alert) 'role': 'alertdialog',
        if (face != null) ...face.attributes,
        if (!panel.showBackdrop) 'data-arcane-transparent': '',
        if (month) 'data-panel-month': '',
      },
      css: {
        'box-sizing': 'border-box',
        '--panel-motion': _timing(component.timing),
        'position': 'fixed',
        'inset': '${_px(area.top)} 0 ${_px(area.bottom)}',
        if (!panel.focusTrap) 'z-index': '1000',
        'color': 'var(--ink)',
        'background': 'var(--surface)',
        'padding': '20px',
        'border': '1px solid var(--muted)',
        'border-radius': 'var(--radius)',
        // The month may reach under a vertical scrollbar.
        'overflow': month ? 'hidden auto' : 'auto',
        'max-height': 'calc($available - ${center ? 32 : 0}px)',
        'max-width':
            'min(${center ? 'calc(100% - var(--panel-gutter,32px))' : '100%'}, ${_px(panel.maxWidth)})',
        'width': panel.width == null ? '100%' : _panelLength(panel.width!),
        if (height != null)
          'height': _panelLength(height, available: available),
        'margin': switch (panel.placement) {
          a.PanelPlacement.top => '0 auto auto',
          a.PanelPlacement.bottom => 'auto auto 0',
          a.PanelPlacement.left => 'auto auto auto 0',
          a.PanelPlacement.right => 'auto 0 auto auto',
          _ => 'auto',
        },
        if (panel.placement == a.PanelPlacement.start)
          'margin-inline-start': '0',
        if (panel.placement == a.PanelPlacement.end) 'margin-inline-end': '0',
        if (face != null) ...face.panelStyle,
      },
      events: {
        'keydown': (event) {
          final key = event as web.KeyboardEvent;
          // Handle search fields before the browser clears their query.
          if (key.key == 'Escape' &&
              !key.isComposing &&
              !key.defaultPrevented) {
            event.preventDefault();
            event.stopPropagation();
            if (panel.escapeCloses) panel.onClose?.call();
          }
        },
        'cancel': (event) {
          event.preventDefault();
          if (panel.escapeCloses) panel.onClose?.call();
        },
        'click': (event) {
          if (!panel.barrierDismissible ||
              event.target != event.currentTarget) {
            return;
          }
          final rect = (event.currentTarget as web.Element)
              .getBoundingClientRect();
          final mouse = event as web.MouseEvent;
          if (mouse.clientX < rect.left ||
              mouse.clientX > rect.right ||
              mouse.clientY < rect.top ||
              mouse.clientY > rect.bottom) {
            panel.onClose?.call();
          }
        },
      },
      children: [
        if (panel.isOpen && !panel.showBackdrop)
          _styleSheet(
            'dialog[data-arcane-transparent]::backdrop{background:transparent}',
          ),
        if (panel.isOpen && panel.showDragHandle && face == null)
          _el(
            'div',
            attrs: {'aria-hidden': 'true', 'data-sheet-handle': ''},
            css: {
              'margin': '0 auto 12px',
              'width': '36px',
              'height': '4px',
              'border-radius': '2px',
              'background': 'var(--muted)',
            },
          ),
        if (panel.isOpen) ...?face?.children,
        if (panel.isOpen && face == null) component.child,
      ],
    );
  }
}

class _Decode extends h.StatefulComponent {
  final String text;
  final double intensity;
  final a.TextStyle? style;
  const _Decode(this.text, this.intensity, {this.style, super.key});
  @override
  h.State<_Decode> createState() => _DecodeState();
}

class _DecodeState extends h.State<_Decode> {
  final reveal = a.AsciiReveal();
  a.VoidCallback? cancel;
  int step = 0;

  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (!mounted || component.intensity == 0) return;
      cancel = browser.sampleSignal(
        context,
        (seconds) {
          if (!mounted ||
              !reveal.advance(seconds * 1000, component.intensity)) {
            return;
          }
          setState(() => step = reveal.step);
          if (reveal.complete) cancel?.call();
        },
        minIntervalMs: 0,
        onReduced: () {
          if (mounted) setState(() => step = 10);
          cancel?.call();
        },
      );
    });
  }

  @override
  void dispose() {
    cancel?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) => _el(
    'span',
    attrs: {'aria-label': component.text, 'role': 'img'},
    css: {
      'font-family': _artFont,
      if (component.style case final style?) ..._textStyle(style),
    },
    children: [h.Component.text(a.decodeAscii(component.text, step))],
  );
}

class _WithId extends h.StatefulComponent {
  final _Host host;
  final h.Component Function(String id, h.GlobalKey editor) builder;
  const _WithId(this.host, this.builder);
  @override
  h.State<_WithId> createState() => _WithIdState();
}

class _WithIdState extends h.State<_WithId> {
  late final id = component.host.groupName();

  /// Themes frame an editor in different layers. It keeps its text and cursor
  /// as it moves between them.
  final h.GlobalKey editor = h.GlobalKey();
  @override
  h.Component build(h.BuildContext context) => component.builder(id, editor);
}

Map<String, String> _fieldAttributes(a.ArcaneFieldScope? scope, String? id) => {
  'id': ?id ?? scope?.controlId,
  'aria-labelledby': ?scope?.groupLabelId,
  'aria-describedby': ?scope?.describedBy,
  if (scope?.invalid == true) 'aria-invalid': 'true',
  if (scope?.disabled == true) 'aria-disabled': 'true',
};

class _Control {
  final a.ArcaneFieldScope? scope;
  final String fallbackId;
  final String? error, helper, describedBy;
  final bool invalid;
  const _Control(
    this.scope,
    this.fallbackId,
    this.error, {
    this.helper,
    this.describedBy,
    this.invalid = false,
  });
  String get id => scope?.controlId ?? fallbackId;
  bool get disabled => scope?.disabled ?? false;
  Map<String, String> get attributes {
    final links = {
      ...?scope?.describedByIds,
      if (describedBy != null)
        ...describedBy!.split(RegExp(r'\s+')).where((id) => id.isNotEmpty),
      if (helper != null) '$id-help',
      if (error != null) '$id-invalid',
    };
    return {
      'id': id,
      if (scope?.label?.required == true) 'required': '',
      if (invalid || scope?.invalid == true || error != null)
        'aria-invalid': 'true',
      if (links.isNotEmpty) 'aria-describedby': links.join(' '),
    };
  }

  h.Component wrap(
    String? label,
    h.Component control, {
    a.FieldFace? face,
    bool fullWidth = false,
    double? maxWidth,
    h.Component Function(h.Component editor)? beside,
  }) => _el(
    'div',
    attrs: {if (face != null) 'data-field': face.style.name},
    css: {
      'display': 'flex',
      'flex-direction': 'column',
      if (fullWidth) 'width': '100%',
      'gap': face == null ? 'var(--control-label-gap)' : _px(face.labelGap),
    },
    children: [
      if (label != null)
        _el(
          'label',
          attrs: {'for': id},
          css: face == null
              ? null
              : {
                  'font-family': _family(face.labelFont),
                  'font-size': _rem(face.labelSize),
                  'font-weight': '${face.labelWeight}',
                  'line-height': '${face.labelLineHeight / face.labelSize}',
                  'color': _color(face.ink),
                },
          children: [h.Component.text(label)],
        ),
      _Kept(switch (_fieldShell(face, control, maxWidth)) {
        final h.Component shell => beside?.call(shell) ?? shell,
      }),
      if (error != null)
        _el(
          'span',
          classes: 'field-note',
          attrs: {'role': 'alert', 'id': '$id-invalid'},
          children: [h.Component.text(error!)],
        ),
      if (helper != null)
        _el(
          'span',
          classes: 'field-note',
          attrs: {'id': '$id-help'},
          children: [h.Component.text(helper!)],
        ),
    ],
  );
}

/// The part of a field that holds its editor. A new element would lose what
/// somebody types, so it stays when a label, mark or note comes or goes.
class _Kept extends h.StatelessComponent {
  final h.Component child;
  const _Kept(this.child) : super(key: const h.ValueKey('editor'));

  @override
  h.Component build(h.BuildContext context) => child;
}

/// Content that keeps its element under [slot], see [_Editor].
class _Held extends h.StatelessComponent {
  final Object slot;
  final h.Component child;
  const _Held(this.slot, this.child);

  @override
  h.Component build(h.BuildContext context) =>
      _HeldBody(child, key: h.GlobalObjectKey(slot));
}

class _HeldBody extends h.StatelessComponent {
  final h.Component child;
  const _HeldBody(this.child, {super.key});

  @override
  h.Component build(h.BuildContext context) => child;
}

/// An editor that keeps its element under [editor] wherever a theme puts it.
///
/// Jaspr hands an element that has moved whatever its parent builds next, a
/// frame too. This parent never builds anything but the editor.
class _Editor extends h.StatelessComponent {
  final String tag;
  final h.GlobalKey editor;
  final Map<String, String> css, attrs;
  final Map<String, h.EventCallback> events;
  final List<h.Component>? children;
  const _Editor(
    this.tag,
    this.editor, {
    required this.css,
    required this.attrs,
    required this.events,
    this.children,
  });

  @override
  h.Component build(h.BuildContext context) => _el(
    tag,
    key: editor,
    css: css,
    attrs: attrs,
    events: events,
    children: children,
  );
}

/// A layer that only keeps its place in the page.
const Map<String, String> _bare = {'display': 'contents'};

class _Editable extends h.StatefulComponent {
  final String? value;
  final h.Component child;
  final bool hydrateValue, controlled, autofocus;
  const _Editable(
    this.value,
    this.child, {
    this.hydrateValue = false,
    this.controlled = false,
    this.autofocus = false,
    super.key,
  });
  @override
  h.State<_Editable> createState() => _EditableState();
}

class _EditableState extends h.State<_Editable> {
  @override
  void initState() {
    super.initState();
    if (component.hydrateValue && (component.value?.isNotEmpty ?? false)) {
      context.binding.addPostFrameCallback(() {
        if (mounted) {
          browser.writeValue(context, component.value ?? '', onlyIfEmpty: true);
        }
      });
    }
    // Browsers read the attribute once per page, not for a later editor.
    if (component.autofocus) {
      context.binding.addPostFrameCallback(() {
        if (mounted) browser.focusEditor(context);
      });
    }
  }

  @override
  void didUpdateComponent(_Editable oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (component.controlled || oldComponent.value != component.value) {
      context.binding.addPostFrameCallback(() {
        if (mounted) browser.writeValue(context, component.value ?? '');
      });
    }
  }

  @override
  h.Component build(h.BuildContext context) => component.child;
}

class _RadioGroup extends h.StatefulComponent {
  final a.ArcaneRadioGroup<dynamic> group;
  final _Host host;
  const _RadioGroup(this.group, this.host);
  @override
  h.State<_RadioGroup> createState() => _RadioGroupState();
}

class _RadioGroupState extends h.State<_RadioGroup> {
  // Allocate once per element, with a counter owned by the app, so the same
  // tree receives the same names in SSR and hydration.
  late final String fallback = component.host.groupName();
  @override
  h.Component build(h.BuildContext context) {
    final group = component.group;
    final c = _context(context, component.host);
    final palette = c.theme.colors;
    final _ChoiceLook look = _ChoiceLook.of(
      c.theme,
      _ChoiceKind.radio,
      group.size,
      group.color,
    );
    final _OptionLook frame = _OptionLook.of(c.theme);
    final scope = a.ArcaneFieldScope.forControl(c, group);
    final id = group.id ?? scope?.controlId;
    final messages = _Control(
      scope,
      id ?? fallback,
      group.error,
      helper: group.helperText,
    );
    final bool invalid = messages.attributes.containsKey('aria-invalid');
    final required = group.required || scope?.label?.required == true;
    final horizontal = group.layout == a.RadioGroupLayout.horizontal;
    final grid = group.layout == a.RadioGroupLayout.grid;
    final framed = group.variant != a.RadioGroupVariant.standard;
    final selected = group.selectedIndex;
    const text = h.Component.text;
    return _el(
      'fieldset',
      attrs: {
        'role': 'radiogroup',
        ...{
          for (final entry in messages.attributes.entries)
            if (entry.key != 'required') entry.key: entry.value,
        },
        'aria-labelledby': ?scope?.groupLabelId,
        if (required) 'aria-required': 'true',
        if (scope?.disabled == true || group.disabled) 'disabled': '',
      },
      css: {
        'margin': '0',
        if (_grouped(c.theme) && (group.label != null || invalid)) ...{
          if (group.label != null) ..._groupBox else 'padding': '10px',
          if (invalid) ...{
            'border': '2px solid var(--danger)',
            'border-image': 'none',
          },
        } else ...{
          'padding': '0',
          'border': 'none',
        },
      },
      children: [
        if (group.label != null)
          _el(
            'legend',
            css: {
              if (_grouped(c.theme))
                ..._groupLegend
              else ...{
                'padding': '0',
                'margin-bottom': '6px',
              },
              'font-family': 'var(--group-label-font)',
              'font-size': 'var(--group-label-size)',
              'font-weight': 'var(--group-label-weight)',
            },
            children: [text(group.label!)],
          ),
        _el(
          'div',
          css: {
            'display': horizontal ? 'flex' : 'grid',
            'gap': _px(group.gap),
            if (horizontal) ...{
              'flex-wrap': 'wrap',
              if (!framed) 'column-gap': _px(math.max(group.gap, 16)),
            },
            if (grid)
              'grid-template-columns':
                  'repeat(auto-fit,minmax(min(100%,max(150px,calc((100% - ${_px(group.gap * (group.gridColumns - 1))}) / ${group.gridColumns}))),1fr))',
          },
          children: [
            for (final (i, option) in group.options.indexed)
              _el(
                'label',
                classes: 'check',
                key: h.ValueKey(option.value),
                attrs: {if (framed) 'data-option': ''},
                css: {
                  ...look.label,
                  if (framed)
                    ...frame.css(
                      i == selected,
                      card: group.variant == a.RadioGroupVariant.cards,
                      invalid: invalid,
                    ),
                },
                children: [
                  _el(
                    'input',
                    css: {'accent-color': _color(group.ink(palette))},
                    attrs: {
                      'type': 'radio',
                      'data-choice': _familyName(c.theme),
                      'name': group.name ?? group.id ?? fallback,
                      'value': '${option.value}',
                      'id': ?option.id,
                      if (required) 'required': '',
                      if (h.kIsWeb || i == selected)
                        'checked': '${i == selected}',
                      if (!group.enabledAt(i)) 'disabled': '',
                    },
                    events: {
                      'change': (e) {
                        final input = e.target as web.HTMLInputElement;
                        if (!input.checked) return;
                        // The browser already deselected the old option.
                        // Restore it until the owner accepts this request.
                        input.checked = false;
                        if (selected != null) {
                          final radios = input
                              .closest('fieldset')
                              ?.querySelectorAll('input[type=radio]');
                          final previous =
                              radios?.item(selected) as web.HTMLInputElement?;
                          if (previous != null) previous.checked = true;
                        }
                        group.select(i);
                      },
                    },
                  ),
                  if (option.icon != null) component.host.render(option.icon!),
                  _el(
                    'span',
                    children: [
                      text(option.label),
                      if (option.description != null)
                        _el(
                          'small',
                          classes: 'field-note',
                          children: [text(option.description!)],
                        ),
                    ],
                  ),
                ],
              ),
          ],
        ),
        if (group.helperText != null)
          _el(
            'div',
            classes: 'field-note',
            css: {'margin-top': '6px'},
            attrs: {'id': '${messages.id}-help'},
            children: [text(group.helperText!)],
          ),
        if (group.error != null)
          _el(
            'div',
            classes: 'field-note',
            css: {'margin-top': '6px'},
            attrs: {'id': '${messages.id}-invalid', 'role': 'alert'},
            children: [text(group.error!)],
          ),
      ],
    );
  }
}

class _TabBar extends h.StatefulComponent {
  final a.ArcaneTabBar bar;
  final _Host host;
  final a.ArcaneTheme theme;
  const _TabBar(this.bar, this.host, this.theme);
  @override
  h.State<_TabBar> createState() => _TabBarState();
}

class _TabBarState extends h.State<_TabBar> {
  late final id = component.host.groupName();
  a.VoidCallback? stop, unveil;

  bool get stacked => TabFace.resolve(component.theme)?.classic ?? false;

  /// Runs after each build, because the row in front follows the selection.
  void stack() => context.binding.addPostFrameCallback(() {
    if (!mounted) return;
    if (stacked) {
      stop ??= browser.watchTabs(context);
      browser.stackTabs(context);
    } else {
      stop?.call();
      stop = null;
    }
  });

  void reveal() => context.binding.addPostFrameCallback(() {
    if (!mounted) return;
    unveil?.call();
    unveil = browser.revealTab(context);
  });

  @override
  void initState() {
    super.initState();
    stack();
    reveal();
  }

  @override
  void didUpdateComponent(_TabBar oldComponent) {
    super.didUpdateComponent(oldComponent);
    stack();
    if (oldComponent.bar.active != component.bar.active) reveal();
  }

  @override
  void dispose() {
    stop?.call();
    unveil?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final bar = component.bar;
    final active = bar.active;
    final tabStop = bar.tabStop;
    final face = TabFace.resolve(component.theme);
    if (bar.tabs.isEmpty) return _el('div');
    final double panelGap = face?.classic == true
        ? 0
        : bar.panelGap ?? face?.panelGap ?? 16;
    h.Component tab(int i, a.ArcaneTabBarItem item) {
      final selected = i == active;
      return _el(
        'button',
        attrs: {
          'type': 'button',
          'role': 'tab',
          'id': '$id-tab-$i',
          'aria-selected': '$selected',
          'tabindex': i == tabStop ? '0' : '-1',
          if (selected && bar.panel != null) 'aria-controls': '$id-panel',
          if (face != null) 'data-tab': face.style.name,
          if (item.disabled) 'disabled': '',
        },
        css: {
          if (face == null)
            ..._plainTab(component.theme, selected)
          else
            ..._tabStyle(face, selected, panel: bar.panel != null),
          // A tab keeps its longest word whole and moves to a new row instead.
          if (bar.fill) ...{
            'flex': '1 1 100px',
            'min-width': 'min-content',
            'overflow-wrap': 'normal',
          },
        },
        events: {
          'click': (_) => bar.select(i),
          'keydown': (event) {
            final key = event as web.KeyboardEvent;
            if (key.altKey || key.ctrlKey || key.metaKey) return;
            final button = key.currentTarget as web.HTMLElement;
            final next = bar.destination(
              i,
              key.key,
              rtl: button.matches(':dir(rtl)'),
            );
            if (next == null) return;
            key.preventDefault();
            (button.parentElement?.children.item(next) as web.HTMLElement?)
                ?.focus();
            bar.select(next);
          },
        },
        children: [
          if (item.icon case final a.ArcaneGlyph glyph?)
            _glyph(
              glyph,
              component.theme,
              fit: face?.shadcn == true ? 16 : face?.listGlyph,
            )
          else if (item.icon != null)
            component.host.render(item.icon!),
          if (face?.classic == true)
            _pixelCaption(item.caption)
          else if (face?.tallies == true) ...[
            h.Component.text(item.label),
            if (item.badge != null) _tabTally(face!, item.badge!),
          ] else
            h.Component.text(item.caption),
          if (selected && face?.crumbles == true) _tabMarker(face!),
        ],
      );
    }

    return _el(
      'div',
      css: {
        'display': 'grid',
        'gap': _px(panelGap),
        'grid-template-columns': 'minmax(0,1fr)',
      },
      children: [
        _el(
          'div',
          attrs: {
            'role': 'tablist',
            'aria-label': ?bar.label,
            if (face?.ascii == true) 'data-tabs': 'ascii',
          },
          css: face != null
              ? _tabStrip(
                  face,
                  bar.fill,
                  panel: bar.panel != null,
                  sheet: bar.panel != null && panelGap == 0,
                )
              : _plainTabs(component.theme, bar.fill),
          children: [for (final (i, item) in bar.tabs.indexed) tab(i, item)],
        ),
        if (bar.panel != null && active >= 0)
          _el(
            'div',
            key: h.ValueKey(active),
            css: face == null ? {} : _tabPanel(face),
            attrs: {
              'role': 'tabpanel',
              'id': '$id-panel',
              'aria-labelledby': '$id-tab-$active',
              'tabindex': '0',
            },
            children: [component.host.render(bar.panel!)],
          ),
      ],
    );
  }
}

extension on a.NavigationAction {
  Map<String, String> get attributes => {
    if (expanded != null) 'aria-expanded': '$expanded',
    if (selected) 'aria-current': 'page',
    if (external && location != null) ...{
      'target': '_blank',
      'rel': 'noopener noreferrer',
    },
    if (!tabStop) 'tabindex': '-1',
  };
}

/// Studio enlarges its icons with the text beside them. The other themes do so
/// inside [_grownMarks].
String _markSize(double size, a.ArcaneTheme theme) =>
    _isStudio(theme) ? _rem(size) : 'calc($size * var(--icon,1px))';

/// Fields and months size their icons by the text they stand for.
const Map<String, String> _grownMarks = {'--icon': '.0625rem'};

/// A mark left at its default size takes [fit] from the face around it.
h.Component _glyph(a.ArcaneGlyph mark, a.ArcaneTheme theme, {double? fit}) {
  final double size = fit != null && mark.size == a.IconSize.md
      ? fit
      : mark.size.pixels;
  if (PixelIcon.of(theme, mark.codepoint) case final PixelIcon icon?) {
    return _pixelGlyph(icon, size, directional: mark.turns(theme));
  }
  if (_penned(theme, mark)) {
    return _penMark({
      'display': 'inline-block',
      'width': _px(size),
      'height': _px(size),
      'vertical-align': 'middle',
    });
  }
  final String? cell = mark.cell(theme);
  return _el(
    'span',
    attrs: {
      'aria-hidden': 'true',
      if (mark.turns(theme)) 'data-directional': '',
    },
    css: {
      'font-family': cell == null ? 'ArcaneLucide' : _artFont,
      // A character fills the square of a drawing, so labels line up.
      if (cell != null) ...{'width': '1em', 'text-align': 'center'},
      'font-size': _markSize(size, theme),
      'font-weight': 'normal',
      'display': 'inline-block',
      'flex': 'none',
      'line-height': '1',
      'vertical-align': 'middle',
    },
    children: [h.Component.text(cell ?? mark.character)],
  );
}

/// Space above and below a label, which keeps its second line off the edge.
double _labelRoom(a.ButtonFace face, a.ArcaneGlyph? icon) => math.max(
  0,
  (face.height - math.max(face.lineHeight, icon?.size.pixels ?? 0)) / 2 -
      face.borderWidth -
      1,
);

h.Component _button(
  a.Button w,
  a.ArcaneTheme t,
  _Host host, {
  Map<String, String> attributes = const {},
  Map<String, h.EventCallback> events = const {},
  Uri? location,
  required a.BuildContext formContext,
  bool disabled = false,
  bool row = false,
}) {
  final managed =
      w.type != a.ButtonType.button &&
      w.href == null &&
      location == null &&
      a.FormActions.of(formContext) != null;
  final formAction = managed ? w.action(formContext) : null;
  final render = host.render;
  final p = t.colors;
  const text = h.Component.text;

  final bool nav = attributes.containsKey('data-nav-trigger');
  final a.ButtonStyleId? family = _menuFamily(t);
  // A Win95 button that drops a list looks like any other button.
  final menu =
      family != null &&
          (nav && family != a.ButtonStyleId.win95 ||
              attributes.containsKey('data-menubar-trigger'))
      ? MenuFace(t, nav: nav)
      : null;
  final page = w is a.PageButton ? w.face : null;
  final icon = w.loading
      ? null
      : nav && family != null
      ? a.ArcaneIcon.chevronDown(
          size: switch (menu?.chevron) {
            20 => a.IconSize.md,
            16 => a.IconSize.sm,
            _ => a.IconSize.xs,
          },
        )
      : w.icon;
  final face =
      page == null &&
          menu == null &&
          w is! SidebarButton &&
          w is! CalendarButton &&
          w is! ToggleFace
      ? t.buttonFace(
          w.variant,
          w.size,
          asciiAction: w is a.AsciiButton ? w.appearance : null,
          compactMotion: w is a.MinimalismButton && w.fullWidth,
          familyTab: w is a.MinimalismButton && w.familyTab,
          drawn: w.child is InkStars,
        )
      : null;
  final bool spins =
      w.loading &&
      (face?.style == a.ButtonStyleId.neon ||
          face?.style == a.ButtonStyleId.shadcn);
  final String? words = face == null ? w.label : w.words;
  final double? glyphSize =
      face?.iconSize ??
      switch (w) {
        SidebarButton() => w.iconSize ?? w.face.listGlyph,
        ToggleFace() => w.skin.listGlyph,
        _ => null,
      };
  final bool besideIcon =
      face != null &&
      !face.classic &&
      icon != null &&
      words != null &&
      !w.truncate;
  final terminal =
      face == null &&
      page == null &&
      w is! CalendarButton &&
      w is! ToggleFace &&
      t.surfaceStyle == a.SurfaceStyle.terminal &&
      p.roles != null &&
      icon == null &&
      w.label != null &&
      !w.loading &&
      w.size == a.ButtonSize.md &&
      !w.truncate &&
      const {
        a.ButtonVariant.primary,
        a.ButtonVariant.secondary,
        a.ButtonVariant.outline,
      }.contains(w.variant);
  return _el(
    location == null ? 'button' : 'a',
    attrs: {
      'id': ?w.id,
      if (location == null)
        'type': w.type.value
      else
        'href': location.toString(),
      'data-arcane-control': w.variant.name,
      if (w is SidebarButton) ...{
        'data-sidebar-item': w.face.style.name,
        if (w.selected) 'data-sidebar-selected': '',
        if (w.tree) 'data-sidebar-tree': '',
        if (w.joined || w.hangs) 'data-sidebar-branch': ?w.branch?.name,
      },
      if (w is CalendarButton) ...{
        'data-calendar': w.face.style.name,
        if (w.face.shadcn && w.band != null) 'data-day-band': '',
        if (w.today) 'aria-current': 'date',
      },
      if (w is MonthButton) ...{
        if (w.turn != 0) 'data-turn': '${w.turn}',
        if (w.date case final DateTime date?) ...{
          'data-day': _dayKey(date),
          'data-column': '${w.column}',
          'tabindex': w.tabStop ? '0' : '-1',
          if (w.outside) 'data-outside': '',
        },
      },
      if (w is ToggleFace) ...{
        'data-toggle': w.style.name,
        if (w.grouped) 'data-grouped': '',
        if (w.joined) 'data-joined': '',
        if (w.framed) 'aria-label': ?w.accessibleName,
      },
      if ((terminal || face?.terminal == true) && w is! a.RatingButton)
        'data-ascii-label': '',
      if (icon != null || w.child != null && words == null) 'data-icon': '',
      if (w is a.AsciiButton) 'data-motion-paused': ?w.motionPaused?.toString(),
      if (face != null) 'data-button-style': face.style.name,
      if (face != null && face.inlay != 0) 'data-inlay': '',
      ...attributes,
      if (location == null &&
          (disabled || !w.enabled || (managed && formAction == null)))
        'disabled': '',
      if (w.loading) 'aria-busy': 'true',
      if (w is a.ChoiceTrigger) ...{
        'aria-haspopup': 'dialog',
        'aria-expanded': '${w.expanded}',
        if (w.expanded) 'aria-controls': ?w.dialogId,
      },
      if (page != null) 'data-page-style': page.style.name,
      if (w is a.PageButton && w.current) 'aria-current': 'page',
      if (w.pressed != null) 'aria-pressed': '${w.pressed}',
      if (terminal ||
          face?.terminal == true ||
          icon != null ||
          w.semanticLabel != null)
        'aria-label': ?(w.accessibleName ?? words),
    },
    css: {
      if (location != null) ...{
        'display': 'flex',
        'align-items': 'center',
        'justify-content': 'center',
        'gap': '6px',
        'border-radius': 'var(--radius)',
        'min-height': 'var(--target)',
        'font-weight': '600',
        'padding': '8px 10px',
        'text-align': 'center',
      },
      'color': _color(p.foreground(w.variant)),
      'background': _color(p.fill(w.variant)),
      if (t.surfaceStyle == a.SurfaceStyle.bold ||
          t.surfaceStyle == a.SurfaceStyle.classic)
        'border': '${t.borderWidth}px solid var(--ink)'
      else if (w.variant != a.ButtonVariant.outline)
        'border-color': 'transparent',
      if (w.variant == a.ButtonVariant.link) 'text-decoration': 'underline',
      if (w.variant == a.ButtonVariant.ghost ||
          w.variant == a.ButtonVariant.link)
        'background-color': 'transparent',
      if (w.fullWidth) 'width': '100%',
      if (w.truncate) ...{
        'white-space': 'nowrap',
        // The skinned label clips itself, so the press area can overhang.
        if (face == null) ...{
          'text-overflow': 'ellipsis',
          'overflow': 'hidden',
        },
      },
      ..._controlStyle(w.size),
      'min-width': 'min(100%, var(--target))',
      if (menu != null)
        ..._menuTriggerStyle(menu)
      else if (w is a.PageButton && page != null)
        ..._pageButton(w)
      else if (w is SidebarButton)
        ..._sidebarButton(w)
      else if (w is CalendarButton)
        ..._calendarButton(w)
      else if (w is ToggleFace)
        ..._toggleFace(w)
      else if (face != null) ...{
        ..._buttonFace(face, t),
        if (besideIcon) 'flex-wrap': 'wrap',
        // A star is a drawing, and code fonts draw a narrow one.
        if (w is a.RatingButton) 'font-family': 'var(--font-sans)',
        if (words != null && !w.truncate)
          'padding': face.classic
              ? _sink(_labelRoom(face, icon), face.paddingX)
              : '${_px(_labelRoom(face, icon))} ${_px(face.paddingX)}',
        if (row) ...{'justify-content': 'flex-start', 'text-align': 'start'},
        if (face.classic && w.compact && !w.size.isIcon) ...{
          'min-width': 'max(${_px(face.height)},var(--touch,0px))',
          'padding': _sink(0, 7),
        },
        if (face.classic && w.pressed == true) ...{
          ..._dithered,
          'border': 'none',
          '--sink': '1px',
          '--control-rest': _pressed,
          '--control-hover': _pressed,
        },
        if (face.shadcn &&
            w.pressed == true &&
            w.variant != a.ButtonVariant.primary) ...{
          'background': _color(face.hoverFill),
          'color': _color(face.hoverInk),
        },
        // A 320px phone leaves 134px per motion action. Keep room for
        // the 15-character label before wrapping onto a second line.
        if (w is a.MinimalismButton && w.fullWidth && !w.familyTab)
          'padding-inline': 'clamp(0px, 50% - 7.5ch, ${_px(face.paddingX)})',
        // Stacked rows leave no space to reach past the face.
        if (w.fullWidth)
          if (face.classic)
            'margin-block': _tapRoom(face.height)
          else
            'min-height': 'max(${_px(face.height)},var(--touch,0px))',
        if (w is a.AsciiButton &&
            (w.appearance == a.AsciiAction.step ||
                w.appearance == a.AsciiAction.compactStep))
          'min-width': '44px',
        if (disabled || !w.enabled) ...{
          'opacity':
              face.classic ||
                  face.terminal ||
                  w.loading && face.style == a.ButtonStyleId.neon
              ? '1'
              : '.5',
          if (face.classic) ...{
            'color': 'var(--choice-disabled)',
            'text-shadow': '1px 1px var(--choice-highlight)',
            'border-color': 'var(--edge-shade)',
            'background': _color(face.ghost ? 0 : p.surface),
          },
          if (face.terminal) ...{
            'color': _color(p.muted),
            '--ascii-secondary': _color(p.muted),
          },
          if (face.comic) '--control-rest': 'none',
        },
        // The entries of a sidebar share one left edge.
        if (row && face.comic && w.label != null) ...{
          'justify-content': 'flex-start',
          'padding-inline': '12px',
          'text-align': 'start',
        },
        if (w is a.InputGroupButton && face.comic)
          'min-height': 'max(${_px(face.height)},${_px(w.editorHeight)})',
        if (w is a.InputGroupButton && face.terminal)
          'padding-inline': _px(a.InputGroupButton.paddingX),
      } else ...{
        if (row) ...{
          'display': 'flex',
          'align-items': 'center',
          'justify-content': 'flex-start',
          'gap': '10px',
          'text-align': 'start',
        },
        // A day or page number has no room for the padding of a label.
        if (w.label case final String label? when label.length <= 2) ...{
          'padding-inline': '0',
          'white-space': 'nowrap',
        },
      },
    },
    events: {
      ...events,
      // A real anchor owns external navigation and modified clicks. Only
      // intercept an unmodified local click with a registered route handler.
      if (location != null &&
          !disabled &&
          !w.disabled &&
          !w.loading &&
          ((w.preserveDefaultAction && w.onPressed != null) ||
              (!location.hasScheme && w.onNavigate != null)))
        'click': (event) {
          if (w.preserveDefaultAction) w.onPressed?.call();
          if (!location.hasScheme && w.onNavigate != null) {
            _localNavigation(location, w.onNavigate!)(event);
          }
        },
      if (location == null &&
          !disabled &&
          w.enabled &&
          (formAction ?? w.onPressed) != null)
        'click': (event) {
          if (managed ||
              (w.type != a.ButtonType.button && !w.preserveDefaultAction)) {
            event.preventDefault();
          }
          if (w is a.ClearButton) browser.focusField(event);
          (formAction ?? w.onPressed)!();
        },
    },
    children: [
      if (face?.terminal == true &&
          !face!.quiet &&
          w.variant != a.ButtonVariant.secondary)
        _cellOverlay(),
      if (w is ToggleFace && w.framed) _toggleEnd('['),
      if (w is SidebarButton && w.face.classic && w.open != null)
        _el(
          'span',
          attrs: {'aria-hidden': 'true', 'data-tree-box': ''},
          css: {
            'background':
                '${_treeMark(w.face.palette, w.open!)} ${_color(w.face.background)}',
          },
        ),
      if (w.loading && face?.terminal == true)
        _motionElement(
          'span',
          attrs: {'aria-hidden': 'true', 'data-spinner': 'ascii'},
          animation: t.reducedMotion ? null : 'meter-ascii',
          css: {},
        )
      else if (spins)
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {'display': 'inline-flex'},
          children: [
            render(a.ArcaneLoadingSpinner(size: 14, color: a.Color(face!.ink))),
          ],
        ),
      if (icon != null && w.iconPosition == a.ButtonIconPosition.leading) ...[
        _glyph(icon, t, fit: glyphSize),
        if (w.label != null && face == null) text(' '),
      ],
      if (w is a.PageButton && page != null)
        ..._pageLabel(page, w, render)
      else if (w is CalendarButton && w.bracketed) ...[
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {'color': _color(w.palette.primary)},
          children: [text('[')],
        ),
        text(w.label!),
        _el(
          'span',
          attrs: {'aria-hidden': 'true'},
          css: {'color': _color(w.palette.primary)},
          children: [text(']')],
        ),
      ] else if (w is CalendarButton && w.label != null)
        w.face.classic ? _pixelCaption(w.caption) : text(w.caption)
      else if (w is SidebarButton && w.detail != null)
        // A detail with no room beside the label goes below it.
        _el(
          'span',
          css: {
            'display': 'flex',
            'flex': '1',
            'flex-wrap': 'wrap',
            'align-items': 'center',
            'justify-content': 'space-between',
            'column-gap': _px(w.gap),
            'min-width': '0',
          },
          children: [
            w.face.classic
                ? _pixelCaption(words!)
                : _el('span', children: [text(words!)]),
            _el(
              'span',
              css: {
                'font-family': _family(w.detailFont),
                'font-size': _rem(w.detailSize),
                'font-weight': '${w.detailWeight}',
                'color': w.disabled && w.face.classic
                    ? 'inherit'
                    : 'var(--row-detail,${_color(w.detailInk)})',
              },
              children: [text(w.detail!)],
            ),
          ],
        )
      else if (w is SidebarButton && w.note != null)
        _sidebarNote(w)
      else if (w.loading || words != null)
        if (face != null && face.classic)
          _pixelCaption(w.loading ? 'Loading…' : words!, cut: w.truncate)
        // A flex row cannot shorten a bare run of text.
        else if (face != null && w.truncate)
          _el(
            'span',
            css: const {'overflow': 'hidden', 'text-overflow': 'ellipsis'},
            children: [text(w.loading ? 'Loading…' : words!)],
          )
        else if (w is a.PageButton)
          ..._arrowed(words!)
        else if (besideIcon)
          _el(
            'span',
            css: {..._besideMark('min-content'), 'overflow-wrap': 'break-word'},
            children: [text(words)],
          )
        else if (w is a.ChoiceTrigger)
          _triggerLabel(w)
        else
          text(w.loading ? 'Loading…' : words!)
      else if (w.child case final a.ArcaneGlyph glyph?)
        _glyph(glyph, t, fit: glyphSize)
      else if (w.child case final child?)
        render(child),
      if (icon != null && w.iconPosition == a.ButtonIconPosition.trailing) ...[
        if (w is SidebarButton)
          _el(
            'span',
            css: {
              'display': 'inline-flex',
              if (!w.compact) 'margin-inline-start': 'auto',
            },
            children: [_glyph(icon, t, fit: glyphSize)],
          )
        else ...[
          if (w.label != null && face == null) text(' '),
          _glyph(icon, t, fit: glyphSize),
        ],
      ],
      if (w is ToggleFace && w.framed) _toggleEnd(']'),
    ],
  );
}

class _ScrollMemory extends h.StatefulComponent {
  final String id;
  final h.Component child;
  _ScrollMemory(this.id, this.child) : super(key: h.ValueKey(id));
  @override
  h.State<_ScrollMemory> createState() => _ScrollMemoryState();
}

class _ScrollMemoryState extends h.State<_ScrollMemory> {
  a.VoidCallback? cancel;
  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (mounted) cancel = browser.rememberScroll(context, component.id);
    });
  }

  @override
  void dispose() {
    cancel?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) => component.child;
}
