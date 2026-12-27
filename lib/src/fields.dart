part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Short strokes that close both ends of a rule at the foot of a box.
String _uprights(String ink, double height) => [
  for (final String side in ['0', '100%'])
    'linear-gradient($ink,$ink) $side 100%/1px ${_px(height)} no-repeat',
].join(',');

/// A rule to write on in place of a frame. The stylesheet moves its weight,
/// ink and uprights with the state of the field.
Map<String, String> _ruledField(a.FieldFace f, int fill) => {
  '--field-line': 'var(--field-state-edge,var(--field-edge))',
  '--field-rest': _px(f.tick),
  '--field-hover': _color(f.palette.accent),
  'border': 'none',
  'background-color': 'var(--field-state-fill,${_color(fill)})',
};

Map<String, String> _fieldStyle(a.FieldFace f) => {
  'font-family': _family(f.font),
  'font-weight': '${f.weight}',
  'font-size': f.arcane && !f.select
      ? 'max(${f.fontSize / 16}rem,var(--editor-size,0px))'
      : _rem(f.fontSize),
  'line-height': f.select && (f.classic || f.brutal)
      ? 'normal'
      : '${f.lineHeight / f.fontSize}',
  // The original multiline editor keeps its larger inline minimum on touch.
  if (f.minimal && f.multiline)
    'min-height': '4rem'
  else
    'min-height': 'max(${f.height / 16}rem,var(--touch,0px))',
  // Native text layout centers the baseline differently at a fixed height.
  if (!f.multiline) 'height': f.ascii || f.select ? 'auto' : _rem(f.height),
  'color': f.classic
      ? 'var(--field-state-ink,${_color(f.ink)})'
      : _color(f.ink),
  if (f.ruled)
    ..._ruledField(f, f.fill)
  else ...{
    'background': 'var(--field-state-fill,${_color(f.fill)})',
    'border': f.borderWidth == 0
        ? 'none'
        : '${_px(f.borderWidth)} solid var(--field-state-edge,var(--field-edge))',
    if (f.comic) 'border-width': _comicWidths(f.borderWidth),
  },
  'border-radius': _px(f.radius),
  // The scrollbar and the grip of an editor stay inside its frame.
  if (f.ascii && f.multiline) ...{
    'display': 'block',
    'margin': '${_px(_cellHeight - 4)} ${_px(_cellWidth)}',
    'padding':
        'calc(${f.paddingY / 16}rem - ${_px(_cellHeight - 4)}) calc(${f.paddingX / 16}rem - ${_px(_cellWidth)})',
  } else
    'padding': f.ascii
        ? '${f.paddingY / 16}rem var(--field-side,${f.paddingX / 16}rem)'
        : '${f.paddingY / 16}rem ${f.paddingX / 16}rem',
  if (f.select) ...{
    'appearance': 'none',
    'padding-inline-end': f.ascii
        ? '4ch'
        : f.classic
        ? '24px'
        : f.comic || f.brutal
        ? '2.625rem'
        : f.neon
        ? '3.25rem'
        : f.studio
        ? '28px'
        : '2.5rem',
  },
  if (f.classic)
    if (f.multiline) ...{
      'border': '2px solid var(--field-state-edge,var(--edge-shade))',
      'border-image': 'var(--field-state-frame,var(--frame-well)) 2',
      'padding': '${_px(f.paddingY - 2)} ${_px(f.paddingX - 2)}',
      'box-shadow': 'none',
    } else ...{
      'box-shadow': 'var(--field-state-shadow,$_well)',
      '--field-well': 'calc(max(${f.height / 16}rem,var(--touch,0px)) - 4px)',
      '--field-rim': 'calc(2px - ${f.paddingX / 16}rem)',
    },
  if (f.brutal) ...{
    '--field-shadow': _color(f.shadowColor),
    '--field-shift': _px(f.shadowOffset),
    '--field-raised': _px(f.focusShadowOffset),
  },
  if (f.book && f.multiline) ...{
    '--ledger-rule': _color(f.palette.border),
    '--ledger-top': _rem(f.paddingY),
    '--ledger-paper': 'var(--field-state-fill,${_color(f.fill)})',
  },
  if (f.shadcn) 'box-shadow': 'var(--field-halo,0 1px 2px #0000000d)',
  '--field-hint': _color(f.hint),
  '--field-hint-weight': '${f.hintWeight}',
  ..._fieldInks(f),
};

Map<String, String> _fieldInks(a.FieldFace f) => {
  '--field-edge': _color(f.border),
  '--field-active': _color(f.focusBorder),
  '--field-focus': _color(f.ring),
  '--field-locked': _color(
    f.classic
        ? f.palette.card
        : f.studio
        ? f.palette.secondaryContainer
        : f.palette.muted,
  ),
};

