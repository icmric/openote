// Two real `AppState`s on one shared folder, both typing, with changes
// arriving every 100 ms (sync-core-rework.md S4, "done when").
//
// Each device types into its own box through the `Block` object it was given,
// the way the text box's editing session does (it holds the block and writes
// into it on every keystroke), and now and then adds a box. Pulls land while
// that is going on. Before S4 a pull replaced every block object on the open
// page, so the next keystroke went into a block nothing read any more and was
// lost; this checks that nothing typed is lost and that both devices end with
// the same page, in the editor and in the container.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('onote_live_two_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  Map<String, String> pageOf(List<Block> blocks) => {
        for (final b in blocks) b.id: canonicalJson(b.content),
      };

  for (final seed in [1, 2, 3]) {
    test('two devices typing with pulls every 100 ms converge and lose '
        'nothing (seed $seed)', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final rnd = Random(seed);
      final shared = Directory(p.join(root.path, 'FakeDrive'))..createSync();

      // Device A: a notebook with A's box, moved into the shared folder.
      final repoA = await Repository.openAt(
          Directory(p.join(root.path, 'wsA'))..createSync());
      addTearDown(repoA.dispose);
      final nbRef = await repoA.createNotebook('Shared');
      final a = AppState(repoA)..notebookId = nbRef.id;
      addTearDown(a.dispose);
      a.reloadNodes();
      final page = a.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      a.pageId = page;
      final boxA = Block(
          type: BlockType.text, x: 0, y: 200, content: {'text': 'A:'});
      final boxB = Block(
          type: BlockType.text, x: 0, y: 400, content: {'text': 'B:'});
      a.blocks = [boxA, boxB];
      a.markDirty();
      await a.flushSave();
      final path = await a.moveNotebookToFolder(nbRef.id, shared.path);
      await a.setAutoSync(false);
      await a.selectPage(page);

      // Device B joins.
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
      expect(b.blockById(boxA.id), isNotNull, reason: 'B sees the page');

      // What each device has typed, and the box it holds while typing.
      final devices = [
        (app: a, nb: nbRef.id, box: a.blockById(boxA.id)!, typed: 'A:'),
        (app: b, nb: nbB, box: b.blockById(boxB.id)!, typed: 'B:'),
      ];
      final typed = ['A:', 'B:'];
      final added = <String>{};

      for (var tick = 0; tick < 40; tick++) {
        for (var d = 0; d < 2; d++) {
          final dev = devices[d];
          final app = dev.app;
          final roll = rnd.nextDouble();
          if (roll < 0.8) {
            // A keystroke, through the block the editor holds.
            final text = dev.box.content['text'] as String;
            final at = 2 + rnd.nextInt(text.length - 1);
            final ch = String.fromCharCode(0x61 + rnd.nextInt(26));
            dev.box.content['text'] =
                text.substring(0, at) + ch + text.substring(at);
            dev.box.updatedAt = nowMs();
            typed[d] = dev.box.content['text'] as String;
            app.markDirty();
          } else if (roll < 0.9) {
            final nb = Block(
                type: BlockType.text,
                x: 400,
                y: 100.0 * added.length,
                content: {'text': 'new from ${d == 0 ? 'A' : 'B'} $tick'});
            app.blocks = [...app.blocks, nb];
            added.add(nb.id);
            app.markDirty();
          }
          if (rnd.nextBool()) {
            // The pull saves first, then folds the other device's lines.
            await app.syncPull(dev.nb);
          } else if (rnd.nextBool()) {
            await app.flushSave();
          }
        }
        // The pace is the point, and no expect waits on it.
        // sleep-ok: edits arrive every 100 ms, as the plan's bar asks
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      // Settle.
      for (var round = 0; round < 3; round++) {
        for (final dev in devices) {
          await dev.app.flushSave();
          await dev.app.syncPull(dev.nb);
        }
      }

      expect(a.blockById(boxA.id)!.content['text'], typed[0],
          reason: "every character A typed is in A's box on A");
      expect(b.blockById(boxB.id)!.content['text'], typed[1],
          reason: "every character B typed is in B's box on B");
      expect(pageOf(b.blocks), pageOf(a.blocks),
          reason: 'both editors show the same page');
      expect(pageOf(repoA.readPage(nbRef.id, page).blocks), pageOf(a.blocks),
          reason: "A's container holds what A shows");
      expect(pageOf(repoB.readPage(nbB, page).blocks), pageOf(b.blocks),
          reason: "B's container holds what B shows");
      expect(a.blocks.map((x) => x.id).toSet(), containsAll(added));
      expect(identical(a.blockById(boxA.id), devices[0].box), isTrue,
          reason: 'the box A was typing in is still the same object');
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
