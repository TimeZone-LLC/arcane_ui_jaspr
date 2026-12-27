part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// The trigger of a popover or a hover card, inside the hint of its button.
class _HintedTrigger extends a.Widget {
  final a.Button button;
  final h.Component Function(Map<String, String> attributes) draw;
  const _HintedTrigger(this.button, this.draw);
}

class _Floating extends h.StatefulComponent {
  final a.FloatingSurface surface;
  final _Host host;
  final a.ArcaneTheme theme;
  final bool disabled;
  const _Floating(this.surface, this.host, this.theme, this.disabled);
  @override
  h.State<_Floating> createState() => _FloatingState();
}

class _FloatingState extends h.State<_Floating> {
  late final fallback = component.host.groupName();
  a.VoidCallback? detach;

  /// The surface was open when the pointer came down on its trigger.
  bool pressedOpen = false;
  a.FloatingSurface get surface => component.surface;
  bool get visible => surface.open && !component.disabled;
  a.ArcaneHoverCard get card => surface.card;

  @override
  void initState() {
    super.initState();
    if (visible) place();
  }

  void place({bool focus = false}) {
    context.binding.addPostFrameCallback(() {
      if (!mounted || !visible || detach != null) return;
      final release = browser.anchorMenu(
        context,
        a.DropdownAlignment.center,
        () => surface.dismiss(),
        floating: card,
        onEscape: card.closeOnEscape
            ? () {
                surface.dismiss();
                if (!surface.hover) browser.focusFloating(context, false);
              }
            : null,
      );
      if (!mounted || !visible) {
        release();
        return;
      }
      detach = release;
      if (focus && card.triggerType == a.FloatingTrigger.click) {
        browser.focusFloating(context, true);
      }
    });
  }

  @override
  void didUpdateComponent(_Floating oldComponent) {
    super.didUpdateComponent(oldComponent);
    final old = oldComponent.surface;
    if (old.open && !visible && !surface.hover) browser.leaveFloating(context);
    if (!visible ||
        old.card.position != card.position ||
        old.card.triggerType != card.triggerType ||
        old.card.trigger.runtimeType != card.trigger.runtimeType ||
        old.card.offset != card.offset ||
        old.card.closeOnEscape != card.closeOnEscape ||
        old.card.closeOnOutsideClick != card.closeOnOutsideClick) {
      detach?.call();
      detach = null;
    }
    if (visible && detach == null) {
      place(focus: !old.open || oldComponent.disabled);
    }
  }

