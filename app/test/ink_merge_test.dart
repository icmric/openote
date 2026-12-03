// S7 (sync-core-rework.md finding J): a drawing changed on two devices keeps
// both devices' strokes. Ink lives in a blob, so the block in the log is a
// reference; the field merge alone kept one reference and the other device's
// strokes disappeared from the page.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/ink/ink_storage.dart';
import 'package:openote/model/models.dart';
import 'package:openote/store/notebook_writer.dart' show sha256Hex;
import 'package:openote/sync/ink_merge.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/page_snapshot.dart';
import 'package:openote/sync/sync_recorder.dart';

Map<String, dynamic> pen(double x, {String colour = '#112233'}) => Stroke(
      tool: 'pen',
      colorHex: colour,
      size: 2,
      x: [x, x + 5, x + 9],
      y: [10, 14, 20],
      p: [0.5, 0.5, 0.5],
      // The same stroke in two versions has the same pen-down time.
      strokeStart: 1700000000000 + x.toInt(),
    ).toJson();

/// A loose ink block in the stored shape, its strokes written with [put].
Map<String, dynamic> stored(String id, List<Map<String, dynamic>> strokes,
    String Function(Uint8List) put,
    {int updatedAt = 1}) {
  final b = Block(
      id: id,
      type: BlockType.ink,
      x: 0,
      y: 0,
      content: {kLooseKey: true, kStrokesKey: strokes});
  final j = b.toJson()..['updatedAt'] = updatedAt;
  j['content'] = InkStorage.toPersisted(
      (j['content'] as Map).cast<String, dynamic>(), put);
  return j;
}

/// The x of each stroke's first point, which tells the test strokes apart.
List<double> xs(Map<String, dynamic> block, Uint8List? Function(String) read) =>
    [
      for (final s in strokesOfInk(block, read)!)
        ((s['x'] as List).first as num).toDouble()
    ];

void main() {
  late Directory dir;
  late SyncRecorder rec;
  late Map<String, Object?> settings;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('onote_ink_merge_');
    settings = {'deviceId': 'me'};
    rec = SyncRecorder.open(
      notebookId: 'nb',
      notebookPath: p.join(dir.path, 'nb.onote'),
      title: 'Ink',
      readSetting: (k) => settings[k],
      writeSetting: (k, v) => settings[k] = v,
      materialiseBlobs: false,
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  String put(Uint8List bytes) {
    final h = sha256Hex(bytes);
    rec.store.writeBlob(h, bytes);
    return h;
  }

  Uint8List? read(String h) => rec.store.readBlob(h);

  PageSnapshot snap(List<Map<String, dynamic>> blocks) =>
      PageSnapshot.ofJson('pg', {for (final b in blocks) b['id'] as String: b},
          PageProps().toJson());

  void theirs(Map<String, dynamic> block, {int seq = 1}) => rec.applyForeign([
        Op(
            device: 'other',
            seq: seq,
            lamport: 1000 + seq,
            timestamp: 0,
            kind: OpKind.blockSet,
            data: {'pageId': 'pg', 'block': block})
      ]);

  test('strokes drawn on both devices are all kept', () {
    final base = stored('i', [pen(0), pen(100)], put);
    rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap([base]));
    // The other device drew one stroke; this one rubbed one out and drew one.
    theirs(stored('i', [pen(0), pen(100), pen(200)], put, updatedAt: 2));
    final mine = stored('i', [pen(0), pen(300)], put, updatedAt: 3);
    rec.recordEdit(before: snap([base]), after: snap([mine]));

    final now = rec.state.pages['pg']!.blocks['i']!;
    expect(xs(now, read)..sort(), [0, 200, 300]);
    expect(inkInBlob(now), isTrue);
  });

  test('a stroke rubbed out on the other device stays rubbed out', () {
    final base = stored('i', [pen(0), pen(100)], put);
    rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap([base]));
    theirs(stored('i', [pen(0)], put, updatedAt: 2));
    final mine = stored('i', [pen(0), pen(100), pen(50)], put, updatedAt: 3);
    rec.recordEdit(before: snap([base]), after: snap([mine]));

    expect(xs(rec.state.pages['pg']!.blocks['i']!, read)..sort(), [0, 50]);
  });

  test('two identical strokes stay two', () {
    final base = stored('i', [pen(0)], put);
    rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap([base]));
    theirs(stored('i', [pen(0), pen(5)], put, updatedAt: 2));
    final mine = stored('i', [pen(0), pen(0)], put, updatedAt: 3);
    rec.recordEdit(before: snap([base]), after: snap([mine]));

    expect(xs(rec.state.pages['pg']!.blocks['i']!, read)..sort(), [0, 0, 5]);
  });

  test('the loose block is fitted to the strokes it holds', () {
    final base = stored('i', [pen(10)], put);
    rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap([base]));
    theirs(stored('i', [pen(10), pen(400)], put, updatedAt: 2));
    final mine = stored('i', [pen(10), pen(-50)], put, updatedAt: 3);
    rec.recordEdit(before: snap([base]), after: snap([mine]));

    final now = rec.state.pages['pg']!.blocks['i']!;
    expect((now['x'] as num).toDouble(), lessThanOrEqualTo(-50));
    expect((now['x'] as num) + (now['w'] as num), greaterThanOrEqualTo(409));
  });

  test('a drawing whose other version has not arrived is kept beside it', () {
    final base = stored('i', [pen(0)], put);
    rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap([base]));
    // Their blob is named but its bytes are not here yet.
    final unarrived = stored('i', [pen(0), pen(200)], (b) => sha256Hex(b),
        updatedAt: 2);
    theirs(unarrived);
    final kept = SyncRecorder.debugInkKeptBeside;
    final mine = stored('i', [pen(0), pen(300)], put, updatedAt: 3);
    rec.recordEdit(before: snap([base]), after: snap([mine]));

    expect(SyncRecorder.debugInkKeptBeside, kept + 1);
    final blocks = rec.state.pages['pg']!.blocks;
    // Theirs is untouched, still naming the blob on its way.
    expect(canonicalJson(blocks['i']), canonicalJson(unarrived));
    // Mine is a second box in the same place.
    final copies = blocks.values.where((b) => b['id'] != 'i').toList();
    expect(copies, hasLength(1));
    expect(xs(copies.single, read)..sort(), [0, 300]);
    expect(copies.single['x'], mine['x']);
  });

  test('bytes that do not match their name are not merged', () {
    final base = stored('i', [pen(0)], put);
    rec.recordEdit(before: PageSnapshot.empty('pg'), after: snap([base]));
    final other = stored('i', [pen(0), pen(200)], (b) {
      final h = sha256Hex(b);
      rec.store.writeBlob(h, Uint8List.fromList(b.sublist(0, b.length ~/ 2)));
      return h;
    }, updatedAt: 2);
    theirs(other);
    final kept = SyncRecorder.debugInkKeptBeside;
    rec.recordEdit(
        before: snap([base]),
        after: snap([stored('i', [pen(0), pen(300)], put, updatedAt: 3)]));
    expect(SyncRecorder.debugInkKeptBeside, kept + 1);
  });

  test('mergeInk reads strokes that are still inline on one side', () {
    final base = stored('i', [pen(0)], put);
    final inline = Map<String, dynamic>.of(base)
      ..['content'] = {
        kLooseKey: true,
        kStrokesKey: [pen(0), pen(70)]
      };
    final mine = stored('i', [pen(0), pen(90)], put, updatedAt: 3);
    final merged = mergeInk(base, mine, inline, read: read, write: put)!;
    expect(xs(merged, read)..sort(), [0, 70, 90]);
  });
}
