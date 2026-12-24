// Keeping Openote running when its window is closed (issue #117): what a close
// does, that it saves first, and that leaving is always possible. The Windows
// half is a runner file; here its channel is played by the test.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/background_run.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/planner/alerts.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/first_close_note.dart';

import 'support/sqlite.dart';

class _App extends AppState {
  _App(super.repo);
  bool saves = true;
  int saved = 0;
  bool asks = false;

  @override
  Future<bool> saveNow() async {
    saved++;
    return saves;
  }

  @override
  bool get exitWouldAsk => asks;
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late _App app;
  late BackgroundRun run;
  final calls = <MethodCall>[];
  final hidden = <bool>[];
  FirstClose? answer;
  var asked = 0;

  Future<void> start(WidgetTester t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    calls.clear();
    hidden.clear();
    asked = 0;
    answer = FirstClose.keepRunning;
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_bg_');
      repo = await Repository.openAt(tmp);
    });
    app = _App(repo);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        BackgroundRun.channel, (c) async {
      calls.add(c);
      return null;
    });
    run = BackgroundRun(app, askFirst: () async {
      asked++;
      return answer;
    }, onHidden: hidden.add)
      ..start();
    await t.pump();
  }

  void stop() {
    run.dispose();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
    debugDefaultTargetPlatformOverride = null;
  }

  Future<void> say(WidgetTester t, String method) async {
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
        BackgroundRun.channel.name,
        BackgroundRun.channel.codec.encodeMethodCall(MethodCall(method)),
        (_) {});
    await t.pump();
  }

  List<String> names() => [for (final c in calls) c.method];

  void check(String what, Future<void> Function(WidgetTester) body) =>
      testWidgets(what, (t) async {
        if (!haveSqlite) return markTestSkipped('sqlite unavailable');
        await start(t);
        try {
          await body(t);
        } finally {
          stop();
        }
      });

  check('off to begin with, and the runner is told', (t) async {
    expect(app.keepRunning, isFalse);
    expect(calls.single.arguments['enabled'], isFalse);
    app.setKeepRunning(true);
    await t.pump();
    expect(calls.last.arguments,
        {'enabled': true, 'open': 'Open', 'quit': 'Quit'});
    app.notifyListeners(); // nothing new to tell
    expect(calls, hasLength(2));
  });

  check('a close saves, then hides; the note comes once', (t) async {
    app.setKeepRunning(true);
    await say(t, 'close');
    expect(app.saved, 1);
    expect(names().last, 'hide');
    expect(hidden, [true]);
    run.shown();
    await say(t, 'close');
    expect(asked, 1);
    expect(hidden, [true, false, true]);
  });

  check('dismissing the note changes nothing', (t) async {
    app.setKeepRunning(true);
    answer = null;
    await say(t, 'close');
    expect(names(), isNot(contains('hide')));
    expect(names(), isNot(contains('leave')));
    await say(t, 'close');
    expect(asked, 2, reason: 'asked again, as it was not answered');
  });

  check('Close completely leaves, and turns it off', (t) async {
    app.setKeepRunning(true);
    answer = FirstClose.closeCompletely;
    await say(t, 'close');
    expect(app.keepRunning, isFalse);
    expect(names().last, 'leave');
    expect(names(), isNot(contains('hide')));
  });

  check('a save that fails keeps the window, once', (t) async {
    app
      ..setKeepRunning(true)
      ..noteKeepRunning()
      ..saves = false;
    await say(t, 'close');
    expect(names(), isNot(contains('hide')));
    await say(t, 'close');
    expect(names().last, 'hide');
  });

  check('Quit leaves, showing the window when it has to ask', (t) async {
    await say(t, 'quit');
    expect(names().last, 'leave');
    expect(names(), isNot(contains('show')));
    app.asks = true;
    await say(t, 'quit');
    expect(names().skip(names().length - 2), ['show', 'leave']);
  });

  check('a reminder while hidden is said once, and only while hidden',
      (t) async {
    PlannerAlert alert(String id) => PlannerAlert(
        id: id, source: AlertSource.reminder, title: 'Lab $id', at: DateTime(2026));
    app
      ..setKeepRunning(true)
      ..noteKeepRunning();
    app.planner.pendingAlerts.add(alert('1'));
    app.planner.notifyListeners();
    await say(t, 'close');
    app.planner.notifyListeners();
    expect(names(), isNot(contains('notify')), reason: 'already on screen');
    app.planner.pendingAlerts.add(alert('2'));
    app.planner
      ..notifyListeners()
      ..notifyListeners();
    await t.pump();
    final said = calls.where((c) => c.method == 'notify');
    expect(said.single.arguments['title'], 'Lab 2');
    run.shown();
    app.planner.pendingAlerts.add(alert('3'));
    app.planner.notifyListeners();
    await t.pump();
    expect(calls.where((c) => c.method == 'notify'), hasLength(1));
  });

  testWidgets('the note, and its two answers', (t) async {
    final got = <FirstClose?>[];
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(
              onPressed: () async => got.add(await showFirstCloseNote(c)),
              child: const Text('go')),
        ),
      ),
    ));
    for (final b in ['OK', 'Close completely']) {
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text('Openote is still syncing'), findsOneWidget);
      await t.tap(find.text(b));
      await t.pumpAndSettle();
    }
    expect(got, [FirstClose.keepRunning, FirstClose.closeCompletely]);
  });
}
