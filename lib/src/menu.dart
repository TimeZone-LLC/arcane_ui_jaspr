part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

class _Menu extends h.StatefulComponent {
  final a.ArcaneDropdownMenu menu;
  final _Host host;
  final a.ArcaneTheme theme;
  final _SelectField? field;
  final Map<String, String> keyNames;
  const _Menu(
    this.menu,
    this.host,
    this.theme, {
    this.field,
    this.keyNames = const {},
  });

  @override
  h.State<_Menu> createState() => _MenuState();
}

class _MenuState extends h.State<_Menu> {
  late final fallback = component.host.groupName();
  final path = <String>[];
  int? active;
  ({double x, double y})? origin;
  late bool open =
      (component.menu.isOpen ?? component.menu.initiallyOpen) &&
      component.menu.enabled;
  a.VoidCallback? detach;

  /// Gives the focus back after a menu that hangs away from its trigger.
  a.VoidCallback? refocus;
  Timer? hold;
  bool held = false;
  bool invalidSelection = false;

  /// A mouse gets each submenu beside its row, with its parents in view.
  bool cascade = false;

  /// The level that holds the focus while [cascade] shows several.
  int reached = 0;
  Timer? intent;
  ({int id, double x, double y})? touch;

  void cancelHold() {
    hold?.cancel();
    hold = null;
    touch = null;
  }

  // Some touch browsers never dispatch contextmenu for a button. Leave
  // taps and scrolling alone, and suppress the tap produced by a held touch.
  void startHold(web.PointerEvent event) {
    cancelHold();
    held = false;
    if (!event.isPrimary || event.pointerType != 'touch' || event.button != 0) {
      return;
    }
    final target = event.currentTarget as web.HTMLElement;
    final position = browser.menuOrigin(event);
    touch = (
      id: event.pointerId,
      x: browser.resizeCoordinate(event, true),
      y: browser.resizeCoordinate(event, false),
    );
    hold = Timer(const Duration(milliseconds: 500), () {
      cancelHold();
      if (!mounted ||
          open ||
          !component.menu.enabled ||
          target.matches(':disabled,fieldset:disabled *')) {
        return;
      }
      held = true;
      show(position: position);
    });
  }

  String get id => component.menu.id ?? fallback;
  // Resolve the current level against the latest model so persistent menus
  // never dispatch an old callback after an application state change.
  List<a.MenuItemSubmenu> get parents {
    final result = <a.MenuItemSubmenu>[];
    var level = component.menu.items;
    for (final key in path) {
      final next = level
          .whereType<a.MenuItemSubmenu>()
          .where((entry) => (entry.id ?? entry.label) == key && entry.enabled)
          .firstOrNull;
      if (next == null) break;
      result.add(next);
      level = next.children;
    }
    return result;
  }

  List<a.ArcaneMenuItem> level(int depth) => depth == 0
      ? component.menu.items
      : parents.elementAtOrNull(depth - 1)?.children ?? component.menu.items;

  List<a.ArcaneMenuItem> get items => level(cascade ? reached : path.length);

  @override
  void initState() {
    super.initState();
    if (!open) return;
    cascade = browser.cascadesMenus();
    hang();
    sync();
  }

  void hang() =>
      refocus = component.menu.at == null ? null : browser.heldFocus();

  @override
  void didUpdateComponent(_Menu oldComponent) {
    super.didUpdateComponent(oldComponent);
    final menu = component.menu;
    if (component.field?.required != true ||
        component.field?.model.selection != null) {
      invalidSelection = false;
    }
    if (!menu.enabled || menu is! a.ArcaneContextMenu) cancelHold();
    final requested = menu.isOpen ?? (oldComponent.menu.isOpen == null && open);
    final visible = menu.enabled && requested;
    if (open != visible) {
      detach?.call();
      detach = null;
      open = visible;
      fold(0);
      active = null;
      origin = null;
      cascade = browser.cascadesMenus();
      hang();
      if (open) sync();
      return;
    }
    if (!open) return;
    final depth = parents.length;
    final changedLevel = cascade ? reached > depth : depth != path.length;
    fold(depth);
    final index = active;
    final level = items;
    final lostChoice =
        index != null &&
        index >= 0 &&
        (index >= level.length || !level[index].reachable);
    final realign = component.menu.alignment != oldComponent.menu.alignment;
    if (realign) {
      detach?.call();
      detach = null;
    }
    if (changedLevel || lostChoice || realign) {
      sync(index: changedLevel || lostChoice ? null : index);
    }
  }

