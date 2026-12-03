// Switching notebook while the old page still has something to save.
//
// `selectNotebook` flushed, then set `notebookId`, then let `selectPage` run.
// `selectPage` first drops the empty text box the person was in, which marks
// the page dirty, and only then flushes: with `notebookId` already the new
// notebook and `pageId` still the old page. The save wrote `(new notebook, old
// page id)`: a foreign-key failure at best, the old page's content into a
// duplicated notebook at worst. A page also loads with `pageId` set and
// `blocks` empty, so a stray `markDirty` then would have written an empty page.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/media_drop.dart';
import 'package:openote/core/engine.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() {
    AppState.syncLogEnabled = false;
  });
  tearDown(() async {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// Two notebooks; the first has one page holding a text box.
  Future<(String, String, String)> twoNotebooks() async {
    tmp = Directory.systemTemp.createTempSync('onote_nbswitch_');
    repo = await Repository.openAt(tmp);
    final a = await repo.createNotebook('A');
    final b = await repo.createNotebook('B');
    app = AppState(repo)
      ..notebookId = a.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    final page = app.importNode(
        a.id,
        TreeNode(
            kind: NodeKind.page,
            parentId: section.id,
            title: 'Page',
            position: 'a0'));
    app.importPage(
        a.id,
        page.id,
        [
          Block(type: BlockType.text, x: 0, y: 0, content: {'text': 'kept'})
        ],
        PageProps());
    app.reloadNodes();
    await app.selectPage(page.id);
    return (a.id, b.id, page.id);
  }

  test('an empty box left behind is dropped and saved in its own notebook',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, b, page) = await twoNotebooks();
    final empty =
        app.addBlock(Block(type: BlockType.text, x: 0, y: 200, content: {}));
    app.editingBlockId = empty.id;
    app.pendingEmptyBlockId = empty.id;

    await app.selectNotebook(b);
    await app.flushSave();

    expect(app.notebookId, b);
    expect(app.saveError, isNull,
        reason: 'nothing was written into the wrong notebook');
    final back = repo.readPage(a, page);
    expect(back.blocks.map((x) => x.content['text']), ['kept'],
        reason: 'the empty box is gone from the notebook it was made in');
    expect(repo.loadNodes(b).any((n) => n.id == page), isFalse);
  });

  test('a save never runs while the page is still loading', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, _, page) = await twoNotebooks();
    app.markDirty();
    app.pageLoading = true;
    app.blocks = [];
    await app.flushSave();
    app.pageLoading = false;
    expect(repo.readPage(a, page).blocks, isNotEmpty,
        reason: 'an empty stand-in for a page that has not arrived was saved');
  });

  test('a page is never written into a notebook it was not opened in',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (_, b, page) = await twoNotebooks();
    app.markDirty();
    app.notebookId = b; // something moved the notebook under the open page
    await app.flushSave();
    expect(app.saveError, isNull);
    expect(repo.loadNodes(b).any((n) => n.id == page), isFalse);
    app.notebookId = null;
  });

  test('a page read late does not replace the page chosen after it', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    tmp = Directory.systemTemp.createTempSync('onote_nbswitch_race_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('A');
    final slow = _GatedEngine(MirrorEngine(repo));
    app = AppState(repo, engine: slow)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    String add(String title, String text, String pos) {
      final n = app.importNode(
          nb.id,
          TreeNode(
              kind: NodeKind.page,
              parentId: section.id,
              title: title,
              position: pos));
      app.importPage(
          nb.id,
          n.id,
          [Block(type: BlockType.text, x: 0, y: 0, content: {'text': text})],
          PageProps());
      return n.id;
    }

    final one = add('One', 'ONE', 'a0');
    final two = add('Two', 'TWO', 'b0');
    app.reloadNodes();

    slow.hold(one);
    final first = app.selectPage(one);
    // sleep-ok: lets the held read start before the next step
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await app.selectPage(two); // chosen after, arrives first
    slow.release(one);
    await first;

    expect(app.pageId, two);
    expect(app.blocks.map((b) => b.content['text']), ['TWO'],
        reason: 'the late read of page one was written onto page two');
  });

  test('files read for a drop are not placed on the page opened meanwhile (#109)',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (a, _, page) = await twoNotebooks();
    final file = File('${tmp.path}/note.txt')..writeAsStringSync('hello');
    final other = app.importNode(
        a,
        TreeNode(
            kind: NodeKind.page,
            parentId: app.nodes.firstWhere((n) => n.kind == NodeKind.section).id,
            title: 'Other',
            position: 'z0'));
    app.reloadNodes();
    final gate = Completer<Uint8List>();
    final before = app.blocks.length;
    final dropping = dropFilesOntoCanvas(app, [file.path], Offset.zero,
        readFile: (_) => gate.future);
    await app.selectPage(other.id); // the person moves on during the read
    gate.complete(Uint8List.fromList([104, 105]));
    expect(await dropping, 0);
    expect(app.pageId, other.id);
    expect(app.blocks, isEmpty, reason: 'nothing landed on the new page');
    await app.selectPage(page);
    expect(app.blocks.length, before, reason: 'nor on the old one');
  });

  test('a page added while another notebook is chosen stays in its own '
      'notebook and does not open there', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    tmp = Directory.systemTemp.createTempSync('onote_nbswitch_add_');
    repo = await Repository.openAt(tmp);
    final nbA = await repo.createNotebook('A');
    final nbB = await repo.createNotebook('B');
    final slow = _GatedEngine(MirrorEngine(repo));
    app = AppState(repo, engine: slow)
      ..notebookId = nbA.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    final first = app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    final other = app.importNode(
        nbA.id,
        TreeNode(kind: NodeKind.section, title: 'Other', position: 'z0'));
    final neighbour = app.importNode(
        nbA.id,
        TreeNode(
            kind: NodeKind.page,
            parentId: other.id,
            title: 'Neighbour',
            position: 'a0'));
    app.importPage(nbA.id, neighbour.id, const <Block>[], PageProps());
    final home = app.importNode(
        nbA.id,
        TreeNode(
            kind: NodeKind.page,
            parentId: first.id,
            title: 'Home',
            position: 'a1'));
    app.importPage(nbA.id, home.id, const <Block>[], PageProps());
    app.reloadNodes();
    await app.selectPage(home.id);

    int pagesIn(String nb) =>
        repo.loadNodes(nb).where((n) => n.kind == NodeKind.page).length;
    final had = pagesIn(nbA.id);
    slow.hold(neighbour.id); // the new page reads its neighbour's shape
    final adding = app.addPage(sectionId: other.id);
    // sleep-ok: lets the held read start before the next step
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await app.selectNotebook(nbB.id);
    slow.release(neighbour.id);
    await adding;

    expect(app.notebookId, nbB.id);
    expect(app.nodes.any((n) => n.title == 'Neighbour'), isFalse);
    expect(pagesIn(nbA.id), had + 1, reason: 'the new page is in the notebook it was made in');
    expect(app.pageId, isNot(isIn(
        repo.loadNodes(nbA.id).map((n) => n.id).toSet())));
  });
}

/// An engine whose reads of chosen pages wait until released.
class _GatedEngine implements DocumentEngine {
  _GatedEngine(this.inner);
  final DocumentEngine inner;
  final _gates = <String, Completer<void>>{};
  void hold(String page) => _gates[page] = Completer<void>();
  void release(String page) => _gates[page]?.complete();

  @override
  String get label => inner.label;
  @override
  String? get lastSavedHash => inner.lastSavedHash;
  @override
  Future<PageData> loadPage(String notebookId, String pageId) async {
    final g = _gates[pageId];
    if (g != null) await g.future;
    return inner.loadPage(notebookId, pageId);
  }

  @override
  Future<void> savePage(String notebookId, String pageId, List<Block> blocks,
          PageProps props) =>
      inner.savePage(notebookId, pageId, blocks, props);
  @override
  void pageRewritten(String pageId) => inner.pageRewritten(pageId);
}