/// A press that empties a field and leaves the focus in it.
h.EventCallback _clearing(a.VoidCallback clear) => (event) {
  browser.focusField(event);
  clear();
};

/// The raised cross that empties a Win95 field, inside its well.
h.Component _wellClear(
  String label,
  a.VoidCallback? clear, {
  Map<String, String> css = const {
    'align-self': 'stretch',
    'margin-block': '-2px',
  },
}) => _el(
  'button',
  attrs: {
    'type': 'button',
    'aria-label': label,
    'data-well-clear': '',
    if (clear == null) 'disabled': '',
  },
  css: css,
  events: {if (clear != null) 'click': _clearing(clear)},
  children: [
    _el('span', attrs: {'aria-hidden': 'true', 'data-win95-arrow': 'clear'}),
  ],
);

/// The frame around an editor and everything beside it. Win95 sinks it as one
/// well, the other families draw it as one input.
h.Component _fieldFrame(
  a.FieldFace f,
  a.ArcaneTheme theme,
  h.Component Function(a.Widget) render, {
  required a.Widget? lead,
  required a.Widget? tail,
  required h.Component editor,
}) => _el(
  'div',
  attrs: {if (lead != null || tail != null) 'data-frame': f.style.name},
  css: lead == null && tail == null
      ? _bare
      : {
          ..._fieldStyle(f),
          ..._grownMarks,
          'box-sizing': 'border-box',
          'display': 'flex',
          'align-items': 'center',
          'gap': f.classic
              ? '4px'
              : f.brutal || f.comic
              ? '10px'
              : f.studio
              ? '6px'
              : '8px',
          'padding-block': f.classic ? '2px' : '0',
          if (f.classic) 'padding-inline-start': '6px',
          // A button keeps an even margin to the frame.
          if (f.classic || tail is a.Button)
            'padding-inline-end': switch (f.style) {
              _ when tail is! a.Button => '6px',
              a.ButtonStyleId.neubrutalism || a.ButtonStyleId.neucomic => '4px',
              a.ButtonStyleId.win95 => '2px',
              a.ButtonStyleId.ascii ||
              a.ButtonStyleId.shadcn ||
              a.ButtonStyleId.studio => '1px',
              _ => '3px',
            },
        },
  events: {
    'click': (event) {
      final web.HTMLElement frame = event.currentTarget as web.HTMLElement;
      if ((event.target as web.Element).closest('button,a,input') == null) {
        (frame.querySelector('input') as web.HTMLElement?)?.focus();
      }
    },
  },
  children: [
    if (lead case final a.ArcaneGlyph glyph? when f.shadcn || f.studio)
      _glyph(glyph, theme, fit: 16)
    else if (lead != null)
      render(lead),
    _Kept(editor),
    if (tail case a.Button(icon: final a.ArcaneGlyph icon?, label: null)
        when f.classic && icon.name == a.ArcaneIcon.x().name)
      _wellClear(
        tail.accessibleName ?? 'Clear',
        tail.enabled ? tail.onPressed : null,
      )
    else if (tail != null)
      render(tail),
  ],
);

/// An editor inside a frame that something else draws.
const Map<String, String> _frameless = <String, String>{
  'min-height': '0',
  'border': 'none',
  'border-radius': '0',
  'box-shadow': 'none',
  'background': 'transparent',
};

/// The editor within a [_fieldFrame].
Map<String, String> _frameEditor(a.FieldFace f) => {
  ..._frameless,
  'flex': '1 1 0',
  'align-self': 'stretch',
  // The browser hangs its stepper by the way a height is given.
  'height': f.brutal || f.book ? '100%' : 'auto',
  'min-width': '0',
  'padding': f.classic ? '0 4px' : '0',
  // The editor covers the edges of its well, which paints them behind it.
  if (f.classic) 'margin-block': '-2px',
  // Taps on the wider NeuComic frame count too, or a finger misses 44px.
  if (f.comic) 'margin-block': '-2px -3px',
};

/// [maxWidth] is the most the editor takes, which the printed frame follows.
h.Component _fieldShell(a.FieldFace? f, h.Component field, double? maxWidth) {
  if (f == null || (!f.ascii && !f.select)) return field;
  return _el(
    'div',
    classes: f.ascii ? 'au-terminal-field' : 'au-picker',
    attrs: {if (f.ascii && f.select) 'data-opens': ''},
    css: {
      'position': 'relative',
      if (f.ascii && maxWidth != null)
        'max-width': _px(maxWidth + 2 * _cellWidth),
      '--field-mark': _color(
        f.ascii
            ? f.palette.primary
            : f.neon
            ? f.palette.ring
            : f.palette.mutedForeground,
      ),
      if (f.neon) '--field-cell': _color(f.palette.border),
      if (f.ascii) '--field-active': _color(f.palette.secondaryForeground),
    },
    children: [
      field,
      if (f.ascii) _cellOverlay(),
      if (f.classic && f.select)
        _el('span', attrs: {'aria-hidden': 'true', 'data-win95-arrow': 'down'}),
    ],
  );
}

