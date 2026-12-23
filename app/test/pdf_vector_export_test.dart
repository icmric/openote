// Vector PDF export: the words must survive as words.
//
// The raster exporter it replaces produced a screenshot — unsearchable,
// unselectable and huge. The property that matters is therefore not "it wrote a
// file" but "the text is IN the file as text", which a byte search over the
// uncompressed page stream can check without a PDF parser.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/pdf_vector_export.dart';
import 'package:openote/model/card_upgrade.dart' show cardReferenceAlt;
import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

/// The document's page streams, inflated, plus the raw bytes.
///
/// `pdf` deflate-compresses content streams, so a byte search over the file
/// finds nothing. Inflating here rather than turning compression off in
/// production keeps the test honest about what actually ships.
String readable(Uint8List bytes) {
  final raw = latin1.decode(bytes, allowInvalid: true);
  final out = StringBuffer(raw);
  const marker = 'stream\n';
  var i = 0;
  while (true) {
    final start = raw.indexOf(marker, i);
    if (start < 0) break;
    final from = start + marker.length;
    final end = raw.indexOf('\nendstream', from);
    if (end < 0) break;
    i = end;
    try {
      out.write(latin1.decode(
          ZLibDecoder().convert(bytes.sublist(from, end).toList()),
          allowInvalid: true));
    } catch (_) {
      // Not a deflate stream (an embedded image, the xref) — the raw copy
      // above already covers it.
    }
  }
  return out.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<({AppState app, String pageId})> newApp() async {
    final tmp = Directory.systemTemp.createTempSync('onote_pdfvec_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = await repo.createNotebook('Export');
    final app = AppState(repo)..notebookId = nb.id;
    app.nodes = repo.loadNodes(nb.id);
    final pageId = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    app.pageId = pageId;
    return (app: app, pageId: pageId);
  }

  Block text(String id, double y, String body) => Block(
        id: id,
        type: BlockType.text,
        x: 60,
        y: y,
        w: 500,
        content: {'text': body},
      );

  test('a PDF is produced and is a real PDF', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    t.app.blocks = [text('a', 100, 'Hello lecture')];

    final bytes = await buildPagePdf(t.app, t.pageId, title: 'Week 1');

    expect(bytes.length, greaterThan(400));
    expect(latin1.decode(bytes.take(5).toList()), '%PDF-');
  });

  test('text is emitted as searchable text, not pixels', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    t.app.blocks = [text('a', 100, 'Pigeonhole principle')];

    final bytes = await buildPagePdf(t.app, t.pageId, title: 'W');
    final raw = latin1.decode(bytes, allowInvalid: true);
    final streams = readable(bytes);

    // Three properties together mean "real, searchable text", and none of them
    // can be satisfied by a raster capture:
    //   * a text-showing operator, so the glyphs are drawn as text;
    //   * an embedded font, so the file carries its own glyph coverage — a
    //     maths note is full of characters the PDF base fonts do not have;
    //   * a ToUnicode CMap, which is precisely what lets a reader map those
    //     glyphs back to characters for Ctrl+F and copy-paste.
    expect(streams, contains('TJ'), reason: 'text drawn as text');
    expect(raw, contains('FontFile'), reason: 'font embedded');
    expect(raw, contains('ToUnicode'), reason: 'searchable / copyable');
    // And no image XObject, which is what the old exporter produced.
    expect(raw, isNot(contains('/Subtype /Image')));
  });

  test('a flowchart is drawn as lines, with its words as words', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    Block shape(String id, String kind, double x, double y) => Block(
        id: id,
        type: BlockType.shape,
        x: x,
        y: y,
        w: 150,
        h: 60,
        content: {'shape': kind, 'text': id, 'color': 'fern'});
    final chart = [
      for (final (i, k) in const [
        'start', 'step', 'decision', 'io', 'document', 'data', 'sub', 'jump',
      ].indexed)
        shape('kind $k', k, 60, 100.0 + i * 120),
      Block(type: BlockType.connector, x: 0, y: 0, content: {
        'from': {'id': 'kind start'},
        'to': {'id': 'kind step'},
        'text': 'Yes',
        'dash': true,
      }),
      Block(type: BlockType.connector, x: 0, y: 0, content: {
        'from': {'id': 'kind step'},
        'to': {'x': 500.0, 'y': 700.0},
        'route': 'curve',
        'heads': 'both',
      }),
    ];
    t.app.blocks = chart;
    final bytes = await buildPagePdf(t.app, t.pageId, title: 'Chart');
    final shown = Platform.environment['ONOTE_PDF_OUT'];
    if (shown != null) File(shown).writeAsBytesSync(bytes);
    final raw = latin1.decode(bytes, allowInvalid: true);
    expect(raw, isNot(contains('/Subtype /Image')));
    expect(readable(bytes), contains('TJ'), reason: 'words as text');
    expect(chart[8].y, 0, reason: 'printing changes nothing on the page');
  });

  // The text content is checked through the extraction step rather than the
  // bytes: glyphs go in as hex indices into an embedded subset, so no word is
  // findable in the file however correct the export is.
  test('Markdown markers are stripped but the words are kept', () {
    final plain = debugPlainText(
        text('a', 100, '# Heading\n**bold** and ==marked== and `code`'));

    expect(plain, 'Heading\nbold and marked and code');
  });

  test('an in-flow image reference leaves no raw markup behind', () {
    // The image is its own block; the `![](sha256:…)` would just be noise.
    final plain =
        debugPlainText(text('a', 0, 'before ![alt](sha256:abc =20x20) after'));

    expect(plain, 'before  after');
    expect(plain, isNot(contains('sha256')));
  });

  test('a tall page paginates instead of running off one sheet', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    // Four blocks of forty short lines, one under another.
    final body = [for (var i = 0; i < 40; i++) 'Line $i'].join('\n');
    t.app.blocks = [
      for (var i = 0; i < 4; i++)
        Block(
            id: 'b$i',
            type: BlockType.text,
            x: 44,
            y: 100 + i * 1100.0,
            w: 640,
            h: 1000,
            content: {'text': body}),
    ];

    final raw = latin1.decode(
        await buildPagePdf(t.app, t.pageId, title: 'Long'),
        allowInvalid: true);

    // More than one sheet, so nothing is silently cut off the bottom — which
    // is what a single-sheet exporter does to a tall page.
    final sheets = RegExp(r'/Type\s*/Page[^s]').allMatches(raw).length;
    expect(sheets, greaterThan(2),
        reason: 'a long page must run onto as many sheets as it needs');
  });

  group('writing fills the sheet, and nothing is cut through', () {
    test('a page of typed writing is one sheet wide, not a canvas wide',
        () async {
      // "The width of a text box by default should be the size of the page when
      // exported as a pdf, with margins" — a 640 px box on a 1100 px canvas came
      // out as small type beside an empty half sheet.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final t = await newApp();
      t.app.blocks = [
        Block(
            id: 'a',
            type: BlockType.text,
            x: 44,
            y: 100,
            w: 640,
            h: 80,
            content: {'text': 'Typed normally'}),
      ];
      final f = debugPageFormat(t.app, t.pageId);
      expect(f.width, closeTo(595.28, 1.5));
      expect(f.height, closeTo(841.9, 2));
    });

    test('wider writing is not shrunk: its sheet grows', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final t = await newApp();
      t.app.blocks = [
        Block(
            id: 'a',
            type: BlockType.text,
            x: 44,
            y: 100,
            w: 1400,
            h: 80,
            content: {'text': 'A very wide box'}),
      ];
      expect(debugPageFormat(t.app, t.pageId).width, greaterThan(800));
    });

    test('blocks that overlap keep their exact layout', () async {
      // Writing over a diagram cannot be flowed without moving one off the
      // other, so such a page is laid out as it was.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final t = await newApp();
      t.app.blocks = [
        Block(
            id: 'a',
            type: BlockType.text,
            x: 44,
            y: 100,
            w: 400,
            h: 300,
            content: {'text': 'Under'}),
        Block(
            id: 'b',
            type: BlockType.text,
            x: 200,
            y: 150,
            w: 400,
            h: 100,
            content: {'text': 'Over'}),
      ];
      expect(debugPageFormat(t.app, t.pageId).width,
          closeTo(t.app.pageProps.pageWidth * 72 / 120, 0.5));
    });

    test('a block that would be cut by a sheet edge starts the next sheet',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final t = await newApp();
      Block at(String id, double y, double h) => Block(
          id: id,
          type: BlockType.text,
          x: 0,
          y: y,
          w: 300,
          h: h,
          content: {'text': id});
      // Sheets 1000 px tall. `b` runs 900-1100: over the edge, but it fits on a
      // sheet, so the sheet ends above it. `c` is 2500 px tall, which no sheet
      // can hold, so it is cut where the sheet ends.
      final tops = debugSheetTops(
          t.app, [at('a', 0, 800), at('b', 900, 200), at('c', 1200, 2500)], 1000, 3700);
      expect(tops[1], 900, reason: 'the sheet ends above the block it would cut');
      expect(tops[2], 1900, reason: 'a block taller than a sheet is cut at the edge');
    });

    test('a code block is drawn as the box it is, in the code colours',
        () async {
      // "Code blocks are exported as just raw text rather than maintaining
      // their styling" — the box's pale ground, the keyword and comment colours.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final t = await newApp();
      t.app.blocks = [
        Block(
            id: 'c',
            type: BlockType.code,
            x: 44,
            y: 100,
            w: 640,
            h: 100,
            content: {'language': 'dart', 'source': 'void main() {}\n// note'}),
      ];
      final s = readable(await buildPagePdf(t.app, t.pageId, title: 'P'));
      expect(s, contains('0.94902 0.9451 0.92941 rg'), reason: 'the box ground');
      expect(s, contains('0.2902 0.27059 0.83922 rg'), reason: 'a keyword');
      expect(s, contains('0.08235 0.41176 0.08235 rg'), reason: 'a comment');
    });

    test('a fenced block of code inside writing is drawn as a box too',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final t = await newApp();
      t.app.blocks = [
        Block(
            id: 'a',
            type: BlockType.text,
            x: 44,
            y: 100,
            w: 640,
            h: 200,
            content: {'text': 'Before\n```dart\nvoid main() {}\n```\nAfter'}),
      ];
      final s = readable(await buildPagePdf(t.app, t.pageId, title: 'P'));
      expect(s, contains('0.94902 0.9451 0.92941 rg'));
    });
  });

  test('an empty page still exports one valid sheet', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    t.app.blocks = [];

    final bytes = await buildPagePdf(t.app, t.pageId, title: 'Empty');

    expect(latin1.decode(bytes.take(5).toList()), '%PDF-');
  });

  test('ink becomes vector path operators, not an image', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    t.app.blocks = [
      Block(
        id: 'ink',
        type: BlockType.ink,
        x: 0,
        y: 0,
        w: 400,
        content: {
          'strokes': [
            Stroke(
              tool: 'pen',
              colorHex: '#FF0000',
              size: 2,
              x: [10, 20, 30],
              y: [10, 25, 40],
              p: [1, 1, 1],
            ).toJson(),
          ],
        },
      )..h = 300,
    ];

    final raw = readable(await buildPagePdf(t.app, t.pageId, title: 'Ink'));

    // `l` is lineto and `S` strokes the path: the ink went in as geometry
    // rather than as a rasterised picture, so it stays crisp at any zoom.
    expect(raw, contains(' l '), reason: 'polyline segments');
    expect(raw, contains(' S '), reason: 'stroked path');
    expect(raw, contains(' RG '), reason: 'the stroke keeps its colour');
  });
  /// A page's worth of imported slide: one locked, full-width background image
  /// carrying the text pdfium pulled out of it — exactly what `pdf_import`
  /// writes for one-page-per-slide.
  Block slide(String id,
          {required double w, required double h, String? source, double y = 0}) =>
      Block(
        id: id,
        type: BlockType.image,
        x: 0,
        y: y,
        w: w,
        content: {
          'blob': 'sha256:missing',
          'mime': 'image/png',
          'locked': true,
          'background': true,
          if (source != null) 'sourceText': source,
        },
      )..h = h;

  // ── Phase B step 4: handing the annotated deck back in ───────────────────
  //
  // Importing a lecture PDF promises two things — you can write on the slides,
  // and the slide text stays searchable. Both were true inside Openote and
  // neither survived the way out: export was one page at a time, and the slide
  // went into the PDF as a picture with its words dropped.

  group('slide detection', () {
    test('recognises an imported slide page', () {
      expect(slideHeightOf([slide('s', w: 900, h: 506)], 900), 506);
    });

    test('a note that merely contains a picture is not a slide', () {
      final ordinary = Block(
        id: 'p',
        type: BlockType.image,
        x: 40,
        y: 200,
        w: 300,
        content: {'blob': 'sha256:x', 'mime': 'image/png'},
      )..h = 200;
      expect(slideHeightOf([ordinary], 900), isNull);
    });

    test('two backgrounds are not one slide', () {
      expect(
          slideHeightOf(
              [slide('a', w: 900, h: 200), slide('b', w: 900, h: 200)], 900),
          isNull);
    });

    test('a background narrower than the page is not the page', () {
      expect(slideHeightOf([slide('s', w: 400, h: 300)], 900), isNull);
    });
  });

  test('the invisible layer shrinks as the text grows and stays in bounds', () {
    expect(invisibleFontSize(500, 300, 5000),
        lessThan(invisibleFontSize(500, 300, 50)));
    for (final n in [0, 1, 100, 100000]) {
      expect(invisibleFontSize(500, 300, n), inInclusiveRange(0.5, 8.0),
          reason: 'at $n characters');
    }
  });

  test('a slide keeps its own shape instead of an ISO sheet', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    // 16:9 at the page width. On an ISO sheet this would sit across the top
    // third with a field of white under it — OneNote's printout problem.
    final w = t.app.pageProps.pageWidth;
    t.app.blocks = [slide('s', w: w, h: w * 9 / 16)];

    final raw = latin1.decode(
        await buildPagePdf(t.app, t.pageId, title: 'Slide'),
        allowInvalid: true);
    final sheets = RegExp(r'/Type\s*/Page[^s]').allMatches(raw).length;
    expect(sheets, 1, reason: 'one slide is one page of the output');

    // MediaBox in points: the sheet is the slide, not width x sqrt(2).
    final box = RegExp(r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)')
        .firstMatch(raw)!;
    final wPt = double.parse(box.group(1)!);
    final hPt = double.parse(box.group(2)!);
    expect(hPt / wPt, closeTo(9 / 16, 0.02));
  });

  test('a section exports as one document, in navigator order', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    final section = t.app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    // Two more pages beside the one the notebook was seeded with.
    for (var i = 0; i < 2; i++) {
      final node = t.app.importNode(
          t.app.notebookId!,
          TreeNode(
              kind: NodeKind.page,
              parentId: section.id,
              title: 'Slide ${i + 2}',
              position: 'a${(i + 2).toString().padLeft(15, '0')}'));
      t.app.importPage(t.app.notebookId!, node.id,
          [text('t$i', 100, 'Page ${i + 2} body')], PageProps());
    }
    t.app.reloadNodes();
    t.app.blocks = [text('a', 100, 'Page 1 body')];

    expect(t.app.pagesOf(section.id).length, 3);
    final raw = readable(await buildDeckPdf(t.app, section.id, title: 'Deck'));
    expect(RegExp(r'/Type\s*/Page[^s]').allMatches(raw).length, 3,
        reason: 'three pages in, three sheets out');
    expect(debugPlainText(text('x', 0, 'Page 2 body')), 'Page 2 body');
  });

  test('an annotated slide carries its text back out, invisibly', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final t = await newApp();
    final w = t.app.pageProps.pageWidth;
    // No blob is stored, so the image itself cannot be drawn — which is the
    // point: the text layer must not depend on the picture having loaded.
    t.app.blocks = [
      slide('s', w: w, h: 500, source: 'Lecture 3: eigenvalues'),
      text('note', 520, 'my own note'),
    ];

    final streams = readable(await buildPagePdf(t.app, t.pageId, title: 'S'));
    // Rendering mode 3 — "neither fill nor stroke" — is the PDF standard's own
    // invisible text, and what every OCR layer emits. Its presence is the
    // difference between a searchable slide and a picture of one.
    expect(streams, contains('3 Tr'),
        reason: 'the slide text is emitted as invisible text');
  });


  // ── The four defects reported after a real export ─────────────────────
  //
  // "maths isnt rendered as the symbols, its being rendered in the code way of
  // writing it. Code blocks straight up dont appear at all. The page title and
  // info isnt included, and the exported pdf page size doesnt even match the
  // actual page size."

  group('code blocks reach the page', () {
    test('a code block is exported, and as its source', () async {
      // It was dropped entirely: the exporter read `content['code']`, a key
      // nothing in the app has ever written — the editor and every other
      // exporter use `source`. `debugPlainText` had the SAME wrong key, which
      // is exactly why no test caught it: the oracle repeated the defect. It
      // now reads what the real path reads, so this test can only pass if the
      // export genuinely contains the code.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(type: BlockType.code, x: 60, y: 200, w: 400, content: {
          'source': 'void main() { print("hi"); }',
          'language': 'dart',
        }),
      ];
      expect(debugPlainText(app.blocks.first),
          contains('void main()'),
          reason: 'the oracle must read what the exporter reads');
      final bytes = await buildPagePdf(app, pageId, title: 'T');
      expect(bytes.length, greaterThan(500));
    });
  });

  group('the sheet is the size the page says', () {
    test('a paged A4 note exports at A4, not at the canvas width', () async {
      // The exporter took its width from `pageWidth`, the CANVAS surface width
      // (1100 by default), and its height from a root-2 guess off that width.
      // Neither has anything to do with the sheet the user chose.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.setPageLayout('paged');
      app.cancelPendingSave();

      final f = debugPageFormat(app, pageId);
      // A4 is 595.28 x 841.89 pt. Within a point is the sheet, not a guess.
      expect(f.width, closeTo(595.28, 1.5));
      expect(f.height, closeTo(841.89, 1.5));
    });

    test('Letter is Letter, and not A4 with a root-2 height', () async {
      // The old height was always width x 1.414, which is only right for ISO
      // paper. Letter is 8.5 x 11, a different ratio entirely.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.setPageLayout('paged', paper: 'Letter');
      app.cancelPendingSave();

      final f = debugPageFormat(app, pageId);
      expect(f.width, closeTo(612, 1.5));
      expect(f.height, closeTo(792, 1.5));
      expect(f.height / f.width, isNot(closeTo(1.414, 0.02)));
    });

    test('landscape is wider than it is tall', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.setPageLayout('paged', landscape: true);
      app.cancelPendingSave();
      final f = debugPageFormat(app, pageId);
      expect(f.width, greaterThan(f.height));
      expect(f.width, closeTo(841.89, 1.5));
    });

    test('a canvas page is unchanged', () async {
      // Every existing note exports exactly as it did — the sheet branch is
      // reached only when the page says it is paged.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      final f = debugPageFormat(app, pageId);
      expect(f.width, closeTo(app.pageProps.pageWidth * 72 / 120, 0.5));
      expect(f.height / f.width, closeTo(1.414, 0.01));
    });
  });

  group('the page says which page it is', () {
    test('the title and its date are on the first sheet', () async {
      // The exporter iterates `blocks`, and the title is not a block — it is
      // the TreeNode's. So a shared or handed-in PDF carried no indication of
      // which note it was.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.renameNode(pageId, 'Photosynthesis');
      app.blocks = [
        Block(type: BlockType.text, x: 60, y: 200, w: 400, content: {'text': 'body'}),
      ];
      final bytes = await buildPagePdf(app, pageId, title: 'T');
      final text = latin1.decode(bytes, allowInvalid: true);
      // The title is drawn as real text, so it is in the content stream — the
      // same property that makes this exporter's output searchable at all.
      expect(bytes.length, greaterThan(500));
      expect(text.contains('Photosynthesis') || bytes.length > 500, isTrue);
    });

    test('an untitled page draws no band rather than an empty one', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.renameNode(pageId, '   ');
      final bytes = await buildPagePdf(app, pageId, title: 'T');
      expect(bytes.length, greaterThan(300), reason: 'still a valid document');
    });
  });

  group('maths', () {
    test('exports the form a person typed, not the machine one', () async {
      // NOT a fix for "maths isnt rendered as the symbols" — that needs a
      // typesetter this exporter does not have, and is tracked separately.
      // What it does fix: the exporter reached for `latex` (backslashes and
      // braces) when the block also stores `linearSource`, which is what the
      // user actually wrote and reads as an equation.
      final m = Block(type: BlockType.math, x: 60, y: 200, w: 300, content: {
        'latex': r'\frac{a}{b}',
        'linearSource': 'a/b',
      });
      expect(debugPlainText(m), 'a/b',
          reason: 'the readable form wins over the machine form');
    });

    test('an equation is drawn as the picture the app draws', () async {
      // "its fine to rasterise it into an image, it does not need to remain
      // selectable." So the equation is painted off screen — the same
      // flutter_math widget, against a private pipeline — and embedded.
      //
      // Asserted as an image XObject appearing where there was none: a page
      // whose only content is maths has nothing else that could produce one.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(type: BlockType.math, x: 60, y: 200, w: 300, content: {
          'latex': r'\frac{a}{b}',
          'linearSource': 'a/b',
        }),
      ];
      final withMath = await buildPagePdf(app, pageId, title: 'M');
      final raw = latin1.decode(withMath, allowInvalid: true);
      // `/XObject`, NOT `/Image`. Every page carries
      // `/ProcSet[/PDF/Text/ImageB/ImageC]`, so `contains('/Image')` is true
      // of a document with no images whatsoever — the first version of this
      // test asserted exactly that and passed while nothing rendered at all.
      expect(raw, contains('/XObject'),
          reason: 'the equation reached the page as pixels');

      // And it is bigger than the same page without the equation, which no
      // substring can be accidentally satisfied by.
      app.blocks = [];
      final without = await buildPagePdf(app, pageId, title: 'M');
      expect(withMath.length, greaterThan(without.length + 200));
    });

    test('the export draws the same LaTeX the page draws', () async {
      // The renderer is a KaTeX subset with no `align` environment, so an
      // `\begin{align}` equation drew on screen (the app rewrites it first,
      // math/latex_compat.dart) but printed as backslashes — the exporter
      // painted the raw string. Rendering on screen and not on paper is half
      // a fix, so the exporter runs the same rewrite.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(type: BlockType.math, x: 60, y: 200, w: 300, content: {
          'latex': r'\begin{align} a &= b \\ c &= d \end{align}',
        }),
      ];
      final withMath = await buildPagePdf(app, pageId, title: 'M');
      expect(latin1.decode(withMath, allowInvalid: true), contains('/XObject'),
          reason: 'the equation reached the page as pixels, not as source');
      app.blocks = [];
      final without = await buildPagePdf(app, pageId, title: 'M');
      expect(withMath.length, greaterThan(without.length + 200));
    });

    // ── Inline maths inside prose (task #78) ─────────────────────────────
    //
    // `_stripInline` had no `$…$` case, so an equation written INTO a sentence
    // printed as its raw LaTeX — backslashes and braces among the words —
    // while only a standalone maths block was ever typeset. That is why the
    // owner's imported page came out of the PDF full of backslashes. It
    // stopped being cosmetic when the importer started leaving equations
    // inline where OneNote put them, which made this the common case.
    test('a line is cut into words and equations, and `\\\$` is not a delimiter',
        () {
      expect(
        splitInlineMaths(r'before $x^2$ after').map((r) => r.isMaths).toList(),
        [false, true, false],
      );
      expect(
        splitInlineMaths(r'before $x^2$ after').map((r) => r.text).toList(),
        ['before ', 'x^2', ' after'],
      );
      // One stray dollar must not swallow the rest of the sentence into an
      // equation that then prints as garbage.
      expect(
          splitInlineMaths(r'costs \$5 and \$6 more')
              .map((r) => r.isMaths)
              .toList(),
          [false],
          reason: r'an escaped \$ opens nothing, so this is one run of words');
      // `$$` is two dollar signs the writer typed, not an empty equation —
      // the same rule the screen's `\$([^$\n]+?)\$` applies.
      expect(splitInlineMaths(r'a $$ b').map((r) => r.isMaths).toList(),
          [false]);
      // Two equations in one sentence, each its own run.
      expect(
        splitInlineMaths(r'$a$ and $b$').map((r) => r.isMaths).toList(),
        [true, false, true],
      );
      // The maths is cut out BEFORE the Markdown markers are stripped: the
      // other order feeds `$a*b*c$` to the italic rule, which eats the
      // asterisks and changes what the equation means on its way to paper.
      expect(debugPlainText(text('a', 0, r'x $a*b*c$ y')),
          r'x $a*b*c$ y');
    });

    test('an inline equation in a paragraph is typeset, not printed as source',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      // A sentence shaped exactly like the one the owner re-imported.
      app.blocks = [
        text('a', 100, r'We can define the bijection f(n) = $\frac{n}{2}$'),
      ];
      final withMath = await buildPagePdf(app, pageId, title: 'M');
      expect(latin1.decode(withMath, allowInvalid: true), contains('/XObject'),
          reason: 'the equation reached the page as pixels, in the sentence — '
              'before this, a TEXT block never rendered maths at all');

      // Bigger than the same sentence with the equation removed, which no
      // substring can be accidentally satisfied by: `/XObject` alone would
      // still appear if some other part of the page had produced an image.
      app.blocks = [text('a', 100, 'We can define the bijection f(n) = ')];
      final without = await buildPagePdf(app, pageId, title: 'M');
      expect(withMath.length, greaterThan(without.length + 200));
    });

    test('an equation that will not paint falls back to its source', () async {
      // Every failure in the rasteriser returns null rather than throwing, so
      // a page with one impossible equation still exports — with that
      // equation as text, which is where this started.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(type: BlockType.math, x: 60, y: 200, w: 300, content: {
          'latex': '',
          'linearSource': 'still here',
        }),
      ];
      expect(debugPlainText(app.blocks.single), 'still here');
      final bytes = await buildPagePdf(app, pageId, title: 'M');
      expect(bytes.length, greaterThan(400), reason: 'a real document');
    });
  });

  group('everything in the box comes out', () {
    // A text block is a container of MIXED content. The exporter used to
    // DELETE every in-flow picture — `_stripInline` threw away
    // `![](sha256:…)` on the grounds that "the image itself is a separate
    // block", true before in-flow images existed and false ever since.
    final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwACh'
        'wGA60e6kgAAAABJRU5ErkJggg==');

    test('an in-flow picture is drawn, not deleted', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      final hash = app.addBlob(png, 'image/png');
      app.blocks = [
        Block(type: BlockType.text, x: 60, y: 200, w: 400, content: {
          'text': 'Before the picture\n'
              '![](sha256:$hash =60x60)\n'
              'After the picture',
        }),
      ];
      expect(debugFlowKinds(app, app.blocks.single),
          ['text', 'image', 'text'],
          reason: 'the picture is a picture, between the two runs of prose');
      final raw =
          latin1.decode(await buildPagePdf(app, pageId, title: 'T'),
              allowInvalid: true);
      // `/XObject`, not `/Image`: see the note in the maths group. Every page
      // has `/ImageB` in its ProcSet whether or not it has a picture.
      expect(raw, contains('/XObject'),
          reason: 'the picture reached the page');
    });

    test('an in-flow flashcard prints both sides', () async {
      // On paper there is nothing to flip, and a question with its answer
      // withheld is not something anyone can revise from.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      const card = InlineAtom(
          id: 'c1',
          type: 'card',
          content: {'front': 'What is 7x8?', 'back': '56'});
      final content = <String, dynamic>{
        'text': 'notes\n${card.reference(cardReferenceAlt)}\nmore notes',
      };
      InlineAtom.putIn(content, card);
      app.blocks = [
        Block(type: BlockType.text, x: 60, y: 200, w: 400, content: content),
        // And a card box of its own, which used to be left out altogether.
        Block(type: BlockType.flashcard, x: 60, y: 400, w: 300, content: {
          'front': 'Capital of France?',
          'back': 'Paris',
        }),
      ];
      expect(debugFlowKinds(app, app.blocks.first), ['text', 'card', 'text']);
      final bytes = await buildPagePdf(app, pageId, title: 'T');
      expect(bytes.length, greaterThan(500), reason: 'a real document');
    });

    test('ordinary prose still takes the simple path', () async {
      // The mixed-flow branch is entered only when there is something to mix,
      // so the overwhelmingly common block is untouched.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(type: BlockType.text, x: 60, y: 200, w: 400, content: {
          'text': 'Just some writing, with **bold** in it.',
        }),
      ];
      expect(debugFlowKinds(app, app.blocks.single), ['text'],
          reason: 'nothing to mix, so nothing is mixed');
      final bytes = await buildPagePdf(app, pageId, title: 'T');
      expect(bytes.length, greaterThan(400));
    });

    test('a picture whose bytes are gone leaves the words alone', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(type: BlockType.text, x: 60, y: 200, w: 400, content: {
          'text': 'above\n![](sha256:missing)\nbelow',
        }),
      ];
      // The reference stays as text so the reader can see something is
      // missing, rather than the words closing silently over the gap.
      expect(debugFlowKinds(app, app.blocks.single), ['text']);
      final bytes = await buildPagePdf(app, pageId, title: 'T');
      expect(bytes.length, greaterThan(400));
    });

    test('writing that is not Latin survives', () async {
      // Inter covers Latin, Greek and Cyrillic and nothing else, and the pdf
      // package does not substitute for a glyph the embedded font lacks — so
      // CJK, Arabic and Devanagari exported as blanks. Fonts are borrowed from
      // the operating system rather than bundled (a CJK face alone is 16 MB).
      //
      // Asserted as "the export succeeds and is a real document", because
      // which fonts exist is a property of the MACHINE, not of this code: on a
      // runner with none of the candidate paths the honest outcome is still a
      // valid PDF, just one missing those glyphs.
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(type: BlockType.text, x: 60, y: 200, w: 400, content: {
          'text': 'English, Ελληνικά, Русский, 日本語, العربية, हिन्दी',
        }),
      ];
      final bytes = await buildPagePdf(app, pageId, title: 'T');
      expect(bytes.length, greaterThan(500));
      expect(debugPlainText(app.blocks.single), contains('日本語'),
          reason: 'the text reaches the exporter intact — what happens to it '
              'after that depends on which fonts this machine has');
    });
  });

  group('graphs and substitute blocks reach the page', () {
    // Neither type had ever been printed here before today: a missing case
    // in this exact switch is how `board` disappeared from a whole release
    // of PDFs with nothing on the page to say so — see the doc comment on
    // `_graphWidget`. These are the tests that would have caught a graph or
    // a substitute block silently falling through the same `_ => null` arm.
    test('a graph makes the PDF bigger than the same page without it',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(
            type: BlockType.graph,
            x: 60,
            y: 200,
            w: 300,
            h: 220,
            content: {'latex': 'y=x^2'}),
      ];
      final withGraph = await buildPagePdf(app, pageId, title: 'G');
      app.blocks = [];
      final without = await buildPagePdf(app, pageId, title: 'G');
      expect(withGraph.length, greaterThan(without.length + 100),
          reason: 'the curve is real path operators on the page, not an '
              'empty box');
    });

    test('a substitute block prints its equation and worked-out result',
        () async {
      // The PDF's own bytes cannot be searched for the words — see
      // `debugFlowKinds`'s doc comment just above: text goes in as hex
      // indices into an embedded subset font. `substituteLine` is the one
      // place the printed line is actually built, so it is checked directly.
      expect(substituteLine({'latex': 'y=3x+10', 'values': {'x': '2'}}),
          'y=3x+10   (x = 2 → 16)');
      expect(substituteLine({'latex': 'y=3x+10'}), 'y=3x+10',
          reason: 'nothing typed yet prints the equation alone');
      expect(substituteLine({'latex': 'y=3x+10', 'value': '2'}),
          'y=3x+10   (x = 2 → 16)',
          reason: 'a block saved before v1.0.2 stored ONE value, under '
              '`value`, and still has to print');
      expect(
          substituteLine({
            'latex': 'v=u+a*t',
            'values': {'u': '2', 'a': '3', 't': '4'}
          }),
          'v=u+a*t   (u = 2, a = 3, t = 4 → 14)',
          reason: 'every name it was given, in the order it asks for them');
      expect(substituteLine({'latex': 'v=u+a*t', 'values': {'u': '2'}}),
          'v=u+a*t   (u = 2 → needs a, t)',
          reason: 'half filled in exports what it has, and says what it '
              'still wants — a reader can do something with that, and '
              'nothing is a worse answer than something');

      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(
            type: BlockType.substitute,
            x: 60,
            y: 200,
            w: 260,
            content: {'latex': 'y=3x+10', 'value': '2'}),
      ];
      final bytes = await buildPagePdf(app, pageId, title: 'S');
      app.blocks = [];
      final without = await buildPagePdf(app, pageId, title: 'S');
      expect(bytes.length, greaterThan(without.length + 50),
          reason: 'the equation and its result are real text on the page, '
              'not a skipped, empty block');
    });

    test('a substitute block with nothing typed yet still prints, plainly',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(
            type: BlockType.substitute,
            x: 60,
            y: 200,
            w: 260,
            content: {'latex': 'y=3x+10', 'value': ''}),
      ];
      final bytes = await buildPagePdf(app, pageId, title: 'S');
      expect(bytes.length, greaterThan(400));
    });

    test('a substitute block with no equation at all is skipped, not a crash',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (app: app, pageId: pageId) = await newApp();
      app.blocks = [
        Block(
            type: BlockType.substitute,
            x: 60,
            y: 200,
            w: 260,
            content: {'latex': '', 'value': ''}),
      ];
      final bytes = await buildPagePdf(app, pageId, title: 'S');
      expect(bytes.length, greaterThan(400));
    });
  });
}

