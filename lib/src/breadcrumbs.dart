part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _breadcrumbs(
  a.BreadcrumbTrail trail,
  _Host host,
  a.ArcaneTheme theme,
) {
  final face = a.BreadcrumbFace(theme, trail);
  final source = trail.source;
  final bool comic = face.style == a.ButtonStyleId.neucomic;
  final bool arcane = face.style == a.ButtonStyleId.arcane;
  final bool neon = face.style == a.ButtonStyleId.neon;
  final gap = face.themed && face.compact
      ? 'var(--crumb-gap, 0.375rem)'
      : _px(face.gap);
  h.Component item(int index) {
    final entry = trail.entry(index);
    final uri = entry.destination;
    final activate = entry.activate;
    final interactive = uri != null || activate != null;
    final tag = uri != null
        ? 'a'
        : activate != null
        ? 'button'
        : 'span';
    return _el(
      'li',
      css: {
        'display': 'flex',
        'align-items': 'center',
        'max-width': '100%',
        'gap': gap,
      },
      children: [
        if (index > 0)
          _el(
            'span',
            attrs: {
              'aria-hidden': 'true',
              'inert': '',
              if (face.turns && source.customSeparator == null)
                'data-directional': '',
            },
            css: {
              // Print themes composite the whole separator over the page.
              if (face.themed && face.printStyle && !face.underlined) ...{
                'color': _color(face.current),
                'opacity': '.6',
              } else
                'color': _color(face.separator),
              'user-select': 'none',
              if (face.themed) 'font-weight': '${face.dividerWeight}',
              if (face.iconDivider && source.customSeparator == null) ...{
                'font-family': 'ArcaneLucide',
                'line-height': '1',
              },
            },
            children: [
              if (source.customSeparator case final separator?)
                host.render(separator)
              else
                h.Component.text(face.divider),
            ],
          ),
        _el(
          tag,
          attrs: {
            if (uri != null) 'href': uri.toString(),
            if (tag == 'button') 'type': 'button',
            if (entry.current) 'aria-current': 'page',
          },
          events: {
            if (activate != null)
              'click': uri == null
                  ? (_) => activate()
                  : _localNavigation(uri, (_) => activate()),
          },
          css: {
            'display': 'flex',
            'align-items': 'center',
            'gap': '6px',
            'color': _color(entry.current ? face.current : face.link),
            if (face.themed) ...{
              'font-weight': '${face.weight(entry.current)}',
              'font-size': 'inherit',
              'text-decoration': interactive && face.underlined
                  ? 'var(--crumb-line)'
                  : 'none',
              'text-underline-offset': switch (face.style) {
                a.ButtonStyleId.minimalism || a.ButtonStyleId.neon => '.3em',
                a.ButtonStyleId.knowledgeBase => '.22em',
                _ => '.25em',
              },
            },
            if (interactive) ...{
              'min-height': face.themed ? '0' : 'var(--target)',
              if (!face.themed) ...{
                'min-width': 'var(--target)',
                'text-decoration': 'underline',
              } else ...{
                'position': 'relative',
                '--crumb-hover': comic
                    ? 'var(--comic-caption-ink)'
                    : _color(face.hover),
                if (face.underlined)
                  '--crumb-line': '2px underline'
                else if (face.hoverUnderline || face.ascii)
                  '--crumb-line': 'underline',
                '--crumb-fill': comic
                    ? 'var(--comic-caption)'
                    : face.printStyle
                    ? _color(face.palette!.primary)
                    : 'transparent',
                '--crumb-held': comic
                    ? 'var(--comic-caption-ink)'
                    : _color(face.held),
                if (comic)
                  '--crumb-held-fill': 'var(--comic-held)'
                else if (neon)
                  '--crumb-held-fill': _neonWash(face.palette!),
                if (face.style == a.ButtonStyleId.shadcn) '--crumb-fade': '.7',
              },
              if (arcane || face.studio) 'border-radius': 'var(--part-radius)',
              'background': 'transparent',
              'border': 'none',
              'padding': '0',
              'text-align': 'start',
            },
          },
          children: [
            if (entry.icon case final icon?) host.render(icon),
            _el(
              'span',
              children: [h.Component.text(source.items[index].label)],
            ),
          ],
        ),
      ],
    );
  }

  return _el(
    'nav',
    attrs: {'aria-label': source.label},
    children: [
      _el(
        'ol',
        attrs: {if (face.themed) 'data-trail': _familyName(theme)},
        css: {
          'display': 'flex',
          'flex-wrap': 'wrap',
          'align-items': 'center',
          'gap': gap,
          'list-style': 'none',
          if (face.themed) ...{
            'font-family': _family(face.font),
            'line-height': '${face.height}',
          },
          'min-height': 'var(--touch,0px)',
          'padding': '0',
          'margin': '0',
          'font-size': _rem(face.fontSize),
        },
        children: [for (var i = 0; i < source.items.length; i++) item(i)],
      ),
    ],
  );
}

const String _trailCss = '''
@media(min-width:640px){
  .arcane-ui [data-trail]{--crumb-gap:0.625rem}
}
.arcane-ui [data-trail] :is(a,button):is(:hover,:active,:focus-visible:where(:not([data-trail=ascii] *))){
  color:var(--crumb-hover)!important;background:var(--crumb-fill)!important;
  text-decoration:var(--crumb-line,none)!important
}
.arcane-ui [data-trail] :is(a,button):active{
  color:var(--crumb-held)!important;background:var(--crumb-held-fill,var(--crumb-fill))!important;
  opacity:var(--crumb-fade,1)
}
.arcane-ui [data-trail] :is(a,button)::after{
  content:"";position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);width:max(100% + 8px,var(--touch));height:max(100%,var(--target))
}
''';
