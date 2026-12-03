// The Markdown projection of a graph or a substitute block.
//
// Neither type had a test here before today. `pageMarkdownOf` is the ONE
// function both the file exporter and the external API's `read_page` share
// (see its own doc comment), so a block silently falling through its
// `switch` — the exact way `board` once did for a whole release — would
// have been invisible to a person reading the exported page AND to anything
// calling the API, with nothing on either side to say a block went missing.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/markdown_export.dart';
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

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_mdexport_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('T');
    app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('code', () {
    test('a code block holding a fence is written with a longer one', () {
      if (!haveSqlite) return;
      const src = 'Example:\n```js\nx\n```';
      final md = pageMarkdownOf(app, 'Code', [
        Block(type: BlockType.code, x: 0, y: 0, w: 300, h: 200,
            content: {'language': 'markdown', 'source': src}),
      ]);
      expect(md, contains('````markdown\n$src\n````'));
    });

    test('a [[link]] or a colour span inside a fence is code, not markup', () {
      if (!haveSqlite) return;
      const text = 'See [[Other page|p1]] and {{#ff0000 red}}\n\n'
          '```\nx = [[a|b]] + {{#00ff00 y}}\n```\n\n'
          '~~~\n[[c]]\n~~~\n[[d]]';
      final md = pageMarkdownOf(app, 'T', [
        Block(type: BlockType.text, x: 0, y: 0, w: 300, h: 200,
            content: {'text': text}),
      ]);
      expect(md, contains('[Other page](onote://page/p1) and red'));
      expect(md, contains('x = [[a|b]] + {{#00ff00 y}}'));
      expect(md, contains('~~~\n[[c]]\n~~~'));
      expect(md, contains('\n[d]'));
    });

    test('a [[link]] inside a code span is code too, and a colour round one still goes', () {
      if (!haveSqlite) return;
      final md = pageMarkdownOf(app, 'T', [
        Block(type: BlockType.text, x: 0, y: 0, w: 300, h: 200, content: {
          'text': 'Type `[[a|b]]` or `{{#ff0000 x}}`, {{#00ff00 use `y` here}}'
        }),
      ]);
      expect(md, contains('`[[a|b]]`'));
      expect(md, contains('`{{#ff0000 x}}`'));
      expect(md, contains(', use `y` here'));
    });
  });

  group('a graph block', () {
    test('carries its equation, not nothing', () {
      if (!haveSqlite) return;
      final md = pageMarkdownOf(app, 'Curves', [
        Block(type: BlockType.graph, x: 0, y: 0, w: 300, h: 200,
            content: {'latex': 'y=3x+10'}),
      ]);
      expect(md, contains('y=3x+10'));
      expect(md, contains('Graph of'));
    });

    test('an empty graph writes nothing for itself, and nothing throws', () {
      if (!haveSqlite) return;
      final md = pageMarkdownOf(app, 'Curves', [
        Block(type: BlockType.graph, x: 0, y: 0, w: 300, h: 200,
            content: {'latex': ''}),
      ]);
      expect(md, isNot(contains('Graph of')));
    });
  });

  group('a substitute block', () {
    test('with a value carries the equation AND the worked-out result', () {
      if (!haveSqlite) return;
      final md = pageMarkdownOf(app, 'Numbers', [
        Block(type: BlockType.substitute, x: 0, y: 0, w: 260,
            content: {'latex': 'y=3x+10', 'value': '2'}),
      ]);
      expect(md, contains('y=3x+10'));
      expect(md, contains('x = 2'));
      expect(md, contains('16'),
          reason: '3 × 2 + 10 = 16, and it is IN the exported text');
    });

    test('with nothing typed yet carries only the equation', () {
      if (!haveSqlite) return;
      final md = pageMarkdownOf(app, 'Numbers', [
        Block(type: BlockType.substitute, x: 0, y: 0, w: 260,
            content: {'latex': 'y=3x+10', 'value': ''}),
      ]);
      expect(md, contains('y=3x+10'));
      expect(md, contains('Evaluate'));
      expect(md, isNot(contains('16')));
    });

    test('a bad value reads as the calculator error, not a crash', () {
      if (!haveSqlite) return;
      final md = pageMarkdownOf(app, 'Numbers', [
        Block(type: BlockType.substitute, x: 0, y: 0, w: 260,
            content: {'latex': 'y=3x+10', 'value': 'banana'}),
      ]);
      expect(md, contains('y=3x+10'));
      expect(md, isNotEmpty);
    });

    test('an empty substitute block writes nothing for itself', () {
      if (!haveSqlite) return;
      final md = pageMarkdownOf(app, 'Numbers', [
        Block(type: BlockType.substitute, x: 0, y: 0, w: 260,
            content: {'latex': '', 'value': ''}),
      ]);
      expect(md, isNot(contains('Evaluate')));
    });
  });

  test('a graph and a substitute block on the same page both survive', () {
    if (!haveSqlite) return;
    final md = pageMarkdownOf(app, 'Both', [
      Block(type: BlockType.graph, x: 0, y: 0, w: 300, h: 200,
          content: {'latex': 'y=x^2'}),
      Block(type: BlockType.substitute, x: 0, y: 300, w: 260,
          content: {'latex': 'y=x^2', 'value': '3'}),
    ]);
    expect(md, contains('Graph of'));
    expect(md, contains('Evaluate'));
    expect(md, contains('9'), reason: '3² = 9');
  });

  group('a picture written into a paragraph (#80)', () {
    // 1x1 PNG header is enough for the sniff.
    final png = Uint8List.fromList(
        [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 1, 2, 3, 4]);

    test('leaves as an assets/ file, not a notebook-private sha256 link', () {
      if (!haveSqlite) return;
      final hash =
          repo.putBlob(app.notebookId!, png, 'image/png').replaceFirst('sha256:', '');
      final assets = <String, String>{};
      final md = pageMarkdownOf(
          app,
          'P',
          [
            Block(type: BlockType.text, x: 0, y: 0, content: {
              'text': 'before ![fig](sha256:$hash) after'
            })
          ],
          assetsOut: assets);
      expect(md, isNot(contains('sha256:')));
      expect(md, contains('![fig](assets/$hash.png)'));
      expect(assets, {hash: 'assets/$hash.png'},
          reason: 'so the exporter writes the file the link names');
    });

    test('a card side is exported the same way', () {
      if (!haveSqlite) return;
      final hash =
          repo.putBlob(app.notebookId!, png, 'image/png').replaceFirst('sha256:', '');
      final assets = <String, String>{};
      final md = pageMarkdownOf(
          app,
          'P',
          [
            Block(type: BlockType.flashcard, x: 0, y: 0, content: {
              'front': 'Q ![a](sha256:$hash)',
              'back': 'A'
            })
          ],
          assetsOut: assets);
      expect(md, isNot(contains('sha256:')));
      expect(assets.keys, [hash]);
    });
  });
}
