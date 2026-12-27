part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

const String _studioTriggers = '[data-picker-trigger=studio]';

/// Everything that holds a value and has the edge of a field to itself.
const String _studioFields =
    '.arcane-ui :is([data-field=studio] :is(input:not([data-frame]>*),textarea,[data-select-trigger]),'
    '[data-picker-trigger=studio])';

/// Flat fills that answer at once, 1px rules and one blue line for whatever is
/// current. The measures come from the inline styles of each part.
const String _studioCss =
    '''
/* Buttons, toggles and rows bring their own fills. */
.arcane-ui :is([data-toggle=studio],[data-tab=studio],[data-sort=studio],[data-calendar=studio],[data-disclosure=studio],[data-card-style=studio],$_studioTriggers){
  --control-hover:none;--control-pressed:none
}
.arcane-ui [data-button-style=studio][data-arcane-control=ghost],.arcane-ui [data-sort=studio],
.arcane-ui :is([data-tab=studio],[data-toggle=studio],[data-sidebar-item=studio],[data-disclosure=studio],[data-calendar=studio]){--control-focus-offset:-2px}
/* On its own blue a ring stands outside, or inside in the ink of the label. */
.arcane-ui [data-calendar=studio][aria-pressed=true]{--control-focus-offset:1px}
.arcane-ui [data-toggle=studio][data-joined][aria-pressed=true]{--control-focus:2px solid currentColor;--control-focus-offset:-3px}
/* The button of an open menu or panel stays lit. */
.arcane-ui [data-button-style=studio][aria-expanded=true]:enabled{
  --button-hover-fill:var(--button-held-fill)!important;--button-hover-ink:var(--button-held-ink)!important;
  background-color:var(--button-held-fill)!important;color:var(--button-held-ink)!important
}

/* What opens over the page appears. */
@keyframes arcane-float-enter{from{opacity:0}}
@media(prefers-reduced-motion:no-preference){
  .arcane-ui [popover]:is([data-tip=studio],[data-floating-style=studio],[data-menu-style=studio],[data-date-popup=studio]){
    animation:arcane-float-enter var(--transition-slow)
  }
}

/* The switch that names both of its states. */
.arcane-ui [data-switch]{
  --tall:max(var(--c-h),min(var(--touch),36px));
  position:relative;box-sizing:border-box;flex:none;display:inline-grid;grid-template-columns:1fr 1fr;
  min-height:var(--tall);line-height:1.5;margin-block:calc((1lh - var(--tall))/2);cursor:inherit
}
.arcane-ui [data-half]{
  position:relative;box-sizing:border-box;display:grid;place-content:center;justify-items:center;
  padding:0 8px;line-height:1;white-space:nowrap
}
/* The bold copy holds the width, so the halves keep still when they change. */
.arcane-ui [data-half]::after{content:attr(data-name) / "";height:0;overflow:hidden;visibility:hidden;font-weight:600}
/* The press area reaches past the drawing. */
.arcane-ui [data-half]::before{content:"";position:absolute;inset:min(-3px,(var(--tall) - 4px - var(--touch))/2) -2px}
.arcane-ui [data-switch]>input[role=switch]{
  position:absolute;inset:0;width:100%;height:100%;margin:0;opacity:0;appearance:none;pointer-events:none
}
.arcane-ui [data-switch]:has(:focus-visible){outline:2px solid var(--ring);outline-offset:1px}
.arcane-ui .check:has([data-switch]>:disabled){opacity:.5;cursor:not-allowed}
@media(hover:hover){
  .arcane-ui .check:hover>[data-switch]:has(:enabled){border-color:var(--half-edge)!important}
  .arcane-ui .check:hover>[data-switch]:has(:enabled):not(:has(>[data-half]:hover))>[data-half],
  .arcane-ui [data-switch]:has(:enabled)>[data-half]:hover{background:var(--half-hover)!important}
}
.arcane-ui .check:active>[data-switch]:has(:enabled):not(:has(>[data-half]:active))>[data-half],
.arcane-ui [data-switch]:has(:enabled)>[data-half]:active{background:var(--half-held)!important}

/* Choices answer in the box. */
@media(hover:hover){
  .arcane-ui .check:hover>input[data-choice=studio]:enabled,.arcane-ui input[data-choice=studio]:enabled:hover{border-color:var(--ring)}
  .arcane-ui label.check[data-option]:has(>input[data-choice=studio]:enabled:not(:checked)):hover{
    border-color:var(--option-edge,var(--field-edge,var(--c-edge)))!important;background:var(--studio-hover)!important
  }
}
.arcane-ui label.check[data-option]:has(>input[data-choice=studio]:enabled:not(:checked)):active{background:var(--studio-held)!important}
.arcane-ui .check:active>input[data-choice=studio]:enabled:not(:checked){background:var(--choice-held)}
/* A title beside a switch stands on the middle of it. */
.arcane-ui [data-leads]:has(>[data-switch])+*{margin-block-start:calc((var(--studio-row) - 2px - 1lh)/2)}
/* A wrong choice has an edge of two pixels, like a wrong field. */
.arcane-ui [role=radiogroup][aria-invalid=true] input[data-choice=studio]{border-color:var(--danger);box-shadow:0 0 0 1px var(--danger)}
.arcane-ui [data-switch]:has([aria-invalid=true]){box-shadow:0 0 0 1px var(--danger)}

/* Figures line up where they are typed, picked or counted. */
$_studioFields,.arcane-ui :is([data-calendar=studio],[data-values=studio]){font-variant-numeric:tabular-nums}
/* A field in use thickens its edge to two pixels of blue. */
$_studioFields:focus-visible,.arcane-ui [data-frame=studio]:has(>input:focus-visible){outline:1px solid var(--field-focus);outline-offset:0}
$_studioFields:is(:focus,[aria-expanded=true]),.arcane-ui [data-frame=studio]:focus-within{--field-state-edge:var(--field-active)}
/* A wrong value keeps its red edge, and the ring goes around both. */
$_studioFields[aria-invalid=true],.arcane-ui [data-frame=studio]:has(>input[aria-invalid=true]){--field-state-edge:var(--danger);box-shadow:0 0 0 1px var(--danger)}
$_studioFields[aria-invalid=true]:focus-visible,.arcane-ui [data-frame=studio]:has(>input[aria-invalid=true]:focus-visible){outline-width:2px;outline-offset:2px}
.arcane-ui [data-field=studio] input::-webkit-search-cancel-button{display:none}
.arcane-ui [data-field=studio] .au-picker::after{inset-inline-end:7px}
.arcane-ui [data-field=studio] input:not(:hover,:focus)::-webkit-inner-spin-button{opacity:0}
@media(hover:hover){
  .arcane-ui [data-field=studio] :is(input,textarea,[data-select-trigger]):enabled:hover:not([readonly],[aria-invalid=true],:focus),
  .arcane-ui [data-frame=studio]:hover:not(:focus-within,:has(>:is(:disabled,[readonly],[aria-invalid=true]))),
  .arcane-ui $_studioTriggers:enabled:hover:not([aria-invalid=true],[aria-expanded=true]){--field-state-edge:var(--muted)}
}
/* iOS zooms into an editor with smaller type. */
@media(pointer:coarse){
  $_studioFields,.arcane-ui :is([data-frame=studio],[data-menu-style=studio],[data-command-style=studio]) input,
  /* The controls beside it keep up. The foot of a page and a message hold no editor. */
  .arcane-ui :is([data-button-style=studio],[data-toggle=studio],[data-switch]>[data-half]):not(:is(footer,[data-alert],[role=alert],[role=status]) *){font-size:1rem!important}
  /* The frame of a finger is high, so its words are not smaller than those before it. */
  .arcane-ui :is([data-alert],[role=alert],[role=status]) [data-button-style=studio]{font-size:inherit!important}
  .arcane-ui [data-menu-style=studio] [role=option]{font-size:1rem!important}
}

/* Bars of tabs stand on one rule. The current tab opens to the page. */
@media(hover:hover){.arcane-ui [data-tab=studio]:enabled:hover{background-color:var(--tab-hover)!important;color:var(--ink)!important}}
.arcane-ui [data-tab=studio]:enabled:is(:active,[data-arcane-held]){background-color:var(--tab-held)!important}
.arcane-ui [data-sidebar-item=studio]:not(:disabled):is(:active,[data-arcane-held]){background:var(--sidebar-held)!important}
.arcane-ui button[data-disclosure=studio]:is(:active,[data-arcane-held]){background-color:var(--disclosure-held)!important}
.arcane-ui [data-toggle][data-toggle=studio]:enabled:is(:active,[data-arcane-held]){background-color:var(--toggle-held)!important}
@media(hover:hover){.arcane-ui [data-calendar=studio]:enabled:hover{background:var(--day-hover)!important;color:var(--day-hover-ink)!important}}
.arcane-ui [data-calendar=studio]:enabled:is(:active,[data-arcane-held]){background:var(--day-held)!important;color:var(--day-held-ink)!important}

/* A pane ends in a line. The line turns blue while it moves. */
@media(hover:hover){.arcane-ui [data-splitter=studio]:hover{--split-fill:var(--muted)}}
.arcane-ui [data-splitter=studio]:is(:active,:focus-visible){--split-fill:var(--ring);outline:none}
.arcane-ui [data-splitter=studio]:focus-visible>span{box-shadow:0 0 0 1px var(--ring)}

.arcane-ui [data-arcane-control=card][data-card-style=studio]{--control-focus-offset:-2px}
@media(hover:hover){.arcane-ui [data-arcane-control=card][data-card-style=studio]:not(:disabled):hover{background-color:var(--card-hover-fill)!important}}
.arcane-ui [data-arcane-control=card][data-card-style=studio]:not(:disabled):is(:active,[data-arcane-held]){
  background-color:color-mix(in srgb,var(--ink) 6%,var(--card-hover-fill))!important
}
@media(hover:hover){.arcane-ui [data-item-link=studio]:hover>span{color:var(--studio-link-hover)!important}}
.arcane-ui [data-item-link=studio]:active>span{color:var(--studio-link-held)!important}
@media(hover:hover){.arcane-ui [data-meter=studio] input[data-end=min]:enabled:hover~.meter-thumb[data-end=min],
.arcane-ui [data-meter=studio] input[data-end=max]:enabled:hover~.meter-thumb[data-end=max]{background:color-mix(in srgb,var(--ring) 70%,var(--ink))!important}}
/* Names in a grid stay whole. The region around it scrolls. */
.arcane-ui [data-table-style=studio]{--table-layout:auto;--cell-pad:3px;overflow-wrap:break-word}
.arcane-ui .au-table th>[data-sort=studio]{
  display:inline-flex;align-items:center;gap:4px;max-width:calc(100% + 10px);margin-inline:-5px;padding-inline:5px;border-radius:2px
}
@media(hover:hover){.arcane-ui .au-table th>[data-sort=studio]:hover{background:var(--studio-hover);color:var(--ink);text-decoration:none}}
.arcane-ui .au-table th>[data-sort=studio]:active{background:var(--studio-held);color:var(--ink);text-decoration:none}
.arcane-ui .au-table[data-table-style=studio] th :focus-visible{outline-color:var(--ring)}
/* A stacked record starts with its box, below a thin rule. */
@container records (max-width:599px){
  .arcane-ui [data-table-style=studio][data-stack] [data-select]{padding-inline:9px!important}
  .arcane-ui [data-table-style=studio][data-stack] [data-select]>.check{justify-content:start!important}
  .arcane-ui [data-table-style=studio][data-stack][data-dividers] :is(thead:has([data-select])+tbody tr,tbody tr+tr){border-top:1px solid var(--studio-rule)}
}

/* Keys and values stand in two ruled columns while there is room. */
.arcane-ui [data-values=studio]>div{align-items:stretch;min-height:var(--studio-row);padding-inline:9px}
.arcane-ui [data-values=studio]>div:nth-child(even){background:var(--t-stripe)}
.arcane-ui [data-values=studio] :is(dt,dd){padding-block:5px;font-size:var(--note-size);line-height:1.5}
.arcane-ui [data-values=studio] dd>span{font-family:var(--font-mono)!important;font-size:inherit!important}
@container (min-width:28rem){.arcane-ui [data-values=studio] dd{border-inline-start:var(--t-line);padding-inline-start:9px}}

/* One icon or mark in a list moves the words of every row past its column. */
.arcane-ui [role=menu][data-menu-style=studio]:has(>[data-menu-index]>[aria-hidden]:first-child)>[data-menu-index]:not(:has(>[aria-hidden]:first-child)),
.arcane-ui [data-command-style=studio] [data-command-results]:has(>button>[aria-hidden]:first-child)>button:not(:has(>[aria-hidden]:first-child)){
  padding-inline-start:var(--studio-words)!important
}
.arcane-ui [data-menu-style=studio] small{font-size:var(--note-size);line-height:1rem}
/* The row with the keyboard is blue, the row under the pointer grey. */
.arcane-ui [data-menu-style=studio] kbd{margin-inline-start:16px}
.arcane-ui [data-menu-style=studio]>[data-menu-index]:not(:disabled,[aria-disabled=true])$_lit small{color:inherit!important}
.arcane-ui [data-menu-style=studio]>[data-menu-destructive]{
  --menu-hover:color-mix(in srgb,var(--menu-danger) 16%,transparent);--menu-hover-ink:var(--menu-danger)
}
.arcane-ui [data-menu-style=studio] :is([data-menu-index],[role=option]):focus-visible{
  --menu-hover:var(--pick);--menu-hover-ink:var(--pick-ink);--option-fill:var(--pick);--option-ink:var(--pick-ink)
}
.arcane-ui [data-menu-style=studio] [role=option]:focus-visible{outline:none}
.arcane-ui [data-menu-style=studio]>[data-menu-destructive]:focus-visible{
  --menu-hover:var(--menu-danger);--menu-hover-ink:var(--menu-danger-ink)
}
.arcane-ui [data-menu-style=studio] [data-combo-search]{gap:7px;padding:0 11px;color:var(--muted)}
.arcane-ui [data-menu-style=studio] [data-combo-search] input{min-height:max(var(--studio-search),var(--touch))}
.arcane-ui [data-menu-style=studio] [data-combo-search] input:focus{outline:none}
.arcane-ui [data-menu-style=studio] [data-combo-search]:focus-within,
.arcane-ui [data-command-style=studio] [data-command-search]:focus-within{border-color:var(--ring);box-shadow:inset 0 -1px var(--ring)}
.arcane-ui [data-menu-style=studio] input::-webkit-search-cancel-button,
.arcane-ui [data-command-style=studio] input::-webkit-search-cancel-button{display:none}
.arcane-ui [data-menu-style=studio] [role=option] :is(small,span[style*="--muted"]){color:var(--muted)}
.arcane-ui [data-menu-style=studio] [role=option]:focus-visible span{color:inherit!important}

/* The command palette is a search bar over a list. */
.arcane-ui dialog:has(>div>[data-command-style=studio]>[data-command-choices]){
  max-width:min(calc(100% - 32px),var(--studio-palette))!important;border-color:var(--c-edge)!important;
  border-radius:4px!important;box-shadow:none
}
.arcane-ui [data-command-style=studio] [data-command-search]{gap:7px;padding-inline:11px;min-height:var(--studio-palette-search)}
.arcane-ui [data-command-style=studio] [data-command-search] input{height:var(--studio-bar)!important}
.arcane-ui [data-command-style=studio] [data-command-item]:focus-visible{outline:none}
.arcane-ui [data-command-style=studio] [data-command-item]:enabled:is(:hover,:focus-visible) kbd{color:inherit!important}
@media(hover:hover){
  .arcane-ui [data-command-style=studio] [data-command-item]:enabled:hover:not(:focus-visible){
    background:var(--studio-hover)!important;color:var(--ink)!important
  }
}
.arcane-ui [data-command-style=studio] [data-command-hints]{
  display:flex;flex-wrap:wrap;align-items:center;gap:0 12px;box-sizing:border-box;min-height:max(var(--studio-palette-foot),calc(var(--touch) + 1px));padding-block:0;padding-inline:11px 76px;line-height:1rem
}
.arcane-ui dialog>div>[data-command-style=studio]:has([data-command-hints]) + div{
  bottom:0;align-content:center!important;height:max(var(--studio-palette-foot) - 1px,var(--touch));padding:0 4px
}
.arcane-ui dialog>div>[data-command-style=studio]:has(>[data-command-choices]) + div button{
  min-height:max(var(--studio-row) - 6px,var(--touch))!important;line-height:1rem!important;border-color:transparent!important
}

/* A name in the menu bar has the fills of a button. */
.arcane-ui button:is([data-menubar-trigger=studio],[data-nav-trigger=studio]){--control-hover:none;--control-pressed:none}
.arcane-ui button:is([data-menubar-trigger=studio],[data-nav-trigger=studio]):enabled:is(:active,[data-arcane-held],[aria-expanded=true]){--trigger-fill:var(--studio-held)!important}

/* A panel of links is ruled like a menu. */
.arcane-ui [data-floating-style=studio] [data-separator]{width:calc(100% + 8px)!important;margin-inline:-4px!important}

/* A toast lies on the page like a menu. */
.arcane-ui[data-page-bar^=studio] [data-toast] [data-alert]{border-color:var(--c-edge)!important}

/* Dialogs, sheets and drawers share one title bar. */
.arcane-ui [data-panel-style=studio]{--title-bar:calc(max(var(--studio-bar),var(--touch)) + 1px);--close:max(var(--studio-row),var(--touch))}
.arcane-ui [data-panel-style=studio]>[data-panel-title]{
  box-sizing:border-box;align-content:center;min-height:var(--title-bar);margin:0;padding-block:8px;padding-inline:12px 48px;
  border-bottom:1px solid var(--panel-edge);
  font:600 .875rem/1.25rem var(--font-heading)
}
.arcane-ui [data-panel-style=studio]>[data-panel-header]{box-sizing:border-box;gap:8px;min-height:var(--title-bar);padding-block:0;padding-inline:12px 4px;border-bottom:1px solid var(--panel-edge)}
.arcane-ui [data-panel-style=studio] button[data-panel-close]{
  inset:max(0px,(var(--studio-bar) - var(--close))/2);inset-block-end:auto;inset-inline-start:auto;width:var(--close);height:var(--close);border-radius:4px;color:var(--muted);font:1rem/1 ArcaneLucide
}
.arcane-ui [data-panel-style=studio]>[data-sheet-handle]~[data-panel-close]{margin-top:12px}
.arcane-ui [data-panel-style=studio] [data-panel-close]:hover{color:var(--ink);background:var(--studio-hover)}
.arcane-ui [data-panel-style=studio]>[data-panel-note]{padding:8px 12px 0;color:var(--muted);font-size:var(--note-size)}
.arcane-ui [data-panel-style=studio][data-panel-kind]>[data-panel-body]{padding:12px}
.arcane-ui [data-panel-style=studio]>:is([data-panel-actions],[data-panel-footer]){margin:0;padding:8px 12px;gap:6px;border-top:1px solid var(--panel-edge)}
.arcane-ui [data-panel-style=studio]>:is([data-panel-title],[data-panel-header])+:is([data-panel-actions],[data-panel-footer]){border-top:0}
.arcane-ui [data-panel-style=studio]>[data-sheet-handle]{height:3px;width:32px;margin:6px auto 3px;border-radius:2px}
.arcane-ui [data-panel-style=studio][data-panel-prompt]>[data-panel-body]{
  flex-direction:row;align-items:flex-start;gap:10px;text-align:start;font-size:inherit;line-height:inherit
}
.arcane-ui [data-panel-style=studio] [data-panel-symbol]{display:grid;align-content:center;height:1lh;color:var(--studio-info)}
.arcane-ui [data-panel-style=studio]:has(>[data-panel-actions] [data-arcane-control=destructive]) [data-panel-symbol]{color:var(--danger)}

/* Inset lines and fills vanish with the author's colors. */
@media(forced-colors:active){
  .arcane-ui [data-tab=studio][aria-selected=true]{border-bottom:2px solid Highlight!important}
  .arcane-ui [data-half]{forced-color-adjust:none;background:ButtonFace!important;color:ButtonText!important}
  .arcane-ui [data-switch=true]>[data-half=true],.arcane-ui [data-switch=false]>[data-half=false]{
    background:Highlight!important;color:HighlightText!important
  }
  .arcane-ui [data-switch]:has(:disabled)>[data-half]{color:GrayText!important}
  .arcane-ui :is([data-sidebar-item=studio][data-sidebar-selected],[data-toggle=studio][aria-pressed=true],[data-page-style=studio][aria-current=page],
    [data-calendar=studio][aria-pressed=true]){outline:2px solid Highlight;outline-offset:-2px}
  .arcane-ui [data-menu-style=studio] :is([data-menu-index],[role=option]):focus-visible,
  .arcane-ui [data-command-style=studio] [data-command-item]:focus-visible,
  .arcane-ui [data-splitter=studio]:focus-visible{outline:2px solid Highlight;outline-offset:-2px}
}
''';
