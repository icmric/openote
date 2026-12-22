// Ctrl+Shift+U (`AppState.toggleCase`) through a registered editor, the same
// seam the other formatting chords use. The rules themselves are pinned in
// case_toggle_test.dart; this is the wiring: selection, caret, undo.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  late TextEditingController c;
  late Block block;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_fmt_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('T');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app.selectPage(
        app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    block = Block(type: BlockType.text, x: 0, y: 0, content: {'text': ''});
    app.addBlock(block, recordUndo: false);
    c = TextEditingController();
    app.setActiveEditor(c, block, 'text');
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

  /// Put `text` in the editor with the caret at `|` (or a selection at `«»`).
  void edit(String spec) {
    final b = spec.indexOf('«');
    if (b >= 0) {
      final e = spec.indexOf('»');
      c.value = TextEditingValue(
        text: spec.replaceAll('«', '').replaceAll('»', ''),
        selection: TextSelection(baseOffset: b, extentOffset: e - 1),
      );
      return;
    }
    final i = spec.indexOf('|');
    c.value = TextEditingValue(
      text: spec.replaceFirst('|', ''),
      selection: TextSelection.collapsed(offset: i),
    );
  }

  test('a selection goes up, then down, and keeps its selection', () {
    if (!haveSqlite) return;
    edit('say «Hello World» now');
    app.toggleCase();
    expect(c.text, 'say HELLO WORLD now');
    expect(c.selection, const TextSelection(baseOffset: 4, extentOffset: 15));
    app.toggleCase();
    expect(c.text, 'say hello world now');
  });

  test('no selection changes the word at the caret and leaves the caret', () {
    if (!haveSqlite) return;
    edit('one tw|o three');
    app.toggleCase();
    expect(c.text, 'one TWO three');
    expect(c.selection, const TextSelection.collapsed(offset: 6));
  });

  test('a link address in the selection is not changed', () {
    if (!haveSqlite) return;
    edit('«see [it](https://a.com/Bb)»');
    app.toggleCase();
    expect(c.text, 'SEE [IT](https://a.com/Bb)');
  });

  test('the box saves the new text, and the change can be undone', () {
    if (!haveSqlite) return;
    edit('«abc»');
    final before = app.canUndo;
    app.toggleCase();
    expect(app.blockById(block.id)!.content['text'], 'ABC');
    expect(app.canUndo, isTrue);
    expect(before, isFalse);
  });
}
