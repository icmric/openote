/// **Server archive** (docs/server/05 §8): an admin saves everything on a
/// server to one locked file, and a new server that has not been set up
/// takes it back.
///
/// The server does the locking, page by page. This file only carries the
/// pages: it writes what the server sends, one line each, and sends them
/// back in the same order. It never opens a page and never keeps the key.
library;

import 'dart:convert';

import '../store/fs.dart';
import 'server_client.dart' show ServerProblem;

/// The server's management call: `(method, path, {body})`.
typedef ArchiveCall = Future<Map<String, dynamic>>
    Function(String method, String path, {Object? body});

/// How long to wait before the same page is asked for or sent again, each time
/// the network drops or the server is busy. Past the last, it is given up.
const archiveWaits = [
  Duration(seconds: 2),
  Duration(seconds: 5),
  Duration(seconds: 15),
  Duration(seconds: 30),
  Duration(minutes: 1),
];

/// A page is safe to repeat, so a dropped connection part-way through a long
/// archive does not mean starting again.
/// The very first page is not repeated: a server that cannot be reached at all
/// is said at once.
Future<T> _firmly<T>(Future<T> Function(bool again) page, bool first,
    Future<void> Function(Duration) pause) async {
  for (var i = 0;; i++) {
    try {
      return await page(i > 0);
    } on ServerProblem catch (e) {
      final wait = e.retryAfter;
      final passing =
          e.offline || e.code == 'busy' || (wait != null && wait > 0);
      if (first || !passing || i >= archiveWaits.length) rethrow;
      // The server's own time wins, up to a couple of minutes.
      final own = Duration(seconds: (wait ?? 0).clamp(0, 120));
      await pause(own > archiveWaits[i] ? own : archiveWaits[i]);
    }
  }
}

Future<void> _sleep(Duration d) => Future<void>.delayed(d);

/// Asks for the archive a page at a time and writes it to [out]. The file
/// is made beside it first and moved into place only when the last page is
/// in, so a failed save never leaves something that looks like an archive.
/// Returns the number of pages.
Future<int> saveArchive({
  required ArchiveCall call,
  required String key,
  required File out,
  void Function(int pages)? onPage,
  Future<void> Function(Duration) pause = _sleep,
}) async {
  final part = File('${out.path}.part');
  final sink = part.openWrite();
  var pages = 0;
  try {
    Object? cursor;
    var finished = false;
    // A page is about half a megabyte: this is far past any real server.
    for (var i = 0; i < 1000000 && !finished; i++) {
      final r = await _firmly(
          (_) => call('POST', '/api/v1/org/archive',
              body: {'key': key, 'cursor': cursor}),
          pages == 0,
          pause);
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
    // On the disk before it has the name of a whole archive.
    final f = await part.open(mode: FileMode.append);
    try {
      await f.flush();
    } finally {
      await f.close();
    }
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

/// The page files of an off-server copy, in the order of the page numbers
/// inside them (names change when files are downloaded). Anything that is not
/// an archive page, such as the copy's `DONE`, is left out.
Future<List<File>> archivePages(Iterable<File> files) async {
  final found = <(int, File)>[];
  for (final f in files) {
    final r = await f.open();
    try {
      final start = utf8.decode(await r.read(400), allowMalformed: true);
      final n = RegExp(r'^\s*\{"openote_archive":\d+,.*?"n":(\d+)[,}]')
          .firstMatch(start);
      if (n != null) found.add((int.parse(n.group(1)!), f));
    } finally {
      await r.close();
    }
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, f) in found) f];
}

/// Sends the pages of the archive in [file] to a new server, in order.
/// [send] posts one page and returns what the server answered. Returns the
/// organisation's name once the last page was accepted. Throws
/// `archive_short` when the file ends before the server has had its last
/// page, and the server's own [ServerProblem] when it refuses one.
/// [nameNow] asks a server that is set up for its name: used when the answer
/// to the very last page was lost, so the server is done and only says so.
/// [onProgress] is told how much is in, from 0 to 1.
Future<String> restoreArchive({
  required Future<Map<String, dynamic>> Function(Map<String, dynamic> line)
      send,
  File? file,
  List<File> files = const [],
  void Function(int pages)? onPage,
  void Function(double done)? onProgress,
  Future<String> Function()? nameNow,
  Future<void> Function(Duration) pause = _sleep,
}) async {
  var pages = 0;
  Map<String, dynamic>? last;
  var size = 0;
  for (final f in [...files, if (file != null) file]) {
    size += await f.length();
  }
  var sent = 0;
  // One file, or the page files of an off-server copy in the order given.
  final lines = Stream.fromIterable([...files, if (file != null) file])
      .asyncExpand((f) =>
          f.openRead().transform(utf8.decoder).transform(const LineSplitter()));
  await for (final text in lines) {
    if (text.trim().isEmpty) continue;
    final Object? line;
    try {
      line = jsonDecode(text);
    } on FormatException {
      throw ServerProblem('bad_request');
    }
    if (line is! Map<String, dynamic>) throw ServerProblem('bad_request');
    final page = line;
    last = await _firmly((again) async {
      try {
        return await send(page);
      } on ServerProblem catch (e) {
        if (again &&
            nameNow != null &&
            page['last'] == true &&
            e.code == 'not_found') {
          return {'last': true, 'name': await nameNow()};
        }
        rethrow;
      }
    }, pages == 0, pause);
    pages++;
    onPage?.call(pages);
    sent += text.length + 1; // the pages are plain letters and numbers
    if (size > 0) onProgress?.call((sent / size).clamp(0.0, 1.0));
  }
  if (last == null || last['last'] != true) {
    throw ServerProblem('archive_short');
  }
  return (last['name'] as String?) ?? '';
}
