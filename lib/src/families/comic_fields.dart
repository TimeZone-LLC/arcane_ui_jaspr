part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

const String _comicPickers = '[data-picker-trigger=neucomic]';
const String _comicEditors =
    '[data-field=neucomic] :is(input:not([data-frame]>*),textarea,[data-select-trigger])';
const String _comicFocus =
    'outline:3px solid var(--field-focus);outline-offset:3px';
const String _comicAlarm =
    'border-color:var(--danger)!important;box-shadow:0 0 0 1px var(--danger)!important';

const String _comicFieldCss =
    '''
.arcane-ui :is($_comicEditors,$_comicPickers):focus-visible,
.arcane-ui dialog [data-field=neucomic] [data-select-trigger]:focus,
.arcane-ui [data-frame=neucomic]:has(>input:focus-visible){$_comicFocus}
.arcane-ui :is($_comicEditors,$_comicPickers)[aria-invalid=true],
.arcane-ui [data-frame=neucomic]:has(>input[aria-invalid=true]){$_comicAlarm}
.arcane-ui [data-frame=neucomic]:has(>input[readonly]:enabled){border-style:dashed}
.arcane-ui $_comicPickers[aria-expanded=true]{--field-state-fill:var(--comic-hover)}
@media (hover:hover){
  .arcane-ui [data-field=neucomic] :is(input,textarea):enabled:not([readonly],:focus):hover,
  .arcane-ui [data-field=neucomic] [data-select-trigger]:enabled:hover,
  .arcane-ui $_comicPickers:enabled:hover,
  .arcane-ui [data-frame=neucomic]:not(:focus-within,:has(>input:is(:disabled,[readonly]))):hover{
    --field-state-fill:var(--comic-hover)
  }
}
.arcane-ui $_comicPickers:enabled:active,
.arcane-ui [data-field=neucomic] [data-select-trigger]:enabled:active{--field-state-fill:var(--comic-hover);box-shadow:inset 0 0 0 2px var(--comic-line)}
.arcane-ui [data-clear=neucomic]{isolation:isolate;color:var(--ink)}
.arcane-ui [data-clear=neucomic]::before{
  content:"";position:absolute;z-index:-1;inset:6px;border:2px solid transparent;border-radius:2px
}
.arcane-ui [data-clear=neucomic]:focus-visible{outline-offset:-5px}
@media (hover:hover){
  .arcane-ui [data-clear=neucomic]:enabled:hover{color:var(--comic-caption-ink)}
  .arcane-ui [data-clear=neucomic]:enabled:hover::before{background:var(--comic-caption);border-color:var(--comic-line)}
}
.arcane-ui [data-clear=neucomic]:enabled:active{color:var(--comic-caption-ink)}
.arcane-ui [data-clear=neucomic]:enabled:active::before{background:var(--comic-held);border-color:var(--comic-line)}
.arcane-ui [data-menu-style=neucomic] [data-combo-search] input:focus{outline:2px solid var(--option-focus);outline-offset:1px}
''';
