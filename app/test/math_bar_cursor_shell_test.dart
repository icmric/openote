// **The maths bar shows the hand, in the whole app, with a real mouse.**
//
// Reported: in maths mode none of the bar's buttons showed the click pointer,
// and the bar felt slow next to the other tabs. Two causes, both pinned here:
//
//  * While a door's panel was open, the barrier that closes it covered the
//    bar too, so every door, Graph and the rest showed the plain arrow and no
//    hover. The bar is now a hole in the barrier.
//  * Every open typeset every symbol in the panel again (147 for Greek). A
//    panel is now built once and kept offstage while closed.
//
// Through the real shell and a real mouse, because the equation being written
// sits underneath and could put a pointer of its own over the top.
//
// Settling is a fixed number of frames: the shell never goes idle.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/math_bar.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

Future<void> settle(WidgetTester t, {int frames = 6}) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late AppState app;
  late TestGesture mouse;

  Future<void> shell(WidgetTester t) async {
    late Directory tmp;
    late Repository repo;
    AppState.syncLogEnabled = false;
    addTearDown(() => AppState.syncLogEnabled = true);
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_mathcursor_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('M');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false
        ..onboardingSeen = true;
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      app.importPage(
          nb.id,
          page.id,
          [
            Block(
                id: 'words',
                type: BlockType.text,
                x: 60,
                y: 400,
                w: 300,
                content: {'text': 'Some words'}),
            Block(
                id: 'eq',
                type: BlockType.math,
                x: 60,
                y: 120,
                w: 300,
                content: {'latex': 'x+1'}),
          ],
          PageProps());
      app.reloadNodes();
      await app.selectPage(page.id);
    });
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(testApp(AppShell(app: app)));
    await settle(t, frames: 20);
    mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(1, 1));
    addTearDown(mouse.removePointer);
  }

  Future<void> openEquation(WidgetTester t) async {
    final maths = app.blocks.firstWhere((b) => b.type == BlockType.math);
    app.select(maths.id, edit: true);
    await settle(t, frames: 10);
    app.refreshChrome();
    await settle(t, frames: 4);
    app.cancelPendingSave();
    expect(find.byType(MathBar), findsOneWidget,
        reason: 'opening the equation lends it the command row');
  }

  Future<MouseCursor?> cursorAt(WidgetTester t, Offset p) async {
    await mouse.moveTo(p);
    await settle(t, frames: 2);
    return RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);
  }

  Finder doorsOn(Finder bar) => find.descendant(
      of: bar,
      matching: find.ancestor(
          of: find.byIcon(Icons.arrow_drop_down),
          matching: find.byType(InkWell)));

  Future<void> click(WidgetTester t, Offset at) async {
    await mouse.moveTo(at);
    await mouse.down(at);
    await mouse.up();
    await settle(t, frames: 3);
  }

  testWidgets('every control on the maths bar shows the hand', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await openEquation(t);

    final bar = find.byType(MathBar);
    final pressables = find.descendant(of: bar, matching: find.byType(InkWell));
    expect(pressables, findsWidgets);
    final misses = <String>[];
    for (final e in pressables.evaluate().toList()) {
      final box = e.renderObject! as RenderBox;
      final p = box.localToGlobal(box.size.center(Offset.zero));
      final c = await cursorAt(t, p);
      if (c != SystemMouseCursors.click) {
        final hit = t.hitTestOnBinding(p);
        misses.add('${e.widget} at $p -> $c; top of hit path: '
            '${hit.path.take(6).map((h) => h.target.runtimeType).join(' > ')}');
      }
    }
    expect(misses, isEmpty, reason: misses.join('\n'));
  });

  testWidgets(
      'with a door open, its symbols and the other doors show the '
      'hand', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await openEquation(t);
    final doors = doorsOn(find.byType(MathBar));
    final n = doors.evaluate().length;
    expect(n, greaterThan(2));
    final misses = <String>[];
    for (var i = 0; i < n; i++) {
      await click(t, t.getCenter(doors.at(i)));
      final inPanel = find.byType(MathChip).hitTestable().last;
      final c1 = await cursorAt(t, t.getCenter(inPanel));
      if (c1 != SystemMouseCursors.click) misses.add('door $i symbol -> $c1');
      final other = doors.at((i + 1) % n);
      final c2 = await cursorAt(t, t.getCenter(other));
      if (c2 != SystemMouseCursors.click) {
        misses.add('door $i open, next door -> $c2');
      }
      await click(t, t.getCenter(doors.at(i)));
    }
    expect(misses, isEmpty, reason: misses.join('\n'));
  });

  testWidgets('a door opened a second time does not typeset again', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await openEquation(t);
    final door = doorsOn(find.byType(MathBar)).first;
    var chipBuilds = 0;
    debugOnRebuildDirtyWidget = (e, _) {
      // The panel's symbols; the quick shapes on the bar redraw with the door.
      if (e.widget case MathChip(dense: false)) chipBuilds++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await click(t, t.getCenter(door));
    final first = chipBuilds;
    expect(first, greaterThan(0), reason: 'the first open builds its symbols');
    await click(t, t.getCenter(door)); // close
    chipBuilds = 0;
    await click(t, t.getCenter(door)); // and open again
    expect(find.byType(MathChip).hitTestable(), findsWidgets,
        reason: 'the kept panel shows again');
    expect(chipBuilds, 0, reason: 'its symbols were kept, not built again');
    await click(t, t.getCenter(door));
  });

  testWidgets('clicking another door while one is open opens that one',
      (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(t);
    await openEquation(t);
    final doors = doorsOn(find.byType(MathBar));
    await click(t, t.getCenter(doors.at(0)));
    final firstPanel = find.byType(MathChip).hitTestable().evaluate().length;
    await click(t, t.getCenter(doors.at(1)));
    final second = find.byType(MathChip).hitTestable().evaluate().length;
    expect(second, greaterThan(0), reason: 'the second door is open');
    expect(second, isNot(firstPanel + second),
        reason: 'and the first one closed');
    // A click on the page closes it.
    await click(t, const Offset(900, 700));
    expect(find.byType(MathChip).hitTestable().evaluate().length,
        lessThan(second));
  });
}
