// The sync conformance corpus (sync-core-rework.md D8), and the committed half
// of the replay pin (S0).
//
// Each file in test/fixtures/sync_conformance/ is one case: a list of log lines
// exactly as devices write them, and the pages, nodes, blobs and meta a replay
// of them must produce. This test runs every case through the Dart
// materialiser. A TypeScript port (the server) can run the same files; that is
// how one specification is kept across two languages without a second
// implementation drifting from the first.
//
// The expected states were produced by the replay as it was BEFORE the sync
// rework (S0), so they pin today's meaning of every op kind: a rework that
// changes any of them fails here. To add a case, add a builder below and run
//   ONOTE_WRITE_CONFORMANCE=1 flutter test test/sync_conformance_test.dart
// which writes only files that do not exist yet. Changing an existing file is
// changing what a notebook on disk means, and needs the owner.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';

const _dir = 'test/fixtures/sync_conformance';

/// The state a replay produced, in the corpus's JSON shape.
Map<String, dynamic> conformanceState(Materializer m) => {
      'pages': {
        for (final id in (m.pages.keys.toList()..sort())) id: m.pageMirror(id)
      },
      'nodes': {
        for (final id in (m.nodes.keys.toList()..sort())) id: m.nodes[id]!.toJson()
      },
      'blobs': m.blobs.toList()..sort(),
      'meta': m.meta,
      'skipped': m.skipped.length,
      'unsupported': m.unsupported.length,
    };

/// Decode a case's log lines; a line that does not decode is dropped, as a
/// log reader drops it.
List<Op> caseOps(Map<String, dynamic> c) => [
      for (final l in (c['ops'] as List).cast<String>())
        if (Op.decode(l) case final op?) op
    ];

// ── Builders (used only to write a case that does not exist yet) ───────

class _B {
  final List<Op> ops = [];
  final Map<String, int> _seq = {};
  void add(String dev, int lc, OpKind kind, Object? d,
      {int v = 1, String enc = 'none', String? raw, int? seq}) {
    final s = seq ?? (_seq[dev] ?? 0) + 1;
    _seq[dev] = s;
    ops.add(Op(
        device: dev,
        seq: s,
        lamport: lc,
        timestamp: 1700000000000 + lc,
        kind: kind,
        data: d,
        version: v,
        encryption: enc,
        rawTag: raw));
  }

  static Map<String, dynamic> text(String id, String t, {num y = 0}) => {
        'id': id,
        'type': 'text',
        'x': 0,
        'y': y,
        'w': 320,
        'content': {'text': t}
      };
  static Map<String, dynamic> node(String id, String kind, String? parent,
          {String title = '', String pos = 'a0'}) =>
      {
        'id': id,
        'kind': kind,
        'parentId': parent,
        'title': title,
        'position': pos,
        'color': null,
        'level': 0,
        'createdAt': 1,
        'updatedAt': 1,
      };
  Map<String, dynamic> patch(String pg, String b, String old, int at, int del,
          String ins) =>
      {
        'pageId': pg,
        'blockId': b,
        'k': 'text',
        'base': textFingerprint(old),
        'at': at,
        'del': del,
        'ins': ins,
      };
}

