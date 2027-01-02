// "Move to my server" (docs/server/14 §3.4): what a notebook folder sends to a
// new server notebook, in what order and under which log ids. A fake server;
// made-up logs in temp folders only, never a real notebook.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as c;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_import.dart';
import 'package:openote/sync/server_wire.dart';

const _nb = '0198f3c2-0000-7000-8000-00000000b001';
const _me = '0198f3c2-0000-7000-8000-00000000d001';
const _ann = '0198f3c2-0000-7000-8000-00000000d002';
const _kim = '0198f3c2-0000-7000-8000-00000000d003';

String _line(String dev, int seq,
        {String text = '', String op = 'text.set', Object? d}) =>
    jsonEncode({
      'v': 1,
      'dev': dev,
      'seq': seq,
      'lc': seq,
      'ts': 1796083200000,
      'enc': 'none',
      'op': op,
      'd': d ?? {'text': 'line $seq$text'},
    });

class _Fake implements ImportLink {
  final calls = <String>[];
  final pushes = <({Map<String, dynamic> h, List<int> seqs})>[];
  final files = <String, Uint8List>{};
  Map<String, dynamic>? Function(Map<String, dynamic> h)? refuse;
  String? Function(Uint8List bytes)? noFile;

  @override
  Future<void> importOpen(String nb) async => calls.add('open');
  @override
  Future<List<String>> missing(String nb, List<String> ids) async => [
        for (final i in ids)
          if (!files.containsKey(i)) i
      ];
  @override
  Future<void> putFile(String nb, String id, Uint8List bytes,
      {required String mime}) async {
    calls.add('file');
    if (noFile?.call(bytes) case final code?) throw ServerProblem(code);
    files[id] = bytes;
  }

  @override
  Future<Map<String, dynamic>> push(
      String nb, Map<String, dynamic> h, Uint8List body) async {
    calls.add('push ${h['log']}${h['import'] == true ? ' import' : ''}');
    final no = refuse?.call(h);
    if (no != null) return no;
    final lines = decodeBatch(h['codec'] as String, body);
    pushes.add((
      h: h,
      seqs: [for (final l in lines) (jsonDecode(l) as Map)['seq'] as int]
    ));
    return {'t': 'ack', 'ref': h['ref'], 'pos': pushes.length};
  }

  @override
  Future<({String epoch, int lastPos})> importDone(String nb) async {
    calls.add('done');
    return (epoch: 'e2', lastPos: pushes.length);
  }
}

