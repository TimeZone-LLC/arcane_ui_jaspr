part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// The shared Panel controls the lifetime, focus trap, dismissal and insets.
/// Keep its title, content, actions and frame separate on the web so each
/// family can position them without changing the app's action callbacks.
class _DialogFace {
  final a.ArcaneDialog dialog;
  final a.ArcaneTheme theme;
  final _Host host;
  const _DialogFace(this.dialog, this.theme, this.host);

  a.ButtonStyleId get style => theme.controls.buttonStyle;
  bool get center => dialog.placement == a.PanelPlacement.center;
  bool get ascii => style == a.ButtonStyleId.ascii;
  bool get classic => style == a.ButtonStyleId.win95;
  bool get neon => style == a.ButtonStyleId.neon;
  bool get minimal => style == a.ButtonStyleId.minimalism;
  bool get shadcn => style == a.ButtonStyleId.shadcn;
  bool get modern => minimal || shadcn;
  bool get comic => style == a.ButtonStyleId.neucomic;
  bool get brutal => style == a.ButtonStyleId.neubrutalism;
  bool get print => comic || brutal;
  bool get book => style == a.ButtonStyleId.knowledgeBase;
  bool get arcane => style == a.ButtonStyleId.arcane;
  bool get studio => style == a.ButtonStyleId.studio;

  /// A Neon panel along the top or bottom of a wide page keeps the width of
  /// its controls.
  bool get dock =>
      neon &&
      !center &&
      !dialog.placement.side &&
      dialog.maxWidth.isInfinite &&
      (dialog is! a.ArcaneDrawer || (dialog as a.ArcaneDrawer).width == null);

  /// Rounds the corners that face the page. The others sit on its edge.
  Map<String, String> _corners(String r) => switch (dialog.placement) {
    a.PanelPlacement.center => {'border-radius': r},
    a.PanelPlacement.top => {'border-radius': '0 0 $r $r'},
    a.PanelPlacement.bottom => {'border-radius': '$r $r 0 0'},
    a.PanelPlacement.left => {'border-radius': '0 $r $r 0'},
    a.PanelPlacement.right => {'border-radius': '$r 0 0 $r'},
    a.PanelPlacement.start => {
      'border-radius': '0',
      'border-start-end-radius': r,
      'border-end-end-radius': r,
    },
    a.PanelPlacement.end => {
      'border-radius': '0',
      'border-start-start-radius': r,
      'border-end-start-radius': r,
    },
  };

  Map<String, String> get attributes => {
    'data-panel-style': style.name,
    'data-panel-kind': center
        ? 'dialog'
        : dialog is a.ArcaneDrawer
        ? 'drawer'
        : 'sheet',
    if (dialog.alert) 'data-panel-prompt': '',
    if (modern) 'data-panel-modern': '',
    if (print) 'data-panel-print': '',
  };