  @override
  void dispose() {
    cancelHold();
    intent?.cancel();
    detach?.call();
    super.dispose();
  }

  void sync({int? index, bool last = false}) {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !open) return;
      if (detach == null) {
        if (component.menu.at case final a.PointerSpot at?) {
          origin = browser.spotIn(context, at);
        }
        final cleanup = browser.anchorMenu(
          context,
          component.menu.alignment,
          () => close(restore: false),
          origin: origin,
          onEscape: back,
        );
        // Placement can synchronously dismiss an offscreen or disabled trigger.
        if (!open) {
          cleanup();
          return;
        }
        detach = cleanup;
      }
      final entries = items;
      final selected = entries.indexWhere(
        (item) => item is a.MenuItemRadio && item.selected && item.reachable,
      );
      final target =
          index ??
          (last
              ? entries.lastIndexWhere((item) => item.reachable)
              : selected >= 0
              ? selected
              : entries.indexWhere((item) => item.reachable));
      browser.focusMenu(context, target, level: reached, fromTop: !cascade);
    });
  }

  /// Drops the levels below [depth].
  void fold(int depth) {
    intent?.cancel();
    path.length = depth;
    reached = math.min(reached, depth);
  }

  /// Opens the submenu under the pointer, or closes one it has left. The
  /// pause lets the pointer cross other rows on its way into the submenu.
  void point(a.ArcaneMenuItem item, int index, int depth) {
    intent?.cancel();
    final bool leads = item is a.MenuItemSubmenu && item.enabled;
    if (leads ? leadsOn(item, depth) : path.length <= depth) return;
    intent = Timer(const Duration(milliseconds: 150), () {
      if (!mounted || !open || path.length < depth) return;
      if (leads) return select(item, depth, focus: false);
      final bool lost = reached > depth;
      setState(() => fold(depth));
      if (lost) sync(index: index);
    });
  }

  bool leadsOn(a.MenuItemSubmenu item, int depth) =>
      path.elementAtOrNull(depth) == (item.id ?? item.label);

  void show({bool last = false, ({double x, double y})? position}) {
    if (!component.menu.enabled) return;
    final wasOpen = open;
    detach?.call();
    detach = null;
    origin = position;
    refocus = null;
    setState(() {
      open = true;
      cascade = browser.cascadesMenus();
      fold(0);
    });
    sync(last: last);
    if (!wasOpen) component.menu.onOpenChange?.call(true);
  }

  void close({bool restore = true}) {
    if (!open || !mounted) return;
    detach?.call();
    detach = null;
    if (restore) {
      if (refocus case final a.VoidCallback refocus?) {
        refocus();
      } else {
        browser.focusMenu(context, null);
      }
    }
    setState(() {
      open = false;
      fold(0);
    });
    component.menu.onOpenChange?.call(false);
  }

  void back() {
    final int depth = cascade ? reached : path.length;
    if (depth == 0) {
      close();
      return;
    }
    final key = path[depth - 1];
    setState(() => fold(depth - 1));
    sync(
      index: items.indexWhere(
        (item) => item is a.MenuItemSubmenu && (item.id ?? item.label) == key,
      ),
    );
  }

  /// Goes to the next trigger of the menu bar, and on to its menu if this one
  /// was open.
  void turn(int step) {
    final bool wasOpen = open;
    close(restore: false);
    browser.turnMenubar(context, step, open: wasOpen);
  }

  void select(a.ArcaneMenuItem item, int depth, {bool focus = true}) {
    if (!open || !item.enabled) return;
    if (item is a.MenuItemSubmenu) {
      setState(() {
        final int before = reached;
        fold(depth);
        path.add(item.id ?? item.label);
        reached = cascade && focus ? path.length : math.min(before, depth);
      });
      if (focus) sync();
    } else {
      if (!component.menu.keepOpenOnAction) close();
      item.activate();
    }
  }

  void keydown(web.KeyboardEvent event, int from, int depth) {
    if (event.ctrlKey || event.altKey || event.metaKey) return;
    final entries = level(depth);
    final rtl = (event.currentTarget as web.HTMLElement).matches(':dir(rtl)');
    final forward = rtl ? 'ArrowLeft' : 'ArrowRight';
    final reverse = rtl ? 'ArrowRight' : 'ArrowLeft';
    final key = event.key;
    if (key == 'Tab') {
      close();
      return;
    }
    if (key == 'Escape' || key == reverse) {
      if (key == reverse && depth == 0) {
        if (component.menu.inMenubar) {
          event.preventDefault();
          turn(-1);
        }
        return;
      }
      event.preventDefault();
      event.stopPropagation();
      back();
      return;
    }
    if (key == forward && from >= 0 && entries[from] is a.MenuItemSubmenu) {
      event.preventDefault();
      select(entries[from], depth);
      return;
    }
    if (key == forward && component.menu.inMenubar) {
      event.preventDefault();
      turn(1);
      return;
    }
    final indices = [
      if (!cascade && depth > 0) -1,
      for (final (i, item) in entries.indexed)
        if (item.reachable) i,
    ];
    if (indices.isEmpty) return;
    final at = indices.indexOf(from);
    int? next = switch (key) {
      'Home' => indices.first,
      'End' => indices.last,
      'ArrowDown' => indices[(at + 1) % indices.length],
      'ArrowUp' => indices[(at - 1) % indices.length],
      _ => null,
    };
    if (next == null && key.length == 1 && key != ' ') {
      for (var i = 1; i <= indices.length; i++) {
        final index = indices[(at + i) % indices.length];
        if (index >= 0 &&
            entries[index].label.toLowerCase().startsWith(key.toLowerCase())) {
          next = index;
          break;
        }
      }
    }
    if (next == null) return;
    event.preventDefault();
    if (path.length > depth) setState(() => fold(depth));
    browser.focusMenu(context, next, level: cascade ? depth : 0);
  }

  h.Component choice(
    _MenuSkin? skin,
    int index,
    a.ArcaneMenuItem item,
    int depth,
  ) {
    const text = h.Component.text;
    final bool shadcn =
        component.theme.controls.buttonStyle == a.ButtonStyleId.shadcn;
    if (item is a.MenuItemSeparator) {
      return _el(
        'div',
        attrs: {'role': 'separator'},
        css:
            skin?.separator ??
            const {
              'height': '1px',
              'background': 'var(--muted)',
              'margin': '5px 8px',
            },
      );
    }
    if (item is a.MenuItemLabel) {
      return _el(
        'div',
        attrs: {'role': 'presentation'},
        css: {
          'padding': '6px 10px',
          'font-weight': '700',
          'font-size': '.875em',
          ...?skin?.heading,
        },
        children: [text(item.label)],
      );
    }
    final colors = component.theme.colors;
    final destructive = item is a.MenuItemAction && item.destructive;
    final checked = switch (item) {
      a.MenuItemCheckbox() => item.checked,
      a.MenuItemRadio() => item.selected,
      _ => null,
    };
    final String? shortcut = keysOnDevice(
      item.shortcut,
      apple: browser.isApple,
      hovers: browser.hovers,
      names: component.keyNames,
    );
    final String? description = item.description;
    final backButton = index < 0;
    final uri = item is a.MenuItemAction ? item.destination : null;
    final navigate = item is a.MenuItemAction ? item.onNavigate : null;
    return _el(
      uri == null ? 'button' : 'a',
      key: h.ValueKey((depth, index)),
      attrs: {
        if (uri == null) 'type': 'button' else 'href': uri.toString(),
        if (component.field != null && item is a.MenuItemRadio) ...{
          'role': 'option',
          'value': item.value,
          'aria-selected': '${item.selected}',
        } else ...{
          if (checked != null) 'aria-checked': '$checked',
          'role': switch (item) {
            a.MenuItemCheckbox() => 'menuitemcheckbox',
            a.MenuItemRadio() => 'menuitemradio',
            _ => 'menuitem',
          },
        },
        'aria-label': item.label,
        'tabindex':
            item.reachable && active == index && (!cascade || reached == depth)
            ? '0'
            : '-1',
        'data-menu-index': '$index',
        if (destructive) 'data-menu-destructive': '',
        if (!item.enabled)
          if (item.reachable) 'aria-disabled': 'true' else 'disabled': '',
        if (item is a.MenuItemSubmenu) ...{
          'aria-haspopup': 'menu',
          if (cascade) 'aria-expanded': '${leadsOn(item, depth)}',
        },
        if (description != null) 'aria-describedby': '$id-hint-$index',
      },
      css: {
        'display': 'flex',
        'align-items': 'center',
        'gap': '8px',
        'text-align': 'start',
        if (uri != null) ...{
          'min-height': 'var(--target)',
          'border-radius': 'var(--radius)',
          'text-decoration': 'none',
          'font-weight': '600',
        },
        'width': '100%',
        if (skin?.row(item, checked, destructive) case final row?) ...{
          'position': 'relative',
          ...row,
          'min-height': 'max(${_length(row['min-height'])},var(--touch,0px))',
        } else ...{
          'padding': '8px 10px',
          'border-color': 'transparent',
          'color': destructive
              ? _color(colors.textInk(colors.fill(a.ButtonVariant.destructive)))
              : 'var(--ink)',
        },
      },
      events: {
        'focus': (event) {
          // Preserve the pointer target between focus and click. Rebuilding
          // the panel here would reset the browser's measured position.
          final target = event.currentTarget as web.HTMLElement;
          final previous = target.parentElement?.querySelector(
            '[tabindex="0"]',
          ) as web.HTMLElement?;
          if (previous != target) previous?.tabIndex = -1;
          target.tabIndex = 0;
          active = index;
          if (cascade) reached = depth;
        },
        if (item.enabled)
          'pointermove': (event) {
            final target = event.currentTarget as web.HTMLElement;
            if ((event as web.PointerEvent).pointerType == 'mouse' &&
                !target.matches(':focus')) {
              target.focus(web.FocusOptions(preventScroll: true));
            }
          },
        if (cascade)
          'pointerenter': (event) {
            if ((event as web.PointerEvent).pointerType != 'touch') {
              point(item, index, depth);
            }
          },
        'keydown': (event) {
          final key = event as web.KeyboardEvent;
          if (uri != null &&
              key.key == ' ' &&
              !key.ctrlKey &&
              !key.altKey &&
              !key.metaKey) {
            key.preventDefault();
            if (!key.repeat) (key.currentTarget as web.HTMLElement).click();
            return;
          }
          keydown(key, index, depth);
        },
        if (uri != null)
          'click': (event) {
            if (!uri.hasScheme && navigate != null) {
              _localNavigation(uri, (target) {
                if (!component.menu.keepOpenOnAction) close();
                navigate(target);
              })(event);
            } else if (!component.menu.keepOpenOnAction) {
              close();
            }
          }
        else if (item.enabled)
          'click': (event) => backButton
              ? back()
              : select(
                  item,
                  depth,
                  // A key press arrives as a click without a count.
                  focus: !cascade || (event as web.MouseEvent).detail == 0,
                ),
      },
      children: [
        if (skin != null && checked != null)
          ...skin.indicators(checked, item is a.MenuItemRadio)
        else if (backButton || checked != null)
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            children: [
              if (backButton)
                chevron(back: true)
              else
                text(
                  item is a.MenuItemRadio
                      ? (checked! ? '◉' : '○')
                      : (checked! ? '☑' : '☐'),
                ),
            ],
          ),
        if (item.icon case final a.ArcaneGlyph icon?)
          shadcn ||
                  _isStudio(component.theme) ||
                  component.theme.surfaceStyle == a.SurfaceStyle.classic
              ? _glyph(icon, component.theme, fit: 16)
              : component.host.render(icon),
        _el(
          'span',
          css: {'flex': '1', 'min-width': '0', 'overflow-wrap': 'anywhere'},
          children: [
            text(item.label),
            if (description != null)
              _el(
                'small',
                attrs: {'id': '$id-hint-$index'},
                css: {
                  'display': 'block',
                  'font-weight': '400',
                  // The whole row is pale already.
                  'color': item.enabled ? 'var(--muted)' : 'inherit',
                },
                children: [text(description)],
              ),
          ],
        ),
        if (shortcut != null)
          _el(
            'kbd',
            css: {
              'font-family': 'var(--font-control)',
              'font-size': '.8em',
              'max-width': '60%',
              'overflow-wrap': 'anywhere',
              ...?skin?.shortcut,
            },
            children: [text(shortcut)],
          ),
        if (item is a.MenuItemSubmenu) chevron(),
      ],
    );
  }

  h.Component chevron({bool back = false}) =>
      switch (component.theme.controls.buttonStyle) {
        a.ButtonStyleId.ascii => h.Component.text(back ? '‹' : '›'),
        a.ButtonStyleId.win95 => _el(
          'span',
          attrs: {'aria-hidden': 'true', 'data-win95-more': back ? 'back' : ''},
        ),
        _ => _glyph(
          back
              ? a.ArcaneIcon.chevronLeft(size: a.IconSize.sm)
              : a.ArcaneIcon.chevronRight(size: a.IconSize.sm),
          component.theme,
        ),
      };

  @override
  h.Component build(h.BuildContext context) {
    final menu = component.menu;
    final button = menu.triggerButton(() => open ? close() : show());
    final contextual = menu is a.ArcaneContextMenu;
    final style = component.theme.controls.buttonStyle;
    final themed = component.theme.colors.roles != null;
    final field = component.field;
    final printField = field?.printStyle == true;
    final ascii = themed && style == a.ButtonStyleId.ascii;
    final skin = !open
        ? null
        : printField
        ? field!.printSkin(component.theme)
        : _MenuSkin.forTheme(component.theme, menu, select: field != null);
    final custom = menu.triggerLabel != null && !contextual;
    final fitTrigger = custom && menu.width == null;
    final anchored =
        themed &&
        !custom &&
        menu.width == null &&
        !contextual &&
        !menu.inMenubar &&
        menu.at == null &&
        !ascii &&
        style != a.ButtonStyleId.minimalism &&
        style != a.ButtonStyleId.shadcn;
    final String name =
        menu.menuLabel ??
        menu.triggerLabel ??
        button.accessibleName ??
        button.words ??
        'menu';
    final triggerId = field?.control.id ?? button.id ?? '$id-trigger';
    final destination = button.destination;
    final attributes = {
      'id': triggerId,
      if (menu.enabled) 'aria-haspopup': 'menu',
      if (menu.enabled) 'aria-expanded': '$open',
      if (open) 'aria-controls': id,
    };
    final events = <String, h.EventCallback>{
      'keydown': (event) {
        final key = event as web.KeyboardEvent;
        if (contextual) {
          if (menu.enabled &&
              (key.key == 'ContextMenu' ||
                  (key.shiftKey && key.key == 'F10'))) {
            key.preventDefault();
            show();
          }
        } else if (key.key == 'ArrowDown' ||
            key.key == 'ArrowUp' ||
            field != null && key.key == 'F4') {
          key.preventDefault();
          show(last: field == null && key.key == 'ArrowUp');
        } else if (menu.inMenubar &&
            (key.key == 'ArrowRight' || key.key == 'ArrowLeft')) {
          key.preventDefault();
          final bool rtl = (key.currentTarget as web.HTMLElement).matches(
            ':dir(rtl)',
          );
          turn((key.key == 'ArrowRight') == rtl ? -1 : 1);
        }
      },
      if (contextual && menu.enabled) ...{
        'pointerdown': (event) => startHold(event as web.PointerEvent),
        'pointermove': (event) {
          final down = touch;
          final move = event as web.PointerEvent;
          if (down != null &&
              down.id == move.pointerId &&
              ((browser.resizeCoordinate(move, true) - down.x).abs() > 10 ||
                  (browser.resizeCoordinate(move, false) - down.y).abs() >
                      10)) {
            cancelHold();
          }
        },
        for (final name in [
          'pointerup',
          'pointercancel',
          'pointerleave',
          'lostpointercapture',
        ])
          name: (_) => cancelHold(),
        'touchend': (event) {
          if (held) event.preventDefault();
          held = false;
        },
        'contextmenu': (event) {
          final mouse = event as web.MouseEvent;
          if ((mouse.currentTarget as web.HTMLElement).matches(
            ':disabled,fieldset:disabled *',
          )) {
            return;
          }
          mouse.preventDefault();
          if (touch != null) held = true;
          cancelHold();
          if (!open || !held) show(position: browser.menuOrigin(mouse));
        },
      },
    };
    final wide = switch (menu.trigger) {
      a.Card(:final fillWidth) => contextual && fillWidth,
      _ => false,
    };
    h.Component panel(int depth) {
      final parent = depth == 0 ? null : parents.elementAtOrNull(depth - 1);
      final bool flyout = cascade && depth > 0;
      final String panelId = flyout ? '$id-$depth' : id;
      return _el(
        'div',
        key: h.ValueKey(flyout ? path[depth - 1] : ''),
        attrs: {
          'id': panelId,
          'popover': 'manual',
          'tabindex': '-1',
          'role': field != null ? 'listbox' : 'menu',
          'data-menu-level': '${cascade ? depth : 0}',
          if (flyout) 'data-menu-flyout': '',
          if (field != null) 'data-select-popup': '',
          if (printField) 'data-print-picker': style.name,
          if (skin != null) 'data-menu-style': style.name,
          if (skin?.hover != null) 'data-menu-hover': '',
          if (anchored && !flyout) 'data-menu-anchor-width': '',
          if (fitTrigger) 'data-menu-fit-trigger': '',
          if (skin != null && menu.inMenubar && !flyout)
            'data-menubar-panel': '',
          if (skin != null && contextual && !flyout) 'data-context-panel': '',
          if (skin != null &&
              (flyout ||
                  !menu.inMenubar &&
                      !contextual &&
                      !anchored &&
                      menu.width == null))
            'data-menu-intrinsic': '',
          if (parent?.label ?? menu.menuLabel case final label?)
            'aria-label': label
          else
            'aria-labelledby': triggerId,
        },
        css: {
          'position': 'fixed',
          // The trigger may only show under the pointer.
          'visibility': 'visible',
          'right': 'auto',
          'bottom': 'auto',
          'z-index': '1000',
          'margin': '0',
          'overflow-y': 'auto',
          if (skin != null) ...{
            ...skin.panel,
            '--menu-hover': ?skin.hover,
            '--menu-hover-ink': ?skin.hoverInk,
            if (component.theme.colors.roles case final roles?)
              '--menu-danger': _color(roles.destructive),
          } else ...{
            'width': '260px',
            'max-width': 'calc(100vw - 16px)',
            'padding': '6px',
            'border': '1px solid var(--muted)',
            'box-shadow': '0 6px 22px rgba(0,0,0,.14)',
            'border-radius': 'var(--radius)',
            'background': 'var(--surface)',
            'color': 'var(--ink)',
          },
          if (fitTrigger) ...{
            'width': 'max-content',
            'min-width': printField
                ? 'min(max(192px, var(--menu-trigger-width, 0px)), 100vw - 16px)'
                : 'min(var(--menu-trigger-width, 0px), 100vw - 16px)',
            'max-width': 'calc(100vw - 16px)',
            'overscroll-behavior': 'contain',
          },
          // Labels that grow when a font arrives widen the menu.
          if (anchored && !flyout) ...{
            'width': 'max-content',
            'min-width':
                'min(max(${skin?.panel['min-width'] ?? '160px'}, var(--menu-span, 0px)), '
                '${skin?.panel['max-width'] ?? 'calc(100vw - 16px)'})',
          },
          if (menu.width case final width? when !flyout) ...{
            'width': _px(width),
            'min-width': '0',
          },
          ...browser.popupSize(
            panelId,
            fitted: !flyout && !fitTrigger && field != null,
          ),
        },
        children: [
          if (parent != null && !cascade)
            choice(
              skin,
              -1,
              a.MenuItemAction(
                label:
                    parent.backLabel ??
                    'Back to ${depth > 1 ? parents[depth - 2].label : name}',
                onSelect: back,
              ),
              depth,
            ),
          for (final (index, item) in level(depth).indexed)
            choice(skin, index, item, depth),
          if (parent == null && menu.footer != null)
            _el(
              'div',
              attrs: {'role': 'presentation'},
              css: {'padding': '12px'},
              children: [component.host.render(menu.footer!)],
            ),
          if (cascade && path.length > depth) panel(depth + 1),
        ],
      );
    }

    final a.Widget? trigger = menu.trigger;
    if (trigger == null) {
      return _el(
        'div',
        // In the window at any scroll offset, or the menu would close at once.
        css: const {'position': 'fixed', 'top': '50%', 'left': '0'},
        children: [
          _el('span', attrs: const {'aria-hidden': 'true'}),
          if (open) panel(cascade ? 0 : path.length),
        ],
      );
    }
    return _el(
      'div',
      css: {
        'width': button.fullWidth || wide
            ? '100%'
            : anchored
            ? 'auto'
            : contextual && trigger is! a.Button
            ? 'auto'
            : 'fit-content',
        'max-width': '100%',
      },
      children: [
        if (field != null) ...[
          field.trigger(
            component.theme,
            attributes,
            {
              ...events,
              if (menu.enabled) 'click': (_) => open ? close() : show(),
            },
            menu.enabled,
            open,
            invalidSelection,
          ),
          if (field.required || field.model.name != null)
            field.formValue(() => setState(() => invalidSelection = true)),
        ] else if (custom)
          _el(
            'button',
            attrs: {
              ...attributes,
              'type': 'button',
              'aria-label': menu.triggerLabel!,
              'aria-description': ?menu.triggerDescription,
              if (!menu.enabled) 'disabled': '',
            },
            css: {
              'display': 'block',
              if (menu.fullWidth) 'width': '100%',
              'min-height': '0',
              'padding': '0',
              'border': 'none',
              // A custom face paints its own corners and shadows.
              'box-shadow': 'none',
              'border-radius': '0',
              'background': 'transparent',
              'color': 'inherit',
              'font': 'inherit',
              'text-align': 'start',
              'translate': 'none',
            },
            events: {
              ...events,
              if (menu.enabled) 'click': (_) => open ? close() : show(),
            },
            children: [component.host.render(trigger)],
          )
        else if (contextual && trigger is! a.Button)
          _el(
            'div',
            attrs: {...attributes, if (menu.enabled) 'tabindex': '0'},
            events: events,
            children: [component.host.render(trigger)],
          )
        else
          _button(
            button,
            component.theme,
            component.host,
            formContext: component.host.contextAt(context),
            location: destination,
            attributes: {
              ...attributes,
              'title': ?menu.triggerHint,
              if (menu.inMenubar)
                'data-menubar-trigger':
                    _menuFamily(component.theme)?.name ?? '',
            },
            events: events,
          ),
        if (open) panel(cascade ? 0 : path.length),
      ],
    );
  }
}