final Map<String, (String, List<Op> Function())> _builders = {
  'basic_tree_and_blocks': (
    'Nodes, blocks, props, meta and blobs from two devices; last writer by total order.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.notebookMeta, {'title': 'Shared'});
      b.add('a', 2, OpKind.nodeUpsert, _B.node('s', 'section', null, title: 'S'));
      b.add('a', 3, OpKind.nodeUpsert, _B.node('p1', 'page', 's', title: 'One'));
      b.add('b', 3, OpKind.nodeUpsert, _B.node('p2', 'page', 's', title: 'Two', pos: 'a1'));
      b.add('a', 4, OpKind.blockSet, {'pageId': 'p1', 'block': _B.text('x', 'a says')});
      b.add('b', 4, OpKind.blockSet, {'pageId': 'p1', 'block': _B.text('x', 'b says')});
      b.add('b', 5, OpKind.blockSet, {'pageId': 'p1', 'block': _B.text('y', 'second', y: 40)});
      b.add('a', 6, OpKind.blockRemove, {'pageId': 'p1', 'blockId': 'y'});
      b.add('b', 6, OpKind.blockSet, {'pageId': 'p2', 'block': _B.text('z', 'z')});
      b.add('a', 7, OpKind.pageProps, {'pageId': 'p1', 'props': {'background': 'grid'}});
      b.add('b', 7, OpKind.pageProps, {'pageId': 'p1', 'props': {'background': 'ruled'}});
      b.add('a', 8, OpKind.blobPut, {'hash': 'sha256:${'ab' * 32}', 'mime': 'image/png', 'size': 3});
      b.add('b', 9, OpKind.notebookMeta, {'colour': 'blue'});
      b.add('a', 10, OpKind.nodeUpsert, {'id': 'p1', 'title': 'One, renamed'});
      return b.ops;
    }
  ),
  'text_patches': (
    'block.patch applies against its base, and is dropped against any other text.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('t', 'hello world')});
      b.add('a', 2, OpKind.blockPatch, b.patch('p', 't', 'hello world', 5, 0, ','), v: 2);
      // Concurrent: b patches the same base, ordered after a's patch: dropped.
      b.add('b', 2, OpKind.blockPatch, b.patch('p', 't', 'hello world', 11, 0, '!'), v: 2);
      b.add('a', 3, OpKind.blockPatch, b.patch('p', 't', 'hello, world', 0, 5, 'Hi'), v: 2);
      // A patch to a block that is not there is dropped.
      b.add('b', 4, OpKind.blockPatch, b.patch('p', 'gone', 'x', 0, 1, 'y'), v: 2);
      // A patch carrying geometry and updatedAt.
      b.add('a', 5, OpKind.blockPatch, {
        ...b.patch('p', 't', 'Hi, world', 9, 0, '.'),
        'rect': {'x': 10, 'y': 20},
        'updatedAt': 99
      }, v: 2);
      // A patch whose range does not fit is dropped.
      b.add('b', 6, OpKind.blockPatch, b.patch('p', 't', 'Hi, world.', 8, 9, 'x'), v: 2);
      return b.ops;
    }
  ),
  'ink_strokes': (
    'ink.strokes: deletes, then positional puts; a stroke op on a removed block is dropped.',
    () {
      final b = _B();
      Map<String, dynamic> s(String id, int n) => {'id': id, 'pts': [n, n]};
      b.add('a', 1, OpKind.blockSet, {
        'pageId': 'p',
        'block': {
          'id': 'ink',
          'type': 'ink',
          'x': 0,
          'y': 0,
          'w': 100,
          'content': {'strokes': [s('s1', 1), s('s2', 2), s('s3', 3)]}
        }
      });
      b.add('a', 2, OpKind.inkStrokes, {
        'pageId': 'p',
        'blockId': 'ink',
        'del': ['s2'],
        'put': [
          {'i': 1, 's': s('s2a', 21)},
          {'i': 2, 's': s('s2b', 22)},
        ],
        'rect': {'x': 0, 'y': 0, 'w': 120, 'h': 50},
        'updatedAt': 5
      });
      b.add('b', 3, OpKind.inkStrokes, {
        'pageId': 'p',
        'blockId': 'ink',
        'del': [],
        'put': [
          {'i': 0, 's': s('s1', 11)},
        ]
      });
      b.add('a', 4, OpKind.blockRemove, {'pageId': 'p', 'blockId': 'ink'});
      b.add('b', 5, OpKind.inkStrokes, {
        'pageId': 'p',
        'blockId': 'ink',
        'del': ['s1'],
        'put': []
      });
      return b.ops;
    }
  ),
  'delete_restore_purge': (
    'Delete wins over a concurrent edit; restore clears it; purge removes node and page; a late upsert recreates.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.nodeUpsert, _B.node('s', 'section', null));
      b.add('a', 2, OpKind.nodeUpsert, _B.node('p', 'page', 's', title: 'P'));
      b.add('a', 2, OpKind.nodeUpsert, _B.node('q', 'page', 's', title: 'Q'));
      b.add('a', 3, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'x')});
      b.add('a', 3, OpKind.blockSet, {'pageId': 'q', 'block': _B.text('y', 'y')});
      b.add('b', 4, OpKind.nodeDelete, {'id': 'p', 'deletedAt': 1234});
      b.add('a', 5, OpKind.nodeUpsert, {'id': 'p', 'title': 'P, edited after the delete'});
      b.add('b', 6, OpKind.nodeDelete, {'id': 'q'});
      b.add('a', 7, OpKind.nodeRestore, {'id': 'q'});
      b.add('b', 8, OpKind.nodePurge, {'id': 'p'});
      b.add('a', 9, OpKind.nodeUpsert, {'id': 'p', 'title': 'late'});
      b.add('a', 10, OpKind.nodeRestore, {'id': 'never-existed'});
      b.add('b', 11, OpKind.nodeUpsert, _B.node('g', 'section_group', null, title: 'G'));
      b.add('b', 12, OpKind.nodeUpsert, {'id': 'w', 'kind': 'whiteboard-from-the-future'});
      return b.ops;
    }
  ),
  'unknown_and_unsupported': (
    'An unknown kind is skipped; a newer envelope or an encrypted payload is unsupported.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'x')});
      b.add('a', 2, OpKind.unknown, {'anything': true}, raw: 'table.cell');
      b.add('b', 3, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'v3')}, v: 3);
      b.add('b', 4, OpKind.blockSet, 'ciphertext', enc: 'aes-gcm');
      b.add('a', 5, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('z', 'z')});
      return b.ops;
    }
  ),
  // ── S9 (ADR-0009 §9): the writer's repair, with ordinary ops ──────────
  'base_stamp_ignored': (
    'Ops carrying the base stamp b: the replay ignores it (the same ops without b give the same state).',
    () {
      final b = _B();
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'one'), 'b': null});
      b.add('a', 2, OpKind.blockPatch, {...b.patch('p', 'x', 'one', 3, 0, ' two'), 'b': [1, 'a', 1]}, v: 2);
      b.add('b', 3, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'ONE'), 'b': [1, 'a', 1]});
      b.add('b', 4, OpKind.blockRemove, {'pageId': 'p', 'blockId': 'gone', 'b': null});
      b.add('a', 5, OpKind.inkStrokes, {'pageId': 'p', 'blockId': 'x', 'del': [], 'put': [], 'b': [3, 'b', 1]});
      return b.ops;
    }
  ),
  'repair_text': (
    'Two devices type in one box before either saw the other; the hidden side writes the merged text, its b naming the op that hid it.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'hello world'), 'b': null});
      b.add('a', 2, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'hello world!'), 'b': [1, 'a', 1]});
      b.add('b', 2, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'Oh, hello world'), 'b': [1, 'a', 1]});
      // a's edit sorts first and is hidden; a, its author, repairs it.
      b.add('a', 3, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'Oh, hello world!'), 'b': [2, 'b', 1]});
      return b.ops;
    }
  ),
  'repair_beside': (
    'A field both changed that cannot be merged: theirs keeps the box, the author adds its version beside it as a copy.',
    () {
      final b = _B();
      Map<String, dynamic> box(String id, int level, {num x = 0}) =>
          {..._B.text(id, 'heading', y: 0), 'x': x, 'content': {'text': 'heading', 'level': level}};
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': box('x', 1), 'b': null});
      b.add('a', 2, OpKind.blockSet, {'pageId': 'p', 'block': box('x', 2), 'b': [1, 'a', 1]});
      b.add('b', 2, OpKind.blockSet, {'pageId': 'p', 'block': box('x', 3), 'b': [1, 'a', 1]});
      b.add('a', 3, OpKind.blockSet, {'pageId': 'p', 'block': box('x-copy', 2, x: 24), 'b': null});
      return b.ops;
    }
  ),
  'repair_removed': (
    'A box removed on one device while the other typed in it: the author puts it back with its edit.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'keep me'), 'b': null});
      b.add('a', 2, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'keep me, edited'), 'b': [1, 'a', 1]});
      b.add('b', 2, OpKind.blockRemove, {'pageId': 'p', 'blockId': 'x', 'b': [1, 'a', 1]});
      b.add('a', 3, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'keep me, edited'), 'b': [2, 'b', 1]});
      return b.ops;
    }
  ),
  'late_edit_after_purge': (
    'A purge that had not seen an edit; the editing device puts the page back into the recycle bin, marked.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.nodeUpsert, _B.node('s', 'section', null, title: 'S'));
      b.add('a', 2, OpKind.nodeUpsert, _B.node('p', 'page', 's', title: 'P'));
      b.add('a', 3, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'before'), 'b': null});
      b.add('b', 4, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('y', 'late work', y: 40), 'b': null});
      b.add('a', 4, OpKind.nodeDelete, {'id': 's', 'deletedAt': 5});
      b.add('a', 5, OpKind.nodePurge, {'id': 'p', 'seen': {'a': 4, 'b': 0}});
      b.add('a', 5, OpKind.nodePurge, {'id': 's', 'seen': {'a': 4, 'b': 0}});
      // b had not been seen: it records its work again, under the nodes the
      // log lost, and deletes the top, so it is in the bin everywhere.
      b.add('b', 6, OpKind.nodeUpsert, {..._B.node('s', 'section', null, title: 'S'), 'afterPurge': true});
      b.add('b', 6, OpKind.nodeUpsert, {..._B.node('p', 'page', 's', title: 'P'), 'afterPurge': true});
      b.add('b', 6, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'before'), 'b': null});
      b.add('b', 6, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('y', 'late work', y: 40), 'b': null});
      b.add('b', 7, OpKind.nodeDelete, {'id': 's', 'deletedAt': 8});
      return b.ops;
    }
  ),
  'same_stamp_order': (
    'Two different ops under one stamp (two installs as one device): both are history, ordered by the SHA-256 of their lines.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'first install')}, seq: 1);
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'second install')}, seq: 1);
      b.add('a', 2, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('y', 'y one', y: 40)}, seq: 2);
      b.add('a', 2, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('y', 'y two', y: 40)}, seq: 2);
      return b.ops;
    }
  ),
  'holes_and_copies': (
    'A log with permanent seq holes (1.0.x wrote them), and a conflict copy repeating some of it: the same op twice is one op.',
    () {
      final b = _B();
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'one')}, seq: 1);
      b.add('a', 4, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'four')}, seq: 4);
      b.add('a', 9, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('y', 'nine', y: 40)}, seq: 9);
      // The copy: the same lines again.
      b.add('a', 1, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'one')}, seq: 1);
      b.add('a', 4, OpKind.blockSet, {'pageId': 'p', 'block': _B.text('x', 'four')}, seq: 4);
      b.add('b', 5, OpKind.blockPatch, b.patch('p', 'x', 'four', 4, 0, '!'), v: 2);
      return b.ops;
    }
  ),
  'random_mixed': (
    'A seeded mix of every kind from three devices, with concurrent Lamports.',
    () {
      final rng = Random(20261203);
      final b = _B();
      final pages = ['p0', 'p1', 'p2'];
      final texts = <String, String>{};
      b.add('a', 1, OpKind.nodeUpsert, _B.node('s', 'section', null));
      for (final pg in pages) {
        b.add('a', 2, OpKind.nodeUpsert, _B.node(pg, 'page', 's'));
      }
      var lc = 3;
      for (var i = 0; i < 160; i++) {
        final dev = ['a', 'b', 'c'][rng.nextInt(3)];
        if (rng.nextInt(4) == 0) lc++;
        final pg = pages[rng.nextInt(3)];
        final blk = 'k${rng.nextInt(5)}';
        final key = '$pg/$blk';
        switch (rng.nextInt(8)) {
          case 0:
          case 1:
          case 2:
            final t = String.fromCharCodes(
                [for (var j = 0; j < 3 + rng.nextInt(6); j++) 97 + rng.nextInt(26)]);
            texts[key] = t;
            b.add(dev, lc, OpKind.blockSet, {'pageId': pg, 'block': _B.text(blk, t)});
          case 3:
            final old = texts[key] ?? 'abc';
            final at = rng.nextInt(old.length + 1);
            b.add(dev, lc, OpKind.blockPatch, b.patch(pg, blk, old, at, 0, 'Q'), v: 2);
            texts[key] = '${old.substring(0, at)}Q${old.substring(at)}';
          case 4:
            b.add(dev, lc, OpKind.blockRemove, {'pageId': pg, 'blockId': blk});
          case 5:
            b.add(dev, lc, OpKind.pageProps, {'pageId': pg, 'props': {'gridSize': rng.nextInt(40)}});
          case 6:
            b.add(dev, lc, OpKind.nodeUpsert, {'id': pg, 'title': 't$i'});
          case 7:
            b.add(dev, lc, [OpKind.nodeDelete, OpKind.nodeRestore][rng.nextInt(2)],
                {'id': pg, 'deletedAt': i});
        }
      }
      return b.ops;
    }
  ),
};

