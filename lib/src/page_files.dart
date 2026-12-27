import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui_jaspr/src/dom_tools.dart';
import 'package:web/web.dart' as web;

/// How much of a file is in memory at a time.
const int _part = 1 << 20;

/// A file of the browser. Nothing of it is read yet.
PageFile pageFile(web.File file, {String? path}) => PageFile(
  file.name,
  file.size,
  () async* {
    for (int at = 0; at < file.size; at += _part) {
      final JSArrayBuffer part = await file
          .slice(at, at + _part)
          .arrayBuffer()
          .toDart;
      yield part.toDart.asUint8List();
    }
  },
  path: path,
  mimeType: file.type,
  handle: file,
);

/// Opens the window for files of [input].
Future<Result<List<PageFile>>> askFiles(web.HTMLInputElement input) {
  final Completer<Result<List<PageFile>>> answer =
      Completer<Result<List<PageFile>>>();
  void close() {
    if (answer.isCompleted) return;
    final web.FileList? files = input.files;
    if (files == null || files.length == 0) {
      answer.complete(const Result.problem(ServiceStatus.cancelled));
      return;
    }
    answer.complete(
      Result.success([
        for (int i = 0; i < files.length; i++)
          if (files.item(i)! case final web.File file)
            pageFile(
              file,
              path: file.webkitRelativePath.isEmpty
                  ? null
                  : file.webkitRelativePath,
            ),
      ]),
    );
  }

  listen(input, 'change', (_) => close());
  listen(input, 'cancel', (_) => close());
  input.click();
  return answer.future;
}

Future<Result<List<PageFile>>> chooseFiles(FileChoice choice) => askFiles(
  web.HTMLInputElement()
    ..type = 'file'
    ..accept = choice.accept.join(',')
    ..multiple = choice.several,
);

/// Whether the window for files can also show folders.
bool get choosesFolders => web.HTMLInputElement().has('webkitdirectory');

Future<Result<List<PageFile>>> chooseFolder() => askFiles(
  web.HTMLInputElement()
    ..type = 'file'
    ..setAttribute('webkitdirectory', ''),
);

/// Downloads a file under its name.
Future<void> download(SharedFile file) async {
  final String name = safeName(file.name);
  final String address = web.URL.createObjectURL(
    web.Blob(
      [(await file.bytes(limit: file.length)).toJS].toJS,
      web.BlobPropertyBag(type: file.mimeType ?? ''),
    ),
  );
  web.HTMLAnchorElement()
    ..download = name
    ..href = address
    ..click();
  // The browser still reads from the address after the click.
  Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(address));
}

/// Those who wait for files, of whom the last one gets them.
final List<Object> _followers = [];

/// Hears files over the page. A box that uses an event itself keeps it.
VoidCallback followFiles({
  required ValueChanged<bool> onHover,
  required ValueChanged<List<PageFile>> onDrop,
}) {
  final Object self = Object();
  _followers.add(self);
  bool over = false;
  Timer? leaving;
  void hover(bool now) {
    leaving?.cancel();
    leaving = null;
    if (now == over) return;
    over = now;
    onHover(now);
  }

  web.DataTransfer? filesOf(web.Event event) {
    final web.DataTransfer? load = (event as web.DragEvent).dataTransfer;
    final bool holds =
        load?.types.toDart.any((type) => type.toDart == 'Files') ?? false;
    if (!holds) return null;
    if (_followers.last != self) {
      hover(false);
      return null;
    }
    if (event.defaultPrevented) {
      hover(false);
      return null;
    }
    event.preventDefault();
    return load;
  }

  void enter(web.Event event) {
    final web.DataTransfer? load = filesOf(event);
    if (load == null) return;
    load.dropEffect = 'copy';
    hover(true);
  }

  final List<VoidCallback> stops = [
    // A pointer does not move while it drags a file. So the drag is over, even
    // if a box has kept its end to itself.
    listen(web.document, 'pointermove', (_) => hover(false)),
    listen(web.document, 'dragenter', enter),
    listen(web.document, 'dragover', enter),
    listen(web.document, 'dragleave', (event) {
      // Safari never says where a drag goes. It is still over the page if
      // another event follows.
      if ((event as web.DragEvent).relatedTarget != null) return;
      leaving ??= Timer(const Duration(milliseconds: 120), () => hover(false));
    }),
    listen(web.document, 'drop', (event) async {
      final web.DataTransfer? load = filesOf(event);
      if (load == null) return;
      hover(false);
      final List<PageFile> files = await _dropped(load);
      if (files.isNotEmpty) onDrop(files);
    }),
  ];
  return () {
    _followers.remove(self);
    leaving?.cancel();
    for (final VoidCallback stop in stops) {
      stop();
    }
  };
}