  Map<String, String> get panelStyle {
    final a.ThemePalette p = theme.colors.roles!;
    final bool dark = p.isDark;
    final String line = comic ? 'var(--comic-line)' : _color(p.border);
    final double limit = dialog.alert && dialog.maxWidth == 500
        ? (modern ? 512.0 : 420.0)
        : dialog.maxWidth;
    final int gutter = print
        ? 48
        : classic
        ? 12
        : 32;
    return {
      'font-family': 'inherit',
      'font-size': studio ? _rem(theme.bodySize) : '1rem',
      'font-weight': '400',
      'line-height': switch (style) {
        a.ButtonStyleId.neucomic => '1.5',
        a.ButtonStyleId.neubrutalism => '1.7',
        a.ButtonStyleId.arcane => '1.55',
        a.ButtonStyleId.studio => '${Skin(theme).denseLeading}',
        _ => '1.6',
      },
      'text-align': 'start',
      'color': _color(p.foreground),
      'background': _color(switch (style) {
        a.ButtonStyleId.ascii || a.ButtonStyleId.minimalism => p.background,
        a.ButtonStyleId.shadcn ||
        a.ButtonStyleId.win95 ||
        a.ButtonStyleId.neon => p.popover,
        _ => p.card,
      }),
      'padding': switch (style) {
        a.ButtonStyleId.win95 => '3px',
        a.ButtonStyleId.shadcn => '24px',
        a.ButtonStyleId.minimalism when dialog is! a.ArcaneDrawer => '24px',
        a.ButtonStyleId.studio => '0',
        _ when !center => '0',
        a.ButtonStyleId.ascii => '12px 20px 16px',
        a.ButtonStyleId.neucomic => 'clamp(24px,4vw,36px)',
        a.ButtonStyleId.arcane => _px(theme.gap * 1.5),
        a.ButtonStyleId.knowledgeBase => '32px',
        _ => '24px',
      },
      'border': switch (style) {
        a.ButtonStyleId.neucomic ||
        a.ButtonStyleId.neubrutalism => '3px solid $line',
        a.ButtonStyleId.minimalism => '1px solid ${_color(p.foreground)}',
        a.ButtonStyleId.neon => '1px solid ${_color(p.controlLine)}',
        a.ButtonStyleId.knowledgeBase ||
        a.ButtonStyleId.studio => '1px solid ${_color(p.input)}',
        a.ButtonStyleId.shadcn ||
        a.ButtonStyleId.arcane => '1px solid ${_color(p.border)}',
        _ => 'none',
      },
      ...switch (style) {
        a.ButtonStyleId.arcane ||
        a.ButtonStyleId.studio => _corners(_px(theme.corners.md)),
        a.ButtonStyleId.shadcn when center || !dialog.placement.side =>
          _corners('12px'),
        a.ButtonStyleId.neon when center || dock => _corners('4px'),
        _ => {'border-radius': '0'},
      },
      '--panel-edge': _color(p.border),
      '--panel-danger': _color(p.destructive),
      '--panel-primary': _color(p.primary),
      '--panel-handle': _color(switch (style) {
        a.ButtonStyleId.minimalism => p.muted,
        a.ButtonStyleId.shadcn ||
        a.ButtonStyleId.knowledgeBase ||
        a.ButtonStyleId.arcane ||
        a.ButtonStyleId.studio => p.input,
        a.ButtonStyleId.neon => p.ring,
        a.ButtonStyleId.ascii => p.border,
        _ => p.foreground,
      }),
      if (center)
        'max-width':
            'min(calc(100% - var(--panel-gutter,${gutter}px)),${_px(limit)})',
      if (minimal &&
          dialog.placement.side &&
          dialog is a.ArcaneDrawer &&
          (dialog as a.ArcaneDrawer).width == null &&
          (dialog as a.ArcaneDrawer).size == a.DrawerSize.md)
        'width': '360px',
      if (minimal) ...{
        'box-shadow': 'none',
        '--panel-backdrop': _minimalismVeil(p),
      },
      if (shadcn) ...{
        'box-shadow': _shadcnShadow(dark, modal: true),
        '--panel-hover': _color(p.accent),
        '--panel-held': _color(p.accentHover),
      },
      if (arcane) ...{
        'box-shadow': _shadows(Skin(theme).lift(floating: true)),
        '--panel-backdrop': _color(p.overlay),
      },
      if (neon || book || studio) '--panel-backdrop': 'var(--backdrop)',
      if (neon)
        '--panel-tone': _color(dialog.destructive ? p.destructive : p.glow),
      if (dock) 'max-width': 'min(100%,40rem)',
      if (book && center) 'box-shadow': 'var(--leaf)',
      if (ascii) ...{
        'font-family': _artFont,
        ..._cellPanel(
          paper: _color(p.background),
          line: _color(center ? p.secondaryForeground : p.border),
          corner: center ? _Corner.square : _Corner.round,
          rule: center ? _Rule.twin : _Rule.single,
          mark: center ? _Mark.caption : _Mark.star,
          markColor: _color(p.warning),
        ),
        'border-inline-width': 'var(--panel-side,${_px(_cellWidth)})',
        '--panel-backdrop':
            'color-mix(in srgb,${_color(p.background)} 90%,transparent)',
        '--panel-star': _color(p.warning),
        if (!center)
          'max-height': dialog.placement.side ? '100dvh' : 'min(90dvh,100%)',
        if (dialog.placement.side) 'margin-block-start': '0',
      },
      if (classic) ...{
        'font-family': 'var(--font-sans)',
        'font-size': '.875rem',
        'line-height': '${20 / 14}',
        '--panel-title': _color(p.primary),
        '--panel-title-ink': _color(p.primaryForeground),
        '--panel-backdrop': 'transparent',
        'box-shadow': _window,
      },
      if (print) ...{
        '--panel-backdrop': 'rgba(0,0,0,.55)',
        '--panel-line': line,
        'box-shadow': brutal && center ? '8px 8px $line' : 'none',
      },
      if (comic) ...{
        'border-image': 'var(--comic-frame)',
        'background-clip': 'padding-box',
      },
    };
  }

