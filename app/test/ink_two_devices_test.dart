// S7 (sync-core-rework.md finding J, #65, #72): ink on two devices, through
// the real `AppState`.
//
// Strokes are stored in a blob, so a drawing in the log is a reference. When
// this device saves a drawing that another device has changed since this one
// last received it, the two are merged stroke by stroke. Before S7 the field
// merge kept this device's reference and the other device's change was undone
// on the page (a stroke it rubbed out came back, a stroke it drew vanished).
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/ink/ink_storage.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/notebook_writer.dart' show sha256Hex;
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/sync_recorder.dart';

import 'support/sqlite.dart';

/// A pen stroke whose first point is at [x], so the test can tell strokes
/// apart by it.
Map<String, dynamic> pen(double x) => Stroke(
      tool: 'pen',
      colorHex: '#224466',
      size: 2,
      x: [x, x + 4, x + 8],
      y: [30, 34, 40],
      p: [0.5, 0.5, 0.5],
      strokeStart: 1700000000000 + x.toInt(),
    ).toJson();

/// One stroke drawn here, as the canvas adds it: a loose block of its own.
Block drawn(double x) {
  final b = Block(
      type: BlockType.ink,
      x: x,
      y: 30,
      w: 8,
      h: 10,
      content: {
        kStrokesKey: [pen(x)]
      });
  return b;
}

/// The first x of every stroke on the page, sorted.
List<double> strokesShown(List<Block> blocks) => [
      for (final b in blocks)
        if (b.type == BlockType.ink)
          for (final s in InkStorage.strokesOf(b.content))
            ((s as Map)['x'] as List).first as double
    ]..sort();

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('onote_ink_two_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('a stroke drawn on another device stays when this device rubs out '
      'one of the same drawing', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final repo = await Repository.openAt(root);
    addTearDown(repo.dispose);
    final nb = (await repo.createNotebook('Ink')).id;
    final first = AppState(repo)..notebookId = nb;
    addTearDown(first.dispose);
    first.reloadNodes();
    final page = first.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    first.pageId = page;
    first.blocks = [drawn(0), drawn(100)];
    first.markDirty();
    await first.flushSave();
    final drawing = repo
        .readPage(nb, page)
        .stored
        .firstWhere((b) => b.type == BlockType.ink);

    // The other device drew a stroke at 200 into the same drawing, and its
    // line is in the log; this device has not pulled it yet (a restart, say).
    final store = OpLogStore.forNotebook(
        repo.notebooks.firstWhere((n) => n.id == nb).file);
    String put(Uint8List bytes) {
      final h = sha256Hex(bytes);
      store.writeBlob(h, bytes);
      return h;
    }

    final theirs = drawing.toJson()
      ..['updatedAt'] = drawing.updatedAt + 10
      ..['content'] = InkStorage.toPersisted({
        kLooseKey: true,
        kStrokesKey: [pen(0), pen(100), pen(200)]
      }, put);
    store.append('other', [
      Op(
          device: 'other',
          seq: 1,
          lamport: 9000,
          timestamp: 1,
          kind: OpKind.blockSet,
          data: {'pageId': page, 'block': theirs})
    ]);

    // This device opens the page again and rubs out the stroke at 0.
    final app = AppState(repo)..notebookId = nb;
    addTearDown(app.dispose);
    app.reloadNodes();
    await app.selectPage(page);
    expect(strokesShown(app.blocks), [0, 100]);
    app.blocks = [
      for (final b in app.blocks)
        if (!(b.type == BlockType.ink &&
            strokesShown([b]).contains(0.0)))
          b
    ];
    app.markDirty();
    final merges = SyncRecorder.debugMerges;
    await app.flushSave();
    expect(SyncRecorder.debugMerges, greaterThan(merges),
        reason: 'the save met the other device\'s version and merged');
    await app.syncPull(nb);

    // Before S7 the two references were merged as text: the drawing named a
    // blob that does not exist and showed nothing at all.
    expect(strokesShown(app.blocks), [100, 200],
        reason: 'their stroke is kept and mine is rubbed out');
    expect(strokesShown(repo.readPage(nb, page).blocks), [100, 200]);
  });

  for (final seed in [1, 2, 3]) {
    test('two devices drawing and rubbing out on one page take turns and '
        'agree, with nothing lost or brought back (seed $seed)', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final rnd = Random(seed);
      final shared = Directory(p.join(root.path, 'FakeDrive'))..createSync();

      final repoA = await Repository.openAt(
          Directory(p.join(root.path, 'wsA'))..createSync());
      addTearDown(repoA.dispose);
      final nbA = (await repoA.createNotebook('Shared')).id;
      final a = AppState(repoA)..notebookId = nbA;
      addTearDown(a.dispose);
      a.reloadNodes();
      final page = a.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      a.pageId = page;
      a.blocks = [drawn(0), drawn(10)];
      a.markDirty();
      await a.flushSave();
      final path = await a.moveNotebookToFolder(nbA, shared.path);
      await a.setAutoSync(false);
      await a.selectPage(page);

      final repoB = await Repository.openAt(
          Directory(p.join(root.path, 'wsB'))..createSync());
      addTearDown(repoB.dispose);
      final b = AppState(repoB);
      addTearDown(b.dispose);
      await b.openExistingNotebook(path);
      await b.setAutoSync(false);
      final nbB = repoB.notebooks.firstWhere((n) => n.title == 'Shared').id;
      if (b.notebookId != nbB) await b.selectNotebook(nbB);
      await b.selectPage(page);

      final devices = [(app: a, nb: nbA), (app: b, nb: nbB)];
      final expected = <double>{0, 10};
      var next = 20.0;
      for (var turn = 0; turn < 24; turn++) {
        final dev = devices[turn % 2];
        final app = dev.app;
        await app.syncPull(dev.nb);
        expect(strokesShown(app.blocks), expected.toList()..sort(),
            reason: 'turn $turn: the page as the other device left it');
        final shown = strokesShown(app.blocks);
        if (shown.isNotEmpty && rnd.nextDouble() < 0.4) {
          // Rub out one stroke, whoever drew it.
          final x = shown[rnd.nextInt(shown.length)];
          app.blocks = [
            for (final blk in app.blocks)
              if (!(blk.type == BlockType.ink &&
                  strokesShown([blk]).length == 1 &&
                  strokesShown([blk]).single == x))
                blk
          ];
          expected.remove(x);
        } else {
          for (var i = rnd.nextInt(3); i >= 0; i--) {
            app.blocks = [...app.blocks, drawn(next)];
            expected.add(next);
            next += 10;
          }
        }
        app.markDirty();
        await app.flushSave();
      }
      for (final dev in [...devices, ...devices]) {
        await dev.app.syncPull(dev.nb);
      }
      final want = expected.toList()..sort();
      expect(strokesShown(a.blocks), want);
      expect(strokesShown(b.blocks), want);
      expect(strokesShown(repoA.readPage(nbA, page).blocks), want);
      expect(strokesShown(repoB.readPage(nbB, page).blocks), want);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}