String _fieldMask(
  _Mark? mark, {
  _Rule rule = _Rule.single,
  bool brackets = false,
}) => _cellMask(
  _cellFrame(
    corner: _Corner.square,
    rule: rule,
    mark: mark,
    brackets: brackets,
  ),
);

const String _shadcnField =
    '.arcane-ui :is([data-field=shadcn] :is(input:not([data-frame]>*),textarea,'
    '[data-select-trigger],[data-frame]),[data-picker-trigger=shadcn])';

const String _ruledControl =
    ':is(input:not([type=checkbox],[type=radio],[type=range]),textarea,button[aria-haspopup])';

/// Ruled controls in [state], and the frames that draw the rule for theirs.
String _ruled([String state = '']) =>
    '.arcane-ui [data-field=minimalism] :is(:not([data-frame])>$_ruledControl$state,'
    '[data-frame]:has(>$_ruledControl$state))';

final _fieldCss =
    '''
.arcane-ui [data-field]{max-width:100%;min-width:0}
/* Share remaining width evenly after reserving the intrinsic label width. */
.arcane-ui [data-orientation=horizontal]>.field-layout[data-auto-label]{display:flex}
@container (min-width:28rem){
  .arcane-ui [data-orientation=responsive]>.field-layout[data-auto-label]{display:flex}
}
.arcane-ui .field-layout[data-auto-label]>:first-child:not(:only-child){flex:auto;overflow-wrap:anywhere}
/* An editor needs more of a narrow row than a mark. */
.arcane-ui .field-layout[data-auto-label]>:last-child{flex:1 1 0%;min-width:min(40%,12rem)}
.arcane-ui .field-layout[data-auto-label][data-baseline]>:last-child{min-width:min(55%,12rem)}
.arcane-ui .field-layout[data-auto-label=minimalism]{column-gap:12px}
.arcane-ui [data-field] :is(input,textarea,[data-select-trigger]):focus{
  outline:none;--field-state-edge:var(--field-active)
}
.arcane-ui [data-field] :is(input,textarea)::placeholder{color:var(--field-hint);font-weight:var(--field-hint-weight)}
.arcane-ui [data-field] :is(input,textarea,[data-select-trigger]):disabled{opacity:var(--field-off,.55);cursor:not-allowed}
.arcane-ui [data-field] :is(input,textarea)[readonly]:enabled{--field-state-fill:var(--field-locked);border-style:dashed}
/* An error thickens the edge as well as coloring it. */
.arcane-ui :is([data-field] :is(input,textarea,[data-select-trigger]),[aria-haspopup=dialog])[aria-invalid=true]{
  --field-state-edge:var(--danger);--field-state-shadow:inset 0 0 0 2px var(--danger)
}
.arcane-ui :is(input,textarea,select,[data-select-trigger],[aria-haspopup=dialog])[aria-invalid=true]:where(:not([data-choice],[type=range])){
  --control-hover:0 0 0 1px var(--danger);--control-pressed:var(--control-hover);
  border-color:var(--danger);box-shadow:var(--control-hover)
}
.arcane-ui [data-field=ascii] [aria-invalid=true]{--control-hover:none;box-shadow:none}
$_shadcnField:hover:not(:disabled,:has(>:disabled)){--field-state-edge:color-mix(in srgb,var(--field-edge) 60%,var(--ink))}
$_shadcnField[aria-expanded=true]{--field-state-edge:var(--field-active)}
$_shadcnField:is([aria-invalid=true],:has(>[aria-invalid=true])){
  --field-state-edge:var(--danger);--field-halo:0 0 0 3px color-mix(in srgb,var(--danger) 24%,transparent)
}
$_shadcnField:is(:focus,:focus-within){
  outline:none;--field-state-edge:var(--field-active);
  --field-halo:0 1px 2px #0000000d,0 0 0 3px color-mix(in srgb,var(--field-focus) 50%,transparent)
}
$_shadcnField:is([aria-invalid=true],:has(>[aria-invalid=true])):is(:focus,:focus-within){
  --field-state-edge:var(--danger);
  --field-halo:inset 0 0 0 1px var(--danger),0 0 0 3px color-mix(in srgb,var(--danger) 50%,transparent)
}
.arcane-ui [data-field=shadcn] [readonly]:enabled{border-style:solid}
.arcane-ui [data-field=shadcn] [data-frame]>:is(:first-child,:last-child):not(input){flex:none}
.arcane-ui [data-field=shadcn] [data-frame]>:first-child:not(input),.arcane-ui [data-field=shadcn] [data-frame]>span:last-child{color:var(--field-hint)}
.arcane-ui [data-field=shadcn] input:not(:hover,:focus)::-webkit-inner-spin-button{opacity:0}
@media (pointer:coarse){
  /* Keep iOS from zooming focused editors. The original single-line
     controls use a fixed 20px line even when their touch text grows. */
  .arcane-ui :is([data-field=minimalism] input:not([data-digit]),[data-field=minimalism] textarea,[data-field=shadcn] :is(input,textarea)){
    font-size:1rem!important;line-height:1.25rem!important
  }
  .arcane-ui [data-field=minimalism] :is([data-select-trigger],[data-picker-trigger]){
    font-size:1rem!important
  }
  .arcane-ui :is([data-field=shadcn] [data-select-trigger],[data-picker-trigger=shadcn]){
    font-size:1rem!important;line-height:1.25rem!important
  }
  .arcane-ui [data-field=neon] :is(input:not([data-digit],[data-code] *),textarea),
  .arcane-ui [data-field=win95] :is(input:not([data-digit]),textarea),
  .arcane-ui [data-combobox-popup] input{
    font-size:1rem!important
  }
}
.arcane-ui [data-field-action]{display:flex;align-items:center}
.arcane-ui [data-field-action]>:first-child{
  display:flex;flex-direction:column;flex:0 99 var(--editor-width);min-width:min(6rem,50%)
}
/* Losing a fraction of a pixel would already break the only word of a button. */
.arcane-ui [data-field-action]>:nth-child(2){flex-shrink:0;max-width:calc(100% - 7rem)}
/* The width of the skin assumes desktop glyphs. */
@media (pointer:coarse){.arcane-ui [data-field-action]>:first-child{flex-basis:auto}}
.arcane-ui [data-field-action=fill]>:first-child{flex:1}
.arcane-ui [data-field=win95] :is(input,textarea,[data-select-trigger]):focus{outline:1px dotted currentColor;outline-offset:-4px}
/* A closed list shows its focus on the value, also on the prompt of an empty one. */
.arcane-ui [data-picker-trigger=win95]:focus{outline:none;--field-state-ink:var(--pick-ink)}
.arcane-ui [data-picker-trigger=win95]:focus>:first-child{
  background:var(--pick);color:var(--pick-ink);outline:1px dotted var(--pick-ink);outline-offset:-1px
}
/* The buttons of a field reach the rim of its well. */
.arcane-ui [data-field=win95] input::-webkit-inner-spin-button{height:var(--field-well);margin-inline-end:var(--field-rim);background-size:100% 100%}
.arcane-ui [data-field=win95] input::-webkit-calendar-picker-indicator{width:calc(1rem + 1px);height:var(--field-well);margin-inline-end:var(--field-rim);background-size:100% 100%}
/* A dialog that a pointer opened still shows which of its lists has the focus. */
.arcane-ui :is([data-field=arcane],[data-field=knowledgeBase]) :is(input,textarea,[data-select-trigger]):focus-visible,
.arcane-ui dialog :is([data-field=arcane],[data-field=knowledgeBase]) [data-select-trigger]:focus,
.arcane-ui :is([data-frame=arcane],[data-frame=knowledgeBase]):has(>input:focus-visible){
  outline:2px solid var(--field-focus);outline-offset:2px
}
/* The frame around an editor and its mark takes over the states of the editor. */
.arcane-ui [data-field]:not([data-field=win95]) [data-frame]>input:is(:focus,:focus-visible){outline:none}
.arcane-ui [data-field]:not([data-field=win95]) :is([data-frame]>input,[data-parts] input)::-webkit-search-cancel-button,
.arcane-ui [data-field=win95] [data-frame]>input:not(:last-child)::-webkit-search-cancel-button{display:none}
.arcane-ui [data-frame]:has(>input:disabled){opacity:var(--field-off,.55);cursor:not-allowed}
.arcane-ui [data-field] [data-frame]>input:disabled{opacity:1}
.arcane-ui :is([data-frame],[data-code=win95]):has(>input[readonly]:enabled){--field-state-fill:var(--field-locked)}
.arcane-ui :is([data-frame=arcane],[data-frame=knowledgeBase]):focus-within{--field-state-edge:var(--field-active)}
.arcane-ui [data-frame]:has(>input[aria-invalid=true]){--field-state-edge:var(--danger)}
.arcane-ui :is([data-frame=arcane],[data-frame=knowledgeBase]):has(>input[aria-invalid=true]){box-shadow:0 0 0 1px var(--danger)}
.arcane-ui .au-terminal-field>[data-ascii-frame]{--frame:${_fieldMask(_Mark.tick)};color:var(--muted)}
.arcane-ui .au-terminal-field:where(:has(:enabled)):hover>[data-ascii-frame]{color:var(--ink)}
.arcane-ui .au-terminal-field:has([readonly]:enabled)>[data-ascii-frame]{--frame:${_fieldMask(_Mark.equal)}}
.arcane-ui .au-terminal-field:focus-within>[data-ascii-frame]{--frame:var(--cells-twin);color:var(--field-active)}
.arcane-ui .au-terminal-field:has(:disabled)>[data-ascii-frame]{--frame:${_fieldMask(_Mark.cross, rule: _Rule.dashed)}}
.arcane-ui .au-terminal-field:has([aria-invalid=true])>[data-ascii-frame]{--frame:${_fieldMask(_Mark.alert)};color:var(--danger)}
.arcane-ui .au-terminal-field:focus-within:has([aria-invalid=true])>[data-ascii-frame]{--frame:${_fieldMask(_Mark.alert, rule: _Rule.twin)}}
.arcane-ui .au-terminal-field :is(input,textarea,button):disabled{opacity:1!important;color:var(--muted)!important}
/* One frame around a code, ruled into a cell for each digit. */
.arcane-ui .au-terminal-field:has(>:is([data-code-fields],[autocomplete=one-time-code])):not(:focus-within,:has(:disabled,[aria-invalid=true]))>[data-ascii-frame]{--frame:var(--cells-square)}
.arcane-ui .au-terminal-field:has(>[data-code-fields]){width:fit-content;max-width:100%}
.arcane-ui .au-terminal-field [data-code-fields]>*{position:relative;padding-inline:0}
.arcane-ui .au-terminal-field [data-code-fields]>*+:not([aria-hidden])::before{
  content:"";position:absolute;inset-block:9px;inset-inline-start:-1px;border-inline-start:1.5px solid var(--muted);pointer-events:none
}
.arcane-ui .au-terminal-field [data-digit]:focus{
  background:linear-gradient(var(--field-focus) 0 0) center/calc(100% - 8px) calc(100% - 32px) no-repeat!important
}
.arcane-ui .au-terminal-field :is(input,textarea):not([data-parts] *,[data-digit]){max-width:100%;caret-color:var(--field-mark)}
.arcane-ui .au-terminal-field input:not([data-parts] *,[data-digit]){display:inline-block}
/* Icons and units share the frame of the field they belong to. */
.arcane-ui .au-terminal-field>[data-parts]{padding-inline:2ch;--field-side:0px}
.arcane-ui .au-terminal-field:has(:disabled)>span *{color:var(--muted)!important}
.arcane-ui .au-picker::after{
  content:"${a.ArcaneIcon.chevronDown().character}" / "";position:absolute;inset-inline-end:14px;top:50%;
  width:1rem;height:1rem;transform:translateY(-50%);pointer-events:none;
  font:1rem/1 ArcaneLucide;color:var(--field-mark)
}
.arcane-ui .au-picker:has([data-select-trigger]:disabled)::after{opacity:.55}
.arcane-ui [data-list-clear]{
  --control-hover:none;--control-pressed:none;color:var(--muted);border-radius:6px;outline-offset:-4px
}
.arcane-ui [data-list-clear]:enabled:is(:hover,:active){color:var(--ink)}
.arcane-ui :is([data-field=minimalism],[data-field=neucomic],[data-field=neubrutalism]) .au-picker::after{color:var(--ink)}
.arcane-ui [data-field=minimalism] .au-picker::after{inset-inline-end:8px}
.arcane-ui [data-field=neucomic] .au-picker::after{inset-inline-end:16px}
.arcane-ui [data-field=neubrutalism] .au-picker::after{inset-inline-end:17px}
/* What opens a list keeps only the two ends of the frame. */
.arcane-ui [data-opens]>[data-ascii-frame]{--frame:var(--cells-ends);color:var(--field-mark)}
.arcane-ui [data-opens]:focus-within>[data-ascii-frame],
.arcane-ui [data-opens]:has([aria-expanded=true])>[data-ascii-frame]{--frame:${_fieldMask(null, rule: _Rule.twin, brackets: true)};color:var(--field-active)}
.arcane-ui [data-opens]:has([aria-expanded]:disabled)>[data-ascii-frame]{--frame:${_fieldMask(null, rule: _Rule.dashed, brackets: true)};color:var(--muted)}
.arcane-ui [data-opens]:has([aria-invalid=true])>[data-ascii-frame]{--frame:${_fieldMask(_Mark.alert, brackets: true)}}
.arcane-ui [data-opens]:focus-within:has([aria-invalid=true])>[data-ascii-frame]{--frame:${_fieldMask(_Mark.alert, rule: _Rule.twin, brackets: true)}}
.arcane-ui [data-opens]:not([data-picker])::after{
  content:"⌄" / "";position:absolute;inset-inline-end:2ch;top:50%;translate:0 -50%;
  font:1rem/1 var(--font-art);color:var(--muted);pointer-events:none
}
.arcane-ui [data-field=win95] .au-picker::after{content:none}
/* The arrow of a combo box is a button of its own inside the well. */
.arcane-ui{--well-button:calc(1rem + 1px + var(--touch)/4)}
.arcane-ui [data-win95-arrow]{
  flex:none;align-self:stretch;width:var(--well-button);display:grid;place-items:center;
  background:var(--surface);color:var(--ink);box-shadow:var(--bevel-window)
}
.arcane-ui .au-picker > [data-win95-arrow]{
  position:absolute;top:2px;bottom:2px;inset-inline-end:2px;pointer-events:none
}
.arcane-ui [data-win95-arrow]::after{
  content:"";width:16px;height:16px;width:$_wholeMark;height:$_wholeMark;
  background:currentColor;mask:${_pixelMask(_arrowDown)};mask-size:100%
}
.arcane-ui [data-win95-arrow=clear]::after{mask-image:${_pixelImage(16, 16, '<path d="$_crossGlyph"/>')}}
.arcane-ui :is([data-frame=win95],[data-turn]) svg[data-pixels]{width:$_wholeMark;height:$_wholeMark}
.arcane-ui button:enabled:active>[data-win95-arrow],
.arcane-ui .au-picker:has([data-select-trigger]:enabled:active)>[data-win95-arrow]{box-shadow:inset 0 0 0 1px var(--edge-shade);padding:1px 0 0 1px}
.arcane-ui .au-picker:has([data-select-trigger]:disabled)>[data-win95-arrow],
.arcane-ui button:disabled>[data-win95-arrow]{color:var(--choice-disabled);filter:none}
/* A press may land beside the face of a clear button, over the end of the value. */
.arcane-ui [data-well-clear]{
  flex:none;display:flex;justify-content:flex-end;width:max(var(--well-button),24px,var(--touch));
  min-width:0;min-height:0;padding:2px 0;border:0;background:transparent;
  --control-hover:none;--control-pressed:none
}
.arcane-ui [data-well-clear]:focus-visible{outline:none}
.arcane-ui [data-well-clear]:focus-visible>span{outline:1px dotted currentColor;outline-offset:-4px}
.arcane-ui [data-field=win95] :is([data-frame],[data-code=win95]):has(>input:disabled){--field-state-fill:var(--surface);--field-state-ink:var(--choice-disabled)}
.arcane-ui [data-field=win95] :is([data-frame],[data-code=win95]):has(>[aria-invalid=true]){--field-state-shadow:inset 0 0 0 2px var(--danger)}
.arcane-ui [data-field=win95] [data-code=win95]>input:focus{outline:none}
.arcane-ui [data-code=win95]:focus-within>[data-code-caret]{outline:1px dotted currentColor;outline-offset:-4px}
/* A ruled field has no frame. Its uprights rise around the text on focus. */
${_ruled()}{
  --field-paint:linear-gradient(var(--field-line),var(--field-line));--field-rise:var(--field-rest);
  background-image:var(--field-paint),linear-gradient(var(--field-line),var(--field-line)),linear-gradient(var(--field-line),var(--field-line));
  background-repeat:no-repeat;background-position:0 100%,0 100%,100% 100%;
  background-size:100% var(--field-foot,var(--field-weight,1px)),var(--field-weight,1px) var(--field-rise),var(--field-weight,1px) var(--field-rise);
  box-shadow:none
}
${_ruled(':is(:focus,[aria-expanded=true])')}{
  --field-state-edge:var(--field-active);--field-weight:2px;--field-rise:100%;outline:none
}
${_ruled('[aria-invalid=true]')}{--field-state-edge:var(--danger);--field-weight:2px}
${_ruled(':disabled')}{--field-paint:repeating-linear-gradient(90deg,var(--field-line) 0 2px,transparent 2px 5px);--field-rise:0}
${_ruled('[readonly]:enabled')}{
  --field-state-fill:transparent;--field-rise:0;--field-foot:4px;
  --field-paint:linear-gradient(var(--field-line) 1px,transparent 1px 3px,var(--field-line) 3px)
}
${_ruled('[readonly]:enabled:focus')}{--field-state-fill:var(--field-locked)}
${_ruled(':autofill')}{
  box-shadow:inset 0 calc(-1*var(--field-weight,1px)) var(--field-line),inset 0 0 0 100vmax var(--autofill)!important
}
@media (hover:hover){
  ${_ruled(':enabled:not(:focus,[aria-expanded=true])')}:hover{--field-state-fill:var(--field-hover)}
}
@media (prefers-reduced-motion:no-preference){
  ${_ruled()}{transition:background-size var(--transition-fast),background-color var(--transition-fast)}
}
@media (forced-colors:active){${_ruled()}{background-image:none;border-bottom:1px solid!important}}
.arcane-ui .field-note{color:var(--note-ink);font-size:var(--note-size);font-weight:var(--note-weight);font-style:var(--note-style);line-height:var(--note-line)}
.arcane-ui .field-note[role=alert]{color:var(--danger)}
''';

