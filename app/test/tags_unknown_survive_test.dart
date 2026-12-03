// A tag written by a newer build (a kind this version has no name for, keys it
// does not read, an entry it cannot parse) must come through every edit this
// version makes to the block's other tags and text (#101).
//
// Every writer goes through `NoteTag.updateWhere` / `append`, and `rebase`
// (which runs on any keystroke that changes the line count) is built on the
// same call, so one pin per writer covers the lot.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/model/tags.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

Map<String, dynamic> _future() => {
      'kind': 'deadline',
      'line': 1,
      'priority': 7,
      'nested': {'a': [1, 2]},
    };

Map<String, dynamic> _content() => {
      'text': 'a\nb\nc',
      'tags': [
        {'kind': 'todo', 'line': 0, 'checked': false},
        _future(),
        'not a map',
        {'kind': 'todo'}, // no line: unreadable here, kept anyway
      ],
    };

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('an unknown kind and its keys round-trip through the model', () {
    final t = NoteTag.fromJson(_future())!;
    expect(t.kind, TagKind.custom);
    expect(t.toJson(), _future());
  });

  test('an unreadable due date is kept, and replaced when one is set', () {
    final t = NoteTag.fromJson({'kind': 'todo', 'line': 0, 'due': 'someday'})!;
    expect(t.due, isNull);
    expect(t.toJson()['due'], 'someday');
    expect(t.withDue(null).toJson().containsKey('due'), isFalse);
    expect(t.withDue(DateTime(2026, 8, 1)).toJson()['due'], '2026-08-01');
  });

  test('a rebase keeps every tag it does not move, exactly as stored', () {
    final c = _content();
    // A line inserted above line 1: the future tag moves down, nothing is lost.
    NoteTag.rebase(c, 'a\nb\nc', 'a\nx\nb\nc');
    final tags = c['tags'] as List;
    expect(tags, hasLength(4));
    expect(tags[1], {..._future(), 'line': 2});
    expect(tags[2], 'not a map');
    expect(tags[3], {'kind': 'todo'});
  });

  test('ticking a to-do leaves the other entries alone', () {
    final c = _content();
    final changed = NoteTag.updateWhere(
        c, (t) => t.line == 0 && t.kind == TagKind.todo,
        (t) => t.copyWith(checked: true));
    expect(changed, isTrue);
    final tags = c['tags'] as List;
    expect(tags[0], {'kind': 'todo', 'line': 0, 'checked': true});
    expect(tags[1], _future());
    expect(tags, hasLength(4));
  });

  test('nothing matching leaves the content untouched', () {
    final c = _content();
    final before = c['tags'];
    expect(NoteTag.updateWhere(c, (t) => t.line == 9, (t) => null), isFalse);
    expect(identical(c['tags'], before), isTrue);
  });

  test('two unknown kinds on one line are told apart', () {
    final t1 = NoteTag.fromJson({'kind': 'a', 'line': 0})!;
    final t2 = NoteTag.fromJson({'kind': 'b', 'line': 0})!;
    expect(t1.kind, t2.kind);
    expect(t1.kindKey, isNot(t2.kindKey));
  });

  group('through the document', () {
    late Repository repo;
    late Directory tmp;
    late AppState app;
    late Block block;

    Future<void> open() async {
      tmp = Directory.systemTemp.createTempSync('onote_tag_future_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Tags');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      app.pageId = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      block = Block(type: BlockType.text, x: 0, y: 0, content: _content());
      app.blocks = [block];
      app.selectedBlockId = block.id;
      addTearDown(() {
        repo.dispose();
        try {
          tmp.deleteSync(recursive: true);
        } catch (_) {}
      });
    }

    test('toggling a tag and ticking a to-do keep a future tag', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open();
      app.toggleTagOnSelection(TagKind.important, line: 2);
      app.setTagChecked(block.id, 0, true);
      final tags = block.content['tags'] as List;
      expect(tags, contains(equals(_future())));
      expect(tags, contains('not a map'));
      expect(tags, contains(equals({'kind': 'todo'})));
      expect(NoteTag.listFrom(block.content).map((t) => t.kind),
          containsAll([TagKind.todo, TagKind.important]));
      // Toggling it off removes only it.
      app.toggleTagOnSelection(TagKind.important, line: 2);
      expect(block.content['tags'], contains(equals(_future())));
      expect((block.content['tags'] as List), hasLength(4));
    });

    test('re-dating a task keeps a future tag on the same line', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await open();
      (block.content['tags'] as List)
          .add({'kind': 'todo', 'line': 1, 'checked': false});
      expect(
          app.setTagDue(block.id, 1, TagKind.todo, DateTime(2026, 8, 12)),
          isTrue);
      final tags = block.content['tags'] as List;
      expect(tags, contains(equals(_future())));
      expect(
          tags,
          contains(equals({
            'kind': 'todo',
            'line': 1,
            'checked': false,
            'due': '2026-08-12'
          })));
    });
  });
}
