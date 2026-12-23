part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Colors of a command palette. The shapes are switched where they are drawn.
final class _CommandLook {
  final String edge, field, mark, key;
  final _Paint active;
  const _CommandLook({
    required this.edge,
    required this.field,
    required this.active,
    required this.mark,
    required this.key,
  });

  static _CommandLook of(a.ArcaneTheme theme) {
    final a.ThemePalette? p = theme.colors.roles;
    if (p == null) return _plainCommand;
    return switch (theme.controls.buttonStyle) {
      a.ButtonStyleId.arcane => _arcaneCommand(p),
      a.ButtonStyleId.shadcn => _shadcnCommand(p),
      a.ButtonStyleId.ascii => _asciiCommand(p),
      a.ButtonStyleId.minimalism => _minimalismCommand(p),
      a.ButtonStyleId.neon => _neonCommand(p),
      a.ButtonStyleId.neubrutalism => _neubrutalismCommand(p),
      a.ButtonStyleId.neucomic => _neucomicCommand(p),
      a.ButtonStyleId.win95 => _win95Command(p),
      a.ButtonStyleId.knowledgeBase => _knowledgeBaseCommand(p),
      a.ButtonStyleId.studio => _studioCommand(p),
    };
  }
}

// The shared command model emits a search field, group headings, actions
// and optional hints. Keep the field mounted while filtering the actions.
h.Component _commandContents(
  a.CommandRegion region,
  a.ArcaneTheme theme,
  _Host host,
  h.Component Function(a.Widget) render,
) {
  final content = region.child;
  if (content is! a.Collection ||
      content.children.firstOrNull is! a.TextInput) {
    return render(content);
  }
  final look = _CommandLook.of(theme);
  final style = theme.controls.buttonStyle;
  final arcane = style == a.ButtonStyleId.arcane;
  final ascii = style == a.ButtonStyleId.ascii;
  final classic = style == a.ButtonStyleId.win95;
  final comic = style == a.ButtonStyleId.neucomic;
  final brutal = style == a.ButtonStyleId.neubrutalism;
  final neon = style == a.ButtonStyleId.neon;
  final bool studio = style == a.ButtonStyleId.studio;
  final print = comic || brutal;
  final modern =
      style == a.ButtonStyleId.minimalism || style == a.ButtonStyleId.shadcn;
  final items = content.children.skip(1);
  final line = print
      ? (comic ? '1.4' : '1.5')
      : modern
      ? '1.25rem'
      : classic
      ? '${16 / 14}'
      : studio
      ? '${Skin(theme).denseLeading}'
      : '1.6';
  final edge = look.edge;
  const foreground = 'var(--ink)';
  final (padding, radius) = switch (style) {
    a.ButtonStyleId.ascii => ('6px 8px', '0'),
    a.ButtonStyleId.win95 => ('2px 6px', '0'),
    a.ButtonStyleId.neon => ('.45rem .6rem', '4px'),
    a.ButtonStyleId.shadcn => ('.375rem .5rem', '6px'),
    a.ButtonStyleId.minimalism => ('.5rem .75rem', '0'),
    a.ButtonStyleId.knowledgeBase => ('.45rem .6rem', '0'),
    a.ButtonStyleId.neucomic => ('9px 12px', '2px'),
    a.ButtonStyleId.neubrutalism => ('10px 14px', '0'),
    a.ButtonStyleId.arcane => (
      '6px ${_px(theme.controls.paddingX)}',
      _px(theme.corners.sm),
    ),
    a.ButtonStyleId.studio => (
      '4px ${_px(Skin(theme).densePad)}',
      _px(Skin(theme).halfCorner),
    ),
  };
  final (groupPadding, groupWeight, tracking) = switch (style) {
    a.ButtonStyleId.ascii => ('10px 8px 2px', '400', null),
    a.ButtonStyleId.win95 => ('6px 6px 2px', '700', null),
    a.ButtonStyleId.neon => ('.35rem .6rem', '700', '.05em'),
    a.ButtonStyleId.neucomic => ('3px 9px', '700', null),
    a.ButtonStyleId.neubrutalism => ('10px 14px 4px', '700', null),
    a.ButtonStyleId.knowledgeBase => ('8px 10px 4px', '600', null),
    a.ButtonStyleId.minimalism => ('14px 12px 6px', '700', null),
    a.ButtonStyleId.shadcn => ('6px 8px', '500', null),
    a.ButtonStyleId.arcane => (
      '10px ${_px(theme.controls.paddingX)} 4px',
      '600',
      null,
    ),
    a.ButtonStyleId.studio => (
      '8px ${_px(Skin(theme).densePad)} 3px',
      '600',
      null,
    ),
  };

  h.Component command(a.Button action) {
    final label = action.label;
    if (label == null ||
        action.href != null ||
        action.child != null ||
        action.type != a.ButtonType.button ||
        action.loading ||
        action.semanticLabel != null) {
      return render(action);
    }
    // ArcaneCommand joins its shortcut and caption with two spaces.
    final split = label.lastIndexOf('  ');
    return _el(
      'button',
      attrs: {
        'type': 'button',
        'data-command-item': '',
        if (!action.enabled) 'disabled': '',
      },
      css: {
        'display': 'flex',
        'align-items': 'center',
        'text-align': 'start',
        'gap': ascii
            ? '1ch'
            : print
            ? '10px'
            : studio
            ? _px(Skin(theme).denseGap)
            : '8px',
        'font-family': brutal ? 'var(--font-control)' : 'inherit',
        'font-weight': brutal
            ? '700'
            : comic
            ? '600'
            : neon
            ? '500'
            : '400',
        'font-size': style == a.ButtonStyleId.knowledgeBase
            ? '1rem'
            : arcane || studio
            ? 'var(--control-font-size)'
            : print
            ? '.9375rem'
            : '.875rem',
        'line-height': line,
        'border': print ? '2px solid transparent' : 'none',
        'border-radius': radius,
        'margin': print ? '2px 4px' : '0',
        'min-height': arcane
            ? 'max(var(--control-height-sm),var(--touch,0px))'
            : studio
            ? 'max(${_px(theme.controls.heightMd)},var(--touch,0px))'
            : 'var(--touch,0px)',
        'padding': padding,
        'background': 'transparent',
        'color': foreground,
        'overflow-wrap': 'anywhere',
        'transition': 'none',
        '--control-pressed': 'none',
        '--control-hover': 'none',
        '--control-push': 'none',
        '--control-lift': 'none',
        if (ascii) 'counter-increment': 'command',
      },
      events: {if (action.enabled) 'click': (_) => action.onPressed?.call()},
      children: [
        if (action.icon case final icon?)
          if (style == a.ButtonStyleId.shadcn || studio)
            _glyph(icon, theme, fit: 16)
          else if (classic)
            _el(
              'span',
              css: {'display': 'flex', 'margin-block': '-2px'},
              children: [host.render(icon)],
            )
          else
            host.render(icon),
        _el(
          'span',
          css: {'flex': '1'},
          children: [
            h.Component.text(split < 0 ? label : label.substring(0, split)),
          ],
        ),
        if (split >= 0)
          _el(
            'kbd',
            css: {
              'font-family': comic ? 'var(--font-control)' : 'inherit',
              'font-size': classic
                  ? '1em'
                  : studio
                  ? _rem(Skin(theme).denseTag)
                  : modern || print
                  ? '.75rem'
                  : arcane
                  ? '.8125rem'
                  : ascii
                  ? '.875rem'
                  : '1rem',
              'font-weight': print ? '700' : '400',
              if (brutal) 'line-height': '1.4',
              'max-width': '45%',
              if (modern || ascii || studio) 'color': 'var(--muted)',
              if (studio) 'font-family': 'var(--font-mono)',
              if (style == a.ButtonStyleId.minimalism) 'letter-spacing': '.1em',
              if (neon) ...{
                'font-family': 'var(--font-mono)',
                'font-size': '.75rem',
                'padding': '0 6px',
                'border': '1px solid $edge',
                'border-radius': '2px',
                'background': look.key,
              },
              if (print) ...{
                'padding': comic ? '1px 8px' : '3px 8px',
                'border': '${comic ? 1.5 : 2}px solid $edge',
                if (comic) ...{
                  'border-bottom-width': '4px',
                  'color': foreground,
                },
                'border-radius': comic ? '3px' : '0',
                'background': look.key,
              },
            },
            children: [h.Component.text(label.substring(split + 2))],
          ),
      ],
    );
  }

  return _el(
    'div',
    attrs: {'data-command-choices': ''},
    css: {
      'font-family': ascii
          ? _artFont
          : style == a.ButtonStyleId.minimalism
          ? 'var(--font-control)'
          : 'var(--font-sans)',
      '--cmd-edge': edge,
      '--cmd-field': look.field,
      '--cmd-active': look.active.fill,
      '--cmd-active-ink': look.active.ink,
      '--cmd-mark': look.mark,
      '--cmd-key': look.key,
      'counter-reset': 'command',
      if (neon) 'background': _color(theme.colors.roles!.popover),
      if (ascii)
        ..._cellPanel(
          paper: look.field,
          line: edge,
          mark: _Mark.star,
          markColor: look.mark,
        ),
    },
    children: [
      _el(
        'div',
        attrs: {'data-command-search': ''},
        children: [
          if (ascii)
            _el(
              'span',
              attrs: {'aria-hidden': 'true'},
              children: const [h.Component.text('>')],
            )
          else if (style == a.ButtonStyleId.shadcn || studio)
            _glyph(a.ArcaneIcon.search(), theme, fit: 16)
          else
            host.render(a.ArcaneIcon.search()),
          render(content.children.first),
        ],
      ),
      _el(
        'div',
        attrs: {'data-command-results': ''},
        css: {
          'display': 'flex',
          'flex-direction': 'column',
          'padding': print
              ? '10px'
              : ascii || style == a.ButtonStyleId.minimalism
              ? '0'
              : arcane
              ? '6px'
              : '4px',
          if (studio) 'padding-top': '0',
          if (classic) ...{
            'margin': '0 6px',
            'padding': '0',
            'background': look.field,
            ..._wellFrame,
          },
        },
        children: [
          for (final item in items)
            if (item is a.Button)
              command(item)
            else if (item is a.Text && item.weight == a.FontWeight.bold)
              _el(
                'div',
                attrs: {'data-command-group': ''},
                css: {
                  if (brutal)
                    'font-family': 'var(--font-control)'
                  else if (neon)
                    'font-family': 'var(--font-mono)',
                  'font-size': neon
                      ? '.6875rem'
                      : ascii
                      ? '1rem'
                      : classic
                      ? '.875rem'
                      : comic
                      ? '.8125rem'
                      : '.75rem',
                  'line-height': modern || studio ? '1rem' : line,
                  'font-weight': groupWeight,
                  'color': ascii
                      ? look.key
                      : comic
                      ? look.active.ink
                      : classic || style == a.ButtonStyleId.minimalism
                      ? foreground
                      : 'var(--muted)',
                  'padding': groupPadding,
                  if (tracking != null) ...{
                    'text-transform': 'uppercase',
                    'letter-spacing': tracking,
                  },
                  if (comic) ...{
                    'align-self': 'flex-start',
                    'margin': '6px 6px 8px',
                    'font-family': 'var(--font-control)',
                    'letter-spacing': '.02em',
                    'border': '1.5px solid $edge',
                    'background': look.active.fill,
                    'transform': 'rotate(-.8deg)',
                  },
                },
                children: [h.Component.text(item.data)],
              )
            else if (item is! a.Text || !item.muted)
              render(item),
        ],
      ),
      for (final item in items.whereType<a.Text>())
        if (item.muted)
          _el(
            'div',
            attrs: {'data-command-hints': ''},
            children: studio
                ? _commandHints(item.data).toList()
                : [
                    _el(
                      'span',
                      children: [
                        for (final (int i, h.Component hint) in _commandHints(
                          item.data,
                        ).indexed) ...[if (i > 0) h.Component.text('  '), hint],
                      ],
                    ),
                  ],
          ),
    ],
  );
}

