import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_jaspr/src/area_layer.dart'
    if (dart.library.js_interop) 'package:arcane_ui_jaspr/src/area_layer_browser.dart'
    as place;
import 'package:arcane_ui_jaspr/src/caret_editor.dart'
    if (dart.library.js_interop) 'package:arcane_ui_jaspr/src/caret_editor_browser.dart'
    as caret;
import 'package:arcane_ui_jaspr/src/caret_side.dart';
import 'package:arcane_ui_jaspr/src/page_window.dart'
    if (dart.library.js_interop) 'package:arcane_ui_jaspr/src/page_window_browser.dart'
    as page;
import 'package:arcane_ui_jaspr/src/stub.dart'
    if (dart.library.js_interop) 'package:arcane_ui_jaspr/src/browser.dart'
    as browser;
import 'package:jaspr/dom.dart' show Styles;
import 'package:jaspr/jaspr.dart' as h;
import 'package:universal_web/web.dart' as web;

part 'styled_css.dart';
part 'styled_sheet.dart';
part 'styled_box.dart';
part 'styled_dialog.dart';
part 'styled_field.dart';
part 'caret_field.dart';
part 'layer_box.dart';

a.SlotRegistry<h.Component> webSlots() => a.SlotRegistry<h.Component>();
a.PlatformServices webServices() => browser.services();

/// An app of boxes that own their look: [a.StyledPage], [a.StyledBox] and the
/// widgets beside them. The browser app leaves out the themed widgets, which
/// need `ArcaneApp`.
class StyledApp extends h.StatefulComponent {
  final a.Widget child;

  /// Null for none. Pass [webServices] for the clipboard, files and storage.
  final a.PlatformServices? services;
  final a.SlotRegistry<h.Component>? slots;
  const StyledApp({required this.child, this.services, this.slots, super.key});

  @override
  h.State<StyledApp> createState() => _StyledAppState();
}

class _StyledAppState extends HostState<StyledApp> {
  late final a.PlatformServices _services =
      component.services ?? a.PlatformServices();

  @override
  h.Component build(h.BuildContext context) =>
      mount(Host(_services, component.slots, boxes), component.child);
}

/// The history and the box rules of an app.
abstract class HostState<T extends h.StatefulComponent> extends h.State<T> {
  final BoxSheet boxes = BoxSheet();
  late final a.RouteHistory _history = browser.history();

  @override
  void initState() {
    super.initState();
    browser.preserveInputs(context);
    boxes.take(context);
  }

  h.Component mount(
    Host host,
    a.Widget child, [
    h.Component Function(h.Component app)? around,
  ]) {
    final h.Component app = _AppearanceWatch(
      host.render(a.Routes(history: _history, child: child)),
    );
    final h.Component whole = around == null ? app : around(app);
    if (h.kIsWeb) return whole;
    return h.Component.fragment([
      _SentSheet(boxes, lead: true),
      _SentSheet(boxes),
      whole,
    ]);
  }

  @override
  void dispose() {
    boxes.dispose();
    super.dispose();
  }
}

/// Turns widgets into components. An app of themed widgets overrides [draw].
class Host {
  final a.PlatformServices services;
  final a.SlotRegistry<h.Component>? slots;
  final BoxSheet boxes;
  Host(this.services, this.slots, this.boxes);

  // One component per widget object, so an unchanged child keeps what it built.
  final Expando<h.Component> _made = Expando<h.Component>();

  h.Component render(a.Widget widget) => _made[widget] ??= _make(
    widget,
    widget.key == null ? null : h.ValueKey(widget.key),
  );

  h.Component _make(a.Widget widget, h.Key? key) =>
      _plainWidget(widget, key, this) ?? _Node(this, widget, key: key);

  h.Component draw(a.Widget w, a.BuildContext c, h.BuildContext context) =>
      switch (w) {
        a.StatefulWidget() => _Mounted(this, w),
        a.StatelessWidget() => render(c.guard(() => w.build(c))),
        a.InheritedWidget() => HostScope(w, child: render(w.child)),
        a.PlatformSlot() => slots?.build(w, render) ?? render(w.fallback),
        _ => throw UnsupportedError(
          '${w.runtimeType} needs ArcaneApp from arcane_ui_jaspr.dart',
        ),
      };