/// The prompt of a picker without a choice, drawn like a placeholder.
Map<String, String> _hintInk(a.FieldFace? f) => f == null
    ? const {'color': 'var(--muted)'}
    : const {
        'color': 'var(--field-state-ink,var(--field-hint))',
        'font-weight': 'var(--field-hint-weight)',
      };

/// A picker with its extra actions and its error below it.
Map<String, String> _pickerStack(a.PickerFace face, double gap) {
  final a.FieldFace f = face.field;
  return {
    'display': 'flex',
    'flex-direction': 'column',
    'align-items': 'flex-start',
    'min-width': '0',
    // The other families keep a button as far off as an error.
    'gap': _px(
      f.ascii || f.classic || f.brutal
          ? gap
          : a.PickerFace.spacing(face, note: true),
    ),
  };
}

/// The attributes of a trigger, described by its field and the note below it.
Map<String, String> _pickerAttributes(
  a.ArcaneFieldScope? scope,
  a.ChoiceTrigger trigger,
  String? noteId,
) {
  final List<String> notes = [
    ...?scope?.describedByIds,
    if (trigger.note != null) ?noteId,
    ?trigger.describedBy,
  ];
  return {
    ..._fieldAttributes(scope, trigger.id),
    if (trigger.invalid) 'aria-invalid': 'true',
    if (notes.isNotEmpty) 'aria-describedby': notes.join(' '),
  };
}