/// Each key stays beside its word in every reading direction.
Iterable<h.Component> _commandHints(String hints) => hints
    .split('  ')
    .map((String hint) => _el('bdi', children: [h.Component.text(hint)]));

final String _commandCss =
    '''
.arcane-ui dialog:has(>div>[data-command-style]>[data-command-choices]){
  max-width:min(calc(100% - 32px),40rem)!important;
  padding:0!important;border:1px solid var(--muted)!important
}
.arcane-ui dialog>div:has(>[data-command-style]>[data-command-choices]){position:relative;gap:0!important}
.arcane-ui dialog>div:has(>[data-command-style]>[data-command-choices])>h2{
  position:absolute;clip-path:inset(50%);width:1px;height:1px;overflow:hidden
}
.arcane-ui [data-command-search]{
  display:flex;align-items:center;gap:12px;padding:0 12px;min-height:48px;
  color:var(--muted);border-bottom:1px solid var(--cmd-edge)
}
.arcane-ui [data-command-search]>[data-field]{flex:1}
.arcane-ui [data-command-search] label{
  position:absolute;clip-path:inset(50%);width:1px;height:1px;overflow:hidden
}
.arcane-ui [data-command-search] input{
  outline:none!important;box-shadow:none!important;border:none!important;
  border-radius:0!important;background:transparent!important;padding:0!important;
  width:100%;min-height:var(--touch,0px)!important;height:40px!important
}
.arcane-ui [data-command-search]:focus-within{border-color:var(--cmd-active-ink)}
/* A short window scrolls the rows of a large type size and leaves them whole. */
.arcane-ui [data-command-results]>*{flex:none}
.arcane-ui [data-command-results]>button:enabled:is(:hover,:focus-visible){
  background:var(--cmd-active)!important;color:var(--cmd-active-ink)!important
}
.arcane-ui dialog:has(>div>[data-command-style=minimalism]>[data-command-choices]){border-color:var(--ink)!important}
.arcane-ui [data-command-style=minimalism] [data-command-search]:focus-within{border-color:var(--ink);box-shadow:inset 0 -1px var(--ink)}
.arcane-ui [data-command-style=minimalism] [data-command-item]:focus-visible{outline:none}
.arcane-ui [data-command-style=minimalism] [data-command-item]:enabled:is(:hover,:focus-visible) kbd{color:inherit!important}
.arcane-ui [data-command-hints]{
  align-content:center;min-height:calc(var(--touch,0px) + 9px);
  border-top:1px solid var(--cmd-edge);padding-block:10px;padding-inline:12px calc(34px + 2.625rem);
  font-size:.75rem;line-height:1.6;color:var(--muted);white-space:pre-wrap
}
.arcane-ui dialog>div>[data-command-style]:has(>[data-command-choices]) + div{
  justify-content:flex-end!important;padding:4px 8px
}
.arcane-ui dialog>div>[data-command-style]:has([data-command-hints]) + div{
  position:absolute;bottom:1px;inset-inline-end:0
}
.arcane-ui dialog>div>[data-command-style]:not([data-command-style=ascii],[data-command-style=win95]):has(>[data-command-choices]) + div button::before{
  height:max(100%,var(--touch,0px))
}
.arcane-ui dialog>div>[data-command-style]:where(:not([data-command-style=neubrutalism])):has(>[data-command-choices]) + div button{
  font:inherit!important;font-size:.75rem!important;min-height:max(28px,var(--touch,0px))!important;
  padding:0 8px!important;box-shadow:none!important
}
/* A framed button keeps its proportions in the taller footer of a finger. */
.arcane-ui dialog>div>[data-command-style]:is([data-command-style=arcane],[data-command-style=shadcn],[data-command-style=neon],[data-command-style=knowledgeBase]):has([data-command-hints]) + div{
  --finger:min(1px,var(--touch,0px));
  box-sizing:border-box;min-height:calc(var(--touch,0px) + var(--command-foot,8px));align-content:center!important
}
.arcane-ui dialog>div>[data-command-style]:is([data-command-style=arcane],[data-command-style=neon],[data-command-style=knowledgeBase]):has(>[data-command-choices]) + div button{
  font-size:.875rem!important;font-weight:600!important;min-height:calc(30px + 4*var(--finger,0px))!important;padding:0 12px!important
}
.arcane-ui dialog>div>[data-command-style][data-command-style=neon]:has(>[data-command-choices]) + div button{font-size:.8125rem!important}
.arcane-ui dialog>div>[data-command-style=minimalism]:has(>[data-command-choices]) + div button{
  border-color:transparent!important;font-family:var(--font-control)!important;font-weight:500!important
}
.arcane-ui dialog:has(>div>[data-command-style=ascii]>[data-command-choices]){
  max-width:min(calc(100% - 32px),36rem)!important;border:none!important;background:none!important
}
.arcane-ui [data-command-style=ascii]>[data-command-choices]{line-height:1.6}
.arcane-ui [data-command-style=ascii] [data-command-search]{
  border-bottom:1px dashed var(--cmd-edge);padding:0 10px 4px;gap:1ch;color:var(--accent)
}
.arcane-ui [data-command-style=ascii] [data-command-search]:focus-within{border-bottom-style:solid;border-color:var(--cmd-key);color:var(--cmd-key)}
.arcane-ui [data-command-style=ascii] [data-ascii-frame]{display:none}
/* The list scrolls inside its frame. */
.arcane-ui [data-command-style=ascii] [data-command-results]{max-height:calc(100dvh - 15rem);overflow:auto}
.arcane-ui [data-command-style=ascii] [data-command-item]::before{
  content:counter(command,decimal-leading-zero) / "";color:var(--cmd-mark)
}
.arcane-ui [data-command-style=ascii] [data-command-item]:disabled{opacity:1;color:var(--muted)!important}
.arcane-ui [data-command-style=ascii] [data-command-item]:is(:disabled,:hover,:focus-visible)::before{color:inherit}
.arcane-ui [data-command-style=ascii] [data-command-item]:enabled:is(:hover,:focus-visible) kbd{color:inherit!important}
.arcane-ui [data-command-style=ascii] [data-command-hints]{
  font:inherit;font-size:.875rem;border-top:1px dashed var(--cmd-edge);margin-top:6px;
  padding-block:6px 0;padding-inline:10px 6rem;min-height:0
}
.arcane-ui dialog>div>[data-command-style=ascii]:has([data-command-hints]) + div{
  bottom:10px!important;inset-inline-end:14px;padding:0!important
}
.arcane-ui dialog>div>[data-command-style=ascii] + div button>[data-ascii-frame]{display:none}
.arcane-ui dialog>div>[data-command-style=ascii] + div button::before{content:"[" / "";position:static}
.arcane-ui dialog>div>[data-command-style=ascii] + div button::after{content:"]" / ""}
.arcane-ui dialog:has(>div>[data-command-style=win95]>[data-command-choices]){
  max-width:min(calc(100% - 32px),35rem)!important;padding:3px!important;
  border:0!important;box-shadow:var(--bevel-window)
}
.arcane-ui dialog>div:has(>[data-command-style=win95]>[data-command-choices])>h2{
  position:static;clip-path:none;width:auto;height:max(1.375rem,var(--touch));padding:0 4px;display:flex;align-items:center;
  background:var(--pick);color:var(--pick-ink)!important;font:700 .875rem/${16 / 14} var(--font-sans)!important
}
.arcane-ui dialog>div>[data-command-style=win95]:has(>[data-command-choices]) + div{
  position:absolute;inset-block:calc((max(1.375rem,var(--touch)) - var(--caption-height)) / 2) auto;inset-inline:auto calc(2px + var(--touch)*3/22);padding:0!important;
  --caption-height:max(16px,var(--touch)*7/11)
}
.arcane-ui dialog>div>[data-command-style=win95]:has(>[data-command-choices]) + div button{
  width:max(18px,var(--touch)*8/11);height:var(--caption-height);min-width:0!important;min-height:0!important;padding:0!important;
  font-size:0!important;box-shadow:var(--bevel-raised)!important
}
.arcane-ui dialog>div>[data-command-style=win95]:has(>[data-command-choices]) + div button::before{
  content:"";position:absolute;inset:0;margin:auto;width:16px;height:16px;transform:none;
  background:currentColor;mask:${_pixelMask(_captionClose)}
}
.arcane-ui dialog>div>[data-command-style=win95]:has(>[data-command-choices]) + div button::after{
  content:"";position:absolute;inset:calc(var(--touch)*-2/11) calc(var(--touch)*-3/22)
}
.arcane-ui dialog>div>[data-command-style=win95]:has(>[data-command-choices]) + div button:active{
  box-shadow:var(--bevel-pressed)!important;padding:1px 0 0 1px!important
}
.arcane-ui [data-command-style=win95] [data-command-search]{
  padding:4px 6px 6px;min-height:0;border:0;gap:6px
}
.arcane-ui [data-command-style=win95] [data-command-search] input{
  background:var(--cmd-field)!important;height:28px!important;padding:3px 5px!important;
  box-shadow:var(--bevel-well)!important
}
.arcane-ui [data-command-style=win95] [data-command-search] input:focus{
  outline:1px dotted currentColor!important;outline-offset:-4px
}
.arcane-ui [data-command-style=win95] [data-command-hints]{
  font-size:.875rem;line-height:${16 / 14};padding:6px 8px;border:0;color:inherit;min-height:0
}
.arcane-ui dialog:has(>div>[data-command-style=shadcn]>[data-command-choices]){
  border-color:color-mix(in srgb,var(--ink) 12%,transparent)!important;border-radius:12px!important;
  box-shadow:${_shadcnShadow(false, modal: true)}
}
.arcane-ui [data-command-style=shadcn] [data-command-search]{gap:8px}
.arcane-ui [data-command-style=shadcn] [data-command-search]:focus-within{border-color:var(--muted)}
.arcane-ui [data-command-style=shadcn] [data-command-item]>[aria-hidden]{color:var(--cmd-mark)}
.arcane-ui [data-command-style=shadcn] [data-command-item]:enabled:is(:hover,:focus-visible)>[aria-hidden]{color:inherit}
.arcane-ui [data-command-style=shadcn] [data-command-item]:focus-visible{outline:1px solid var(--ring);outline-offset:-1px}
.arcane-ui [data-command-style=shadcn] [data-command-hints]{
  display:flex;align-items:center;box-sizing:border-box;min-height:calc(max(32px,var(--touch,0px)) + 8px);
  line-height:1rem;padding-block:4px;padding-inline:12px calc(34px + 2.875rem)
}
.arcane-ui [data-command-style=shadcn] [data-command-results]>span{padding:24px 8px;text-align:center}
.arcane-ui dialog>div>[data-command-style=shadcn]:has([data-command-hints]) + div{bottom:0!important}
.arcane-ui dialog>div>[data-command-style=shadcn]:has(>[data-command-choices]) + div button{
  font:500 .875rem/1.25rem var(--font-sans)!important;min-height:32px!important;padding:0 12px!important
}
.arcane-ui dialog:has(>div>[data-command-style=neon]>[data-command-choices]){
  max-width:min(calc(100% - 32px),42rem)!important;border:var(--part-edge)!important;border-radius:4px!important
}
.arcane-ui [data-command-style=neon] [data-command-search]{padding:14px 16px}
.arcane-ui dialog:has(>div>[data-command-style=arcane]>[data-command-choices]){
  border-color:var(--house-line)!important;box-shadow:var(--house-lift)
}
.arcane-ui [data-command-style=arcane] [data-command-search]:focus-within{border-color:var(--cmd-mark)}
.arcane-ui [data-command-style=arcane] [data-command-search]{gap:10px;padding:0 20px;min-height:52px}
.arcane-ui [data-command-style=arcane] [data-command-hints]{
  display:flex;align-items:center;padding-block:4px;padding-inline-start:20px;min-height:max(40px,calc(var(--touch,0px) + 9px))
}
$_neubrutalismCommandCss''';