  /// The shared context at a place in the page.
  a.BuildContext contextAt(h.BuildContext c) => a.BuildContext(
    (type) => HostScope.nearest(c, type),
    reveal: () => browser.reveal(c),
    isServer: !h.kIsWeb,
    readAppearance: () =>
        c.dependOnInheritedComponentOfExactType<_Appearance>()?.value ??
        a.defaultAppearance,
    services: services,
    confirm: browser.confirm,
    notify: browser.notify,
  );
}

class _Node extends h.StatelessComponent {
  final Host host;
  final a.Widget node;
  const _Node(this.host, this.node, {super.key});

  // Jaspr matches siblings by type, and one adapter type would match them all.
  @override
  Type get runtimeType => node.runtimeType;

  @override
  h.Component build(h.BuildContext context) =>
      _styledWidget(node, host) ??
      host.draw(node, host.contextAt(context), context);
}

class _Mounted extends h.StatefulComponent {
  final Host host;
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
      component.host.contextAt(context),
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

/// Hands the value of an inherited widget to the widgets below it.
class HostScope extends h.InheritedComponent {
  final a.InheritedWidget value;
  const HostScope(this.value, {required super.child});

  /// The nearest value of [type]. What asks for it is built again with each
  /// change of that value, and of no other.
  static a.InheritedWidget? nearest(h.BuildContext c, Type type) {
    final h.InheritedElement? around = c
        .getElementForInheritedComponentOfExactType<HostScope>();
    if (around == null) return null;
    final _ScopeElement? scope = (around as _ScopeElement).scopes[type];
    if (scope == null) return null;
    return (c.dependOnInheritedElement(scope) as HostScope).value;
  }

  @override
  h.InheritedElement createElement() => _ScopeElement(this);

  @override
  bool updateShouldNotify(HostScope oldComponent) =>
      value.updateShouldNotify(oldComponent.value);
}

class _ScopeElement extends h.InheritedElement {
  _ScopeElement(HostScope super.component);

  Map<Type, _ScopeElement>? _scopes;

  /// The nearest scope of each type from here up. Jaspr only finds the nearest
  /// of them all, and an app has many inside each other.
  Map<Type, _ScopeElement> get scopes => _scopes ??= {
    ...?_outer?.scopes,
    (component as HostScope).value.runtimeType: this,
  };

  _ScopeElement? get _outer {
    h.InheritedElement? outer;
    visitAncestorElements((h.Element parent) {
      outer = parent.getElementForInheritedComponentOfExactType<HostScope>();
      return false;
    });
    return outer as _ScopeElement?;
  }

  /// Runs when it has moved, maybe below other scopes.
  @override
  void activate() {
    _scopes = null;
    super.activate();
  }
}

class _AppearanceWatch extends h.StatefulComponent {
  final h.Component child;
  const _AppearanceWatch(this.child);
  @override
  h.State<_AppearanceWatch> createState() => _AppearanceWatchState();
}

class _AppearanceWatchState extends h.State<_AppearanceWatch> {
  a.VoidCallback? stop;
  a.SystemAppearance appearance = a.defaultAppearance;

  @override
  void initState() {
    super.initState();
    context.binding.addPostFrameCallback(() {
      if (!mounted) return;
      stop = browser.watchAppearance((value) {
        if (!mounted || value == appearance) return;
        setState(() => appearance = value);
      });
    });
  }

  @override
  h.Component build(h.BuildContext context) =>
      _Appearance(appearance, child: component.child);

  @override
  void dispose() {
    stop?.call();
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

bool plainClick(web.MouseEvent click) =>
    !click.defaultPrevented &&
    !click.ctrlKey &&
    !click.metaKey &&
    !click.shiftKey &&
    !click.altKey &&
    click.button == 0;
