# arcane_ui_jaspr

Jaspr adapter for shared Arcane UI widgets with HTML rendering, hydration, browser services and responsive layout.

[Guide](https://timezone-llc.github.io/arcane_ui_jaspr/) · [API reference](https://pub.dev/documentation/arcane_ui_jaspr/latest/) · [pub.dev](https://pub.dev/packages/arcane_ui_jaspr)

Return `ArcaneApp(child: screen)` from a Jaspr client component. Use `webSlots()` for DOM-specific controls. Make the first server and client builds deterministic. Access browser services after hydration from user interactions.

Version 0.6.1 targets Dart 3.13. Use the same version of every Arcane UI package across the shared app and hosts. The 0.1.0 preview ran under Wine as a cross-compiled Windows x64 build. Version 0.6.1 has not been tested on Windows or on a physical phone.

## Development

Run the package checks from this directory.

```sh
dart pub get
dart analyze
dart test
dart test -j 1 -p chrome test/*_browser_test.dart
```

[Arcane UI repositories](https://github.com/TimeZone-LLC/arcane_ui#development)
