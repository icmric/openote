// "Is this notebook backed up?" answered per row (v0.9).
//
// The reported gap: the status bar's chip answers this for the notebook you
// have OPEN and nowhere else, so someone with four notebooks had to open each
// in turn to find out which were safe.
//
// These pin the three states and, more importantly, that the answer is never
// carried by colour alone — every state has a sentence.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/cloud_folders.dart';
import 'package:openote/sync/mirrors.dart';
import 'package:openote/ui/notebook_details.dart' show cloudCaveat;
import 'package:openote/ui/sync_dot.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  Future<(AppState, Directory)> fixture(String name) async {
    final ws = Directory.systemTemp.createTempSync('onote_ws_$name');
    final cloud = Directory.systemTemp.createTempSync('MyDrive_$name');
    final repo = await Repository.openAt(ws);
    // NOT `await repo.flushWorkspace()`. A `testWidgets` teardown still runs
    // under the fake clock, and that flush waits on real file I/O which can
    // never complete there — the teardown hangs instead of failing.
    // `dispose()` cancels the pending debounce, which is all this needs.
    addTearDown(() {
      repo.dispose();
      for (final d in [ws, cloud]) {
        try {
          d.deleteSync(recursive: true);
        } catch (_) {}
      }
    });
    final nb = await repo.createNotebook('Discrete Maths');
    final app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    return (app, cloud);
  }

  test('a notebook only on this machine is local, and says so', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, _) = await fixture('local');
    final nb = app.notebookId!;
    expect(syncStateOf(app, nb), SyncState.local);
    expect(syncStateTooltip(app, nb), contains('This device only'));
  });

  test('a notebook in a sync folder is synced, and names the folder', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, cloud) = await fixture('synced');
    final nb = app.notebookId!;
    await app.moveNotebookToFolder(nb, cloud.path);

    expect(syncStateOf(app, nb), SyncState.synced);
    // The FOLDER's own name, not the kind — "Folder" would tell the user
    // nothing about where their notes went.
    expect(syncStateTooltip(app, nb), contains('MyDrive'));
  });

  test('mirrors alone are not sync, and the wording keeps them apart',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, cloud) = await fixture('mirrored');
    final nb = app.notebookId!;
    app.addMirror(nb, MirrorTarget(path: cloud.path, keepVersions: 3));
    // `addMirror` fires a run and doesn't wait for it. Join it, or it lands
    // after this test's temp directories are gone and throws a PathNotFound
    // that gets charged to whichever test happens to be running then.
    await app.awaitMirrorRun(nb);

    expect(syncStateOf(app, nb), SyncState.mirrored,
        reason: 'a scheduled copy is not the same promise as live sync');
    final t = syncStateTooltip(app, nb);
    expect(t, contains('Backed up'));
    expect(t, contains('not synced'));
  });

  test('the bar names the place, and the tooltip counts the devices', () {
    final l = onoteStrings(const Locale('en'));
    const two = SyncStatus(
        folder: CloudFolder(
            name: 'Google Drive',
            path: 'G:/My Drive',
            kind: CloudKind.googleDrive),
        devices: 2,
        mirrors: 0);
    expect(two.label(l), 'Google Drive');
    expect(syncChipTooltip(two, l),
        'Synced with Google Drive\n2 devices edited it in the last month');
  });

  test('offline advice names the menu of this system, and guesses none', () {
    final l = onoteStrings(const Locale('en'));
    String? on(TargetPlatform system, CloudKind kind) {
      debugDefaultTargetPlatformOverride = system;
      try {
        return cloudCaveat(l, kind);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }

    const win = TargetPlatform.windows;
    const mac = TargetPlatform.macOS;
    const linux = TargetPlatform.linux;
    expect(on(win, CloudKind.googleDrive), contains('“Offline access” ▸'));
    expect(on(mac, CloudKind.googleDrive), isNot(contains('Offline access')));
    expect(on(win, CloudKind.iCloud), contains('Always keep on this device'));
    expect(on(mac, CloudKind.iCloud), contains('Keep Downloaded'));
    expect(on(mac, CloudKind.dropbox), contains('Make available offline'));
    for (final kind in [CloudKind.googleDrive, CloudKind.dropbox]) {
      expect(on(linux, kind), startsWith('In ${kind.label},'));
    }
    expect(on(win, CloudKind.syncthing), isNull);
    expect(on(win, CloudKind.nextcloud), isNull);
  });

  testWidgets('every state renders a dot with a sentence behind it',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    late AppState app;
    await tester.runAsync(() async {
      final (a, _) = await fixture('widget');
      app = a;
    });
    final nb = app.notebookId!;

    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Scaffold(
        body: Row(children: [
          SyncDot(app: app, notebookId: nb),
        ]),
      ),
    ));
    await tester.pumpAndSettle();

    // The dot carries a Tooltip — colour is never the only
    // carrier of the meaning (style guide §3.5).
    expect(find.byType(SyncDot), findsOneWidget);
    expect(find.byType(Tooltip), findsOneWidget);
    expect(find.byTooltip(syncStateTooltip(app, nb)), findsOneWidget);

    // Reading the sync status opens the notebook's op-log recorder, which
    // stamps a setting, which arms the registry's 400 ms debounced write.
    // Let it fire rather than leaving a pending timer behind — the same
    // debounce that once produced an intermittent CI failure in an unrelated
    // test when it landed after a temp directory was gone.
    await tester.pump(const Duration(milliseconds: 500));
  });

}
