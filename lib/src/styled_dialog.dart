part of 'package:arcane_ui_jaspr/src/host.dart';

/// What a browser gives a dialog, which it opens as a panel in the middle of
/// the window. It shows only once it lies over the page.
const List<String> _bareDialogRules = [
  ':where(dialog)$_bareBox{position:fixed;inset:0;width:auto;height:auto;'
      'max-width:none;max-height:none;overflow:visible}',
  '$_bareBox::backdrop{background:none}',
  '$_bareBox:where(dialog:not([open])){display:none!important}',
];

/// A box over the page and everything in it for as long as the app has it.
class _Dialog extends h.StatefulComponent {
  final a.StyledBox box;
  final Host host;
  const _Dialog(this.box, this.host);

  @override
  h.State<_Dialog> createState() => _DialogState();
}

class _DialogState extends h.State<_Dialog> {
  a.VoidCallback? _leave;

  void _afterFrame(a.VoidCallback act) {
    context.binding.addPostFrameCallback(() {
      if (mounted) act();
    });
  }

  void _open() => _leave = browser.openOver(context, before: _leave);

  @override
  void initState() {
    super.initState();
    if (h.kIsWeb) _afterFrame(_open);
  }

  /// A browser closes the dialog without a question when the reader asks for it
  /// twice.
  void _onClose() {
    component.box.onDismiss?.call();
    if (mounted) setState(() => _afterFrame(_open));
  }

  @override
  void dispose() {
    _leave?.call();
    super.dispose();
  }

  @override
  h.Component build(h.BuildContext context) {
    component.host.boxes.useRules(_bareDialogRules);
    return _styledBox(
      component.box,
      component.host,
      open: h.kIsWeb && browser.isOpen(context),
      more: {
        'cancel': (event) {
          if (!event.cancelable || event.target != event.currentTarget) return;
          event.preventDefault();
          component.box.onDismiss?.call();
        },
        'close': (event) {
          if (event.target == event.currentTarget) _onClose();
        },
      },
    );
  }
}
