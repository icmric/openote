@Timeout(Duration(minutes: 5))
library;

// A walk through the server window as an owner does it, against a REAL local
// server: set up, land on Overview, make a join code, see the person who joins,
// open Roles, open Server (and Manage in a browser), then Recover a server.
// It saves a picture at each step in test/goldens/walk_*.png (git-ignored), so
// a dead end between two steps shows up as a missing word here or a picture
// that looks wrong. Skipped unless a fresh local server is given:
//
//   server/tools/live-server-tests.sh runs it ("server walk"), or by hand:
//   start a fresh Node server with OPENOTE_CLASS_FEATURES=1, then
//   ONOTE_TEST_SERVER=http://127.0.0.1:8789 ONOTE_TEST_SETUP=<code> \
//     flutter test test/server_walk_test.dart --update-goldens
//
// Temp workspaces only, a test key store, a local server with throwaway data.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/server_account.dart' show JoinState;
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/server_add_menu.dart' show showRecoverChoiceDialog;
import 'package:openote/ui/servers_dialog.dart';
import 'package:openote/ui/server_window.dart';
import 'package:openote/ui/server_window_pages.dart' show PageRow;

import 'support/fonts.dart';
import 'support/sqlite.dart';

final _server = Platform.environment['ONOTE_TEST_SERVER'];
final _setup = Platform.environment['ONOTE_TEST_SETUP'];

Future<Map<String, dynamic>> _post(String path, Object body) async {
  final c = HttpClient();
  try {
    final r = await c.postUrl(Uri.parse('$_server$path'));
    r.headers
      ..contentType = ContentType.json
      ..set('Accept', 'application/json');
    r.write(jsonEncode(body));
    final res = await r.close();
    final text = await utf8.decodeStream(res);
    expect(res.statusCode, inInclusiveRange(200, 299), reason: text);
    return jsonDecode(text) as Map<String, dynamic>;
  } finally {
    c.close();
  }
}

