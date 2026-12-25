## Getting started

Use the Jaspr adapter to deliver shared Dart screens as HTML. A visitor can read the first page while the client code downloads. Once the client attaches to the markup, the same screen handles input, navigation and browser services.

A generated project gives you a working pair of server and client entry points, plus a shared Dart package and a native host. Install Dart and Flutter first. Add the Pub cache’s `bin` directory to your shell path so that the `arcane` and `jaspr` commands are available.

```sh
dart pub global activate jaspr_cli 0.23.5
dart pub global activate arcane_ui_cli 0.6.1
arcane create field_notes
cd field_notes
arcane run web
```

Open the local URL printed by the development server. The generated web project uses Jaspr’s static mode. If you already have a Jaspr 0.23.5 project, add the shared package and adapter inside its web directory.

```sh
dart pub add arcane_ui:0.6.1 arcane_ui_jaspr:0.6.1
```

## Render your first screen

The generated project splits the web host into three files. Keep the initialization code in both entry points when replacing the example screen.

| File | Responsibility |
| --- | --- |
| `web/lib/main.server.dart` | Sets document metadata and renders the initial HTML |
| `web/lib/main.client.dart` | Initializes the client options and starts Jaspr’s `ClientApp` |
| `web/lib/screen.dart` | Defines the client component that hosts the shared widget tree |

Replace the contents of `screen.dart` with this example. The host keeps its existing `Screen` class name so the document can still instantiate it.

```dart
import 'package:arcane_ui/arcane_ui.dart' as ui;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/jaspr.dart';

@client
class Screen extends StatelessComponent {
  const Screen({super.key});

  @override
  Component build(BuildContext context) {
    return const ArcaneApp(
      child: ui.Theme(
        data: ui.ArcaneTheme.shadcn,
        child: ui.Screen(
          title: 'Field notes',
          child: ui.Text('Your notebook is ready.'),
        ),
      ),
    );
  }
}
```

The unprefixed `Screen` is a Jaspr component. The prefixed `ui.Screen` is a shared widget. The adapter translates the latter into Jaspr components. For a cross-platform project, move the shared subtree into `app/lib` and import that widget from both hosts.

Change the title and description in `main.server.dart` to match the page. If you replace the generated showcase, update its sample-specific tests to assert the new page content.

## Serve the theme fonts

The adapter carries every font that the built-in themes name. The browser fetches a file from `packages/arcane_ui_jaspr/fonts` when text on the page first needs it. Keep `NOTICES.txt` and the license files in that directory when you publish the site.

To use your own copy of a font, register it under its plain name in the page's stylesheet. Your files come first in every theme that names the family.

```css
@font-face {
  font-family: 'Inter';
  src: url('/fonts/inter.woff2') format('woff2');
  font-weight: 400 700;
}
```

## Keep hydration predictable

Hydration attaches the running client to the HTML that was sent to the browser. The server and client must agree on the initial widget order, labels and default form values. If the initial page depends on the current time, a random ID or a local preference, the client may render a different tree.

- Render a stable empty state while waiting for stored data.
- Use a stable record ID for each repeating item’s key.
- Start browser-only work from a client interaction or after hydration. Keep browser imports behind conditional imports if the same file participates in server rendering.
- If you supply `carouselTrackClasses` to `ArcaneApp`, use the same map for both builds.

The adapter preserves edits made to supported inputs and textareas while the client is loading. It restores the changed value and sends an input event after the first frame if the original node is still connected. Replacing the entire form during startup can discard that node.

Throttle the network in your browser, reload the page and type into a field before the script finishes downloading. Check the text and the underlying form state after hydration.

## Handle browser navigation

The adapter supplies a `RouteHistory` through `ui.Routes.of(context)` inside a shared widget. A path such as `/notes/42` appears after the hash in a URL like `https://example.org/notebook/#/notes/42`. The browser requests the same HTML document for every hash route.

Define typed destinations and map them to local paths in shared code. This example keeps the notebook at the root and gives the archive its own address.

```dart
import 'package:arcane_ui/arcane_ui.dart' as ui;

enum Page { notebook, archive }

ui.Router<Page> createRouter(
  ui.RouteHistory history,
  void Function(Page) onChanged,
) {
  return ui.Router<Page>(
    history: history,
    initial: Page.notebook,
    parse: (uri) => switch (uri.path) {
      '/' => Page.notebook,
      '/archive' => Page.archive,
      _ => null,
    },
    encode: (page) => Uri(
      path: page == Page.archive ? '/archive' : '/',
    ),
    onChanged: onChanged,
  );
}
```

Create one router for the lifetime of the screen, read `router.current` for its initial value, then update the view in `onChanged`. Call `router.go(Page.archive)` to add a history entry. Use `replace: true` when correcting a URL that should disappear from Back history. Call `router.dispose()` when removing the screen.

The initial browser history matches the server’s root route. The adapter applies a non-root hash after the first build. To verify the sequence, open a fresh tab at `#/archive`, navigate to the notebook, then use Back and Forward.

## Host pages with their own look

An app of `StyledBox` widgets under a `StyledPage` has no theme. Mount it with `StyledApp` from `styled.dart` instead of `ArcaneApp`. The compiled script then leaves out the themed widgets.

```dart
import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr/jaspr.dart';

@client
class Screen extends StatelessComponent {
  final String path;
  const Screen(this.path, {super.key});

  @override
  Component build(BuildContext context) =>
      StyledApp(child: Site(Uri.parse(path)));
}
```

`PageRoutes` gives such an app addresses without a hash. `open` draws the page at an address and returns false for any address that it leaves to the browser.

