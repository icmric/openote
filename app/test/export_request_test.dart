// One way to export (v1.0.3 S12): a page, a page group, a section, a group or
// the whole notebook, as a PDF, Markdown in a zip, or an Openote file that
// opens as a new notebook with fresh ids.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/export_request.dart';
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
  late String nb, group, sectionA, sectionB, top, sub, other, picture;

  Future<void> seed(WidgetTester tester) async {
    AppState.syncLogEnabled = false;
    await tester.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_export_');
      repo = await Repository.openAt(tmp);
      nb = (await repo.createNotebook('Biology')).id;
      app = AppState(repo)..notebookId = nb;
      app.reloadNodes();
      final png = Uint8List.fromList(List.generate(64, (i) => i));
      picture = app.importBlob(nb, png, 'image/png');
      group = app
          .importNode(nb, TreeNode(kind: NodeKind.sectionGroup, title: 'Term 1', position: 'a1'))
          .id;
      sectionA = app
          .importNode(nb, TreeNode(kind: NodeKind.section, parentId: group, title: 'Cells', position: 'a2'))
          .id;
      sectionB = app
          .importNode(nb, TreeNode(kind: NodeKind.section, title: 'Plants', position: 'a3'))
          .id;
      top = app
          .importNode(nb, TreeNode(kind: NodeKind.page, parentId: sectionA, title: 'Mitochondria', position: 'b1'))
          .id;
      sub = app
          .importNode(nb, TreeNode(kind: NodeKind.page, parentId: sectionA, title: 'ATP', position: 'b2', level: 1))
          .id;
      other = app
          .importNode(nb, TreeNode(kind: NodeKind.page, parentId: sectionB, title: 'Leaves', position: 'b3'))
          .id;
      app.importPage(nb, top, [
        Block(type: BlockType.text, x: 0, y: 0, w: 400, content: {
          'text': 'The powerhouse. See [[ATP|$sub]] and [[Leaves|$other]].'
        }),
        Block(type: BlockType.image, x: 0, y: 100, w: 64, h: 64, content: {
          'blob': 'sha256:$picture',
          'mime': 'image/png',
        }),
      ], PageProps());
      app.importPage(nb, sub, [
        Block(type: BlockType.text, x: 0, y: 0, w: 400, content: {'text': 'Energy.'}),
      ], PageProps());
      app.importPage(nb, other, [
        Block(type: BlockType.text, x: 0, y: 0, w: 400, content: {'text': 'Green.'}),
      ], PageProps());
      app.reloadNodes();
    });
    addTearDown(() {
      AppState.syncLogEnabled = true;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
  }

  List<String> titles(ExportPlan p) => [for (final n in p.pages) n.title];

  testWidgets('each scope plans the pages it should, in order', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    expect(titles(planExport(app, ExportScope.page, sub)), ['ATP']);
    expect(titles(planExport(app, ExportScope.pageGroup, sub)),
        ['Mitochondria', 'ATP'], reason: 'from a subpage: its whole group');
    expect(titles(planExport(app, ExportScope.pageGroup, top)),
        ['Mitochondria', 'ATP']);
    expect(pageGroupOf(app, other), isNull,
        reason: 'a page with no subpages has no group to offer');
    expect(titles(planExport(app, ExportScope.section, sectionB)), ['Leaves']);
    expect(titles(planExport(app, ExportScope.group, group)),
        ['Mitochondria', 'ATP']);
    final all = planExport(app, ExportScope.notebook, null);
    expect(titles(all), containsAll(['Mitochondria', 'ATP', 'Leaves']));
    expect(all.title, 'Biology');
  });

  testWidgets('an Openote file opens as a new notebook: same pages, fresh '
      'ids, links inside followed, links outside left as missing, the '
      'picture along with it', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    final out = p(tmp, 'Term 1.openote');
    late ExportOutcome done;
    late CopyArrival arrived;
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.group, group),
          ExportFormat.openote, out);
      arrived = await importOpenoteCopy(app, out);
    });
    expect(done.path, out);
    expect(done.pages, 2);
    expect(File('$out.part').existsSync(), isFalse);
    expect(arrived.refusal, isNull);
    expect(arrived.notebookId, isNot(nb));
    expect(app.notebookId, arrived.notebookId, reason: 'it opens');

    final nodes = app.nodes;
    final titlesThere = {for (final n in nodes) n.title};
    expect(titlesThere, containsAll(['Term 1', 'Cells', 'Mitochondria', 'ATP']));
    expect(titlesThere.contains('Leaves'), isFalse);
    for (final id in [group, sectionA, top, sub]) {
      expect(nodes.any((n) => n.id == id), isFalse, reason: 'fresh ids');
    }
    final newTop = nodes.firstWhere((n) => n.title == 'Mitochondria');
    final newSub = nodes.firstWhere((n) => n.title == 'ATP');
    expect(newSub.level, 1);
    final blocks = app.readPage(newTop.id).blocks;
    final text = blocks.firstWhere((b) => b.type == BlockType.text).content['text'] as String;
    expect(text, contains('[[ATP|${newSub.id}]]'), reason: 'inside: followed');
    expect(text, contains('[[Leaves|$other]]'),
        reason: 'outside: left as it was, so it shows as missing');
    final img = blocks.firstWhere((b) => b.type == BlockType.image);
    expect(app.blob(img.content['blob'] as String), isNotNull,
        reason: 'the picture travelled');
    expect(app.notebooks.where((n) => n.id == nb), isNotEmpty,
        reason: 'the original is untouched');
    await tester.pump(const Duration(milliseconds: 500));
    app.dispose();
  });

  testWidgets('Markdown in a zip: one file per page in its folder, the '
      'picture in assets', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    final out = p(tmp, 'Biology.zip');
    await tester.runAsync(() async {
      await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.markdown, out);
    });
    final zip = ZipDecoder().decodeBytes(File(out).readAsBytesSync());
    final names = [for (final f in zip.files) f.name];
    expect(names, contains('Term 1/Cells/Mitochondria.md'));
    expect(names, contains('Plants/Leaves.md'));
    expect(names.where((n) => n.startsWith('assets/')), hasLength(1));
    final md = utf8.decode(zip.findFile('Term 1/Cells/Mitochondria.md')!.readBytes()!);
    expect(md, contains('](../../assets/'), reason: 'reaches the top folder');
  });

  testWidgets('a PDF of a page group is written whole', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    final out = p(tmp, 'Mitochondria.pdf');
    await tester.runAsync(() async {
      await runExport(app, planExport(app, ExportScope.pageGroup, sub),
          ExportFormat.pdf, out);
    });
    final bytes = File(out).readAsBytesSync();
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
  });

  testWidgets('a cancelled export leaves nothing behind', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    final out = p(tmp, 'Biology.openote');
    late ExportOutcome done;
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.openote, out,
          isCancelled: () => true);
    });
    expect(done.cancelled, isTrue);
    expect(File(out).existsSync(), isFalse);
    expect(File('$out.part').existsSync(), isFalse);
  });

  testWidgets('a damaged or newer file makes no notebook', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    final junk = p(tmp, 'junk.openote');
    File(junk).writeAsStringSync('not a zip');
    final newer = p(tmp, 'newer.openote');
    final enc = ZipFileEncoder()..create(newer);
    enc.addArchiveFile(ArchiveFile.string(
        'copy.json', jsonEncode({'format': 'openote-copy/9', 'nodes': []})));
    await tester.runAsync(enc.close);
    final before = app.notebooks.length;
    late CopyArrival a, b;
    await tester.runAsync(() async {
      a = await importOpenoteCopy(app, junk);
      b = await importOpenoteCopy(app, newer);
    });
    expect(a.refusal, CopyRefusal.unreadable);
    expect(b.refusal, CopyRefusal.newer);
    expect(app.notebooks.length, before);
  });
}

String p(Directory d, String name) => '${d.path}${Platform.pathSeparator}$name';