void main() {
  final write = Platform.environment['ONOTE_WRITE_CONFORMANCE'] == '1';

  setUpAll(() {
    if (!write) return;
    Directory(_dir).createSync(recursive: true);
    for (final e in _builders.entries) {
      final f = File(p.join(_dir, '${e.key}.json'));
      if (f.existsSync()) continue; // never rewrite what a case means
      final ops = e.value.$2();
      final state = Materializer()..applyAll([...ops]..sort(Op.compare));
      f.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({
            'about': e.value.$1,
            'ops': [for (final o in ops) o.encode()],
            'expect': conformanceState(state),
          })}\n');
    }
  });

  final files = Directory(_dir).existsSync()
      ? (Directory(_dir).listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
        ..sort((a, b) => a.path.compareTo(b.path)))
      : <File>[];

  test('every builder has its case on disk', () {
    final names = {for (final f in files) p.basenameWithoutExtension(f.path)};
    expect(names, containsAll(_builders.keys),
        reason: 'run with ONOTE_WRITE_CONFORMANCE=1 to write a new case');
  });

  test('the base stamp changes nothing in a replay: what a 1.0.x device '
      'shows is what a new one shows', () {
    final f = File(p.join(_dir, 'base_stamp_ignored.json'));
    final c = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    final ops = caseOps(c);
    final without = [
      for (final o in ops)
        Op(
            device: o.device,
            seq: o.seq,
            lamport: o.lamport,
            timestamp: o.timestamp,
            kind: o.kind,
            data: {...o.map}..remove('b'),
            version: o.version)
    ];
    expect(ops.where((o) => o.map.containsKey('b')), isNotEmpty);
    expect(
        canonicalJson(conformanceState(
            Materializer()..applyAll(without..sort(Op.compare)))),
        canonicalJson(c['expect']));
  });

  for (final f in files) {
    final name = p.basenameWithoutExtension(f.path);
    test('conformance: $name (sorted replay)', () {
      final c = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final ops = caseOps(c)..sort(Op.compare);
      final got = conformanceState(Materializer()..applyAll(ops));
      expect(canonicalJson(got), canonicalJson(c['expect']));
    });
  }
}