  h.Component get close => _el(
    'button',
    attrs: {
      'type': 'button',
      'aria-label': dialog.closeLabel,
      'data-panel-close': '',
    },
    events: {'click': (_) => dialog.onClose?.call()},
    children: [
      if (!classic)
        h.Component.text(
          ascii
              ? '×'
              : comic
              ? '✕'
              : a.ArcaneIcon.x().character,
        ),
    ],
  );

  List<h.Component> get children {
    final a.ArcaneDialog d = dialog;
    final a.ArcaneSheet? sheet = d is a.ArcaneSheet ? d : null;
    final a.ArcaneDrawer? drawer = d is a.ArcaneDrawer ? d : null;
    a.Widget? header = sheet?.header ?? drawer?.header;
    String? title = d.title;
    // Plain words in the header slot are a title and take its look.
    if (header case final a.Text words
        when words is! a.TextSpan &&
            (shadcn
                ? words.style?.color == null &&
                      (title ?? words.data) == words.data
                : title == null &&
                      (minimal || comic || ascii || brutal || studio))) {
      title = words.displayed;
      header = null;
    }
    final a.Widget? footer = sheet?.footer ?? drawer?.footer;
    final bool dismiss = d.closesFromTitle(theme);
    // A bar for the cross alone would stand between the edge and the title.
    final bool cornered =
        (arcane || comic || studio) && header == null && title != null;
    final bool inlineClose =
        !center && !modern && !ascii && !classic && !cornered;
    final List<a.Widget> content = [?d.child, ...?d.children];
    // The terminal sets the sign of an alert into its title row. A Win95
    // message box leads with it at full size.
    String star = '✦';
    a.ArcaneGlyph? symbol;
    if (d.alert &&
        content.isNotEmpty &&
        (classic ||
            neon ||
            comic ||
            arcane ||
            studio ||
            ascii && title != null)) {
      final a.ArcaneGlyph? sign = switch (content.first) {
        final a.ArcaneGlyph glyph => glyph,
        _ => null,
      };
      if (sign != null) content.removeAt(0);
      if (ascii) {
        star = sign == null ? '[i]' : '[${sign.cell(theme) ?? '!'}]';
      } else {
        symbol = sign ?? (classic ? a.ArcaneIcon.info() : null);
      }
    }
    // The caption bar of a window holds whatever names it, and its close
    // button.
    final a.Widget? caption = classic && title == null ? header : null;
    if (caption != null) header = null;
    final bool closesInBar = classic && dismiss;
    final bool titled =
        title != null ||
        sheet?.titleTrailing != null ||
        caption != null ||
        closesInBar;
    // Neon, Neubrutalism and the book set the title of a sheet on one line
    // with its close mark.
    final bool headed =
        !center &&
        header == null &&
        (neon && title != null ||
            brutal && title != null && dismiss ||
            book && titled && dismiss);
    h.Component heading() => _el(
      'div',
      attrs: {'data-panel-title': '', 'role': 'heading', 'aria-level': '2'},
      children: [
        if (ascii && title != null)
          _el(
            'span',
            attrs: {'aria-hidden': 'true'},
            css: {'color': 'var(--panel-star)'},
            children: [h.Component.text('$star ')],
          ),
        if (caption != null) host.render(caption),
        if (title != null)
          if (classic)
            _el('span', children: [h.Component.text(title)])
          else
            h.Component.text(title),
        if (sheet?.titleTrailing case final trailing?) host.render(trailing),
        if (closesInBar) close,
      ],
    );
    return [
      // A window moves by its title bar.
      if (d.showDragHandle && !d.placement.side && !classic)
        _el('div', attrs: {'data-sheet-handle': '', 'aria-hidden': 'true'}),
      if (header != null || headed || (inlineClose && dismiss))
        _el(
          'div',
          attrs: {'data-panel-header': ''},
          children: [
            if (header != null) _el('div', children: [host.render(header)]),
            if (headed) heading(),
            if (inlineClose && dismiss) close,
          ],
        ),
      if (titled && !headed) heading(),
      if (sheet?.description case final description?)
        _el(
          'div',
          attrs: {'data-panel-note': ''},
          children: [h.Component.text(description)],
        ),
      if (content.isNotEmpty || symbol != null)
        _el(
          'div',
          attrs: {'data-panel-body': ''},
          children: [
            if (symbol != null)
              _el(
                'span',
                attrs: {'data-panel-symbol': '', 'aria-hidden': 'true'},
                children: [
                  if (classic)
                    _glyph(symbol.sized(a.IconSize.xl), theme)
                  else
                    host.render(symbol.sized(a.IconSize.md)),
                ],
              ),
            if (symbol != null && !classic)
              _el('div', children: content.map(host.render).toList())
            else
              for (final item in content) host.render(item),
          ],
        ),
      if (d.actions?.isNotEmpty == true)
        _el(
          'div',
          attrs: {'data-panel-actions': ''},
          children: d.actions!.map(host.render).toList(),
        ),
      if (footer != null)
        _el(
          'div',
          attrs: {'data-panel-footer': ''},
          children: [host.render(footer)],
        ),
      if (dismiss && !inlineClose && !classic) close,
    ];
  }
}