void main() {
  final skip = _server == null || _setup == null
      ? 'needs ONOTE_TEST_SERVER and ONOTE_TEST_SETUP (a fresh local server)'
      : null;
  setUpAll(() {
    initSqliteForTests();
    SecretStore.debugBackend = {};
  });
  tearDownAll(() => SecretStore.debugBackend = null);

  testWidgets('an owner sets up, invites, gives a role, and finds each page',
      (tester) async {
    await loadTestFonts();
    HttpOverrides.global = null; // the real network, not the test binding's
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final root = Directory.systemTemp.createTempSync('onote_walk_');
    addTearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });

    late AppState app;
    late dynamic account;
    await tester.runAsync(() async {
      final setup = await _post('/setup', {
        'code': _setup,
        'kind': 'school',
        'name': 'Riverside',
        'timeZone': 'Australia/Sydney',
        'updatesTime': '00:00',
        'adminName': 'Alex',
        'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
        'saved': true,
      });
      final dir = Directory('${root.path}/A')..createSync();
      final repo = await Repository.openAt(dir);
      app = AppState(repo)..spellCheckEnabled = false;
      account = await app.joinServer(
          address: _server!, code: setup['code'] as String, name: 'Alex');
      // The app signs in as soon as it has joined; that is when the role is known.
      await account.manage('GET', '/api/v1/org/people');
    });
    addTearDown(() {
      app.cancelPendingSave();
      app.dispose();
    });

    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: ServerWindow(app: app, account: account)),
      ),
    ));

    Future<void> settle() async {
      // The real server answers in real time: wait until nothing is loading.
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(
            // sleep-ok: the real server answers in real time
            () => Future<void>.delayed(const Duration(milliseconds: 150)));
        await tester.pump(const Duration(milliseconds: 150));
        if (i > 2 && find.byType(CircularProgressIndicator).evaluate().isEmpty) {
          break;
        }
      }
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> shot(String name) async {
      await settle();
      await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_$name.png'));
    }

    Future<void> go(String label) async {
      final f = find.text(label);
      expect(f, findsWidgets, reason: 'the page "$label" is not in the window');
      await tester.tap(f.first);
    }

    // 1. An admin lands on Overview.
    await settle();
    expect(find.text('Overview'), findsWidgets);
    await shot('1_overview');

    // 2. People: the way to invite someone is on the page, and it works.
    await go('People');
    await shot('2_people');
    expect(find.text('Invite people'), findsOneWidget,
        reason: 'People has no Invite people heading');
    expect(find.text('Make code'), findsOneWidget,
        reason: 'no way to make a join code on People');
    await tester.tap(find.text('Make code'));
    for (var i = 0; i < 30 && find.text('New code').evaluate().isEmpty; i++) {
      await settle();
    }
    expect(find.text('New code'), findsOneWidget,
        reason: 'the code was not made');
    await shot('2_people_code');

    // The sign-in part of People: one row for each, and the boxes stay inside.
    await tester.dragUntilVisible(find.text('Organisations that join by signing in'),
        find.byType(Scrollable).last, const Offset(0, -200));
    await settle();
    await shot('2b_people_sign_in');
    await tester.tap(find.descendant(
        of: find.widgetWithText(PageRow, 'Organisations that join by signing in'),
        matching: find.text('Open')));
    await settle();
    await shot('2c_sign_in_organisations');
    await tester.tap(find.text('Add by ID'));
    await settle();
    await shot('2d_sign_in_add_by_id');
    await tester.tap(find.widgetWithText(TextButton, 'Done').last);
    await settle();
    await tester.tap(find.descendant(
        of: find.widgetWithText(PageRow, 'Your own Google or Microsoft app'),
        matching: find.text('Open')));
    await settle();
    await shot('2e_sign_in_own_app');
    await tester.tap(find.widgetWithText(TextButton, 'Cancel').last);
    await settle();

    // 3. Someone joins with it and is waiting; the admin sees who.
    await tester.runAsync(() async {
      final dir = Directory('${root.path}/B')..createSync();
      final repo = await Repository.openAt(dir);
      final b = AppState(repo)..spellCheckEnabled = false;
      addTearDown(() {
        b.cancelPendingSave();
        b.dispose();
      });
      final codes = await account.manage('GET', '/api/v1/org/codes');
      final code = ((codes['items'] as List).firstWhere((c) =>
          c is Map && c['scope'] == 'staff' && c['state'] == 'active') as Map)['short'] as String;
      final sam = await b.joinServer(address: _server!, code: code, name: 'Sam');
      expect(sam.state.name, 'pending');
    });
    await go('Overview');
    await settle();
    await go('People');
    await shot('3_people_after_join');

    // 3b. Let Sam in; he is then a person, and his roles are one press away.
    await tester.tap(find.text('Let in'));
    for (var i = 0; i < 30 && find.text('Sam').evaluate().length != 1 ||
        find.text('Let in').evaluate().isNotEmpty; i++) {
      await settle();
    }
    expect(find.text('Let in'), findsNothing, reason: 'Sam is still waiting');
    expect(find.text('Sam'), findsOneWidget);
    await shot('3b_sam_let_in');

    // 4. Roles are one tab away on People.
    if (find.text('Roles').evaluate().isNotEmpty) {
      await go('Roles');
      await settle();
      expect(find.text('New role'), findsOneWidget);
      await shot('4_roles');
    }

    // 5. Server: updates, backups, and Manage in a browser.
    await go('Server');
    await settle();
    await shot('5_server');
    expect(find.text('Updates'), findsWidgets);

    // 6. Manage in a browser is on the same page, a scroll down.
    final web = find.text('Manage in a browser');
    await tester.dragUntilVisible(
        web, find.byType(Scrollable).last, const Offset(0, -300));
    expect(web, findsOneWidget);
    await shot('6_manage_in_a_browser');

    // 7. Recover a server is one step from the Servers list's Add menu.
    showRecoverChoiceDialog(tester.element(find.byType(ServerWindow)), app);
    await settle();
    expect(find.text('Recover a server'), findsWidgets);
    expect(find.text('A recovery code'), findsOneWidget);
    await shot('7_recover_choice');
    await tester.tap(find.text('Next').first);
    await settle();
    await shot('8_recover_with_code');

    // Leave cleanly: no timer of the window may outlive it.
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
        // sleep-ok: the real server answers in real time
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    // The HTTP client keeps idle connections open for 15 seconds.
    await tester.pump(const Duration(seconds: 16));
  }, skip: skip != null);

  testWidgets('a personal owner meets nothing about organisations, roles or admins',
      (tester) async {
    await loadTestFonts();
    HttpOverrides.global = null;
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final root = Directory.systemTemp.createTempSync('onote_walk_p_');
    addTearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });
    late AppState app;
    late dynamic account;
    await tester.runAsync(() async {
      final setup = await _post('/setup', {
        'code': _setup,
        'kind': 'personal',
        'name': 'Eric notebooks',
        'timeZone': 'Australia/Sydney',
        'updatesTime': '00:00',
        'adminName': 'Eric',
        'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
        'saved': true,
      });
      final repo = await Repository.openAt(Directory('${root.path}/A')..createSync());
      app = AppState(repo)..spellCheckEnabled = false;
      account = await app.joinServer(
          address: _server!, code: setup['code'] as String, name: 'Eric');
      await account.manage('GET', '/api/v1/org/people');
    });
    addTearDown(() {
      app.cancelPendingSave();
      app.dispose();
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: ServerWindow(app: app, account: account)),
      ),
    ));
    for (var i = 0; i < 20; i++) {
      // sleep-ok: the real server answers in real time
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 150));
    }
    // The owner's pages are there, in plain words.
    for (final word in ['Overview', 'People', 'Server']) {
      expect(find.text(word), findsWidgets, reason: word);
    }
    // And none of an organisation's words.
    for (final word in ['For admins', 'Roles', 'Organisation', 'Team lead', 'Join code for staff', 'Invite people']) {
      expect(find.text(word), findsNothing, reason: word);
    }
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_p1_personal_overview.png'));
    await tester.tap(find.text('People').first);
    for (var i = 0; i < 20; i++) {
      // sleep-ok: the real server answers in real time
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.text('Roles'), findsNothing);
    expect(find.text('Invite people'), findsNothing);
    expect(find.text('How people sign in'), findsNothing);
    expect(find.textContaining('rganisation'), findsNothing);
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_p2_personal_people.png'));
    await tester.pumpWidget(const SizedBox());
    // sleep-ok: the real server answers in real time
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(seconds: 16));
  }, skip: skip != null);

  testWidgets('a member who was let in sees their own pages and nothing of the admin\'s',
      (tester) async {
    await loadTestFonts();
    HttpOverrides.global = null;
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final root = Directory.systemTemp.createTempSync('onote_walk_m_');
    addTearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });
    late AppState app;
    late dynamic account;
    await tester.runAsync(() async {
      final setup = await _post('/setup', {
        'code': _setup,
        'kind': 'school',
        'name': 'Riverside',
        'timeZone': 'Australia/Sydney',
        'updatesTime': '00:00',
        'adminName': 'Alex',
        'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
        'saved': true,
      });
      final a = AppState(await Repository.openAt(Directory('${root.path}/A')..createSync()))
        ..spellCheckEnabled = false;
      addTearDown(() {
        a.cancelPendingSave();
        a.dispose();
      });
      final admin = await a.joinServer(
          address: _server!, code: setup['code'] as String, name: 'Alex');
      final codes = await admin.manage('POST', '/api/v1/org/codes', body: {'scope': 'staff'});
      app = AppState(await Repository.openAt(Directory('${root.path}/B')..createSync()))
        ..spellCheckEnabled = false;
      account = await app.joinServer(
          address: _server!, code: codes['short'] as String, name: 'Sam');
      expect(account.state, JoinState.pending, reason: 'a new person waits to be let in');
      final asked = await admin.manage('GET', '/api/v1/org/requests');
      final req = (asked['items'] as List).single as Map;
      await admin.manage('POST', '/api/v1/org/requests/${req['id']}/approve', body: {});
      expect(await account.waitForAnswer(), JoinState.approved);
      await account.manage('GET', '/api/v1/spaces'); // signs in
    });
    addTearDown(() {
      app.cancelPendingSave();
      app.dispose();
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: ServerWindow(app: app, account: account)),
      ),
    ));
    for (var i = 0; i < 20; i++) {
      // sleep-ok: the real server answers in real time
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 150));
    }
    for (final word in ['Notebooks', 'Account']) {
      expect(find.text(word), findsWidgets, reason: word);
    }
    for (final word in ['For admins', 'Overview', 'People', 'Server', 'Roles']) {
      expect(find.text(word), findsNothing, reason: 'a member was shown "$word"');
    }
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_m1_member_notebooks.png'));
    await tester.tap(find.text('Account').first);
    for (var i = 0; i < 10; i++) {
      // sleep-ok: the real server answers in real time
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 150));
    }
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_m2_member_account.png'));
    await tester.pumpWidget(const SizedBox());
    // sleep-ok: the real server answers in real time
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(seconds: 16));
  }, skip: skip != null);

  testWidgets('a refused person, one who is paused while the window is open, and one who leaves',
      (tester) async {
    await loadTestFonts();
    HttpOverrides.global = null;
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final root = Directory.systemTemp.createTempSync('onote_walk_r_');
    addTearDown(() {
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });
    late AppState refused, paused;
    late dynamic refusedAccount, pausedAccount;
    await tester.runAsync(() async {
      final setup = await _post('/setup', {
        'code': _setup,
        'kind': 'school',
        'name': 'Riverside',
        'timeZone': 'Australia/Sydney',
        'updatesTime': '00:00',
        'adminName': 'Alex',
        'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
        'saved': true,
      });
      final a = AppState(await Repository.openAt(Directory('${root.path}/A')..createSync()))
        ..spellCheckEnabled = false;
      addTearDown(() {
        a.cancelPendingSave();
        a.dispose();
      });
      final admin = await a.joinServer(
          address: _server!, code: setup['code'] as String, name: 'Alex');
      final codes = await admin.manage('POST', '/api/v1/org/codes', body: {'scope': 'staff'});
      refused = AppState(await Repository.openAt(Directory('${root.path}/R')..createSync()))
        ..spellCheckEnabled = false;
      refusedAccount = await refused.joinServer(
          address: _server!, code: codes['short'] as String, name: 'Robin');
      paused = AppState(await Repository.openAt(Directory('${root.path}/P')..createSync()))
        ..spellCheckEnabled = false;
      pausedAccount = await paused.joinServer(
          address: _server!, code: codes['short'] as String, name: 'Pat');
      final asked = await admin.manage('GET', '/api/v1/org/requests');
      final items = (asked['items'] as List).cast<Map>();
      final robin = items.firstWhere((r) => '${r['name']}' == 'Robin');
      final pat = items.firstWhere((r) => '${r['name']}' == 'Pat');
      await admin.manage('POST', '/api/v1/org/requests/${robin['id']}/decline', body: {});
      await admin.manage('POST', '/api/v1/org/requests/${pat['id']}/approve', body: {});
      expect(await refusedAccount.waitForAnswer(), JoinState.declined);
      expect(await pausedAccount.waitForAnswer(), JoinState.approved);
      await pausedAccount.manage('GET', '/api/v1/spaces'); // signs in
      final people = await admin.manage('GET', '/api/v1/org/people');
      final patRow = (people['items'] as List).cast<Map>().firstWhere((p) => '${p['name']}' == 'Pat');
      await admin.manage('POST', '/api/v1/org/people/${patRow['id']}/suspend', body: {});
    });
    var disposed = false;
    addTearDown(() {
      if (disposed) return;
      for (final x in [refused, paused]) {
        x.cancelPendingSave();
        x.dispose();
      }
    });
    final key = GlobalKey();
    Widget host(AppState app, Widget child) => RepaintBoundary(
          key: key,
          child: MaterialApp(
            localizationsDelegates: kOnoteLocalizations,
            supportedLocales: kOnoteLocales,
            theme: onoteTheme(Brightness.light),
            debugShowCheckedModeBanner: false,
            home: Scaffold(body: child),
          ),
        );
    Future<void> settle([int n = 12]) async {
      for (var i = 0; i < n; i++) {
        // sleep-ok: the real server answers in real time
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    // 1. The refused person opens their list of servers.
    await tester.pumpWidget(host(refused, ServersDialog(app: refused)));
    await settle();
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_r1_refused_servers.png'));

    // 2. The paused person has the window open when they are paused.
    await tester.pumpWidget(host(paused, ServerWindow(app: paused, account: pausedAccount)));
    await settle(20);
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_r2_paused_window.png'));

    // 3. Leaving: forget the server from the list and confirm.
    await tester.pumpWidget(host(paused, ServersDialog(app: paused)));
    await settle();
    await tester.tap(find.text('Forget'));
    await settle(4);
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_r3_forget_asks.png'));
    await tester.tap(find.widgetWithText(FilledButton, 'Forget'));
    await settle(6);
    expect(paused.serverAccounts(), isEmpty);
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/walk_r4_forgotten.png'));
    await tester.pumpWidget(const SizedBox());
    for (final x in [refused, paused]) {
      x.cancelPendingSave();
      x.dispose();
    }
    disposed = true;
    // sleep-ok: the real server answers in real time
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(seconds: 16));
  }, skip: skip != null);
}