void main() {
  late Directory dir;
  late OpLogStore store;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('onote_import_');
    store = OpLogStore(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  ServerImport importer(_Fake f) =>
      ServerImport(link: f, notebook: _nb, store: store, self: _me);

  test(
      'pictures first, this device\'s log live, every other log imported, '
      'then the import closes', () async {
    final pic = Uint8List.fromList(List<int>.generate(300, (i) => i % 251));
    final hash = c.sha256.convert(pic).toString();
    store.writeBlob(hash, pic);
    store.appendLines(_me, [
      _line(_me, 1),
      _line(_me, 2,
          op: 'blob.put', d: {'hash': 'sha256:$hash', 'mime': 'image/png'}),
      _line(_me, 3),
    ]);
    // Ann's log has a hole (an old device's log need not be whole).
    store.appendLines(_ann, [_line(_ann, 1), _line(_ann, 4)]);

    final f = _Fake();
    final r = await importer(f).run();
    expect(f.calls, ['open', 'file', 'push $_me', 'push $_ann import', 'done']);
    expect(f.files[hash], pic);
    expect(f.pushes[0].h['refs'], [hash]);
    expect(f.pushes[0].seqs, [1, 2, 3]);
    expect([f.pushes[1].h['firstSeq'], f.pushes[1].h['lastSeq']], [1, 4]);
    expect(f.pushes[1].seqs, [1, 4]);
    expect((r.epoch, r.lastPos, r.sent), ('e2', 2, 3));
    expect(r.held, isEmpty);
  });

  test('a file too big for the server stays here and the rest goes; a full server refuses it all',
      () async {
    final big = Uint8List(900), small = Uint8List(10);
    final bigId = c.sha256.convert(big).toString();
    final smallId = c.sha256.convert(small).toString();
    store.writeBlob(bigId, big);
    store.writeBlob(smallId, small);
    store.appendLines(_me, [_line(_me, 1)]);
    final f = _Fake()..noFile = (b) => b.length > 500 ? 'file_too_large' : null;
    final r = await importer(f).run();
    expect(r.held, {bigId: 'file_too_large'});
    expect(f.files.keys, [smallId]);
    expect(f.calls.last, 'done');

    final full = _Fake()..noFile = (b) => b.length > 500 ? 'over_limit' : null;
    await expectLater(importer(full).run(),
        throwsA(isA<ServerProblem>().having((e) => e.code, 'code', 'over_limit')));
    expect(full.calls, isNot(contains('done')));
  });

  test(
      'a conflict copy, a second version of a seq and a line in the wrong '
      'file all go up as numbered copies; exact repeats do not', () async {
    store.appendLines(_me, [_line(_me, 1)]);
    store.appendLines(_ann, [
      _line(_ann, 1),
      _line(_ann, 2),
      _line(_ann, 2), // the same line twice: once
      _line(_ann, 2, text: ' again'), // a second version
      _line(_kim, 5), // Kim's line in Ann's file
    ]);
    // A cloud client's copy: one line Ann's log has, one it does not.
    store.appendLines('$_ann (1)', [_line(_ann, 1), _line(_ann, 3)]);

    final plan = await importer(_Fake()).planLogs();
    List<int> seqs(String log) => [for (final o in plan.copies[log]!) o.seq];
    expect(plan.copies.keys.toSet(),
        {_ann, '$_ann (1)', '$_ann (2)', '$_kim (1)'});
    expect(seqs(_ann), [1, 2]);
    expect(seqs('$_ann (1)'), [2]);
    expect(plan.copies['$_ann (1)']!.single.line, contains('again'));
    expect(seqs('$_ann (2)'), [3]);
    expect(seqs('$_kim (1)'), [5]);
    expect([for (final o in plan.own) o.seq], [1]);
  });

  test(
      'holes in this device\'s own log: it goes up imported, its ranges meeting, '
      'and a second version of a seq as a copy', () async {
    store.appendLines(_me, [
      _line(_me, 2),
      _line(_me, 5),
      _line(_me, 5, text: ' again'),
      _line(_me, 9),
    ]);
    // Two batches: the second line alone fills one.
    store.appendLines(_me, [_line(_me, 12, text: 'x' * 900 * 1024)]);
    final f = _Fake();
    final r = await importer(f).run();
    expect(f.calls, [
      'open', 'push $_me import', 'push $_me import', //
      'push $_me (1) import', 'done',
    ]);
    expect([for (final p in f.pushes) (p.h['firstSeq'], p.h['lastSeq'])],
        [(1, 9), (10, 12), (5, 5)]);
    expect(f.pushes.first.seqs, [2, 5, 9]);
    expect(r.sent, 12);
  });

  test('a refused batch stops the import with the server\'s reason', () async {
    store.appendLines(_me, [_line(_me, 1)]);
    store.appendLines(_ann, [_line(_ann, 1)]);
    final f = _Fake()
      ..refuse = (h) => h['import'] == true
          ? {'t': 'nack', 'ref': h['ref'], 'error': 'over_limit'}
          : null;
    await expectLater(
        importer(f).run(),
        throwsA(
            isA<ServerProblem>().having((e) => e.code, 'code', 'over_limit')));
    expect(f.calls.last, 'push $_ann import');
    expect(f.calls, isNot(contains('done')));
  });

  test('a push the server asks to wait for is waited out and sent again, nothing twice', () async {
    store.appendLines(_me, [_line(_me, 1), _line(_me, 2)]);
    var n = 0;
    final f = _Fake()
      ..refuse = (h) => ++n <= 2
          ? {'t': 'nack', 'ref': h['ref'], 'error': 'rate_limited', 'retryAfter': 5}
          : null;
    final waited = <Duration>[];
    final r = await ServerImport(
            link: f,
            notebook: _nb,
            store: store,
            self: _me,
            pause: (d) async => waited.add(d))
        .run();
    expect(waited, [const Duration(seconds: 5), const Duration(seconds: 5)]);
    expect(f.pushes, hasLength(1));
    expect(f.pushes.single.seqs, [1, 2]);
    expect(r.sent, 2);
  });

  test('waits that never end give up with the server\'s reason', () async {
    store.appendLines(_me, [_line(_me, 1)]);
    final f = _Fake()
      ..refuse = (h) => {'t': 'nack', 'ref': h['ref'], 'error': 'rate_limited'};
    var waits = 0;
    await expectLater(
        ServerImport(
                link: f,
                notebook: _nb,
                store: store,
                self: _me,
                pause: (d) async => waits++)
            .run(),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'rate_limited')));
    expect(waits, 40);
  });
}
