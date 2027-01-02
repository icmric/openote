import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/bytes.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_http.dart';
import 'package:openote/sync/server_http_native.dart' show mostAnswerBytes;
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late HttpServer server;
  late Uri base;
  // What the local server sends at /file: this many bytes, or forever.
  var size = 0;
  var forever = false;
  var declare = true;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('download');
    server = await HttpServer.bind('127.0.0.1', 0);
    base = Uri.parse('http://127.0.0.1:${server.port}/file');
    server.listen((r) async {
      final chunk = List<int>.filled(1 << 20, 7);
      final endless = forever, total = size;
      var gone = false;
      r.response.done.catchError((_) {gone = true;}).then((_) => gone = true);
      try {
        if (declare && !endless) r.response.contentLength = total;
        var sent = 0;
        while (!gone && (endless || sent < total)) {
          final n = endless ? chunk.length : (total - sent).clamp(0, chunk.length);
          r.response.add(n == chunk.length ? chunk : chunk.sublist(0, n));
          sent += n;
          await r.response.flush();
          await Future<void>.delayed(Duration.zero); // lets the event loop run
          if (sent > (256 << 20)) break; // the client is long gone
        }
        await r.response.close();
      } catch (_) {}
    });
  });
  tearDown(() async {
    await server.close(force: true);
    tmp.deleteSync(recursive: true);
  });

  test('a file longer than any ordinary answer may be is saved to disk', () async {
    final saved = mostAnswerBytes;
    mostAnswerBytes = 4 << 20; // stands in for 512 MiB
    addTearDown(() => mostAnswerBytes = saved);
    size = 6 << 20; // over it
    final http = createServerHttp() as ServerHttpDownloads;
    final to = p.join(tmp.path, 'got');
    final r = await http.download(
        'GET', base, {}, const Duration(seconds: 30), to, 64 << 20);
    expect(r.status, 200);
    expect(File(to).lengthSync(), size);
    // The same length as an ordinary answer is refused.
    await expectLater(
        (createServerHttp()).send('GET', base, {}, const [], const Duration(seconds: 30)),
        throwsA(isA<ServerProblem>()));
  });

  test('a file over what the server said, or over the most, is cut off and removed', () async {
    final http = createServerHttp() as ServerHttpDownloads;
    final to = p.join(tmp.path, 'got');
    size = 6 << 20;
    await expectLater(
        http.download('GET', base, {}, const Duration(seconds: 30), to, 4 << 20),
        throwsA(isA<ServerProblem>()));
    expect(File(to).existsSync(), isFalse);
    forever = true;
    await expectLater(
        http.download('GET', base, {}, const Duration(seconds: 30), to, 4 << 20),
        throwsA(isA<ServerProblem>()));
    expect(File(to).existsSync(), isFalse);
  });

  test('a downloaded blob is checked from the file and only then named', () async {
    final store = OpLogStore(Directory(p.join(tmp.path, 'nb.onotebook')))
      ..ensureInitialised(notebookId: 'nb', title: 'T');
    final bytes = List<int>.filled(3 << 20, 9);
    final hash = sha256Hex(bytes);
    final part = store.downloadTarget(hash)!;
    part.writeAsBytesSync(bytes);
    expect(await store.takeDownloadedBlob(hash, part), isTrue);
    expect(store.hasBlob(hash), isTrue);
    expect(part.existsSync(), isFalse);

    final wrong = store.downloadTarget('c' * 64)!;
    wrong.writeAsBytesSync([1, 2, 3]);
    expect(await store.takeDownloadedBlob('c' * 64, wrong), isFalse);
    expect(store.hasBlob('c' * 64), isFalse);
    expect(wrong.existsSync(), isFalse);
  });
}