const _menubarCss = '''
.arcane-ui [data-minimal-indicator]{
  display:grid;place-items:center;position:absolute;inset-inline-start:.75rem;width:.875rem;height:.875rem
}
.arcane-ui [role=menuitemcheckbox]>[data-minimal-indicator]::after{
  content:"";box-sizing:border-box;width:36%;height:64%;
  border-right:2px solid currentColor;border-bottom:2px solid currentColor;
  transform:translateY(-12%) rotate(45deg)
}
.arcane-ui :is([role=menuitemradio],[role=option])>[data-minimal-indicator]::after{
  content:"";box-sizing:border-box;width:.375rem;height:.375rem;
  border:1px solid currentColor;background:currentColor;border-radius:50%
}
.arcane-ui button[data-nav-trigger]:not([data-nav-trigger=""],[data-nav-trigger=shadcn],[data-nav-trigger=studio]) > span[aria-hidden]{
  position:relative;top:-1px
}
.arcane-ui button[data-nav-trigger][data-nav-trigger=neucomic] > span[aria-hidden]{top:-2px}
.arcane-ui button[data-nav-trigger=ascii] > span[aria-hidden]{display:none!important}
.arcane-ui button[data-nav-trigger=ascii]::after{
  content:"⌄" / "";display:inline-grid;place-items:center;position:relative;top:1px;
  width:12px;font:12px/1 var(--font-art)
}
.arcane-ui button[data-menubar-trigger=win95]::first-letter{text-decoration:underline}
.arcane-ui button:is([data-menubar-trigger],[data-nav-trigger]):enabled:is(:hover,[aria-expanded=true]){
  background:var(--trigger-fill)!important;color:var(--trigger-ink)!important;
  text-decoration:var(--trigger-line);text-underline-offset:.3em
}
.arcane-ui button[data-nav-trigger=neubrutalism]:enabled:is(:hover,[aria-expanded=true]){
  border-color:var(--trigger-edge)!important
}
''';

