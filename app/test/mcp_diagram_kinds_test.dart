// An assistant can make every kind of diagram the Diagram window offers, from
// the example it is given, on the open page and on a closed one.
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/api/mcp_tools.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_parts.dart';
import 'package:openote/model/logic_run.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/diagram_blocks.dart';
import 'package:openote/api/diagram_data.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_kinds_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Study');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app.selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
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

  Future<Map<String, dynamic>> call(String tool, Map<String, Object?> args) async =>
      jsonDecode(await callMcpTool(app, tool, args)) as Map<String, dynamic>;
  Future<String> page(String title) async =>
      (await call('create_page', {'title': title}))['pageId'] as String;
  List<Block> on(String id) =>
      id == app.pageId ? app.blocks : app.readPageOf(app.notebookId!, id).blocks;
  Future<(List<Block>, Map<String, dynamic>)> make(Map<String, Object?> args,
      {bool open = false}) async {
    final id = await page('$args'.hashCode.toString());
    if (open) await app.selectPage(id);
    final made = await call('create_diagram', {'pageId': id, 'image': false, ...args});
    return (on(id), made);
  }

  Future<String> refused(Map<String, Object?> args) async {
    try {
      await make(args);
    } on McpToolError catch (e) {
      return e.message;
    }
    fail('$args was made');
  }

  Rect box(Block b) => Rect.fromLTWH(b.x, b.y, b.w, b.h ?? 60);
  Block one(List<Block> all, String words) =>
      all.singleWhere((b) => b.type == BlockType.shape && b.content['text'] == words);

  test('every kind has a form', () {
    expect(diagramForms.keys.toSet(), DiagramKind.values.toSet());
  });

  for (final kind in DiagramKind.values) {
    test('${kind.name} is made from its own example', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final told = await call('diagram_kinds', {'kind': kind.name});
      final example = (told['example'] as Map).cast<String, Object?>();
      expect(example['kind'], kind.name);
      final was = <String>[];
      for (final open in [false, true]) {
        final (all, made) = await make(example, open: open);
        expect(all.length, greaterThan(2));
        final shapes = [for (final b in all) if (b.type == BlockType.shape) b];
        for (final b in shapes) {
          expect(b.x, greaterThanOrEqualTo(0));
          expect(b.y, greaterThanOrEqualTo(AppState.contentTop - 1));
          if (kind != DiagramKind.flowchart) expect(diagramKindOf(b), kind);
        }
        final ids = {for (final b in all) b.id};
        for (final b in made['blocks'] as List) {
          expect(ids, contains((b as Map)['id']));
        }
        if (example['shapes'] case final List said) {
          final names = made['ids'] as Map;
          for (final s in said.cast<Map>()) {
            final b = all.singleWhere((b) => b.id == names[s['id']]);
            expect('${b.content['text'] ?? ''}', s['text'] ?? '');
          }
        }
        // The same on a page that is not open.
        final left = shapes.map((b) => b.x).reduce((a, b) => a < b ? a : b);
        final top = shapes.map((b) => b.y).reduce((a, b) => a < b ? a : b);
        was.add([
          for (final b in shapes)
            '${b.content['text']} ${(b.x - left).round()} ${(b.y - top).round()} '
                '${b.w.round()} ${b.content['color']}'
        ].join('\n'));
      }
      expect(was[1], was[0]);
    });
  }

  test('gates an assistant drew work, and Tidy finds nothing to do', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (all, _) = await make({
      'kind': 'logicGates',
      'shapes': [
        for (final s in ['A', 'B', 'Carry in'])
          {'id': s, 'text': s, 'part': 'gateIn'},
        {'id': 'x1', 'part': 'xor'},
        {'id': 'x2', 'part': 'xor'},
        {'id': 'a1', 'part': 'and'},
        {'id': 'a2', 'part': 'and'},
        {'id': 'or', 'part': 'or'},
        {'id': 'Sum', 'text': 'Sum', 'part': 'gateOut'},
        {'id': 'Carry', 'text': 'Carry', 'part': 'gateOut'},
      ],
      'arrows': [
        for (final (a, b) in const [
          ('A', 'x1'), ('B', 'x1'), ('x1', 'x2'), ('Carry in', 'x2'), //
          ('x1', 'a1'), ('Carry in', 'a1'), ('A', 'a2'), ('B', 'a2'),
          ('a1', 'or'), ('a2', 'or'), ('x2', 'Sum'), ('or', 'Carry'),
        ])
          {'from': a, 'to': b},
      ],
    });
    final run = LogicRun.of(all)!;
    String says(String id) => all.firstWhere((b) => b.id == id).content['text'] as String;
    expect([for (final i in run.inputs) says(i)], unorderedEquals(['A', 'B', 'Carry in']));
    expect([for (final i in run.outputs) says(i)], unorderedEquals(['Sum', 'Carry']));
    for (var n = 0; n < 8; n++) {
      final on = {for (final (i, id) in run.inputs.indexed) if (n >> i & 1 == 1) id};
      final out = run.solve(on);
      final by = {for (final id in run.outputs) says(id): out[id]};
      expect(by, {'Sum': on.length.isOdd, 'Carry': on.length >= 2}, reason: '$n');
    }
    List<Offset> where() {
      final at = [for (final b in all) if (b.type == BlockType.shape) box(b).topLeft];
      return [for (final p in at) p - at.first];
    }

    final was = where();
    tidyBlocks(all, all,
        rectOf: box,
        place: (boxes, at) =>
            at - boxes.reduce((a, b) => a.expandToInclude(b)).topLeft,
        move: (b, dx, dy) => b
          ..x += dx
          ..y += dy,
        settle: (_) {});
    for (final (i, p) in where().indexed) {
      expect((p - was[i]).distance, lessThan(1));
    }
  });

  test('a gate with too many ways in says so and shows how', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final why = await refused({
      'kind': 'logicGates',
      'shapes': [
        for (final s in ['a', 'b', 'c']) {'id': s, 'text': s, 'part': 'gateIn'},
        {'id': 'g', 'part': 'and'},
      ],
      'arrows': [
        for (final s in ['a', 'b', 'c']) {'from': s, 'to': 'g'},
      ],
    });
    expect(why, allOf(contains('takes 2'), contains('"part":"xor"')));
    expect(await refused({'kind': 'punnett', 'data': {'parents': ['Bc', 'Bb']}}),
        contains('not two of one letter'));
    expect(await refused({'kind': 'circuit', 'shapes': []}), contains('"series"'));
    expect(await refused({'data': {}}), contains('needs a kind'));
    expect(await refused({'kind': 'spaceship', 'data': {}}), contains('logicGates'));
  });

  test('a flowchart says whether it can be worked out, and what cannot be read',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (_, sums) = await make({
      'kind': 'flowchart',
      'shapes': [
        {'id': 's', 'text': 'Start', 'shape': 'start'},
        {'id': 'n', 'text': 'Input n', 'shape': 'io'},
        {'id': 'd', 'text': 'n = n * 2'},
        {'id': 'q', 'text': 'n > 10?', 'shape': 'decision'},
        {'id': 't', 'text': 'Have some tea'},
        {'id': 'o', 'text': 'Output n', 'shape': 'io'},
      ],
      'arrows': [
        {'from': 's', 'to': 'n'},
        {'from': 'n', 'to': 'd'},
        {'from': 'd', 'to': 'q'},
        {'from': 'q', 'to': 't', 'text': 'yes'},
        {'from': 'q', 'to': 'o', 'text': 'no'},
        {'from': 't', 'to': 'o'},
      ],
    });
    expect(sums['run'], {'canBeWorkedOut': true, 'couldNotRead': ['Have some tea']});
    final (_, words) = await make({
      'shapes': [
        {'id': 'a', 'text': 'Wake up'},
        {'id': 'b', 'text': 'Get dressed'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'b'},
      ],
    });
    expect((words['run'] as Map)['canBeWorkedOut'], isFalse);
    final (_, org) = await make({
      'kind': 'orgChart',
      'shapes': [
        {'id': 'a', 'text': 'One'},
        {'id': 'b', 'text': 'Two'},
      ],
      'arrows': [
        {'from': 'a', 'to': 'b'},
      ],
    });
    expect(org.containsKey('run'), isFalse);
  });

  test('two genes, the rays and the longest way are worked out', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (genes, _) = await make({'kind': 'punnett', 'data': {'parents': ['AaBb', 'AaBb']}});
    expect([for (final b in genes) if (b.content['text'] == 'AaBb') b], hasLength(4));
    expect([for (final b in genes) if (b.content['text'] == 'aabb') b], hasLength(1));

    // 15 cm from a lens of 10 cm the image is 30 cm on, twice as tall.
    final (rays, _) = await make({
      'kind': 'rays',
      'data': {'through': 'convexLens', 'focus': 10, 'away': 15, 'height': 5},
    });
    Block part(String r) => rays.singleWhere((b) => b.content['ray'] == r);
    final lens = box(part('optic')).center.dx;
    expect(box(part('image')).center.dx - lens, closeTo(255, 1));
    expect(part('image').h, closeTo(part('object').h! * 2, 1));

    final (path, _) = await make({
      'kind': 'criticalPath',
      ...(diagramForms[DiagramKind.criticalPath]!.example as Map).cast<String, Object?>(),
    });
    expect(one(path, '2').content['critical'], isTrue);
    expect(one(path, '3').content['critical'], isNot(true));
  });

  test('a title goes over any of them', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    for (final kind in [DiagramKind.flowchart, DiagramKind.logicGates, DiagramKind.swot]) {
      final example = ((await call('diagram_kinds', {'kind': kind.name}))['example'] as Map)
          .cast<String, Object?>();
      final (all, _) = await make({...example, 'title': 'Over it'});
      final title = one(all, 'Over it');
      for (final b in all) {
        if (b.type != BlockType.shape || b == title) continue;
        expect(box(title).bottom, lessThanOrEqualTo(b.y + .5), reason: kind.name);
      }
    }
  });
}
