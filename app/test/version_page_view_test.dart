// A page as it was, in Earlier versions (restore plan, step D): each box that
// differs has its own Restore, and a right-click on a box offers Copy, and
// Restore box when it differs. Everything is in a temporary workspace.

import 'dart:io';

import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/earlier_versions.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/version_page_view.dart';

import 'support/sqlite.dart';

Map<String, dynamic> _box(String id, String text, double y) => {
      'id': id,
      'type': 'text',
      'x': 60.0,
      'y': y,
      'w': 300.0,
      'h': 60.0,
      'content': {'text': text},
    };

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  testWidgets('a right-click on a box offers Copy, and Restore box when it differs',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final tmp = Directory.systemTemp.createTempSync('onote_version_view_');
    final repo = (await t.runAsync(() => Repository.openAt(tmp)))!;
    final app = AppState(repo);
    addTearDown(() {
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    final view = VersionView(
      cut: const VersionCut(1, 'dev-a', 1),
      nowCut: const VersionCut(2, 'dev-a', 2),
      kind: NodeKind.page,
      thenNodes: const {},
      thenPages: {
        'p': {
          'blocks': [_box('b1', 'changed since', 100), _box('b2', 'the same', 300)],
          'props': <String, dynamic>{},
        },
      },
      boxes: const [BoxDiff('b1', VersionChange.changed)],
    );
    final restored = <String>[];
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: Scaffold(
        body: SizedBox(
          width: 900,
          height: 700,
          child: VersionPageView(
            app: app,
            view: view,
            pageId: 'p',
            showChanges: true,
            restored: const {},
            enabled: true,
            onRestore: restored.add,
            onUndo: (_) {},
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    // The box that differs has its label and its own Restore.
    expect(find.text('Changed since'), findsOneWidget);
    await t.tap(find.text('Restore'));
    expect(restored, ['b1']);

    // Right-click it: Copy, and Restore box.
    await t.tap(find.text('changed since'), buttons: kSecondaryButton);
    await t.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Restore box'), findsOneWidget);
    await t.tap(find.text('Restore box'));
    await t.pumpAndSettle();
    expect(restored, ['b1', 'b1']);

    // A box that is the same as now: Copy only.
    await t.tap(find.text('the same'), buttons: kSecondaryButton);
    await t.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Restore box'), findsNothing);
    await t.tap(find.text('Copy'));
    await t.pumpAndSettle();
  });
}