/// The browser empties [load] after the event, so everything in it is taken
/// before the first wait.
Future<List<PageFile>> _dropped(web.DataTransfer load) async {
  final List<Future<List<PageFile>>> found = [];
  final web.DataTransferItemList items = load.items;
  // Chromium shows no folder this way to a page that comes from the disk.
  final bool byHandle = web.window.location.protocol == 'file:';
  for (int i = 0; i < items.length; i++) {
    final web.DataTransferItem item = items[i];
    if (item.kind != 'file') continue;
    if (byHandle && item.has('getAsFileSystemHandle')) {
      found.add(_handled(item));
    } else if (item.webkitGetAsEntry() case final web.FileSystemEntry entry) {
      found.add(_under(entry));
    } else if (item.getAsFile() case final web.File file) {
      found.add(Future<List<PageFile>>.value([pageFile(file)]));
    }
  }
  return [
    for (final List<PageFile> files in await Future.wait(found)) ...files,
  ];
}

/// The files in [entry], which is one of them or a folder.
Future<List<PageFile>> _under(web.FileSystemEntry entry) async {
  final String path = entry.fullPath.substring(1);
  try {
    if (!entry.isDirectory) {
      return [
        pageFile(await _open(entry as web.FileSystemFileEntry), path: path),
      ];
    }
    final web.FileSystemDirectoryReader reader =
        (entry as web.FileSystemDirectoryEntry).createReader();
    final List<Future<List<PageFile>>> inside = [];
    // A browser hands out a large folder in parts, and an empty one at its end.
    while (true) {
      final List<web.FileSystemEntry> part = await _read(reader);
      if (part.isEmpty) break;
      inside.addAll(part.map(_under));
    }
    return [
      for (final List<PageFile> files in await Future.wait(inside)) ...files,
    ];
  } on Object catch (error) {
    return [_unread(entry.name, path, entry, error)];
  }
}

/// The app learns of the [error] when it reads the file.
PageFile _unread(String name, String path, Object handle, Object error) =>
    PageFile(
      name,
      0,
      () => Stream<List<int>>.error(error),
      path: path,
      handle: handle,
    );

extension type _Handled(JSObject _) implements JSObject {
  external JSPromise<web.FileSystemHandle?> getAsFileSystemHandle();
}

extension type _Folder(JSObject _) implements JSObject {
  external _Steps values();
}

extension type _Steps(JSObject _) implements JSObject {
  external JSPromise<_Step> next();
}

extension type _Step(JSObject _) implements JSObject {
  external bool? get done;
  external web.FileSystemHandle get value;
}

Future<List<PageFile>> _handled(web.DataTransferItem item) async {
  final web.File? file = item.getAsFile();
  final web.FileSystemHandle? handle = await _Handled(item)
      .getAsFileSystemHandle()
      .toDart;
  if (handle != null) return filesUnder(handle);
  return [if (file != null) pageFile(file)];
}

/// The files in [handle], which is one of them or a folder.
Future<List<PageFile>> filesUnder(
  web.FileSystemHandle handle, [
  String around = '',
]) async {
  final String path = '$around${handle.name}';
  try {
    if (handle.kind == 'file') {
      final web.File file = await (handle as web.FileSystemFileHandle)
          .getFile()
          .toDart;
      return [pageFile(file, path: path)];
    }
    final _Steps inside = _Folder(handle).values();
    final List<Future<List<PageFile>>> found = [];
    while (true) {
      final _Step step = await inside.next().toDart;
      if (step.done ?? false) break;
      found.add(filesUnder(step.value, '$path/'));
    }
    return [
      for (final List<PageFile> files in await Future.wait(found)) ...files,
    ];
  } on Object catch (error) {
    return [_unread(handle.name, path, handle, error)];
  }
}

Future<web.File> _open(web.FileSystemFileEntry entry) {
  final Completer<web.File> file = Completer<web.File>();
  entry.file(
    ((web.File found) => file.complete(found)).toJS,
    ((web.DOMException error) => file.completeError(error)).toJS,
  );
  return file.future;
}

Future<List<web.FileSystemEntry>> _read(web.FileSystemDirectoryReader reader) {
  final Completer<List<web.FileSystemEntry>> part =
      Completer<List<web.FileSystemEntry>>();
  reader.readEntries(
    ((JSArray<web.FileSystemEntry> entries) => part.complete(
      entries.toDart,
    )).toJS,
    ((web.DOMException error) => part.completeError(error)).toJS,
  );
  return part.future;
}