  @override
  void dispose() {
    detach?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    final id = card.id ?? fallback;
    final source = surface.trigger;
    final content = surface.content;
    final passThrough = surface.passThrough && !surface.tooltip;
    bool enabled(web.Event event) =>
        !(event.currentTarget as web.Element).matches('fieldset:disabled *');
    final a.NavigationAction? action = source is a.NavigationAction
        ? source
        : null;
    final a.Button? button = switch (source) {
      a.NavigationAction(:final a.Button button) ||
      a.IconButton(:final a.Button button) ||
      a.DeleteIconButton(:final a.Button button) => button,
      a.Button() => source,
      _HintedTrigger(:final a.Button button) => button,
      _ => null,
    };
    final a.StyledBox? box = source is a.StyledBox && takesFocus(source)
        ? source
        : null;
    final String? name =
        box?.semantics.label ??
        button?.accessibleName ??
        button?.words ??
        (source is a.Text ? source.data : null);
    // Screen readers get the words of a tooltip before it opens, unless they
    // repeat the name of the control.
    final String? hint = surface.tooltip && content is a.Text
        ? content.data
        : null;
    final attrs = {
      if (!surface.hover) ...{
        'aria-expanded': '${surface.expanded && !component.disabled}',
        'aria-haspopup': 'dialog',
        if (visible) 'aria-controls': id,
      } else if (hint == null || hint != name) ...{
        if (hint?.isNotEmpty ?? false) 'aria-description': hint!,
        if (visible) 'aria-describedby': id,
      },
    };
    h.Component face(Map<String, String> more) => _button(
      button!,
      component.theme,
      component.host,
      location: action?.location,
      formContext: component.host.contextAt(context),
      attributes: {...?action?.attributes, ...attrs, ...more},
      disabled: component.disabled,
      row: action != null && button.fullWidth && button.label != null,
    );
    final trigger = source is _HintedTrigger
        ? source.draw(attrs)
        : button != null
        ? switch (surface.triggerHint) {
            final String hint => component.host.render(
              surface.hinted(_HintedTrigger(button, face), hint),
            ),
            null => face(const {}),
          }
        : box != null
        ? triggerBox(box, component.host, attrs)
        : _el(
            'div',
            attrs: {...attrs, if (!component.disabled) 'tabindex': '0'},
            children: [component.host.render(source)],
          );
    final theme = component.theme;
    final p = theme.colors;
    final tip = surface.tooltip;
    final family = p.roles == null ? null : theme.controls.buttonStyle;
    final style = !visible || tip ? null : family;
    final print =
        style == a.ButtonStyleId.neucomic ||
        style == a.ButtonStyleId.neubrutalism;
    // A comic hint speaks, so it has a tail too.
    final balloon = visible && family == a.ButtonStyleId.neucomic;
    final arrow = tip
        ? balloon
        : card.showArrow && (style == a.ButtonStyleId.minimalism || print);
    final plain =
        content is a.Text &&
        content.color == null &&
        content.style?.color == null &&
        !content.muted;
    return _el(
      'div',
      attrs: {
        if (source is _HintedTrigger)
          'data-hinted': ''
        else if (button == null && box == null)
          'data-hint': '',
      },
      css: {
        if (box != null)
          'display': 'grid'
        else if (button?.fullWidth ?? false) ...{
          'width': '100%',
          // A row in a line of text would be as tall as that line.
          'display': 'grid',
        } else if (button != null || _narrow(source))
          'width': 'fit-content',
        'max-width': '100%',
      },
      events: {
        if (surface.hover && !component.disabled) ...{
          // Touch has no hover. A tap opens the surface, except where it
          // already follows a link or runs a navigation action.
          if (action == null)
            'pointerup': (event) {
              if (!enabled(event) ||
                  (event as web.PointerEvent).pointerType != 'touch') {
                return;
              }
              surface.enter(false);
              if (!pressedOpen) surface.enter(true);
            },
          'pointerenter': (event) {
            if (!enabled(event)) return;
            if ((event as web.PointerEvent).pointerType == 'mouse') {
              surface.enter(true);
            }
          },
          'pointerleave': (event) {
            if (!enabled(event)) return;
            if ((event as web.PointerEvent).pointerType == 'mouse') {
              surface.enter(false);
            }
          },
          'focusin': (e) {
            if (!enabled(e)) return;
            final previous = browser.relatedFocus(e as web.FocusEvent);
            final root = e.currentTarget as web.Element;
            if ((previous == null || !root.contains(previous)) &&
                (e.target as web.Element).matches(':focus-visible')) {
              // A popover that closes gives the focus back in its build.
              scheduleMicrotask(() {
                if (mounted) surface.focus(true);
              });
            }
          },
          'focusout': (e) {
            if (!enabled(e)) return;
            final next = browser.relatedFocus(e as web.FocusEvent);
            if (next == null ||
                !(e.currentTarget as web.Element).contains(next)) {
              // A build that takes the trigger away sends this as well.
              scheduleMicrotask(() {
                if (mounted) surface.focus(false);
              });
            }
          },
          'pointerdown': (e) {
            pressedOpen = visible;
            if (enabled(e) && (card.closeOnPress || card.onPress != null)) {
              (surface.press ?? surface.dismiss)();
            }
          },
        },
      },
      children: [
        trigger,
        if (visible)
          _el(
            'div',
            attrs: {
              'id': id,
              'popover': 'manual',
              if (tip) 'data-tip': family?.name ?? 'plain',
              if (style != null) 'data-floating-style': style.name,
              if (balloon) 'data-balloon': arrow ? 'tail' : '',
              if (style != null && plain) 'data-floating-ink': '',
              if (passThrough) 'data-arcane-pass-through': '',
              'role': surface.hover ? 'tooltip' : 'dialog',
              if (!surface.hover) ...{
                'tabindex': '-1',
                'aria-label': name ?? 'Details',
              },
            },
            css: {
              'position': 'fixed',
              // The trigger may only show under the pointer.
              if (!surface.hover) 'visibility': 'visible',
              'inset': 'auto',
              'margin': '0',
              'z-index': '1000',
              'overflow': 'auto',
              'box-sizing': 'border-box',
              'width': 'max-content',
              'max-width':
                  'min(${card.maxWidth ?? (card.isTextTooltip ? 250 : 360)}px, calc(100vw - 16px))',
              'max-height': 'calc(100dvh - 16px)',
              if (tip)
                ..._FamilyLook.of(theme).tooltip
              else if (style != null)
                ..._floatingPanel(theme, style, card.maxWidth)
              else ...{
                'padding': '12px',
                'border': '1px solid ${_color(p.muted)}',
                'border-radius': _px(component.theme.radius),
                'background': _color(p.surface),
                'color': _color(p.ink),
                'box-shadow': '0 6px 22px rgba(0,0,0,.14)',
              },
              if (arrow) 'overflow': 'visible',
              if (tip || passThrough) 'pointer-events': 'none',
              ...browser.popupSize(id),
            },
            children: [
              if (arrow) ...[
                _el(
                  'span',
                  attrs: {'aria-hidden': 'true', 'data-floating-arrow': ''},
                ),
                // Keep long content scrollable without clipping the arrow.
                _el(
                  'div',
                  attrs: {'data-floating-body': ''},
                  css: {
                    'overflow': 'auto',
                    'max-height': 'calc(100dvh - 50px)',
                  },
                  children: [component.host.render(content)],
                ),
              ] else
                component.host.render(content),
              // Bare ArcaneApp trees can render a popup without theme CSS.
              if (passThrough) _passThroughControls(),
            ],
          ),
      ],
    );
  }
}

