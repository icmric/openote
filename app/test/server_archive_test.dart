// Server archive (docs/server/05 §8): the app only carries the server's
// locked pages to a file and back, in order, and says so when the file is
// cut short. It never opens a page.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_archive.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('archive_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('writes each page the server sends, in order, and moves the file into place at the end', () async {
    final asked = <Object?>[];
    Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
      final b = body! as Map;
      asked.add(b['cursor']);
      expect(m, 'POST');
      expect(p, '/api/v1/org/archive');
      expect(b['key'], 'K');
      final n = asked.length;
      return {
        'line': {'n': n},
        'next': n < 3 ? {'at': n} : null
      };
    }

    final out = File('${dir.path}/a.jsonl');
    final seen = <int>[];
    final pages =
        await saveArchive(call: call, key: 'K', out: out, onPage: seen.add);
    expect(pages, 3);
    expect(seen, [1, 2, 3]);
    expect(asked, [null, {'at': 1}, {'at': 2}]);
    expect(out.readAsLinesSync().map((l) => jsonDecode(l)['n']), [1, 2, 3]);
    expect(File('${out.path}.part').existsSync(), isFalse);
  });

  test('a failed save leaves no file that looks like an archive', () async {
    var n = 0;
    Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
      if (++n == 2) throw ServerProblem('offline');
      return {'line': {'n': n}, 'next': {'at': n}};
    }

    final out = File('${dir.path}/a.jsonl');
    await expectLater(saveArchive(call: call, key: 'K', out: out),
        throwsA(isA<ServerProblem>()));
    expect(out.existsSync(), isFalse);
    expect(File('${out.path}.part').existsSync(), isFalse);
  });

  test('sends every line back in order and returns the name once the last is in', () async {
    final f = File('${dir.path}/a.jsonl')
      ..writeAsStringSync('{"n":1}\n{"n":2}\n\n{"n":3}\n');
    final sent = <int>[];
    final name = await restoreArchive(
        file: f,
        send: (line) async {
          sent.add(line['n'] as int);
          return {'ok': true, 'last': sent.length == 3, if (sent.length == 3) 'name': 'Riverside'};
        });
    expect(sent, [1, 2, 3]);
    expect(name, 'Riverside');
  });

  test('says so when the file ends before the server had its last page, or is not an archive', () async {
    final f = File('${dir.path}/a.jsonl')..writeAsStringSync('{"n":1}\n');
    await expectLater(
        restoreArchive(file: f, send: (_) async => {'ok': true, 'last': false}),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'archive_short')));
    f.writeAsStringSync('not json\n');
    await expectLater(
        restoreArchive(file: f, send: (_) async => {'ok': true}),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'bad_request')));
  });

  test('sends the pages of several files in the order given (an off-server copy is a folder of pages)', () async {
    final a = File('${dir.path}/000001.jsonl')..writeAsStringSync('{"n":1}\n');
    final b = File('${dir.path}/000002.jsonl')..writeAsStringSync('{"n":2,"last":true}\n');
    final seen = <int>[];
    final name = await restoreArchive(
        files: [a, b],
        send: (line) async {
          seen.add(line['n'] as int);
          return {'last': line['last'] == true, 'name': 'Riverside'};
        });
    expect(seen, [1, 2]);
    expect(name, 'Riverside');
  });
}
