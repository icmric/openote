// One Openote per workspace, and the hand-off that lets a second launch open a
// notebook in the one already running (backlog: "Open a notebook passed on the
// command line", second-instance behaviour).
//
// The decision under test: a `.onote` double-clicked while Openote is running
// must NOT start a second process. Two processes share `workspace.json` — which
// is rewritten wholesale, so a notebook created in one vanishes when the other
// saves — and, the moment both land on one notebook, the same WAL SQLite
// container. That is the corruption ADR-0006 §3 is written against.
//
// Everything here is real files in a real temp directory. The window-raising
// half cannot be tested (it needs two Openotes on a desktop) and is passed in
// as a no-op — deliberately, because `WindowFocus.raiseSelf` finds a window by
// class and title and would otherwise un-minimise the developer's own Openote
// every time the suite ran.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/single_instance.dart';
import 'support/wait.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Directory tempDir() {
    final d = Directory.systemTemp.createTempSync('onote_instance_');
    addTearDown(() {
      try {
        d.deleteSync(recursive: true);
      } catch (_) {/* Windows may still hold the lock file a moment */}
    });
    return d;
  }

  /// Wait until the hand-off's request file has actually landed.
  ///
  /// This used to be `await Future.delayed(120ms)`, which is a bet on how
  /// fast the machine is rather than a statement about what happened: the
  /// hand-off writes a temp file and renames it, and on a starved CI runner
  /// (two cores, a full suite in parallel, an antivirus between the write
  /// and the rename — the shape of windows-latest) 120 ms is not always
  /// enough. It failed there while the same commit passed in a second run.
  /// Polling asks the real question, and costs a millisecond when the answer
  /// is already yes.
  Future<void> awaitRequest(Directory dir) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (SingleInstance.pendingRequests(dir).isEmpty) {
      if (DateTime.now().isAfter(deadline)) {
        fail('the hand-off never wrote its request file');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  test('nothing pending means nothing to do', () {
    expect(SingleInstance.takeRequests(tempDir()), isEmpty);
  });

  test('a request is delivered once and then gone', () async {
    final dir = tempDir();
    // Written by the launching process; the holder consumes it.
    unawaited(SingleInstance.handOff(dir, r'C:\notes\Physics.onote',
        timeout: const Duration(seconds: 2)));
    await awaitRequest(dir);

    expect(SingleInstance.takeRequests(dir), [r'C:\notes\Physics.onote']);
    expect(SingleInstance.takeRequests(dir), isEmpty,
        reason: 'taking it is what acknowledges it');
    expect(SingleInstance.pendingRequests(dir), isEmpty);
  });

  // #104: one fixed request file for every launcher, so one launcher's request
  // being taken was read as another's acknowledgement and it exited unheard.
  test('simultaneous hand-offs all arrive, each acknowledged by its own '
      'request being taken (#104)', () async {
    final dir = tempDir();
    final got = <String>[];
    var stop = false;
    final holder = () async {
      while (!stop) {
        got.addAll(SingleInstance.takeRequests(dir));
        // sleep-ok: the step of the holder's poll loop, as in the real app
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }();
    final results = await Future.wait([
      for (var i = 0; i < 6; i++)
        SingleInstance.handOff(dir, '/tmp/n$i.onote',
            timeout: const Duration(seconds: 5)),
    ]);
    stop = true;
    await holder;
    expect(results, everyElement(isTrue));
    expect(got.toSet(), {for (var i = 0; i < 6; i++) '/tmp/n$i.onote'});
    expect(got, hasLength(6), reason: 'each delivered exactly once');
  });

  test('a request from an older build (the fixed name) is still taken', () {
    final dir = tempDir();
    SingleInstance.requestFile(dir).writeAsStringSync(jsonEncode({
      'path': '/tmp/Old.onote',
      'at': DateTime.now().millisecondsSinceEpoch,
    }));
    expect(SingleInstance.takeRequests(dir), ['/tmp/Old.onote']);
  });

  test('a launcher still writing its request (a .tmp) is not taken yet', () {
    final dir = tempDir();
    File('${SingleInstance.requestFile(dir).path}-1-a.x.tmp')
        .writeAsStringSync('{"path": "/tmp/Half');
    expect(SingleInstance.takeRequests(dir), isEmpty);
  });

  test('an empty path is a request to come forward, not nothing', () async {
    final dir = tempDir();
    unawaited(SingleInstance.handOff(dir, null,
        timeout: const Duration(seconds: 2)));
    await awaitRequest(dir);

    // '' and null mean different things: '' is "you were launched with no
    // notebook, just show yourself", null is "there was no request".
    expect(SingleInstance.takeRequests(dir), ['']);
  });

  // The safety valve. A lock holder that is wedged, or a lock the OS somehow
  // did not release, must never make Openote unlaunchable — the sender gives
  // up and starts its own instance, which is exactly the behaviour that
  // existed before any of this.
  test('an unanswered hand-off gives up, and takes its request back', () async {
    final dir = tempDir();
    final answered = await SingleInstance.handOff(dir, '/tmp/Physics.onote',
        timeout: const Duration(milliseconds: 250));

    expect(answered, isFalse);
    expect(SingleInstance.pendingRequests(dir), isEmpty,
        reason: 'a stale request must not be acted on by a later Openote');
  });

  test('a request older than its shelf life is dropped, not obeyed', () {
    final dir = tempDir();
    SingleInstance.requestFile(dir).writeAsStringSync(jsonEncode({
      'path': '/tmp/Ancient.onote',
      'at': DateTime.now()
          .subtract(const Duration(hours: 3))
          .millisecondsSinceEpoch,
    }));

    expect(SingleInstance.takeRequests(dir), isEmpty);
    expect(SingleInstance.pendingRequests(dir), isEmpty,
        reason: 'consumed either way, so it cannot be found again tomorrow');
  });

  test('the first instance takes the lock, and gives it back on the way out',
      () async {
    final dir = tempDir();
    final first = await SingleInstance.claim(dir);
    expect(first, isNotNull);
    expect(first!.holdsLock, isTrue);
    await first.dispose();

    final second = await SingleInstance.claim(dir);
    expect(second, isNotNull);
    expect(second!.holdsLock, isTrue,
        reason: 'a closed Openote must not keep the workspace to itself');
    await second.dispose();
  });

  // #86: the workspace was copied somewhere writable, so the folder in use is
  // not the folder the lock was taken on.
  test('after the workspace moves, requests are heard in the new folder only '
      '(#86)', () async {
    final old = tempDir();
    final fresh = tempDir();
    final first = await SingleInstance.claim(old);
    final moved = await SingleInstance.reclaimAt(first, fresh.path);
    addTearDown(() => moved!.dispose());
    expect(moved, isNotNull);
    expect(moved!.holdsLock, isTrue);
    expect(moved.dir.path, fresh.path);
    expect(first!.holdsLock, isFalse, reason: 'the old claim is let go');

    final opened = <String>[];
    moved.listen(opened.add, raise: () => false);
    expect(await SingleInstance.handOff(fresh, '/tmp/New.onote'), isTrue);
    await eventually(() => opened.isNotEmpty, what: 'the hand-off to arrive');
    expect(opened, ['/tmp/New.onote']);
  });

  test('reclaiming the folder already held changes nothing', () async {
    final dir = tempDir();
    final first = await SingleInstance.claim(dir);
    addTearDown(() => first!.dispose());
    expect(await SingleInstance.reclaimAt(first, dir.path), same(first));
    expect(first!.holdsLock, isTrue);
  });

  test('a running instance answers a hand-off and is told which notebook',
      () async {
    final dir = tempDir();
    final running = await SingleInstance.claim(dir);
    addTearDown(() => running!.dispose());
    final opened = <String>[];
    // `raise: () => false` — see the file header.
    running!.listen(opened.add, raise: () => false);

    final answered = await SingleInstance.handOff(dir, '/tmp/Physics.onote');

    expect(answered, isTrue, reason: 'the sender may now exit');
    // The callback fires on the same poll tick that acknowledged.
    await eventually(() => opened.isNotEmpty, what: 'the hand-off to arrive');
    expect(opened, ['/tmp/Physics.onote']);
  });

  // The whole flow, through the entry point `main()` actually calls. Windows
  // only, and not a portability gap in the app: Windows file locks are held
  // per HANDLE, so a second `claim` in this one process is refused exactly as a
  // second process would be. POSIX locks are per PROCESS, so the same test
  // would hand the lock straight back to itself and prove nothing. The
  // behaviour under test is the same on both; only this way of provoking it is
  // Windows-specific.
  test('a second launch hands over and exits instead of starting', () async {
    if (!Platform.isWindows) {
      markTestSkipped('same-process lock contention is a Windows behaviour');
      return;
    }
    final dir = tempDir();
    final running = await SingleInstance.claim(dir);
    addTearDown(() => running!.dispose());
    final opened = <String>[];
    running!.listen(opened.add, raise: () => false);

    final second =
        await SingleInstance.claim(dir, openPath: r'C:\notes\Physics.onote');

    expect(second, isNull,
        reason: 'null is main() being told to exit without painting a window');
    await eventually(() => opened.isNotEmpty, what: 'the hand-off to arrive');
    expect(opened, [r'C:\notes\Physics.onote']);
  });
}