/// A hint hugs a child that ends with its content. Any other child is laid out
/// as it would be without the hint.
bool _narrow(a.Widget child) => switch (child) {
  a.Text() || a.Wrap() => true,
  a.Flex() =>
    child.effectiveDirection.axis == a.Axis.horizontal
        ? child.mainAxisSize == a.MainAxisSize.min
        : child.effectiveCrossAxisAlignment != a.CrossAxisAlignment.stretch,
  a.Container(:final double width?) => width.isFinite,
  a.Container(alignment: null, child: final a.Widget inner?) => _narrow(inner),
  _ => false,
};

h.Component _passThroughControls() => _styleSheet(
  '[data-arcane-pass-through] :is(a[href],button,input,select,textarea,summary,[tabindex]:not([tabindex="-1"])){pointer-events:auto}',
);

// Popovers share the menu paper, palette and shadows. The content insets
// and wrapping widths belong to the floating surfaces.
Map<String, String> _floatingPanel(
  a.ArcaneTheme theme,
  a.ButtonStyleId style,
  double? limit,
) {
  final panel = _menuPaper(theme, style);
  final maximum =
      'min(${limit ?? (style == a.ButtonStyleId.ascii ? 384 : 360)}px, calc(100vw - 16px))';
  final minimum = switch (style) {
    a.ButtonStyleId.win95 => 160,
    a.ButtonStyleId.neucomic || a.ButtonStyleId.neubrutalism => 220,
    a.ButtonStyleId.shadcn => 288,
    a.ButtonStyleId.minimalism => 180,
    a.ButtonStyleId.knowledgeBase => 200,
    a.ButtonStyleId.arcane || a.ButtonStyleId.studio => 180,
    a.ButtonStyleId.ascii || a.ButtonStyleId.neon => 0,
  };
  return {
    ...panel,
    'width': 'max-content',
    'min-width': 'min(${minimum}px, $maximum)',
    'max-width': maximum,
    'font-size': style == a.ButtonStyleId.win95 ? '.875rem' : '1rem',
    'line-height': style == a.ButtonStyleId.win95
        ? '${20 / 14}'
        : panel['line-height'] ?? '1.6',
    if (style == a.ButtonStyleId.neucomic) ...{
      ..._comicLine('var(--comic-line)'),
      'border-image': 'none',
      'border-radius': '18px',
    },
    'padding': switch (style) {
      // A control at the edge has its touch area inside the scroll box.
      a.ButtonStyleId.ascii => '6px 10px',
      a.ButtonStyleId.minimalism || a.ButtonStyleId.shadcn => '1rem',
      a.ButtonStyleId.neon => '12px 14px',
      a.ButtonStyleId.neucomic => '14px 18px',
      a.ButtonStyleId.neubrutalism => '14px 16px',
      a.ButtonStyleId.win95 => '8px 10px',
      a.ButtonStyleId.knowledgeBase => '16px 18px',
      a.ButtonStyleId.arcane => _px(theme.gap),
      a.ButtonStyleId.studio => _px(Skin(theme).denseInset),
    },
  };
}