/// A bare zero cannot be compared with a length.
String _length(String? value) => value == null || value == '0' ? '0px' : value;

Map<String, String> _menuTriggerStyle(MenuFace f) => {
  // Only a block container has a first letter to underline.
  'display': f.classic && !f.nav ? 'block' : 'flex',
  'align-content': 'center',
  'align-items': 'center',
  'justify-content': 'center',
  'font-family': _family(f.font),
  'font-weight': '${f.weight}',
  'font-size': _rem(f.size),
  'line-height': '${f.line / f.size}',
  'letter-spacing': _px(f.tracking),
  'text-transform': 'none',
  'background': 'transparent',
  'color': f.nav ? _color(f.navInk) : 'var(--ink)',
  'border': '${_px(f.edge)} solid transparent',
  'border-radius': _px(f.radius),
  'padding': f.classic && !f.nav
      ? '3px ${_px(f.padding)}'
      : '0 ${_px(f.padding)}',
  'gap': '4px',
  'min-height': 'max(${_px(f.height)},var(--touch,0px))',
  'min-width': 'var(--touch,0px)',
  ..._triggerActive(f),
  '--control-rest': 'none',
  if (f.minimal || f.shadcn) '--control-hover': 'none',
  if (f.shadcn) '--control-pressed': _shadcnWash(5),
  '--control-lift': 'none',
  '--control-push': 'none',
};