a.Widget _pickerNote(a.Widget part, String id) => switch (part) {
  a.ArcaneFieldError() => a.ArcaneFieldError(part.message, id: id),
  a.ArcaneFieldDescription(:final String text) => a.ArcaneFieldDescription(
    text,
    id: id,
  ),
  _ => part,
};

/// A picker whose panel is a dialog of the page instead of a popup beside it.
h.Component _pickerField(PickerControl control, _Host host) =>
    _WithId(host, (fallback, _) {
      final String noteId = '${control.panel.id ?? fallback}-note';
      return host.render(
        a.Collection(
          gap: control.gap,
          children: [
            for (final a.Widget part in control.children)
              part is a.ChoiceTrigger
                  ? _NoteScope(noteId, child: part)
                  : _pickerNote(part, noteId),
          ],
        ),
      );
    });

/// Tells a trigger the id of the note below it.
class _NoteScope extends a.InheritedWidget {
  final String id;
  const _NoteScope(this.id, {required super.child});

  @override
  bool updateShouldNotify(_NoteScope oldWidget) => id != oldWidget.id;
}

h.Component _triggerLabel(a.ChoiceTrigger trigger) => trigger.ownDirection
    ? _el('bdi', children: [h.Component.text(trigger.label!)])
    : h.Component.text(trigger.label!);