final _floatingCss = '''
/* A child that asks for the whole width keeps it. */
.arcane-ui [data-hint]:has(>:first-child>:is(span,svg,img,a,button,label):not([style^="width: 100%"],[style*=" width: 100%"])){width:fit-content}
.arcane-ui nav[popover] [data-arcane-control]{justify-content:flex-start!important;text-align:start}
.arcane-ui [data-floating-ink] > span:not([data-floating-arrow]),
.arcane-ui [data-floating-ink] > [data-floating-body] > span,
.arcane-ui [data-tip] :is(span,p,small){color:inherit!important}
.arcane-ui [data-tip]>*{font:inherit!important}
/* Room for press areas that reach past the last control. */
.arcane-ui [data-floating-body]{padding:8px;margin:-8px}
.arcane-ui [data-floating-arrow]{
  position:absolute;width:12px;height:12px;pointer-events:none;
  background:inherit;border:inherit;border-radius:2px;
  clip-path:polygon(0 0,100% 0,0 100%)
}
.arcane-ui [data-floating-style=minimalism]>[data-floating-arrow]{border-radius:0}
.arcane-ui [data-floating-style=neubrutalism] > [data-floating-arrow]{
  border-width:3px 0 0 3px;border-radius:0;clip-path:none
}
.arcane-ui [data-floating-edge=top] > [data-floating-arrow]{top:-6px;left:50%;transform:translateX(-50%) rotate(45deg)}
.arcane-ui [data-floating-edge=bottom] > [data-floating-arrow]{bottom:-6px;left:50%;transform:translateX(-50%) rotate(225deg)}
.arcane-ui [data-floating-edge=left] > [data-floating-arrow]{left:-6px;top:50%;transform:translateY(-50%) rotate(-45deg)}
.arcane-ui [data-floating-edge=right] > [data-floating-arrow]{right:-6px;top:50%;transform:translateY(-50%) rotate(135deg)}
.arcane-ui [data-floating-style=neubrutalism][data-floating-edge=top] > [data-floating-arrow]{top:-8px}
.arcane-ui [data-floating-style=neubrutalism][data-floating-edge=bottom] > [data-floating-arrow]{bottom:-8px}
.arcane-ui [data-floating-style=neubrutalism][data-floating-edge=left] > [data-floating-arrow]{left:-8px}
.arcane-ui [data-floating-style=neubrutalism][data-floating-edge=right] > [data-floating-arrow]{right:-8px}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui [data-floating-style=neubrutalism]{
    transform-origin:center top;
    animation:arcane-print-menu-enter var(--print-menu-enter,0s)
  }
  .arcane-ui [data-floating-style=neubrutalism][data-floating-edge=top]{--print-menu-distance:-6px!important}
  .arcane-ui [data-floating-edge=bottom]{transform-origin:center bottom}
}
''';