/// A sheet or drawer of the families whose parts carry their own inset.
const String _edgePanel =
    '.arcane-ui :is([data-panel-style=neon],[data-panel-style=knowledgeBase],'
    '[data-panel-style=arcane],'
    '[data-panel-print]):not([data-panel-kind=dialog])';

/// The families that set the glyph of a prompt beside its words.
const String _besideWords =
    ':is([data-panel-style=neon],[data-panel-style=neucomic],'
    '[data-panel-style=arcane],[data-panel-style=studio])';

final _dialogCss =
    '''
.arcane-ui dialog[data-panel-style]:not([data-arcane-transparent])::backdrop{background:var(--panel-backdrop,rgba(0,0,0,.5))}
.arcane-ui dialog[data-panel-style][open]{display:flex;flex-direction:column;overflow:auto}
/* The browser alone knows the width before the first build. */
@media(max-width:${_px(a.ArcaneDialog.phoneWidth)}){
  .arcane-ui dialog[data-panel-fills]{
    max-width:none!important;max-height:none!important;width:100%!important;height:var(--panel-room)!important;
    margin:0!important;border:0!important;border-radius:0!important;box-shadow:none!important
  }
  .arcane-ui dialog[data-panel-fills]>[data-panel-body]{flex-grow:1}
}
.arcane-ui [data-panel-style] > *{flex-shrink:0}
.arcane-ui [data-panel-title]{font-family:inherit;font-size:1.25rem;font-weight:600;line-height:1.6;padding-right:2rem;margin-bottom:14px}
.arcane-ui [data-panel-actions]{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:10px;margin-top:24px}
.arcane-ui [data-panel-body]{min-width:0;overflow-wrap:anywhere}
.arcane-ui [data-panel-style]:not([data-panel-prompt])>[data-panel-body]>*+*{margin-block-start:.75rem}
.arcane-ui [data-panel-style=neucomic] > [data-panel-body] > span,
.arcane-ui [data-panel-prompt] > [data-panel-body] > span:not([data-panel-symbol]){
  font-size:inherit!important;line-height:inherit!important
}
.arcane-ui [data-panel-prompt] > [data-panel-body]{display:flex;flex-direction:column;align-items:center;text-align:center;gap:20px;font-size:.9375rem;line-height:1.625}
.arcane-ui :is([data-panel-style=neon],[data-panel-style=neucomic])[data-panel-prompt]>[data-panel-body]{align-items:flex-start;text-align:start;gap:12px}
.arcane-ui :is([data-panel-style=neon],[data-panel-style=neucomic]) [data-panel-body]:has(>[data-panel-symbol]){flex-direction:row}
.arcane-ui [data-panel-symbol]{flex:none}
.arcane-ui $_besideWords [data-panel-symbol]+div{display:grid;gap:12px;min-width:0}
.arcane-ui :is([data-panel-style=arcane],[data-panel-style=neucomic]) [data-panel-symbol]+div>span{font-size:inherit!important;line-height:inherit!important}
.arcane-ui [data-panel-close]{
  --control-hover:none;--control-pressed:none;--control-lift:none;--control-push:none;
  --control-pressed-filter:none;--control-pressed-opacity:1
}
.arcane-ui button[data-panel-close]{display:inline-grid;place-items:center;min-height:0;position:absolute;right:16px;top:16px;width:32px;height:32px;background:transparent;border:0;border-radius:0;padding:0;color:inherit;font:700 18px/1 var(--font-sans)}
.arcane-ui [data-panel-header]{display:flex;align-items:center;gap:12px;padding:20px 24px}
.arcane-ui [data-panel-header]>div{flex:1}
.arcane-ui [data-panel-header]>[data-panel-close]{position:static}
.arcane-ui [data-panel-kind]:not([data-panel-kind=dialog])>[data-panel-body]{padding:24px;flex-grow:1}
.arcane-ui [data-panel-footer]{padding:20px 24px}
$_edgePanel>[data-panel-title]{margin:14px 24px 0}
$_edgePanel>[data-panel-note]{padding:6px 24px 0}
$_edgePanel>[data-panel-actions]{padding:0 24px 24px;margin:0}
.arcane-ui [data-panel-style]>[data-sheet-handle]{height:3px;width:40px;background:var(--panel-handle);margin:10px auto 6px}

.arcane-ui [data-panel-modern]{gap:1rem}
.arcane-ui [data-panel-modern][data-panel-kind=drawer]{gap:0}
.arcane-ui [data-panel-modern]>[data-panel-header]{padding:24px 48px 0 24px}
.arcane-ui [data-panel-modern]>[data-panel-title]{font:600 1.125rem/1 var(--font-heading);padding-right:24px;margin:0}
.arcane-ui [data-panel-modern]>[data-panel-actions]{gap:8px;margin:0}
.arcane-ui [data-panel-modern][data-panel-prompt]>[data-panel-body]{font-size:.875rem;gap:1rem}
.arcane-ui [data-panel-modern]>[data-panel-close]{font:16px/1 ArcaneLucide;width:16px;height:16px;opacity:.7}
.arcane-ui [data-panel-modern]>[data-panel-close]:hover{opacity:1}
.arcane-ui [data-panel-modern]>[data-sheet-handle]{height:8px;width:min(100px,100%);border-radius:10px;margin:0 auto}
.arcane-ui [data-panel-modern][data-panel-kind=sheet]>[data-panel-body]{padding:0}
.arcane-ui [data-panel-style=minimalism]>[data-panel-title]{
  font:500 1.25rem/1.4 var(--font-heading);letter-spacing:-.02em;padding:0 36px 12px 0;border-bottom:1px solid var(--panel-edge)
}
.arcane-ui [data-panel-style=minimalism][data-panel-kind=drawer]>[data-panel-title]{margin:24px 24px 0}
.arcane-ui [data-panel-style=minimalism][data-panel-kind=drawer]>[data-panel-title]~[data-panel-body]{padding-top:16px}
.arcane-ui [data-panel-style=minimalism]:not([data-panel-kind=drawer])>[data-panel-actions]{padding-top:16px;border-top:1px solid var(--panel-edge)}
/* The cross sits on the first line of the title and its block ends with the rule. */
.arcane-ui [data-panel-style=minimalism]>[data-panel-close]{opacity:1;top:30px;right:28px}
.arcane-ui [data-panel-style=minimalism]:has(>[data-sheet-handle])>[data-panel-close]{top:55px}
.arcane-ui [data-panel-style=minimalism][data-panel-prompt]>[data-panel-body]{flex-direction:row;align-items:flex-start;text-align:start}
.arcane-ui [data-panel-style=minimalism] [data-panel-close]:hover{background:var(--ink);color:var(--surface);outline:4px solid var(--ink)}
/* The grip shares its three strokes with the resize handle. */
.arcane-ui [data-panel-style=minimalism]>[data-sheet-handle]{
  height:9px;width:13px;border-radius:0;background:repeating-linear-gradient(90deg,var(--ink) 0 1px,transparent 1px 6px)
}
.arcane-ui [data-panel-style=shadcn][data-panel-kind=drawer]{gap:1rem}
.arcane-ui [data-panel-style=shadcn]>[data-panel-header]{padding:0 36px 0 0}
.arcane-ui [data-panel-style=shadcn][data-panel-kind=drawer]>:is([data-panel-body],[data-panel-footer]){padding:0}
.arcane-ui [data-panel-style=shadcn]>[data-panel-title]{line-height:1.5rem;letter-spacing:-.01em;padding-inline:0 36px}
.arcane-ui [data-panel-style=shadcn]>button[data-panel-close]{
  inset-inline:auto 24px;top:24px;width:24px;height:24px;border-radius:6px;opacity:1;color:var(--muted)
}
.arcane-ui [data-panel-style=shadcn]>button[data-panel-close]:hover{color:var(--ink);background:var(--panel-hover)}
.arcane-ui [data-panel-style=shadcn]>button[data-panel-close]:active{color:var(--ink);background:var(--panel-held)}
.arcane-ui [data-panel-style=shadcn]>[data-sheet-handle]{height:4px;width:40px;border-radius:2px;margin:-14px auto 8px}
.arcane-ui [data-panel-style=shadcn][data-panel-prompt]>[data-panel-body]{
  flex-direction:row;align-items:flex-start;gap:12px;line-height:1.5;text-align:start
}
.arcane-ui [data-panel-style=shadcn][data-panel-prompt]>[data-panel-body]>span:not([aria-hidden]){color:var(--muted)!important}
.arcane-ui [data-panel-style=shadcn][data-panel-prompt]>[data-panel-body]>span[aria-hidden]{
  font-size:16px!important;line-height:1!important;margin-block-start:2px
}
.arcane-ui [data-panel-style=ascii]>[data-panel-title]{letter-spacing:.04em;overflow-wrap:anywhere}
.arcane-ui [data-panel-style=neon]>[data-panel-title]{font-family:var(--font-heading);overflow-wrap:anywhere}
.arcane-ui :is([data-panel-style=neon],[data-panel-style=knowledgeBase]) button[data-panel-close]{
  font:16px/1 ArcaneLucide;color:var(--muted);border-radius:4px
}
.arcane-ui :is([data-panel-style=neon],[data-panel-style=knowledgeBase]) [data-panel-close]:hover{
  color:var(--ink);background:color-mix(in srgb,currentColor 12%,transparent)
}
.arcane-ui [data-panel-style=arcane]>[data-panel-title]{
  font:650 1.25rem/1.35 var(--font-heading);letter-spacing:-.01em;margin-bottom:10px
}
.arcane-ui [data-panel-style=arcane]:not([data-panel-kind=dialog])>[data-panel-title]:first-child{margin-top:20px}
.arcane-ui [data-panel-style=arcane]>[data-sheet-handle]~[data-panel-close]{top:28px}
.arcane-ui [data-panel-style=arcane]>[data-panel-header]{border-bottom:1px solid var(--panel-edge)}
.arcane-ui [data-panel-style=arcane]>[data-sheet-handle]{height:4px}
.arcane-ui [data-panel-style=arcane] button[data-panel-close]{
  font:18px/1 ArcaneLucide;color:var(--muted);border-radius:var(--part-radius)
}
.arcane-ui [data-panel-style=arcane][data-panel-prompt]>[data-panel-body]{
  flex-direction:row;align-items:flex-start;gap:10px;text-align:start;line-height:1.5
}
.arcane-ui [data-panel-style=arcane] [data-panel-symbol]{display:grid;color:var(--accent)}
.arcane-ui [data-panel-style=arcane]:has(>[data-panel-actions] [data-arcane-control=destructive]) [data-panel-symbol]{color:var(--danger)}
.arcane-ui [data-panel-style=arcane] [data-panel-close]:hover{color:var(--part-ink);background:var(--part)}
.arcane-ui [data-panel-style=knowledgeBase] button[data-panel-close]{border-radius:0}
.arcane-ui [data-panel-style=knowledgeBase]>[data-panel-close]{top:calc(16px + .928rem);right:24px}
.arcane-ui [data-panel-style=knowledgeBase]>[data-panel-header]>[data-panel-title]{
  font:400 1.5rem/1.25 var(--font-heading);padding:0;margin:0
}
.arcane-ui [data-panel-style=knowledgeBase]>[data-panel-header]>[data-panel-close]{margin-inline-end:-8px}
.arcane-ui [data-panel-style=knowledgeBase]>[data-sheet-handle]{height:2px;width:48px}
.arcane-ui [data-panel-style=knowledgeBase]>[data-panel-title]{
  font:400 1.5rem/1.25 var(--font-heading);padding-bottom:10px;margin-bottom:16px;border-bottom:$_doubleRule
}
.arcane-ui [data-panel-style=knowledgeBase]>[data-panel-header]:has(>div){padding:16px 24px 12px;border-bottom:$_doubleRule}
.arcane-ui [data-panel-style=knowledgeBase]>[data-panel-header]:not(:has(>div)){justify-content:flex-end;padding:12px 16px 0}
.arcane-ui [data-panel-style=knowledgeBase]>[data-panel-footer]{border-top:1px solid var(--panel-edge)}
.arcane-ui [data-panel-style=knowledgeBase][data-panel-prompt]>[data-panel-body]{
  align-items:flex-start;text-align:start;gap:12px;font-size:1rem
}

.arcane-ui [data-panel-style=ascii]>[data-sheet-handle]{height:2px;width:48px}
.arcane-ui [data-panel-style=ascii]>[data-panel-title]{padding-inline-end:3rem}
.arcane-ui [data-panel-style=ascii]>[data-panel-close]{
  font:inherit;color:var(--panel-danger);width:max(44px,3ch);height:44px;top:6px;right:10px;
  display:flex;justify-content:center;align-items:center
}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])>[data-panel-close]{top:0;right:4px}
.arcane-ui [data-panel-style=ascii][data-panel-prompt]>[data-panel-body]{align-items:stretch;text-align:start;font-size:1rem}
.arcane-ui [data-panel-style=ascii]>[data-panel-close]::before{content:"[" / ""}
.arcane-ui [data-panel-style=ascii]>[data-panel-close]::after{content:"]" / ""}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])>[data-panel-header]{padding:8px 48px 8px 14px}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])>[data-panel-title]{margin:8px 14px 0}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])>[data-panel-note]{padding:4px 14px 0}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])>:is([data-panel-body],[data-panel-footer]){padding:14px}
.arcane-ui [data-panel-style=ascii]:not([data-panel-kind=dialog])>[data-panel-actions]{margin:0;padding:14px}

.arcane-ui [data-panel-style=win95]>[data-panel-title]{
  display:flex;align-items:center;gap:4px;min-height:22px;margin:0;padding:2px 2px 2px 4px;
  color:var(--panel-title-ink);background:var(--panel-title);font:700 1em/${16 / 14} var(--font-sans)
}
.arcane-ui [data-panel-style=win95]>[data-panel-title]>:first-child{flex:1;min-width:0}
.arcane-ui [data-panel-style=win95]>[data-panel-title] :is(span,p,h1,h2,h3,h4,small):not(button *){color:inherit!important}
.arcane-ui [data-panel-style=win95]>[data-panel-header]{padding:6px 8px 0}
.arcane-ui [data-panel-style=win95]>[data-panel-note]{padding:8px 11px 0}
.arcane-ui [data-panel-style=win95] [data-panel-close]{
  position:relative;inset:auto;flex:none;margin-inline-start:auto;width:18px;height:16px;
  color:var(--ink);background:var(--surface);box-shadow:var(--bevel-raised)
}
.arcane-ui [data-panel-style=win95] [data-panel-close]::before{
  content:"";width:16px;height:16px;background:currentColor;mask:${_pixelMask(_captionClose)}
}
.arcane-ui [data-panel-style=win95] [data-panel-close]:active{box-shadow:var(--bevel-pressed);padding:1px 0 0 1px}
.arcane-ui [data-panel-style=win95] [data-panel-close]:focus-visible{outline-offset:-4px}
.arcane-ui [data-panel-style=win95][data-panel-kind]>[data-panel-body]{padding:12px 11px}
.arcane-ui [data-panel-style=win95]>[data-panel-actions]{padding:0 11px 11px;gap:6px;margin:0}
.arcane-ui [data-panel-style=win95][data-panel-prompt]>[data-panel-actions]{justify-content:center}
.arcane-ui [data-panel-style=win95][data-panel-prompt]>[data-panel-body]{
  flex-direction:row;align-items:flex-start;text-align:start;gap:12px;font-size:1em;line-height:${20 / 14}
}
.arcane-ui [data-panel-style=win95] [data-panel-symbol]{display:grid;place-items:center;width:32px;height:32px;font:32px/1 ArcaneLucide!important}
.arcane-ui [data-panel-style=win95]>[data-panel-footer]{padding:8px 11px 11px}

.arcane-ui [data-panel-print]>[data-panel-title]{font:600 1.25rem/1.15 var(--font-heading);letter-spacing:.04em}
.arcane-ui [data-panel-print][data-panel-kind=dialog]>[data-panel-body]{margin:0 -6px;padding:6px}
.arcane-ui [data-panel-style=neubrutalism] [data-panel-close]:hover{color:var(--panel-primary);transform:rotate(8deg)}
.arcane-ui [data-panel-print]>[data-panel-header]{border-bottom:2px solid var(--panel-line)}
.arcane-ui [data-panel-style=neucomic]>[data-panel-title]{
  width:fit-content;max-width:calc(100% - 44px);margin:0 0 20px;padding:5px 14px 4px;
  color:var(--comic-caption-ink);background:var(--comic-caption);border:2px solid var(--panel-line);border-width:var(--comic-box);
  rotate:-1deg;transform-origin:left center;font:400 clamp(1.6rem,4vw,2rem)/1.1 var(--font-heading);letter-spacing:.015em
}
.arcane-ui [data-panel-style=neucomic]:not([data-panel-kind=dialog])>[data-panel-title]{margin:18px 24px 0;max-width:calc(100% - 96px)}
.arcane-ui [data-panel-style=neucomic]:not([data-panel-kind=dialog])>button[data-panel-close]{top:20px;right:24px}
/* The cross ends with the fields and stands beside the first line of the title. */
.arcane-ui [data-panel-style=neucomic][data-panel-kind=dialog]>button[data-panel-close]{
  top:calc(clamp(24px,4vw,36px) + 4px);right:calc(clamp(24px,4vw,36px) + 2px)
}
.arcane-ui [data-panel-style=neucomic] button[data-panel-close]{
  width:36px;height:36px;font-size:16px;background:var(--surface);
  border:2px solid var(--panel-line);border-width:var(--comic-box);border-radius:2px
}
.arcane-ui [data-panel-style=neucomic] button[data-panel-close]:hover{color:var(--comic-caption-ink);background:var(--comic-caption)}
.arcane-ui [data-panel-style=neucomic]:not([data-panel-prompt])>[data-panel-body]{font-size:.9375rem;line-height:1.6}
.arcane-ui [data-panel-style=neucomic]>[data-panel-actions]{margin-top:28px}
@media(max-width:30rem){
  .arcane-ui [data-panel-style=ascii]>[data-panel-actions]>button{padding-inline:1.5ch!important}
  .arcane-ui [data-panel-style=ascii][data-panel-kind=dialog]{padding:8px 10px 12px!important}
  .arcane-ui [data-panel-style=ascii][data-panel-kind=dialog]>[data-panel-close]{top:2px;right:2px}
}
@media(max-width:600px){
  .arcane-ui [data-panel-style=neubrutalism][data-panel-kind=dialog]{padding:16px!important}
  .arcane-ui [data-panel-style=neucomic][data-panel-kind=dialog]{padding:24px 20px!important}
  .arcane-ui [data-panel-style=neucomic][data-panel-kind=dialog]>button[data-panel-close]{top:26px;right:22px}
  .arcane-ui [data-panel-style=neucomic]>[data-panel-actions]>*{flex:1 1 auto}
}
@media(pointer:coarse),(max-width:600px){
  .arcane-ui [data-panel-style=neucomic]>[data-panel-actions]>button{min-height:44px!important}
  .arcane-ui [data-panel-header]>[data-panel-close]{position:relative;inset:auto}
  .arcane-ui :is([data-panel-modern],[data-panel-style=arcane],[data-panel-style=neon],[data-panel-style=knowledgeBase],[data-panel-print]) [data-panel-close]::after{
    content:"";position:absolute;left:50%;top:50%;width:44px;height:44px;transform:translate(-50%,-50%)
  }
  .arcane-ui [data-panel-style=win95]>[data-panel-title]{min-height:max(28px,var(--touch))}
  .arcane-ui [data-panel-style=win95] [data-panel-close]{
    width:max(24px,var(--touch)*8/11);height:max(22px,var(--touch)*7/11);margin-inline-end:calc(var(--touch)*3/22)
  }
  .arcane-ui [data-panel-style=win95] [data-panel-close]::after{content:"";position:absolute;inset:calc(var(--touch)*-2/11) calc(var(--touch)*-3/22)}
}
$_neubrutalismPanelCss''';
