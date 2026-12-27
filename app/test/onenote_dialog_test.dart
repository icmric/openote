// The door into OneNote: two ways in, and neither hidden behind the other.
//
// The owner's requirement, which is what most of these pin: "i know many users
// wouldnt be comfortable with signing into their microsoft account either to
// transfer it, so i want to make it clear there is another option."
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/secret_store.dart';
import 'package:openote/model/models.dart';
import 'package:openote/onenote/graph_auth.dart';
import 'package:openote/onenote/graph_client.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/onenote_cloud_dialog.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  setUp(() {
    SecretStore.debugBackend = {};
  });

  Future<AppState> newApp(WidgetTester tester) async {
    late AppState app;
    late Repository repo;
    final tmp = Directory.systemTemp.createTempSync('onote_onenote_dlg_');
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Welcome');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.where((n) => n.kind == NodeKind.page).first.id);
    });
    return app;
  }

  tearDown(() {
    SecretStore.debugBackend = null;
    GraphAuth.debugOpenBrowser = null;
    GraphAuth.debugTokenEndpoint = null;
    GraphClient.debugFetch = null;
  });

  /// Press the sign-in card and let the list arrive.
  Future<void> goToList(WidgetTester tester) async {
    // Always through the route screen, never around it. A remembered sign-in
    // makes this button need no browser; it does NOT make the screen with the
    // file route and the change-account button worth skipping.
    await tester.tap(find.textContaining('Continue with Microsoft'));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    final app = await newApp(tester);
    await tester.pumpWidget(testApp(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => showOneNoteCloudDialog(context, app),
            child: const Text('open'),
          ),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('both ways in are offered on the first screen', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester);

    // Neither is behind a fold, a menu, or the word "advanced". Somebody who
    // will not sign in must be able to see, without hunting, that they do not
    // have to.
    expect(find.textContaining('Sign in to Microsoft'), findsOneWidget);
    expect(find.text('Use an exported file'), findsOneWidget);
  });

  testWidgets('each route says what it costs, not how it works',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester);

    // Each route says what it costs in a line (owner, 1 Dec 2026: "far too
    // much writing"). The file route needs Windows and an export; the
    // sign-in route works with a personal account, and a school or work
    // account usually needs its IT team to allow Openote first, which most
    // won't. Saying so before anyone tries is the point.
    expect(find.textContaining('OneNote on Windows'), findsOneWidget);
    expect(find.textContaining('personal Microsoft account'), findsOneWidget);
    expect(find.textContaining('School and work accounts'), findsOneWidget);
    // The claim that became false stays gone, in every language: it was in
    // all seven .arb files, telling six sets of users something untrue about
    // their own notebooks.
    expect(find.textContaining('arrive as ordinary pages'), findsNothing);
  });

  testWidgets('signing in leads to a list of notebooks and nothing else',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    GraphClient.debugFetch = (url) async => (
          200,
          '{"value":[{"id":"nb1","displayName":"Physics"},'
              '{"id":"nb2","displayName":"History"}]}',
          <String, String>{}
        );

    await open(tester);
    await goToList(tester);

    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    // The second screen replaces the first rather than stacking under it —
    // the whole of "I dont want it cluttered".
    expect(find.text('Use an exported file'), findsNothing);
    expect(find.textContaining('Sign in to Microsoft'), findsNothing);
  });

  testWidgets('a wrong account is fixed by changing it, not by reading it',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    GraphClient.debugFetch = (url) async =>
        (200, '{"value":[{"id":"nb1","displayName":"Physics"}]}',
            <String, String>{});

    await open(tester);
    await tester.pumpAndSettle();

    // Openote never learns who is signed in — it asks for no identity scope
    // at all — so this button is what stands in for showing an email address.
    expect(find.text('Use another account'), findsOneWidget);
  });

  testWidgets('a remembered sign-in still shows the other way in',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    await open(tester);

    // The regression: it used to jump straight to the notebook list, which
    // took the file route and the change-account button off screen entirely.
    // "brings up my notebook list rather than letting me manually import".
    expect(find.text('Use an exported file'), findsOneWidget);
    expect(find.text('Use another account'), findsOneWidget);
    // And the sign-in card says it needs no browser this time.
    expect(find.textContaining('Continue with Microsoft'), findsOneWidget);
  });

  testWidgets('the list can be left again', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    GraphClient.debugFetch = (url) async =>
        (200, '{"value":[{"id":"nb1","displayName":"Physics"}]}',
            <String, String>{});

    await open(tester);
    await goToList(tester);
    expect(find.text('Physics'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    // Somebody who signed in and then thought better of it can still take the
    // file route without closing the dialog.
    expect(find.text('Use an exported file'), findsOneWidget);
  });

  testWidgets('an account with no notebooks says so plainly', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    GraphClient.debugFetch =
        (url) async => (200, '{"value":[]}', <String, String>{});

    await open(tester);
    await goToList(tester);

    expect(find.textContaining('No notebooks on this account'), findsOneWidget);
  });

  testWidgets('a failure is a sentence, with the technical half underneath',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    GraphClient.debugFetch = (url) async => (403, '', <String, String>{});

    await open(tester);
    await goToList(tester);

    expect(find.textContaining('won’t let Openote'), findsOneWidget);
    // The status code is present but subordinate — never the headline.
    expect(find.textContaining('403'), findsOneWidget);
  });

  // ── Several at once (owner, 1 Dec) ─────────────────────────────────────

  Future<void> listOf(WidgetTester tester, List<String> names) async {
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    final rows = [
      for (var i = 0; i < names.length; i++)
        '{"id":"nb$i","displayName":"${names[i]}"}'
    ].join(',');
    GraphClient.debugFetch =
        (url) async => (200, '{"value":[$rows]}', <String, String>{});
    await open(tester);
    await goToList(tester);
  }

  ButtonStyleButton importButton(WidgetTester t) =>
      t.widget<ButtonStyleButton>(find.byKey(const ValueKey('onenote-import')));

  testWidgets('notebooks are ticked, not tapped, and Import waits for one',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await listOf(tester, ['Physics', 'History']);
    expect(find.text('Which notebooks?'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNWidgets(2));
    expect(importButton(tester).onPressed, isNull);

    await tester.tap(find.text('Physics'));
    await tester.pump();
    expect(importButton(tester).onPressed, isNotNull);
    expect(find.text('Import as'.toUpperCase()), findsNothing,
        reason: 'one ticked behaves as it always has');
  });

  testWidgets('two ticked: separate notebooks to start with, and one notebook '
      'asks for its name', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await listOf(tester, ['Physics', 'History']);
    await tester.tap(find.text('Physics'));
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('Separate notebooks'), findsOneWidget);
    expect(find.text('One notebook'), findsOneWidget);
    final choice =
        tester.widget<RadioGroup<bool>>(find.byType(RadioGroup<bool>));
    expect(choice.groupValue, isFalse, reason: 'never merges unless asked');
    expect(find.byKey(const ValueKey('onenote-merge-name')), findsNothing);
    expect(importButton(tester).onPressed, isNotNull);

    await tester.tap(find.text('One notebook'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('onenote-merge-name')), findsOneWidget);
    expect(importButton(tester).onPressed, isNull,
        reason: 'the new notebook needs a name');
    await tester.enterText(
        find.byKey(const ValueKey('onenote-merge-name')), 'Year 12');
    await tester.pump();
    expect(importButton(tester).onPressed, isNotNull);
  });

  testWidgets('more than three: Select all, then Clear', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await listOf(tester, ['Physics', 'History', 'English', 'Maths']);
    await tester.tap(find.text('Select all'));
    await tester.pump();
    final boxes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .map((b) => b.value);
    expect(boxes, everyElement(isTrue));
    expect(find.text('Clear'), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(
        tester
            .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
            .map((b) => b.value),
        everyElement(isFalse));
  });

  testWidgets('a sign-in that finishes after Cancel does nothing to the closed '
      'dialog (#108)', (tester) async {
    // `_signIn` awaited the browser sign-in and then ran `_load`, which starts
    // with `setState`. Cancel is always enabled, so the dialog could be gone
    // by then and the call landed on a disposed State.
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    // The test binding answers every HttpClient with a 400; this one wants the
    // real loopback listener.
    HttpOverrides.global = null;
    final gate = Completer<void>();
    var reachedExchange = false;
    GraphAuth.debugOpenBrowser = (url) async {
      final redirect = Uri.parse(Uri.parse(url).queryParameters['redirect_uri']!);
      final state = Uri.parse(url).queryParameters['state']!;
      unawaited(() async {
        final c = HttpClient();
        final req = await c.getUrl(redirect
            .replace(queryParameters: {'code': 'THE-CODE', 'state': state}));
        final res = await req.close();
        await res.drain<void>();
        c.close(force: true);
      }());
      return true;
    };
    GraphAuth.debugTokenEndpoint = (body) async {
      reachedExchange = true;
      await gate.future;
      return (200, {'access_token': 'AT', 'expires_in': 3600});
    };
    GraphClient.debugFetch = (url) async =>
        (200, '{"value":[{"id":"nb1","displayName":"Physics"}]}',
            <String, String>{});

    await open(tester);
    await tester.tap(find.textContaining('Sign in to Microsoft'));
    await tester.pump();
    for (var i = 0; i < 100 && !reachedExchange; i++) {
      // sleep-ok: the step of a polling loop
      await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 20)));
    }
    expect(reachedExchange, isTrue, reason: 'precondition: sign-in is mid-way');

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsNothing, reason: 'the dialog is closed');

    gate.complete();
    await tester.runAsync(
        // sleep-ok: gives a late finish time to misbehave; it can only pass wrongly
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  Future<void> paste(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const ValueKey('onenote-link')), text);
    await tester.tap(find.byKey(const ValueKey('onenote-link-go')));
    await tester.pumpAndSettle();
  }

  testWidgets('a work or school link leads to that notebook, ticked',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    GraphClient.debugFetch = (url) async => (
          200,
          '{"id":"1-nb","displayName":"Physics 11"}',
          <String, String>{}
        );
    await open(tester);
    await paste(tester, 'https://school-my.sharepoint.com/:o:/g/personal/a/b');
    expect(find.text('Physics 11'), findsOneWidget);
    expect(find.byKey(const ValueKey('onenote-import')), findsOneWidget);
  });

  testWidgets('plain failures are said plainly', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    SecretStore.debugBackend!['onenote.graph.refresh'] = 'GOOD';
    GraphAuth.debugTokenEndpoint =
        (body) async => (200, {'access_token': 'AT', 'expires_in': 3600});
    await open(tester);

    await paste(tester, 'hello');
    expect(find.textContaining('isn’t a OneNote link'), findsOneWidget);

    GraphClient.debugFetch = (_) async => (404, '', <String, String>{});
    await paste(tester, 'https://x.sharepoint.com/:o:/g/a/b');
    expect(find.textContaining('couldn’t open that link'), findsOneWidget);

    GraphClient.debugFetch =
        (_) async => (401, '', <String, String>{});
    await paste(tester, 'https://x.sharepoint.com/:o:/g/a/b');
    expect(find.textContaining('Sign in again'), findsOneWidget);
  });

  testWidgets('a personal link asks for the file permission, not the OneNote one',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    HttpOverrides.global = null;
    String? asked;
    final opened = Completer<void>();
    GraphAuth.debugOpenBrowser = (url) async {
      asked = Uri.parse(url).queryParameters['scope'];
      opened.complete();
      return false;
    };
    await open(tester);
    await tester.enterText(find.byKey(const ValueKey('onenote-link')),
        'https://1drv.ms/o/c/abc/def');
    await tester.tap(find.byKey(const ValueKey('onenote-link-go')));
    await tester.runAsync(() => opened.future);
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.value());
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(asked, 'Files.Read');
  });
}
