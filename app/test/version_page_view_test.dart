// A page as it was, in Earlier versions (restore plan, step D): each box that
// differs has its own Restore, and a right-click on a box offers Copy, and
// Restore box when it differs. Everything is in a temporary workspace.

import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/canvas/ink_painter.dart';
import 'package:openote/ink/ink_codec.dart';
import 'package:openote/ink/ink_storage.dart';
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

  testWidgets('handwriting from the history is drawn, on top of the boxes',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final tmp = Directory.systemTemp.createTempSync('onote_version_ink_');
    final repo = (await t.runAsync(() => Repository.openAt(tmp)))!;
    final nb = (await t.runAsync(() => repo.createNotebook('T')))!;
    final app = AppState(repo)..notebookId = nb.id;
    addTearDown(() {
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    Block stroke(double x) => Block(type: BlockType.ink, x: x, y: 110, content: {
          'strokes': [
            Stroke(
                    tool: 'pen',
                    colorHex: '#211F1B',
                    size: 2,
                    x: [x, x + 40],
                    y: [110, 130],
                    p: const [1, 1],
                    t: const [0, 1])
                .toJson()
          ]
        });
    // As the history holds it: the strokes in a blob.
    final stored = InkStorage.persistAll([stroke(70), stroke(150)],
        (bytes) => app.importBlob(nb.id, bytes, inkMimeType));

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
            view: VersionView(
              cut: const VersionCut(1, 'dev-a', 1),
              nowCut: const VersionCut(2, 'dev-a', 2),
              kind: NodeKind.page,
              thenNodes: const {},
              thenPages: {
                'p': {
                  'blocks': [
                    _box('b1', 'written over', 100),
                    for (final b in stored) b.toJson()
                  ],
                  'props': <String, dynamic>{},
                },
              },
            ),
            pageId: 'p',
            showChanges: true,
            restored: const {},
            enabled: true,
            onRestore: (_) {},
            onUndo: (_) {},
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    bool isInk(Widget w) =>
        w is Positioned &&
        w.child is CustomPaint &&
        (w.child as CustomPaint).painter is InkPainter;
    final surface = t
        .widgetList<Stack>(find.byType(Stack))
        .firstWhere((s) => s.children.any(isInk));
    expect(isInk(surface.children.last), isTrue,
        reason: 'a picture under it would hide it otherwise');
    final painter = ((surface.children.last as Positioned).child as CustomPaint)
        .painter as InkPainter;
    expect(painter.strokes, hasLength(2));
  });

  testWidgets(
      'a right-click on a box offers Copy, and Restore box when it differs',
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
          'blocks': [
            _box('b1', 'changed since', 100),
            _box('b2', 'the same', 300)
          ],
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

  // The owner, 1 Dec 2026: on a wide page "the content becomes super small
  // and it is hard to see what is what". It opens fitted to the width, and
  // the corner's buttons, Ctrl+scroll and Ctrl+0 zoom it and put it back.
  testWidgets('a wide page can be zoomed in, and put back to fit', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final tmp = Directory.systemTemp.createTempSync('onote_version_zoom_');
    final repo = (await t.runAsync(() => Repository.openAt(tmp)))!;
    final app = AppState(repo);
    addTearDown(() {
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final wide = _box('far', 'far right', 100)..['x'] = 2600.0;
    final view = VersionView(
      cut: const VersionCut(1, 'dev-a', 1),
      nowCut: const VersionCut(2, 'dev-a', 2),
      kind: NodeKind.page,
      thenNodes: const {},
      thenPages: {
        'p': {
          'blocks': [_box('b1', 'left', 100), wide],
          'props': <String, dynamic>{},
        },
      },
      boxes: const [],
    );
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
            onRestore: (_) {},
            onUndo: (_) {},
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();

    int percent() {
      final text = find.textContaining('%').evaluate().single.widget as Text;
      return int.parse(text.data!.replaceAll(RegExp(r'[^0-9]'), ''));
    }

    final fitted = percent();
    expect(fitted, lessThan(40), reason: 'a 2900-wide page in 900');

    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    expect(percent(), greaterThan(fitted));

    // Ctrl+scroll up zooms in further.
    final before = percent();
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await t.sendEventToBinding(mouse.hover(const Offset(400, 300)));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, -40)));
    await t.pumpAndSettle();
    expect(percent(), greaterThan(before));

    // Ctrl+0 fits it again.
    await t.sendKeyEvent(LogicalKeyboardKey.digit0);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    expect(percent(), fitted);

    // Tapping the percentage does the same from any zoom.
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('%'));
    await t.pumpAndSettle();
    expect(percent(), fitted);
  });
}
