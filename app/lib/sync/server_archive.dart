/// **Server archive** (docs/server/05 §8): an admin saves everything on a
/// server to one locked file, and a new server that has not been set up
/// takes it back.
///
/// The server does the locking, page by page. This file only carries the
/// pages: it writes what the server sends, one line each, and sends them
/// back in the same order. It never opens a page and never keeps the key.
library;

import 'dart:convert';
import 'dart:io';

import 'server_client.dart' show ServerProblem;

/// The server's management call: `(method, path, {body})`.
typedef ArchiveCall = Future<Map<String, dynamic>> Function(
    String method, String path,
    {Object? body});

/// Asks for the archive a page at a time and writes it to [out]. The file
/// is made beside it first and moved into place only when the last page is
/// in, so a failed save never leaves something that looks like an archive.
/// Returns the number of pages.
Future<int> saveArchive({
  required ArchiveCall call,
  required String key,
  required File out,
  void Function(int pages)? onPage,
}) async {
  final part = File('${out.path}.part');
  final sink = part.openWrite();
  var pages = 0;
  try {
    Object? cursor;
    var finished = false;
    // A page is about half a megabyte: this is far past any real server.
    for (var i = 0; i < 1000000 && !finished; i++) {
      final r = await call('POST', '/api/v1/org/archive',
          body: {'key': key, 'cursor': cursor});
      final line = r['line'];
      if (line is! Map) throw ServerProblem('bad_answer');
      sink.writeln(jsonEncode(line));
      pages++;
      onPage?.call(pages);
      cursor = r['next'];
      finished = cursor == null;
    }
    if (!finished) throw ServerProblem('bad_answer');
    await sink.flush();
    await sink.close();
    await part.rename(out.path);
    return pages;
  } catch (_) {
    try {
      await sink.close();
    } catch (_) {}
    if (await part.exists()) await part.delete();
    rethrow;
  }
}

/// Sends the pages of the archive in [file] to a new server, in order.
/// [send] posts one page and returns what the server answered. Returns the
/// organisation's name once the last page was accepted. Throws
/// `archive_short` when the file ends before the server has had its last
/// page, and the server's own [ServerProblem] when it refuses one.
Future<String> restoreArchive({
  required Future<Map<String, dynamic>> Function(Map<String, dynamic> line)
      send,
  File? file,
  List<File> files = const [],
  void Function(int pages)? onPage,
}) async {
  var pages = 0;
  Map<String, dynamic>? last;
  // One file, or the page files of an off-server copy in the order given.
  final lines = Stream.fromIterable([...files, if (file != null) file]).asyncExpand(
      (f) => f
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter()));
  await for (final text in lines) {
    if (text.trim().isEmpty) continue;
    final Object? line;
    try {
      line = jsonDecode(text);
    } on FormatException {
      throw ServerProblem('bad_request');
    }
    if (line is! Map<String, dynamic>) throw ServerProblem('bad_request');
    last = await send(line);
    pages++;
    onPage?.call(pages);
  }
  if (last == null || last['last'] != true) {
    throw ServerProblem('archive_short');
  }
  return (last['name'] as String?) ?? '';
}
