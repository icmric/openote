// Another device's changes land in the open page in place (sync-core-rework.md
// D5, S4; review finding I).
//
// Before S4 the pull handed the open page to the editor wholesale and bumped
// `docRevision`, which every block widget is keyed by: the box being typed in
// was thrown away and built again, so the caret jumped to the end and an IME
// composition was lost, even when the other device had changed a different
// box. These tests type into a real text box on the desktop (widget tests
// default to Android here), let a pull bring another device's op, and check
// what the person typing sees.
//
// Also #66: a page switch after a failed save dropped the unsaved page.
import 'dart:io';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String nb, page;
  late OpLogStore store;
  late Block alpha, beta;
  var theirSeq = 0;

  setUp(() async {
    if (!haveSqlite) return;

    tmp = Directory.systemTemp.createTempSync('onote_live_apply_');
    repo = await Repository.openAt(tmp);
    final ref = await repo.createNotebook('Live');
    nb = ref.id;
    app = AppState(repo)
      ..notebookId = nb
      ..spellCheckEnabled = false;
    app.reloadNodes();
    page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    alpha = Block(
        type: BlockType.text,
        x: 60,
        y: 300,
        w: 400,
        h: 60,
        content: {'text': 'alpha text', 'autoWidth': false});
    beta = Block(
        type: BlockType.text,
        x: 60,
        y: 420,
        w: 400,
        h: 60,
        content: {'text': 'beta text', 'autoWidth': false});
    app.importPage(nb, page, [alpha, beta], PageProps());
    app.reloadNodes();
    await app.selectPage(page);
    app.markOnboardingSeen();
    store = OpLogStore.forNotebook(
        repo.notebooks.firstWhere((n) => n.id == nb).file);
    theirSeq = 0;
  });

  tearDown(() {

    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  /// The other device's `block.set` of [b] with [text], ordered after
  /// everything this device has written.
  void theyWrite(Block b, String text) {
    final j = b.toJson()..['content'] = {...b.content, 'text': text};
    theirSeq++;
    store.append('other', [
      Op(
          device: 'other',
          seq: theirSeq,
          lamport: 100000 + theirSeq,
          timestamp: 1,
          kind: OpKind.blockSet,
          data: {'pageId': page, 'block': j})
    ]);
  }

  /// The other device's text edit of [b], as a real device records one: a
  /// patch from [old] to [now] (which must be what this device's replay holds
  /// for the box, or the replay refuses it).
  void theyType(Block b, String old, String now) {
    final s = spliceBetween(old, now)!;
    theirSeq++;
    store.append('other', [
      Op(
          device: 'other',
          seq: theirSeq,
          lamport: 100000 + theirSeq,
          timestamp: 1,
          kind: OpKind.blockPatch,
          version: opPatchVersion,
          data: {
            'pageId': page,
            'blockId': b.id,
            'k': 'text',
            'base': textFingerprint(old),
            'at': s.at,
            'del': s.del,
            'ins': s.ins,
          })
    ]);
  }

  Future<void> pumpShell(WidgetTester t) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
  }

  /// The live field of the box being edited.
  EditableTextState field(WidgetTester t) => t.state<EditableTextState>(find
      .byWidgetPredicate((w) =>
          w is EditableText && w.focusNode.hasFocus));

  /// Open [b] for typing and put the caret at [at].
  Future<EditableTextState> typeInto(WidgetTester t, Block b, int at) async {
    app.select(b.id, edit: true);
    await t.pumpAndSettle();
    final f = field(t);
    expect(f.widget.controller.text, b.content['text']);
    f.widget.controller.selection = TextSelection.collapsed(offset: at);
    await t.pump();
    return f;
  }

  /// What a keystroke does: the platform reports a new editing value.
  Future<void> platformSays(WidgetTester t, TextEditingValue v) async {
    t.testTextInput.updateEditingValue(v);
    await t.pump();
  }

  Future<void> pull(WidgetTester t) async {
    await t.runAsync(() => app.syncPull(nb));
    await t.pump();
  }

  Future<void> onDesktop(Future<void> Function() body) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await body();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  testWidgets(
      'a change to ANOTHER box keeps the box being typed in: same field, '
      'caret, selection and focus', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await onDesktop(() async {
      await pumpShell(t);
      final before = await typeInto(t, alpha, 3);
      before.widget.controller.selection =
          const TextSelection(baseOffset: 2, extentOffset: 5);
      await t.pump();

      theyWrite(beta, 'beta changed over there');
      await pull(t);

      expect(app.blockById(beta.id)!.content['text'], 'beta changed over there');
      expect(find.text('beta changed over there'), findsOneWidget,
          reason: 'the other box shows their change');
      final after = field(t);
      expect(identical(after, before), isTrue,
          reason: 'the field being typed in was not rebuilt');
      expect(after.widget.controller.selection,
          const TextSelection(baseOffset: 2, extentOffset: 5));
      expect(app.editingBlockId, alpha.id);
      app.cancelPendingSave();
    });
  });

  testWidgets(
      'a change to THE box being typed in keeps what was typed, and the caret '
      'stays after it', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await onDesktop(() async {
      await pumpShell(t);
      final f = await typeInto(t, alpha, 2);
      // Typed "X" after "al".
      await platformSays(
          t,
          const TextEditingValue(
              text: 'alXpha text',
              selection: TextSelection.collapsed(offset: 3)));
      expect(app.blockById(alpha.id)!.content['text'], 'alXpha text');

      // The other device puts a word in front. (The pull saves the X first;
      // two devices editing one box before either has seen the other is the
      // replay's business, D7.2, not the editor's.)
      theyType(alpha, 'alXpha text', 'Remote alXpha text');
      await pull(t);

      final now = field(t);
      expect(identical(now, f), isTrue, reason: 'not rebuilt');
      expect(now.widget.controller.text, 'Remote alXpha text',
          reason: 'both edits are there');
      expect(now.widget.controller.selection,
          const TextSelection.collapsed(offset: 10),
          reason: 'the caret is still just after the X');
      expect(app.blockById(alpha.id)!.content['text'], 'Remote alXpha text');

      // And typing goes on from there.
      await platformSays(
          t,
          const TextEditingValue(
              text: 'Remote alXYpha text',
              selection: TextSelection.collapsed(offset: 11)));
      await t.runAsync(() => app.flushSave());
      expect(repo.readPage(nb, page).blocks
              .firstWhere((b) => b.id == alpha.id)
              .content['text'],
          'Remote alXYpha text');
      app.cancelPendingSave();
    });
  });

  testWidgets(
      'during an IME composition the box waits, and takes the change when the '
      'composition ends', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await onDesktop(() async {
      await pumpShell(t);
      await typeInto(t, alpha, 10);
      // Composing "にほ" at the end.
      await platformSays(
          t,
          const TextEditingValue(
              text: 'alpha textにほ',
              selection: TextSelection.collapsed(offset: 12),
              composing: TextRange(start: 10, end: 12)));

      // (The pull saves the composing text first, as any save would.)
      theyType(alpha, 'alpha textにほ', 'Remote alpha textにほ');
      await pull(t);

      var c = field(t).widget.controller;
      expect(c.text, 'alpha textにほ', reason: 'the composition is not disturbed');
      expect(c.value.composing, const TextRange(start: 10, end: 12));

      // The composition commits.
      await platformSays(
          t,
          const TextEditingValue(
              text: 'alpha text日本',
              selection: TextSelection.collapsed(offset: 12)));
      await t.pump();
      c = field(t).widget.controller;
      expect(c.text, 'Remote alpha text日本');
      expect(c.selection, const TextSelection.collapsed(offset: 19));
      expect(app.blockById(alpha.id)!.content['text'], 'Remote alpha text日本');

      // The save records only the person's characters: the replay keeps
      // their word once.
      await t.runAsync(() => app.flushSave());
      await t.runAsync(() => app.syncPull(nb));
      expect(repo.readPage(nb, page).blocks
              .firstWhere((b) => b.id == alpha.id)
              .content['text'],
          'Remote alpha text日本');
      app.cancelPendingSave();
    });
  });

  testWidgets('a box removed over there while it is being typed in is kept',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await onDesktop(() async {
      await pumpShell(t);
      final f = await typeInto(t, alpha, 5);
      theirSeq++;
      store.append('other', [
        Op(
            device: 'other',
            seq: theirSeq,
            lamport: 100000 + theirSeq,
            timestamp: 1,
            kind: OpKind.blockRemove,
            data: {'pageId': page, 'blockId': alpha.id})
      ]);
      await pull(t);
      expect(app.blockById(alpha.id), isNotNull);
      expect(identical(field(t), f), isTrue);
      expect(find.text('Kept a box deleted on another device'), findsOneWidget,
          reason: 'the status bar says so (owner, 4 December)');
      await t.runAsync(() => app.flushSave());
      expect(repo.readPage(nb, page).blocks.map((b) => b.id),
          contains(alpha.id),
          reason: 'the next save puts it back');
      app.select(beta.id);
      await t.pump();
      expect(find.text('Kept a box deleted on another device'), findsNothing,
          reason: 'leaving the box ends the note');
      app.cancelPendingSave();
    });
  });

  test('#66: a page whose save failed is not left behind', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await app.addPage(focusTitle: false);
    final second = app.pageId!;
    expect(second, isNot(page));
    await app.selectPage(page);
    final db = sqlite3.open(repo.notebooks.firstWhere((n) => n.id == nb).file);
    addTearDown(db.dispose);
    db.execute("CREATE TRIGGER fail_save BEFORE INSERT ON page_mirror "
        "BEGIN SELECT RAISE(ABORT, 'disk write rejected'); END");
    app.blockById(alpha.id)!.content['text'] = 'unsaved words';
    app.markDirty();

    await app.selectPage(second);
    expect(app.pageId, page, reason: 'the switch is refused');
    expect(app.blockById(alpha.id)!.content['text'], 'unsaved words');
    expect(app.saveError, isNotNull);

    db.execute('DROP TRIGGER fail_save');
    await app.selectPage(second);
    expect(app.pageId, second);
    expect(repo.readPage(nb, page).blocks
            .firstWhere((b) => b.id == alpha.id)
            .content['text'],
        'unsaved words');
  });
}
