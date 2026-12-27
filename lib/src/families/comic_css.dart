part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

/// States and drawings of the NeuComic family that inline styles cannot hold.
/// Its values come from [_comicTokens].
const String _comicCss =
    '''
.arcane-ui [data-balloon]>[data-floating-arrow]{
  width:22px;height:18px;border:0;border-radius:0;clip-path:none;background:var(--comic-tail)
}
.arcane-ui [data-balloon][data-floating-edge=top]>[data-floating-arrow]{
  top:-18px;left:clamp(14px,var(--floating-aim-x,50%) - 2px,100% - 36px);transform:none
}
.arcane-ui [data-balloon][data-floating-edge=bottom]>[data-floating-arrow]{
  bottom:-18px;left:clamp(14px,var(--floating-aim-x,50%) - 2px,100% - 36px);transform:scaleY(-1)
}
.arcane-ui [data-balloon][data-floating-edge=left]>[data-floating-arrow]{
  left:-20px;top:clamp(4px,var(--floating-aim-y,50%) - 18px,100% - 22px);transform:rotate(-90deg)
}
.arcane-ui [data-balloon][data-floating-edge=right]>[data-floating-arrow]{
  right:-20px;top:clamp(4px,var(--floating-aim-y,50%),100% - 22px);transform:rotate(90deg)
}
.arcane-ui [data-menu-style=neucomic]>[data-menu-index]:not(:disabled,[disabled],[aria-disabled=true])$_lit,
.arcane-ui [data-command-style=neucomic] [data-command-item]:enabled:is(:hover,:focus-visible){
  border-color:var(--comic-line)!important
}
.arcane-ui button:is([data-menubar-trigger=neucomic],[data-nav-trigger=neucomic]):enabled:is(:hover,:active,[aria-expanded=true]){
  border-color:var(--comic-line)!important
}
.arcane-ui [data-tab=neucomic]{--control-hover:none;--control-pressed:none}
@media (hover:hover){
  .arcane-ui [data-tab=neucomic]:enabled:hover{
    color:var(--ink)!important;background-color:var(--comic-hover)!important
  }
}
.arcane-ui dialog:has(>div>[data-command-style=neucomic]>[data-command-choices]){
  border:3px solid var(--comic-line)!important;border-image:var(--comic-frame)!important;background-clip:padding-box!important;
  border-radius:0!important;max-width:min(calc(100% - 24px),40rem)!important
}
.arcane-ui dialog>div:has(>[data-command-style=neucomic]>[data-command-choices])>h2{
  position:static;clip-path:none;width:fit-content;height:auto;max-width:calc(100% - 128px);overflow:visible;margin-block:22px 0!important;margin-inline:24px 0!important;
  padding:5px 14px 4px;color:var(--comic-caption-ink)!important;background:var(--comic-caption);
  border:2px solid var(--comic-line);border-width:var(--comic-box);rotate:-1deg;transform-origin:left center;
  font:400 clamp(1.25rem,6.4vw,2rem)/1.1 var(--font-heading)!important
}
.arcane-ui [data-command-style=neucomic] [data-command-search]{
  margin:18px 24px 0;padding:0 14px;min-height:46px;border:2px solid var(--comic-line);border-width:var(--comic-box);border-radius:2px;color:var(--ink);background:var(--cmd-field)
}
.arcane-ui [data-command-style=neucomic] [data-command-search]:focus-within{border-color:var(--comic-line);outline:3px solid var(--ink);outline-offset:3px}
.arcane-ui [data-command-style=neucomic] [data-command-results]{padding:10px 20px 14px!important}
.arcane-ui [data-command-style=neucomic] [data-command-hints]{border-top-width:2px;padding:10px 24px;font-weight:600;min-height:calc(var(--touch,0px) + 10px)}
.arcane-ui dialog>div>[data-command-style=neucomic]:has(>[data-command-choices])+div{position:absolute;inset-block:20px auto;inset-inline:auto 24px;padding:0}
.arcane-ui dialog>div>[data-command-style=neucomic]:has(>[data-command-choices])+div button{
  min-height:max(36px,var(--touch,0px))!important;padding:0 14px!important;font:700 .8125rem/1 var(--font-control)!important
}
.arcane-ui [data-panel-style=neucomic]>[data-panel-body]:has(>[data-panel-symbol]){gap:14px}
.arcane-ui [data-panel-style=neucomic] [data-panel-symbol]>*{
  display:grid!important;place-items:center;width:52px;height:52px;font-size:22px!important;line-height:inherit!important;color:var(--comic-caption-ink);background:var(--comic-burst)
}
.arcane-ui [data-panel-style=neucomic] [data-panel-symbol]+div{grid-template-rows:minmax(52px,auto);align-items:center}
$_neucomicMotionCss
@media (forced-colors:active){
  .arcane-ui *{border-image:none!important}
  .arcane-ui [data-tab=neucomic]{border-top-width:2px!important}
}
''';

const String _neucomicMotionCss = '''
@media (prefers-reduced-motion:no-preference){
  .arcane-ui :is([data-balloon],[data-menu-style=neucomic]){animation:arcane-comic-pop var(--transition-fast,0s) steps(3)}
  .arcane-ui [data-meter=neucomic]>.meter-thumb{transition:inset-inline-start var(--meter-glide,100ms) ease-out,rotate var(--meter-glide,100ms) ease-out}
}
@keyframes arcane-comic-pop{from{opacity:0;scale:.94}}
''';
