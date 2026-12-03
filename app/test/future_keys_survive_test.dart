// **The one guard for lossy round-trips.** Every model that is read from a
// note and written back must carry a key and a kind that only a NEWER build
// knows about, through a load, an edit and a save by this one. A model that
// rebuilds itself from the fields it names loses the rest on the first edit,
// and nobody sees it until a newer device's notebook is opened by an older one
// (cluster 5 of the issue sweep: #101, #72 and the copy paths).
//
// When a new model that is stored in a note is added, add it here.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/inline_atom.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/tags.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

/// Through the JSON the op log and the container carry.
Map<String, dynamic> _wire(Map<String, dynamic> j) =>
    jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('a block of a future type with future keys', () {
    final j = {
      'id': 'b1',
      'type': 'hologram',
      'x': 1.0,
      'y': 2.0,
      'w': 3.0,
      'content': {'k': 1},
      'shiny': {'deep': [1, 2]},
    };
    final b = Block.fromJson(_wire(j));
    b.x = 10; // an edit
    final back = _wire(b.toJson());
    expect(back['type'], 'hologram');
    expect(back['shiny'], {'deep': [1, 2]});
    expect(back['content'], {'k': 1});
  });

  test('page properties with a future key', () {
    final p = PageProps.fromJson({'background': 'grid', 'future': 7});
    expect(p.toJson()['future'], 7);
  });

  test('a tag of a future kind with future keys, edited', () {
    final content = <String, dynamic>{
      'text': 'a\nb',
      'tags': [
        {'kind': 'todo', 'line': 0, 'checked': false},
        {'kind': 'deadline', 'line': 1, 'weight': 3},
      ]
    };
    NoteTag.updateWhere(content, (t) => t.kind == TagKind.todo,
        (t) => t.copyWith(checked: true));
    NoteTag.rebase(content, 'a\nb', 'x\na\nb');
    expect(content['tags'], [
      {'kind': 'todo', 'line': 1, 'checked': true},
      {'kind': 'deadline', 'line': 2, 'weight': 3},
    ]);
  });

  test('an inline object of a future type with future keys, edited', () {
    final content = <String, dynamic>{
      'atoms': {
        't1': {
          'id': 't1',
          'type': 'tesseract',
          'content': {'cells': 1},
          'owner': 'later',
        }
      }
    };
    final was = InlineAtom.allIn(content)['t1']!;
    InlineAtom.putIn(content, was.copyWith(content: {'cells': 2}));
    expect(content['atoms'], {
      't1': {
        'id': 't1',
        'type': 'tesseract',
        'content': {'cells': 2},
        'owner': 'later',
      }
    });
  });

  test('a stored page keeps all of it through the repository', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final tmp = Directory.systemTemp.createTempSync('onote_future_keys_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = await repo.createNotebook('T');
    final b = Block.fromJson({
      'id': 'f1',
      'type': 'hologram',
      'x': 1.0,
      'y': 2.0,
      'content': {
        'tags': [
          {'kind': 'deadline', 'line': 0, 'weight': 3}
        ]
      },
      'shiny': true,
    });
    expect(b.toJson()['shiny'], true);
    // Written and read by the store the way a page is.
    final page = repo.loadNodes(nb.id).firstWhere((n) => n.kind == NodeKind.page);
    repo.writePage(nb.id, page.id, [b], PageProps());
    final read = repo.readPageShared(nb.id, page.id).blocks.single;
    expect(read.toJson()['type'], 'hologram');
    expect(read.toJson()['shiny'], true);
    expect(NoteTag.listFrom(read.content).single.toJson(),
        {'kind': 'deadline', 'line': 0, 'weight': 3});
  });
}
