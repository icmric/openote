// Table import (MEDIA-3 on the import side), driven through the real import
// pipeline with a synthesised parser payload — no binary fixture needed.
//
// Tables were not parsed at all before: OneNote stores them as
// table → row → cell containers, and because nothing recognised them their cell
// text was either flattened into loose paragraphs or, when the table hung off a
// container the outline walk never reached, lost entirely.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/import_sink.dart';
import 'package:openote/export/onenote_import.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

/// One section containing one page whose only content is [boxes].
List<dynamic> _sections(List<Map<String, dynamic>> boxes) => [
      {
        'name': 'Logic',
        'section': {
          'pages': [
            {'title': 'Truth Tables', 'level': 0, 'boxes': boxes}
          ]
        }
      }
    ];

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<List<Block>> importAndRead(List<Map<String, dynamic>> boxes) async {
    final tmp = Directory.systemTemp.createTempSync('onote_tbl_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = await repo.createNotebook('Tables');
    final app = AppState(repo);
    await buildNotebookFromPackage(AppStateImportSink(app, nb.id), _sections(boxes));
    final page = repo
        .loadNodes(nb.id)
        .firstWhere((n) => n.kind == NodeKind.page && n.title == 'Truth Tables');
    return repo.readPage(nb.id, page.id).blocks;
  }

  test('a parsed table becomes a table block with its cells intact', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final blocks = await importAndRead([
      {
        'kind': 'table',
        'x': 120.0,
        'y': 240.0,
        'cells': [
          ['P', 'Q', r'P $\land$ Q'],
          ['1', '1', '1'],
          ['1', '0', '0'],
        ],
      }
    ]);
    final table = blocks.singleWhere((b) => b.type == BlockType.table);
    expect(table.x, 120.0);
    expect(table.y, 240.0);
    final cells = table.content['cells'] as List;
    expect(cells.length, 3);
    expect((cells.first as List), ['P', 'Q', r'P $\land$ Q'],
        reason: 'cell markdown (including inline maths) is preserved verbatim');
    expect((cells[2] as List)[2], '0');
    // Width is seeded from the column count so culling and hit-testing have a
    // sane footprint even though the view lays out from content.
    expect(table.w, greaterThan(240.0));
  });

  test('a table sits alongside text on the same page, in order', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final blocks = await importAndRead([
      {
        'kind': 'text',
        'x': 60.0,
        'y': 136.0,
        'markdown': 'Truth table for conjunction:',
        'font_size_pt': 11.0,
      },
      {
        'kind': 'table',
        'x': 60.0,
        'y': 200.0,
        'cells': [
          ['P', 'Q'],
          ['1', '0'],
        ],
      },
    ]);
    expect(blocks.where((b) => b.type == BlockType.text).length, 1);
    expect(blocks.where((b) => b.type == BlockType.table).length, 1);
    final text = blocks.firstWhere((b) => b.type == BlockType.text);
    final table = blocks.firstWhere((b) => b.type == BlockType.table);
    expect(text.y, lessThan(table.y), reason: 'the table follows its intro');
    // The text box carries OneNote metrics and is pinned to its origin.
    expect(text.content['lineHeight'], oneNoteLineHeight);
    expect(text.content['inset'], 0);
  });

  test('OneNote column widths are preserved, not equalised', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // Real measured values: three equal narrow columns plus a wider one.
    final blocks = await importAndRead([
      {
        'kind': 'table',
        'x': 82.4,
        'y': 270.2,
        'col_w': [61.9, 61.9, 61.9, 64.5],
        'cells': [
          ['P', 'Q', 'R', 'result'],
          ['1', '1', '1', '1'],
        ],
      }
    ]);
    final t = blocks.singleWhere((b) => b.type == BlockType.table);
    expect(t.content['colWidths'], [61.9, 61.9, 61.9, 64.5]);
    expect(t.w, closeTo(250.2, 0.01),
        reason: 'the block footprint is the sum of the real columns — a guessed '
            'width is what made side-by-side tables overlap');
  });

  test('a column-width array that does not match the grid is ignored',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final blocks = await importAndRead([
      {
        'kind': 'table',
        'x': 0.0,
        'y': 0.0,
        'col_w': [61.9], // one width, three columns
        'cells': [
          ['a', 'b', 'c']
        ],
      }
    ]);
    final t = blocks.singleWhere((b) => b.type == BlockType.table);
    expect(t.content.containsKey('colWidths'), isFalse,
        reason: 'a partial array would stretch the wrong columns');
  });

  test('pictures in table cells arrive, linked and sized to their column',
      () async {
    // Owner, 1 Dec 2026: a table of text and pictures came in with links that
    // pointed nowhere ("missing the hash"), so its pictures were lost. Made-up
    // contents in the shape of that page.
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // A 1x1 PNG.
    const png =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
    final tmp = Directory.systemTemp.createTempSync('onote_tbl_img_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = await repo.createNotebook('Tables');
    final app = AppState(repo);
    await buildNotebookFromPackage(AppStateImportSink(app, nb.id), [
      {
        'name': 'Logic',
        'section': {
          'pages': [
            {
              'title': 'Truth Tables',
              'level': 0,
              'images': [
                for (var i = 0; i < 2; i++)
                  {'data_base64': png, 'in_flow': true, 'width': 1, 'height': 1}
              ],
              'boxes': [
                {
                  'kind': 'table',
                  'x': 0.0,
                  'y': 100.0,
                  'col_w': [276.0, 324.0],
                  'cells': [
                    ['Heading', 'Other'],
                    [
                      '![image](onote-img://1 =254x261)\nAnd some text',
                      '![image](onote-img://0 =600x328)',
                    ],
                  ],
                }
              ],
            }
          ]
        }
      }
    ]);
    final page = repo
        .loadNodes(nb.id)
        .firstWhere((n) => n.kind == NodeKind.page && n.title == 'Truth Tables');
    final blocks = repo.readPage(nb.id, page.id).blocks;
    final cells = (blocks.singleWhere((b) => b.type == BlockType.table)
        .content['cells'] as List)[1] as List;
    expect(cells.join(), isNot(contains('onote-img://')),
        reason: 'no link left pointing at nothing');
    expect(cells[0], matches(RegExp(r'^!\[image\]\(sha256:[0-9a-f]{64} =254x261\)\nAnd some text$')),
        reason: 'fits its column (276 less the padding): left as it was');
    expect(cells[1], matches(RegExp(r'^!\[image\]\(sha256:[0-9a-f]{64} =308x168\)$')),
        reason: 'wider than its column: scaled down to fit, same shape');
    final hash = RegExp(r'sha256:([0-9a-f]{64})').firstMatch(cells[1] as String)!;
    expect(repo.getBlob(nb.id, 'sha256:${hash.group(1)}'), isNotNull,
        reason: 'the picture itself is stored');
    expect(blocks.where((b) => b.type == BlockType.image), isEmpty,
        reason: 'not placed on the page a second time');
  });

  test('a degenerate table is skipped rather than creating an empty block',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final blocks = await importAndRead([
      {'kind': 'table', 'x': 0.0, 'y': 0.0, 'cells': <dynamic>[]},
    ]);
    expect(blocks.where((b) => b.type == BlockType.table), isEmpty);
  });
}