```dart
class Site extends StatefulWidget {
  final Uri address;
  const Site(this.address, {super.key});

  @override
  State<Site> createState() => _SiteState();
}

class _SiteState extends State<Site> {
  static const Map<String, String> _pages = {
    '/': 'Notebook',
    '/archive': 'Archive',
  };
  late String _path = widget.address.path;

  bool _open(Uri address) {
    if (!_pages.containsKey(address.path)) return false;
    setState(() => _path = address.path);
    return true;
  }

  @override
  Widget build(BuildContext context) => StyledPage(
    style: const BoxStyle(padding: Insets.all(Length.px(24))),
    routes: PageRoutes(open: _open, focus: 'main'),
    child: StyledBox(
      tag: BoxTag.main,
      id: 'main',
      tabIndex: -1,
      children: [
        TextRun(_pages[_path] ?? 'Not found'),
        const StyledBox(
          tag: BoxTag.a,
          href: '/archive',
          children: [TextRun('Archive')],
        ),
      ],
    ),
  );
}
```

A click on a link in the page calls `open`, and so do Back and Forward. The adapter adds the history entry, scrolls to the top or to the box named after the `#`, and moves the focus to the box with the id in `focus`. Back returns to the old scroll position. `open` may return a `Future` while a page loads.

Generate or serve an HTML file for each path, since a reload asks the server for it.

## Use browser services

`ArcaneApp` supplies browser services by default. On the server the registry starts empty. Keep the first render consistent across both environments and check capabilities when an action runs.

The following helper copies a note link. Call it from a click handler and show the returned message. Provide selectable text as a fallback if the browser declines the action.

```dart
import 'package:arcane_ui/arcane_ui.dart' as ui;

Future<String> copyLink(ui.BuildContext context, Uri link) async {
  final services = context.services;
  if (!services.supports(ui.Operation.copy)) {
    return 'Select the link to copy it manually.';
  }
  final result = await services.call(ui.Operation.copy, link.toString());
  return result.ok ? 'Link copied.' : 'Copy failed. Select the link instead.';
}
```

| Operation | Behavior in a browser |
| --- | --- |
| `read`, `write` | String preferences in local storage with an `arcane.` prefix |
| `copy`, `paste` | Clipboard API in a secure context when available |
| `photo`, `pick` | A user-triggered browser file picker |
| `camera` | Capture hint on supported file inputs in a secure context |
| `save` | Starts a browser download |
| `store`, `load` | Cache Storage when supported in a secure context |
| `open` | Opens an HTTP, HTTPS or mail link |

Registration indicates that the adapter has a handler. Browser policy, user permission and storage availability still affect the result. Serve the deployed app over HTTPS. Keep sensitive credentials out of local storage. Browser storage can be cleared, so keep a separate copy of documents that users expect to recover.

## Insert a web-specific element

A platform slot lets your shared app request a piece of browser markup without importing Jaspr. Put this declaration in `app/lib/status.dart`.

```dart
import 'package:arcane_ui/arcane_ui.dart' as ui;

const statusSlot = ui.Slot<String>('notes.status');

const savedStatus = ui.PlatformSlot(
  statusSlot,
  'Saved locally',
  fallback: ui.Text('Saved locally'),
);
```

Use the same slot declaration in your web host. Return `buildNotebook()` from the Jaspr component’s `build` method to try the registered element.

```dart
import 'package:arcane_app/status.dart';
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr/jaspr.dart';

ArcaneApp buildNotebook() {
  final slots = webSlots()
    ..register(statusSlot, (text) => Component.element(
      tag: 'small',
      children: [Component.text(text)],
    ));
  return ArcaneApp(slots: slots, child: savedStatus);
}
```

The browser renders a `small` element. Any host without the registration renders the shared fallback. Use `Component.text` for user-provided strings so the browser treats them as text.

## Test the rendered document

A server test checks the HTML without launching a browser. For the field notes screen above, save the following as `web/test/notebook_test.dart`. The generated project includes `jaspr_test` in its development dependencies.

```dart
import 'package:arcane_web/screen.dart';
import 'package:jaspr_test/server_test.dart';

void main() {
  testServer('notebook is readable before hydration', (tester) async {
    tester.pumpComponent(const Screen());
    final response = await tester.request('/');
    expect(response.body, contains('Your notebook is ready.'));
  });
}
```

Run `dart test test/notebook_test.dart` from `web`. A passing server test verifies the first response. In a browser, also test keyboard traversal, a narrow viewport, a deep link, a blocked clipboard request and a refresh during editing.

## Publish the static build

Run the build from the generated project root, then serve its output over HTTP to inspect it locally.

```sh
arcane build web
python3 -m http.server 8080 --directory web/build/jaspr
```

Open `http://localhost:8080/` and check that controls respond after loading. Publish the entire contents of `web/build/jaspr`, including the `packages` directory.

| Symptom | First check |
| --- | --- |
| HTML appears but buttons never respond | Check the network response for `main.client.dart.js` and any deferred JavaScript files |
| Icons appear as empty boxes | Check `packages/arcane_ui_jaspr/fonts/lucide.woff2` and the browser’s font policy |
| Text falls back to a system font | Check that the whole `packages/arcane_ui_jaspr/fonts` directory was published |
| A subdirectory deployment loses scripts | Inspect the resolved asset URLs at the final project path |
| A deep link opens the root | Check the hash, the router’s parser and its history subscription |
| Image validation fails | Check whether the site’s image policy permits the data URLs used by the decoder |

Keep the previous complete build until you have loaded the deployed URL in a fresh browser session. Replace the page and its scripts together to prevent a cached client from attaching to incompatible HTML.