h.Component _pickerTrigger(
  a.ChoiceTrigger control,
  a.PickerFace face,
  a.ArcaneTheme theme,
  Map<String, String> attrs, {
  String? popupId,
  a.VoidCallback? toggle,
}) {
  final f = face.field;
  final off = !control.enabled;
  final clear = face.clear;
  final terminalDate = f.ascii && face.date;
  final printDate = face.date && (f.comic || f.brutal);
  final marker = _el(
    'span',
    attrs: {'aria-hidden': 'true', if (f.classic) 'data-win95-arrow': 'down'},
    css: f.classic
        ? null
        : {
            'font-family': face.iconFont ? 'ArcaneLucide' : _family(f.font),
            'font-size': _markSize(face.iconSize, theme),
            'line-height': '1',
            'font-weight': 'normal',
            if (face.baselineIcon) 'display': 'inline-block',
            // A narrow button would shrink its mark until it crosses the edge.
            'flex': 'none',
            'color': _color(face.iconInk),
            // The clear button draws the mark, so that it can change with it.
            if (f.comic && clear != null) 'visibility': 'hidden',
            if (f.neon) ...{
              'align-self': 'stretch',
              'display': 'grid',
              'place-items': 'center',
              'width': '2.5rem',
              'border-inline-start': '1px solid ${_color(f.palette.border)}',
            },
          },
    children: [if (!f.classic) h.Component.text(face.glyph)],
  );
  return _el(
    'div',
    css: {
      'display': 'flex',
      'flex-direction': 'column',
      'align-items': 'flex-start',
      'width': '100%',
      'gap': _px(face.gap),
    },
    children: [
      if (face.caption != null)
        _el(
          'span',
          css: {
            'font-family': _family(f.labelFont),
            'font-size': _rem(f.labelSize),
            'line-height': '${f.labelLineHeight / f.labelSize}',
            'font-weight': '${f.labelWeight}',
            'letter-spacing': _px(f.labelTracking),
            'color': _color(f.ink),
          },
          children: [h.Component.text(face.caption!)],
        ),
      _el(
        'div',
        classes: f.ascii ? 'au-terminal-field' : null,
        attrs: {
          if (f.ascii || f.ruled) 'data-field': f.style.name,
          if (f.ascii) ...{'data-opens': '', 'data-picker': ''},
        },
        css: {
          ..._grownMarks,
          if (f.ascii) ...{
            '--field-mark': _color(f.palette.primary),
            '--field-active': _color(f.palette.secondaryForeground),
          },
          'position': 'relative',
          'max-width': f.classic && face.date ? 'min(100%,15rem)' : '100%',
          if (!terminalDate) 'width': '100%',
        },
        children: [
          _el(
            'button',
            attrs: {
              ...attrs,
              'type': 'button',
              'aria-haspopup': 'dialog',
              'data-picker-trigger': f.style.name,
              if (popupId != null) 'data-combobox-trigger': '',
              if (face.date) 'data-date-trigger': f.style.name,
              'aria-expanded': '${control.expanded}',
              'aria-label': control.accessibleName!,
              if (control.expanded)
                'aria-controls': ?(popupId ?? control.dialogId),
              if (off) 'disabled': '',
            },
            css: {
              ..._fieldStyle(f),
              'display': 'flex',
              'align-items': 'center',
              'justify-content': 'space-between',
              'width': '100%',
              'height': 'auto',
              'min-height': 'max(${_px(f.height)},var(--touch,0px))',
              'padding': f.ascii
                  ? '0 2ch'
                  : f.classic
                  ? '2px 2px 2px 6px'
                  : f.neon
                  ? '0'
                  : '0 ${_px(face.padding)}',
              if (f.neon) 'padding-inline-start': _px(face.padding),
              'gap': f.ascii
                  ? '1ch'
                  : f.classic
                  ? '4px'
                  : printDate
                  ? '12px'
                  : '8px',
              'font-size': _rem(f.fontSize),
              'font-weight': '${face.weight}',
              if (f.ascii) 'background': _color(face.fill),
              'text-align': 'start',
            },
            events: {
              if (!off) 'click': (_) => (toggle ?? control.onPressed)?.call(),
            },
            children: [
              if (control.empty)
                _el(
                  'span',
                  css: {
                    'flex': '1 1 auto',
                    ..._hintInk(f),
                    'overflow-wrap': 'anywhere',
                  },
                  children: [_triggerLabel(control)],
                )
              else
                _oneLine(
                  control.label!,
                  words: _triggerLabel(control),
                  css: const {'flex': '1 1 auto'},
                ),
              if (f.classic && clear != null)
                _el(
                  'span',
                  css: {
                    'flex': 'none',
                    'width': 'calc(var(--well-button) - 4px)',
                  },
                ),
              if (face.clearsList)
                _el(
                  'span',
                  css: {
                    'width':
                        'max(${f.studio ? '1' : '1.25'}rem,var(--touch,0px) - 16px)',
                  },
                ),
              // Inline date icons follow the button text baseline.
              if (face.baselineIcon)
                _el('span', css: const {'flex': 'none'}, children: [marker])
              else
                marker,
            ],
          ),
          if (clear != null && f.classic)
            _wellClear(
              face.clearLabel,
              off ? null : clear,
              css: const {
                'position': 'absolute',
                'inset-block': '0',
                'inset-inline-end': 'calc(2px + var(--well-button))',
              },
            )
          else if (clear != null)
            _el(
              'button',
              attrs: {
                'type': 'button',
                'aria-label': face.clearLabel,
                'data-clear': f.style.name,
                if (face.clearsList) 'data-list-clear': '',
                if (off) 'disabled': '',
              },
              css: {
                'position': 'absolute',
                'top': '0',
                'bottom': '0',
                'inset-inline-end': !face.clearsList
                    ? '0'
                    : f.studio
                    ? 'calc(1rem + 9px)'
                    : 'calc(1rem + 16px)',
                'width': face.clearsList
                    ? 'max(${f.studio ? '1.5' : '1.75'}rem,var(--touch,0px))'
                    : 'max(2.25rem,var(--touch,0px))',
                'min-width': '0',
                'min-height': '0',
                'background': 'transparent',
                'border': 'none',
                'padding': '0',
                if (f.comic)
                  'font': '${_markSize(face.iconSize, theme)}/1 ArcaneLucide',
              },
              events: {if (!off) 'click': _clearing(clear)},
              children: [
                if (f.comic) h.Component.text(face.glyph),
                if (face.clearsList) _glyph(a.ArcaneIcon.x(), theme, fit: 16),
              ],
            ),
          if (f.ascii) _cellOverlay(),
        ],
      ),
    ],
  );
}
