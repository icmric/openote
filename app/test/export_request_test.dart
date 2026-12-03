// One way to export (v1.0.3 S12): a page, a page group, a section, a group or
// the whole notebook, as a PDF, Markdown in a zip, or an Openote file that
// opens as a new notebook with fresh ids.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/export_request.dart';
import 'package:openote/export/pdf_vector_export.dart' show debugUndrawablePages;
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

  testWidgets('a PDF of a notebook is bookmarked by section and page; a single '
      'page has no bookmarks', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    final all = planBookmarks(planExport(app, ExportScope.notebook, null));
    // Term 1 > Cells > Mitochondria > ATP, then Plants > Leaves.
    List<String> shape(String page) =>
        [for (final m in all[page]!) '${m.level}:${m.title}'];
    expect(shape(top), ['0:Term 1', '1:Cells', '2:Mitochondria']);
    expect(shape(sub), ['3:ATP'], reason: 'a subpage sits under its page');
    expect(shape(other), ['0:Plants', '1:Leaves']);
    expect(planBookmarks(planExport(app, ExportScope.page, top)), isEmpty);
    // Between the page group's pages there is no section to bookmark.
    final grp = planBookmarks(planExport(app, ExportScope.pageGroup, top));
    expect([for (final m in grp[top]!) m.title], ['Mitochondria']);
    expect(grp[sub]!.single.level, 1);

    final out = p(tmp, 'Biology.pdf');
    final one = p(tmp, 'One.pdf');
    await tester.runAsync(() async {
      await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.pdf, out);
      await runExport(app, planExport(app, ExportScope.page, other),
          ExportFormat.pdf, one);
    });
    expect(latin1.decode(File(out).readAsBytesSync()), contains('/Outlines'));
    expect(
        latin1.decode(File(one).readAsBytesSync()), isNot(contains('/Outlines')));
  });

  // "it would be nice if even just the single page causing issues could be
  // done that way and the rest normally": a page the PDF cannot draw costs
  // that page, never the export.
  testWidgets('a page the PDF cannot draw does not sink the rest', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    addTearDown(debugUndrawablePages.clear);
    int sheets(String path) => RegExp(r'/Type\s*/Page[^s]')
        .allMatches(latin1.decode(File(path).readAsBytesSync()))
        .length;
    final whole = p(tmp, 'Whole.pdf');
    final out = p(tmp, 'Biology.pdf');
    late ExportOutcome done;
    await tester.runAsync(() async {
      await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.pdf, whole);
      debugUndrawablePages.add(other); // "Leaves", one sheet when it draws
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.pdf, out);
    });
    expect(done.path, out, reason: 'the export still happened');
    // Not the page on screen, so it cannot be photographed: it is reported,
    // and holds a sheet saying so rather than vanishing.
    expect(done.notExported, 1);
    expect(done.pictured, 0);
    expect(latin1.decode(File(out).readAsBytesSync()).substring(0, 5), '%PDF-');
    expect(sheets(out), sheets(whole),
        reason: 'every other page is in it as before, and the one that failed '
            'has its placeholder sheet');
  });

  testWidgets('cancelling during the fallback still cancels', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    debugUndrawablePages.add(top);
    addTearDown(debugUndrawablePages.clear);
    final out = p(tmp, 'Biology.pdf');
    late ExportOutcome done;
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.pdf, out, isCancelled: () => true);
    });
    expect(done.cancelled, isTrue);
    expect(File(out).existsSync(), isFalse);
  });

  testWidgets('Markdown as a folder: the same files, written whole or not at '
      'all', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    final out = p(tmp, 'Biology');
    late ExportOutcome done;
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.markdown, out,
          asFolder: true);
    });
    expect(done.path, out);
    expect(File(p(Directory(out), 'Term 1/Cells/Mitochondria.md')).existsSync(),
        isTrue);
    expect(File(p(Directory(out), 'Plants/Leaves.md')).existsSync(), isTrue);
    expect(Directory(p(Directory(out), 'assets')).listSync(), hasLength(1));
    expect(Directory('$out.part').existsSync(), isFalse);

    // A folder that is already there is never written into or replaced.
    Object? error;
    await tester.runAsync(() async {
      try {
        await runExport(app, planExport(app, ExportScope.notebook, null),
            ExportFormat.markdown, out,
            asFolder: true);
      } catch (e) {
        error = e;
      }
    });
    expect(error, isNotNull);
    expect(File(p(Directory(out), 'Plants/Leaves.md')).existsSync(), isTrue,
        reason: 'the first export is untouched');
    expect(Directory('$out.part').existsSync(), isFalse);

    // And a cancel leaves no folder and no part.
    final cancelled = p(tmp, 'Cancelled');
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.markdown, cancelled,
          asFolder: true, isCancelled: () => true);
    });
    expect(done.cancelled, isTrue);
    expect(Directory(cancelled).existsSync(), isFalse);
    expect(Directory('$cancelled.part').existsSync(), isFalse);
  });

  testWidgets('an existing "<name>.part" folder or file is never deleted '
      '(#109)', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    // Somebody else's folder that happens to have the staging name.
    final out = p(tmp, 'Biology');
    final theirs = Directory('$out.part')..createSync();
    File(p(theirs, 'keep.txt')).writeAsStringSync('not ours');
    late ExportOutcome done;
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.markdown, out,
          asFolder: true);
    });
    expect(done.path, out, reason: 'the export still works');
    expect(File(p(theirs, 'keep.txt')).readAsStringSync(), 'not ours');

    // And the same through a cancel.
    final out2 = p(tmp, 'Cancelled');
    final theirs2 = Directory('$out2.part')..createSync();
    File(p(theirs2, 'keep.txt')).writeAsStringSync('not ours either');
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.markdown, out2,
          asFolder: true, isCancelled: () => true);
    });
    expect(done.cancelled, isTrue);
    expect(File(p(theirs2, 'keep.txt')).readAsStringSync(), 'not ours either');

    // A single file: a file already named "<name>.part" is somebody's too.
    final pdf = p(tmp, 'Biology.pdf');
    File('$pdf.part').writeAsStringSync('their file');
    await tester.runAsync(() async {
      done = await runExport(app, planExport(app, ExportScope.notebook, null),
          ExportFormat.pdf, pdf);
    });
    expect(File(pdf).existsSync(), isTrue);
    expect(File('$pdf.part').readAsStringSync(), 'their file');
  });

  testWidgets('the size of an export counts the text, the picture and the '
      'files', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    int? small, whole;
    await tester.runAsync(() async {
      small = await estimateExportBytes(
          app, planExport(app, ExportScope.page, sub));
      whole = await estimateExportBytes(
          app, planExport(app, ExportScope.notebook, null));
    });
    expect(small, greaterThan(0));
    expect(whole, greaterThan(small!));
    expect(whole! - small!, greaterThanOrEqualTo(64),
        reason: 'the 64-byte picture is in the notebook and not in ATP');
    int? stopped;
    await tester.runAsync(() async {
      stopped = await estimateExportBytes(
          app, planExport(app, ExportScope.notebook, null),
          isStale: () => true);
    });
    expect(stopped, isNotNull, reason: 'a short notebook finishes first');
  });

  testWidgets('an Openote file handed to the app waits for the shell, and is '
      'not mistaken for a notebook', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await seed(tester);
    expect(AppState.isOpenoteFilePath('C:/Notes/Term 1.OPENOTE'), isTrue);
    expect(AppState.isOpenoteFilePath('Physics.onotebook'), isFalse);
    expect(app.pendingOpenoteFile, isNull);
    await tester.runAsync(() => app.openNotebookFile('/x/Term 1.openote'));
    expect(app.pendingOpenoteFile, '/x/Term 1.openote');
    expect(app.notebookId, nb, reason: 'nothing was switched to');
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
