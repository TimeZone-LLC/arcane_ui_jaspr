part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// Parts whose hover is a tint of yellow paper. They all press the same way.
const String _comicParts =
    ':is([data-toggle=neucomic],[data-page-style=neucomic],[data-tab=neucomic],'
    '[data-sidebar-item=neucomic],[data-menubar-trigger=neucomic],[data-nav-trigger=neucomic],'
    '[data-menu-style=neucomic]>[data-menu-index],[data-menu-style=neucomic] [role=option],'
    '[data-command-style=neucomic] [data-command-item],[data-calendar=neucomic]:not([aria-pressed=true]))';
const String _comicChosen =
    ':is([data-toggle=neucomic][aria-pressed=true],[data-tab=neucomic][aria-selected=true],'
    '[data-sidebar-item=neucomic][data-sidebar-selected])';
const String _comicLive =
    ':not(:disabled,[disabled],[aria-disabled=true],[aria-busy=true])';

/// What the pointer, the keyboard and an open menu do to a part. Paper turns
/// yellow under the pointer and stronger while it is held.
const String _comicStateCss =
    '''
@media (hover:hover){
  .arcane-ui $_comicChosen$_comicLive:hover{background:var(--comic-chosen-hover)!important}
  .arcane-ui input[data-choice=neucomic]:enabled:not([role=switch]):is(:checked,[type=checkbox]:indeterminate):hover{box-shadow:inset 0 0 0 1px var(--c-edge-on)}
  .arcane-ui input[data-choice=neucomic][role=switch]:enabled:hover::before{box-shadow:inset 0 0 0 1px var(--comic-line)}
  .arcane-ui [data-calendar=neucomic]:not([aria-pressed=true])$_comicLive:hover{
    color:var(--comic-caption-ink)!important;background:var(--comic-caption)!important
  }
  .arcane-ui [data-card-style=neucomic][data-arcane-control=card]:hover{background-color:var(--comic-hover)!important}
  .arcane-ui a[data-item-link=neucomic]:hover>span{
    color:var(--comic-caption-ink)!important;background:var(--comic-caption);box-shadow:0 0 0 2px var(--comic-caption)
  }
}
.arcane-ui $_comicParts$_comicLive:is(:active,[data-arcane-held]){
  color:var(--comic-caption-ink)!important;background-color:var(--comic-held)!important;background-image:none!important
}
.arcane-ui input[data-choice=neucomic]:enabled:active:not(:checked,[type=checkbox]:indeterminate){background-color:var(--comic-held)}
.arcane-ui input[data-choice=neucomic]:enabled:active:not([role=switch]):is(:checked,[type=checkbox]:indeterminate){box-shadow:inset 0 0 0 2px var(--c-edge-on)}
.arcane-ui input[data-choice=neucomic][role=switch]:enabled:checked:active::before{background:var(--comic-held)}
.arcane-ui a[data-item-link=neucomic]:active>span{
  color:var(--comic-caption-ink)!important;background:var(--comic-held)
}
.arcane-ui [data-button-style=neucomic][aria-haspopup][aria-expanded=true]:enabled:not(:active){
  color:var(--button-hover-ink)!important;background-color:var(--button-hover-fill)!important;
  border-color:var(--button-hover-edge)!important
}
.arcane-ui [data-toggle=neucomic]:focus-visible{z-index:1}
.arcane-ui [data-sidebar-item=neucomic]{scroll-margin:10px}
.arcane-ui [data-tab=neucomic]{position:relative}
.arcane-ui [data-tab=neucomic]:focus-visible{outline:none}
.arcane-ui [data-tab=neucomic]:focus-visible::after{
  content:"";position:absolute;inset:2px 2px 3px;border:2px solid var(--ink);pointer-events:none
}
.arcane-ui .scroll-area[data-scroll=neucomic]:focus-visible{outline-offset:3px}
.arcane-ui .au-table th input[data-choice=neucomic]{--c-edge:var(--t-head-ink);--c-edge-on:var(--t-head-ink);--c-off:transparent}
.arcane-ui [data-card-style=neucomic][data-arcane-control=card]::after{content:none}
.arcane-ui input[data-choice=neucomic][aria-invalid=true]:not([role=switch]){border-color:var(--danger)}
.arcane-ui input[data-choice=neucomic][role=switch][aria-invalid=true]{border-color:var(--danger);box-shadow:inset 0 0 0 1px var(--danger)}
.arcane-ui input[data-choice=neucomic][role=switch][aria-invalid=true]:not(:focus-visible){outline:none}
''';
