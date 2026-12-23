// Two devices drawing in one flowchart at once: each shape and each arrow is
// its own box, so what one does to one of them never undoes what the other did
// to another, and an arrow whose shape has gone never takes the page with it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('onote_flow_two_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  Block shape(String id, double y) => Block(
      id: id,
      type: BlockType.shape,
      x: 200,
      y: y,
      w: 150,
      h: 54,
      content: {'shape': 'step', 'text': id});

  Future<({AppState a, AppState b, Future<void> Function() settle})> pair() async {
    final shared = Directory(p.join(root.path, 'FakeDrive'))..createSync();
    final repoA = await Repository.openAt(
        Directory(p.join(root.path, 'wsA'))..createSync());
    addTearDown(repoA.dispose);
    final nbRef = await repoA.createNotebook('Shared');
    final a = AppState(repoA)..notebookId = nbRef.id;
    addTearDown(a.dispose);
    a.reloadNodes();
    final page = a.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    a.pageId = page;
    a.blocks = [shape('one', 200), shape('two', 320), shape('three', 440)];
    a.connectFlow(a.blockById('one')!, FlowSide.bottom, a.blockById('two')!);
    a.markDirty();
    await a.flushSave();
    final path = await a.moveNotebookToFolder(nbRef.id, shared.path);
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

    Future<void> settle() async {
      for (var round = 0; round < 3; round++) {
        for (final (app, nb) in [(a, nbRef.id), (b, nbB)]) {
          await app.flushSave();
          await app.syncPull(nb);
        }
      }
    }

    return (a: a, b: b, settle: settle);
  }

  Map<String, String> pageOf(AppState app) => {
        for (final b in app.blocks)
          b.id: canonicalJson({...b.toJson()..remove('updatedAt')}),
      };

  test('one moves a shape while the other writes in it and restyles its arrow',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (:a, :b, :settle) = await pair();
    expect(b.blocks, hasLength(4));
    final arrow =
        a.blocks.firstWhere((x) => x.type == BlockType.connector).id;

    final moved = a.blockById('two')!;
    a.pushUndo();
    moved.x = 520;
    a.updateBlock(moved);
    b.setFlowStyle([b.blockById(arrow)!], 'dash', true);
    b.setFlowStyle([b.blockById('three')!], 'color', 'fern');
    await settle();

    expect(pageOf(a), pageOf(b));
    for (final app in [a, b]) {
      expect(app.blockById('two')!.x, 520);
      expect(app.blockById(arrow)!.content['dash'], true);
      expect(app.blockById('three')!.content['color'], 'fern');
      // Nobody wrote the arrow's path, and both draw it to the moved shape.
      final path = app.flow.pathOf(app.blockById(arrow)!);
      expect(app.blockRect(app.blockById('two')!).inflate(1).contains(path.end),
          isTrue);
    }
    expect(a.flow.pathOf(a.blockById(arrow)!).points,
        b.flow.pathOf(b.blockById(arrow)!).points);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('one deletes a shape as the other joins an arrow to it', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (:a, :b, :settle) = await pair();
    a.select('three');
    a.removeSelected();
    final c = b.connectFlow(
        b.blockById('two')!, FlowSide.bottom, b.blockById('three')!)!;
    final end = b.flow.pathOf(c).end;
    await settle();

    expect(pageOf(a), pageOf(b));
    for (final app in [a, b]) {
      expect(app.blockById('three'), isNull);
      final left = app.blockById(c.id);
      expect(left, isNotNull, reason: 'an arrow somebody drew is not lost');
      expect((app.flow.pathOf(left!).end - end).distance, lessThan(1),
          reason: 'it stays where it pointed');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('both add a shape from the same + at once', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (:a, :b, :settle) = await pair();
    a.addFlowShape(a.blockById('three')!, FlowSide.bottom);
    b.addFlowShape(b.blockById('three')!, FlowSide.bottom);
    await settle();
    expect(pageOf(a), pageOf(b));
    expect(a.blocks.where((x) => x.type == BlockType.shape), hasLength(5));
    expect(a.blocks.where((x) => x.type == BlockType.connector), hasLength(3));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
