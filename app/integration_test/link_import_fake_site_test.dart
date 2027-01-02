// The whole link-import path in the real hidden browser window against a
// made-up site that behaves like a shared OneNote on SharePoint: the pasted
// address redirects to the document page and sets a guest cookie, the page's
// own address lists the folders, and files download only with that cookie.
// No real link is used. Results go to a file the workflow prints.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:openote/onenote/link_browser.dart';
import 'package:openote/onenote/link_browser_webview.dart';
import 'package:openote/onenote/share_files.dart';
import 'package:path/path.dart' as p;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('a pasted link comes back as files through the hidden window', () async {
    final sw = Stopwatch()..start();
    final steps = StringBuffer();
    void say(String s) => steps.writeln('STEP ${sw.elapsedMilliseconds} ms: $s');

    final rnd = Random(7);
    Uint8List bytes(int n) =>
        Uint8List.fromList(List<int>.generate(n, (_) => rnd.nextInt(256)));
    final fileA = bytes(40 * 1024 * 1024 + 123); // many chunks, so the speed shows
    final fileB = bytes(5000);

    final server = await HttpServer.bind('127.0.0.1', 0);
    final base = 'http://127.0.0.1:${server.port}';
    const root = '/personal/x';
    const id = 'AAAA-BBBB';
    server.listen((req) async {
      final path = req.uri.path;
      final cookie = req.headers.value('cookie') ?? '';
      final authed = cookie.contains('FedAuth=guest');
      void json(Object o, [int code = 200]) {
        req.response
          ..statusCode = code
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(o));
        req.response.close();
      }

      if (path == '/s/abc') {
        req.response
          ..statusCode = 302
          ..headers.set('location',
              '$root/_layouts/15/Doc.aspx?sourcedoc=%7B$id%7D&action=default')
          ..headers.set('set-cookie', 'FedAuth=guest; Path=/; HttpOnly');
        await req.response.close();
      } else if (path.startsWith('$root/_layouts/')) {
        req.response
          ..headers.contentType = ContentType.html
          ..write('<html><body>notebook</body></html>');
        await req.response.close();
      } else if (path.startsWith('$root/_api/v2.0/drive/items/')) {
        if (!authed) return json({'error': 'no'}, 401);
        final rest = path.substring('$root/_api/v2.0/drive/items/'.length);
        if (rest == id) {
          json({'name': 'Fake notebook', 'folder': {'childCount': 2}});
        } else if (rest == '$id/children') {
          json({
            'value': [
              {'id': 'd1', 'name': 'Group', 'folder': {'childCount': 1}},
              {
                'id': 'fa',
                'name': 'Maths.one',
                'size': fileA.length,
                '@content.downloadUrl': '$base/dl/a'
              },
            ]
          });
        } else if (rest == 'd1/children') {
          json({
            'value': [
              {
                'id': 'fb',
                'name': 'Notes.one',
                'size': fileB.length,
                '@content.downloadUrl': '$base/dl/b'
              },
            ]
          });
        } else {
          json({'error': 'missing'}, 404);
        }
      } else if (path == '/dl/a' || path == '/dl/b') {
        if (!authed) {
          req.response.statusCode = 401;
          await req.response.close();
          return;
        }
        req.response.add(path == '/dl/a' ? fileA : fileB);
        await req.response.close();
      } else {
        req.response.statusCode = 404;
        await req.response.close();
      }
    });

    debugPublicLinkHosts.add('127.0.0.1');
    final session = WebviewPublicLink();
    final into = Directory.systemTemp.createTempSync('onote_fake_');
    Object? failure;
    try {
      say('opening');
      final nb = await session.open(Uri.parse('$base/s/abc'),
          onStage: (s, {int done = 0, int total = 0, int bytes = 0, int totalBytes = 0}) =>
              say('stage ${s.name} $done/$total'));
      say('listed: ${nb.name}, ${nb.files.map((f) => '${f.path}:${f.size}').toList()}');
      final dl = Stopwatch()..start();
      await session.download(nb, into);
      say('downloaded ${(fileA.length + fileB.length) / 1048576} MB in ${dl.elapsedMilliseconds} ms');
      final a = File(p.join(into.path, 'Maths.one')).readAsBytesSync();
      final b = File(p.join(into.path, 'Group', 'Notes.one')).readAsBytesSync();
      say('A identical: ${a.length == fileA.length && _same(a, fileA)}');
      say('B identical: ${b.length == fileB.length && _same(b, fileB)}');
      if (!_same(a, fileA) || !_same(b, fileB)) failure = 'bytes differ';
    } on Object catch (e) {
      say('FAILED: ${e.runtimeType} ${e is ShareFilesException ? e.step : e}');
      failure = e;
    } finally {
      await session.close();
      await server.close(force: true);
      try {
        into.deleteSync(recursive: true);
      } on Object {
        // best effort
      }
    }
    say('done');
    // The runner shows a test's output only when it fails, so a run made to
    // report asks for that on purpose.
    if (const bool.fromEnvironment('SHOW_STEPS')) fail('REPORT\n$steps');
    expect(failure, isNull, reason: '$steps');
    // The run prints this on success too.
    stdout.writeln(steps);
  }, timeout: const Timeout(Duration(minutes: 8)));
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
