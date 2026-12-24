import 'dart:convert';

import 'package:arcane_ui_jaspr/styled.dart';
import 'package:jaspr/server.dart';
import 'package:shelf/src/headers.dart';
import 'package:stream_channel/stream_channel.dart';

import 'styled_samples.dart';

/// Answers the name of a sample with the markup that a server sends for it.
void hybridMain(StreamChannel<Object?> channel) {
  Jaspr.initializeApp();
  channel.stream.listen((name) async {
    // `renderComponent` looks for files beside the script, which has none here.
    final ServerAppBinding server = ServerAppBinding((
      url: '/',
      basePath: '/',
      headers: Headers.empty(),
    ), loadFile: (_) async => null)..initializeOptions(Jaspr.options);
    server.attachRootComponent(StyledApp(child: styledSamples[name]!()));
    channel.sink.add(utf8.decode(await server.render(standalone: true)));
  });
}
