import 'package:arcane_ui/arcane_ui.dart' as a;

/// One preset in one mode, as an app hands it to the adapter.
typedef Skin = ({String name, String family, a.ArcaneTheme theme});

final List<Skin> skins = [
  for (final a.ArcaneTheme preset in a.ArcaneTheme.presets)
    for (final bool dark in [false, true])
      (
        name: '${preset.name} ${dark ? 'dark' : 'light'}',
        family: preset.controls.buttonStyle.name,
        theme: preset.preferences(dark: dark),
      ),
];