/// A hovered or open trigger, in the colors of the menu it leads to.
Map<String, String> _triggerActive(MenuFace f) {
  final a.ArcaneTheme theme = f.theme;
  final a.ThemePalette? p = theme.colors.roles;
  // High contrast has inks and a background, without the roles of a preset.
  if (p == null) {
    return {
      '--trigger-fill': _color(theme.colors.ink),
      '--trigger-ink': _color(theme.colors.background),
      '--trigger-edge': _color(theme.colors.ink),
      '--trigger-line': 'none',
    };
  }
  final _Paint paint = switch (theme.controls.buttonStyle) {
    a.ButtonStyleId.arcane => (
      fill: _color(p.accent),
      ink: _color(p.inkOn(p.accent)),
    ),
    a.ButtonStyleId.win95 => (
      fill: _color(p.primary),
      ink: _color(p.primaryForeground),
    ),
    a.ButtonStyleId.ascii => (
      fill: 'transparent',
      ink: _color(p.secondaryForeground),
    ),
    a.ButtonStyleId.neon => (fill: _neonWash(p), ink: _color(p.glow)),
    a.ButtonStyleId.neubrutalism => (
      fill: _color(p.primary),
      ink: _color(p.primaryForeground),
    ),
    a.ButtonStyleId.neucomic => (
      fill: 'var(--comic-caption)',
      ink: 'var(--comic-caption-ink)',
    ),
    a.ButtonStyleId.minimalism => (
      fill: _color(p.foreground),
      ink: _color(p.background),
    ),
    a.ButtonStyleId.shadcn ||
    a.ButtonStyleId.knowledgeBase ||
    a.ButtonStyleId.studio => (
      fill: _color(p.accent),
      ink: _color(p.accentForeground),
    ),
  };
  return {
    '--trigger-fill': paint.fill,
    '--trigger-ink': paint.ink,
    if (f.nav && f.brutal) '--trigger-edge': _color(f.keyInk(p.primary)),
    '--trigger-line': f.ascii ? 'underline' : 'none',
  };
}
