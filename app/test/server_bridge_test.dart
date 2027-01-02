// The server bridge over a fake connection (step 7d of
// docs/server/13-app-sync-plan.md): receiving into the log folder, sending
// this device's log, pictures first, and stopping safely. Temp folders only.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as c;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/bytes.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/server_bridge.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_inbox.dart';
import 'package:openote/sync/server_presence.dart';
import 'package:openote/sync/server_wire.dart';

const _nb = '0198f3c2-0000-7000-8000-00000000b001';
const _me = '0198f3c2-0000-7000-8000-00000000d001';
const _ann = '0198f3c2-0000-7000-8000-00000000d002';

String _line(String dev, int seq, {String op = 'text.set', Object? d}) =>
    jsonEncode({
      'v': 1,
      'dev': dev,
      'seq': seq,
      'lc': seq,
      'ts': 1796083200000,
      'enc': 'none',
      'op': op,
      'd': d ?? {'text': 'line $seq'},
    });

class _Channel implements LiveChannel {
  _Channel(this.server);
  final _FakeServer server;
  final StreamController<Frame> _in = StreamController<Frame>();
  int? _code;
  @override
  Stream<Frame> get messages => _in.stream;
  @override
  int? get closeCode => _code;
  void deliver(Map<String, dynamic> h, [Uint8List? body]) {
    if (!_in.isClosed) _in.add(Frame(h, body));
  }

  @override
  void send(Map<String, dynamic> m) => server.onText(this, m);
  @override
  void sendFrame(Map<String, dynamic> h, Uint8List body) =>
      server.onFrame(this, h, body);
  @override
  Future<void> close([int code = 1000]) async {
    _code ??= code;
    if (!_in.isClosed) await _in.close();
  }
}

/// A scripted server: answers hello with [welcome] and [catchUp], stores
/// pushes in order and answers them as a server would (spec 15 §7.2).
class _FakeServer implements ServerLink {
  final List<_Channel> channels = [];
  final List<Map<String, dynamic>> hellos = [];
  final List<({Map<String, dynamic> h, List<String> lines})> pushes = [];
  final Map<String, Uint8List> files = {};
  final List<String> uploads = [];
  final List<String> tried = [];
  int lastSeq = 0;
  String epoch = 'e1';
  String level = 'write';
  List<Frame> catchUp = [];
  Map<String, dynamic>? Function(Map<String, dynamic> h)? refuse;
  int closeWith = 0;

  /// The largest file taken, and the room left for files, or null.
  int? maxFile;
  int? room;
  int sendEvery = 2000;
  bool alone = false;

  /// This device's log came in with a notebook moved from a cloud folder.
  bool selfImported = false;

  /// ... and the server lets this device carry it on.
  bool carryOn = false;

  /// The next hello is answered with `bye` reason `update`: the server is
  /// being updated.
  bool updating = false;

  @override
  Future<void> ensureSession() async {}
  void Function()? onDrop;
  @override
  void dropSession() => onDrop?.call();
  @override
  Future<LiveChannel> live(String nb) async {
    expect(nb, _nb);
    final ch = _Channel(this);
    channels.add(ch);
    if (closeWith != 0) {
      scheduleMicrotask(() => ch.close(closeWith));
    }
    return ch;
  }

  final List<Map<String, dynamic>> heres = [];
  List<Map<String, dynamic>> people = [];

  void onText(_Channel ch, Map<String, dynamic> m) {
    if (m['t'] == 'here') heres.add(m);
    if (m['t'] != 'hello') return;
    hellos.add(m);
    if (updating) {
      updating = false;
      ch.deliver({'t': 'bye', 'reason': 'update', 'retryAfter': 0});
      unawaited(ch.close(1000));
      return;
    }
    ch.deliver({
      't': 'welcome',
      'epoch': epoch,
      'level': level,
      'state': 'active',
      'lastPos': 100,
      'sendEvery': sendEvery,
      if (alone) 'alone': true,
      'logs': [
        {
          'log': _me,
          'device': _me,
          'lastSeq': lastSeq,
          'retired': false,
          if (selfImported) 'imported': true,
          if (carryOn) 'carryOn': true,
        }
      ],
      'people': people,
    });
    for (final f in catchUp) {
      ch.deliver(f.header, f.body);
    }
    ch.deliver({'t': 'caughtUp', 'pos': 100});
  }

  void onFrame(_Channel ch, Map<String, dynamic> h, Uint8List body) {
    expect(h['t'], 'push');
    expect(b64url(c.sha256.convert(body).bytes), h['digest']);
    final r = refuse?.call(h);
    if (r != null) return ch.deliver({'t': 'nack', 'ref': h['ref'], ...r});
    if (h['firstSeq'] != lastSeq + 1) {
      return ch.deliver({
        't': 'nack',
        'ref': h['ref'],
        'error': 'seq_conflict',
        'lastSeq': lastSeq
      });
    }
    pushes.add((h: h, lines: decodeBatch(h['codec'] as String, body)));
    lastSeq = h['lastSeq'] as int;
    ch.deliver({'t': 'ack', 'ref': h['ref'], 'pos': 100 + pushes.length});
  }

  @override
  Future<List<String>> missing(String nb, List<String> ids) async =>
      [for (final i in ids) if (!files.containsKey(i)) i];
  final List<({List<String> ids, String epoch, int pos})> letGos = [];
  bool letGoFails = false;
  @override
  Future<List<String>> letGoNow(
      String nb, List<String> ids, String epoch, int pos) async {
    if (letGoFails) throw ServerProblem('offline');
    letGos.add((ids: ids, epoch: epoch, pos: pos));
    return ids;
  }

  @override
  Future<void> putFile(String nb, String id, Uint8List bytes,
      {required String mime}) async {
    expect(c.sha256.convert(bytes).toString(), id);
    tried.add(id);
    if (maxFile != null && bytes.length > maxFile!) {
      throw ServerProblem('file_too_large', status: 413);
    }
    if (room != null && bytes.length > room!) {
      throw ServerProblem('over_limit', status: 507);
    }
    files[id] = bytes;
    uploads.add(id);
  }

  @override
  Future<Uint8List?> getFile(String nb, String id) async => files[id];
  @override
  Future<Uint8List> segment(String url) async => throw UnimplementedError();
}

Frame _batch(int pos, String dev, int first, int last,
    {Set<int> without = const {}}) {
  final b = encodeBatch([
    for (var s = first; s <= last; s++)
      if (!without.contains(s)) _line(dev, s)
  ]);
  return Frame({
    't': 'batch',
    'pos': pos,
    'log': dev,
    'device': dev,
    'firstSeq': first,
    'lastSeq': last,
    'size': b.body.length,
    'codec': b.codec,
  }, b.body);
}

Future<void> _until(bool Function() ok, {int tries = 400}) async {
  for (var i = 0; i < tries && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5)); // sleep-ok: polling a fake connection
  }
  expect(ok(), isTrue);
}

void main() {
  late Directory dir;
  late _FakeServer server;
  late int arrived;
  ServerBridge? bridge;

  ServerBridge make(
          {String own = _me,
          bool Function()? hold,
          Future<void> Function(int seq)? release}) =>
      bridge = ServerBridge(
        link: server,
        notebook: _nb,
        logDirPath: dir.path,
        serverDevice: _me,
        ownDevice: () => own,
        onArrived: () => arrived++,
        holdOwnLog: hold,
        releaseOwnLog: release,
        wait: (_, __) => const Duration(milliseconds: 1),
        ackTimeout: const Duration(seconds: 2),
      );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('onote_bridge_');
    server = _FakeServer();
    arrived = 0;
  });
  tearDown(() async {
    await bridge?.stop();
    bridge = null;
    dir.deleteSync(recursive: true);
  });

  OpLogStore store() => OpLogStore(dir);

  test('opening: hello with what is had, catch-up lands in the log folder, '
      'and the app is told', () async {
    server.catchUp = [_batch(1, _ann, 1, 3), _batch(2, _ann, 4, 4)];
    final b = make();
    await b.pull();
    expect(server.hellos.single, {'t': 'hello', 'have': 0, 'epoch': null, 'live': true});
    expect([for (final o in store().readDevice(_ann)) o.seq], [1, 2, 3, 4]);
    expect(arrived, greaterThanOrEqualTo(1));
    expect(b.linkState, ServerLinkState.connected);
    expect(ServerNotebookState.load(dir.path).have, 2);
    expect(ServerNotebookState.load(dir.path).epoch, 'e1');
  });

  test('a file deleted on purpose is dropped from the server, now or after the '
      'next connection', () async {
    final b = make();
    await b.pull();
    server.letGoFails = true;
    await b.dropFromServer(['a' * 64]);
    expect(server.letGos, isEmpty);
    expect(ServerNotebookState.load(dir.path).dropLater, {'a' * 64});
    server.letGoFails = false;
    await b.dropFromServer(['b' * 64]);
    expect(server.letGos.single.ids.toSet(), {'a' * 64, 'b' * 64});
    expect(server.letGos.single.epoch, 'e1');
    expect(ServerNotebookState.load(dir.path).dropLater, isEmpty);
  });

  test("sending: this device's lines go up byte for byte, pictures first, "
      'and sent follows the ack', () async {
    final pic = Uint8List.fromList(List.generate(5000, (i) => i % 251));
    final hash = c.sha256.convert(pic).toString();
    store().writeBlob(hash, pic);
    final lines = [
      _line(_me, 1),
      _line(_me, 2, op: 'blob.put', d: {'hash': hash, 'mime': 'image/png', 'size': pic.length}),
      _line(_me, 3),
    ];
    store().appendLines(_me, lines);
    final b = make();
    await b.pull();
    await _until(() => server.pushes.isNotEmpty);
    expect(server.uploads, [hash]);
    final p = server.pushes.single;
    expect(p.lines, lines);
    expect(p.h['refs'], [hash]);
    expect(p.h['log'], _me);
    expect([p.h['firstSeq'], p.h['lastSeq']], [1, 3]);
    await _until(() => ServerNotebookState.load(dir.path).sent == 3);

    // More writing later: only the new lines, and the picture is not sent
    // again.
    store().appendLines(_me, [_line(_me, 4)]);
    final r = await b.push();
    expect(r.logSent, isTrue);
    expect(server.pushes.last.lines, [_line(_me, 4)]);
    expect(server.uploads, [hash]);
  });

  test('after a reconnect, what the server does not hold is sent again',
      () async {
    store().appendLines(_me, [_line(_me, 1), _line(_me, 2)]);
    final b = make();
    await b.pull();
    await _until(() => server.lastSeq == 2);
    // The server lost the last push (restored): it says it holds 1.
    server.lastSeq = 1;
    server.pushes.clear();
    await server.channels.last.close(1006);
    await _until(() => server.pushes.isNotEmpty);
    expect(server.pushes.single.lines, [_line(_me, 2)]);
    expect(server.hellos, hasLength(2));
  });

  test('a server moved and restored behind: every unsent edit, and what the new server '
      'lacks, goes up in order after the connection is made again', () async {
    // Working at the old address: lines 1-2 are sent, then it goes away and
    // 3-4 are written (they are only in this device's own log).
    store().appendLines(_me, [_line(_me, 1), _line(_me, 2)]);
    final first = make();
    await first.pull();
    await _until(() => server.lastSeq == 2);
    await _until(() => ServerNotebookState.load(dir.path).sent == 2);
    store().appendLines(_me, [_line(_me, 3), _line(_me, 4)]);
    // What the move does: the connection is closed (and pushes what it can).
    await first.stop();

    // The new server holds an older copy (a backup): only line 1, another epoch.
    server = _FakeServer()
      ..epoch = 'e2'
      ..lastSeq = 1;
    final again = make();
    await again.pull();
    await _until(() => server.lastSeq == 4);
    expect(server.pushes.expand((p) => p.lines).toList(),
        [_line(_me, 2), _line(_me, 3), _line(_me, 4)]);
    // Nothing was dropped from the device's own log.
    expect([for (final o in store().readDevice(_me)) o.seq], [1, 2, 3, 4]);
    await _until(() => ServerNotebookState.load(dir.path).sent == 4);
  });

  test('a start asked for while a stop is still sending is not lost: the notebook '
      'is connected afterwards, not closed for good', () async {
    final b = make();
    await b.pull();
    await _until(() => b.linkState == ServerLinkState.connected);
    store().appendLines(_me, [_line(_me, 1)]);
    // Closed by switching away, then straight back (the stop sends first).
    final stopping = b.stop();
    b.start();
    await stopping;
    await _until(() => b.linkState == ServerLinkState.connected);
    expect(server.hellos, hasLength(2));
    await _until(() => server.lastSeq == 1);
  });

  test('typing while a push is going out: what was asked for meanwhile '
      'still goes up', () async {
    server.sendEvery = 500;
    store().appendLines(_me, [_line(_me, 1)]);
    final b = make();
    await b.pull();
    await _until(() => server.lastSeq == 1);
    var more = 3;
    Map<String, dynamic>? typing(Map<String, dynamic> h) {
      // The next keystrokes are saved and a push is asked for while this
      // one is on its way.
      if (more <= 5) {
        store().appendLines(_me, [_line(_me, more++)]);
        unawaited(b.push());
      }
      return null;
    }

    server.refuse = typing;
    store().appendLines(_me, [_line(_me, 2)]);
    await b.push();
    await _until(() => server.lastSeq == 5, tries: 1200);
    expect([for (final p in server.pushes) ...p.lines],
        [for (var s = 1; s <= 5; s++) _line(_me, s)]);
  });

  group('nobody else has the notebook open', () {
    Future<ServerBridge> typing() async {
      server
        ..alone = true
        ..sendEvery = 5000;
      store().appendLines(_me, [_line(_me, 1)]);
      final b = make();
      await b.pull();
      await _until(() => server.lastSeq == 1);
      store().appendLines(_me, [_line(_me, 2)]);
      unawaited(b.push());
      // sleep-ok: shows that nothing is sent, and there is no event for that
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(server.lastSeq, 1, reason: 'the slow pace is kept to');
      // Typed while that one waits.
      store().appendLines(_me, [_line(_me, 3)]);
      unawaited(b.push());
      return b;
    }

    void oneBatch() {
      expect(server.lastSeq, 3);
      expect(server.pushes, hasLength(2), reason: 'both went in one');
    }

    test('what waits goes at once when someone opens it', () async {
      await typing();
      final sw = Stopwatch()..start();
      server.channels.last.deliver({'t': 'pace', 'sendEvery': 500});
      await _until(() => server.lastSeq == 3);
      expect(sw.elapsedMilliseconds, lessThan(2500));
      oneBatch();
    });

    test('closing the notebook sends it first', () async {
      final b = await typing();
      final sw = Stopwatch()..start();
      await b.stop();
      expect(sw.elapsedMilliseconds, lessThan(2500));
      oneBatch();
      expect(b.unsentAtStop, isFalse);
    });

    test('closing straight after the last edit, with no send asked for yet',
        () async {
      final b = await typing();
      unawaited(b.sendAll());
      await _until(() => server.lastSeq == 3);
      store().appendLines(_me, [_line(_me, 4)]);
      await b.stop();
      expect(server.lastSeq, 4);
      expect(b.unsentAtStop, isFalse);
    });

    test('the connection lost during the wait: sent on the next one', () async {
      await typing();
      server.alone = false;
      server.sendEvery = 500;
      await server.channels.last.close(1006);
      await _until(() => server.lastSeq == 3, tries: 1200);
      oneBatch();
    });
  });

  test('a server asking for half a second is taken at its word, and '
      'anything faster is slowed to that', () async {
    server.sendEvery = 100;
    store().appendLines(_me, [_line(_me, 1)]);
    final b = make();
    // Timed from before the first push: on a slow machine this test can notice
    // that push late, when part of the half second has already gone.
    final sw = Stopwatch()..start();
    await b.pull();
    await _until(() => server.lastSeq == 1);
    store().appendLines(_me, [_line(_me, 2)]);
    await b.push();
    await _until(() => server.lastSeq == 2);
    // Half a second after the first push, not the server's tenth.
    expect(sw.elapsedMilliseconds, greaterThan(ServerBridge.kFastestSend - 150));
    expect(ServerBridge.kFastestSend, 500);
  });

  test('presence: it asks for it, names people from the welcome, and drops '
      'them when they go or the connection does', () async {
    const page = '0198f3c2-0000-7000-8000-0000000000a1';
    const box = '0198f3c2-0000-7000-8000-0000000000b1';
    server.people = [
      {'device': _ann, 'name': 'Ann', 'role': 'member'}
    ];
    var ticks = 0;
    final b = ServerBridge(
      link: server,
      notebook: _nb,
      logDirPath: dir.path,
      serverDevice: _me,
      ownDevice: () => _me,
      onPresence: () => ticks++,
      wait: (_, __) => const Duration(milliseconds: 1),
    );
    bridge = b;
    await b.pull();
    expect(server.hellos.single['live'], isTrue);
    final ch = server.channels.single;

    // An older server's here: no name of its own, so the welcome's.
    ch.deliver({
      't': 'here', 'device': _ann, 'page': page, 'box': box, 'x': 0.2,
      'y': 0.4, 'sharing': true, 'bx': 12.5, 'by': 20, 'h': 18,
    });
    await _until(() => b.others.isNotEmpty);
    final ann = b.others[_ann]!;
    expect(ann.name, 'Ann');
    expect(ann.isCaret, isTrue);
    expect([ann.bx, ann.by, ann.h], [12.5, 20, 18]);
    // Its own device echoed back is never shown.
    ch.deliver({
      't': 'here', 'device': _me, 'page': page, 'box': null, 'x': 0,
      'y': 0, 'sharing': true,
    });
    // A repeat in the same place keeps the time it last moved.
    final at = ann.at;
    await Future<void>.delayed(const Duration(milliseconds: 5)); // sleep-ok: so a new time would differ
    ch.deliver({
      't': 'here', 'device': _ann, 'page': page, 'box': box, 'x': 0.2,
      'y': 0.4, 'sharing': true, 'bx': 12.5, 'by': 20, 'h': 18,
    });
    await _until(() => ticks >= 2);
    expect(b.others.keys, [_ann]);
    expect(b.others[_ann]!.at, at);

    ch.deliver({'t': 'gone', 'device': _ann});
    await _until(() => b.others.isEmpty);

    ch.deliver({
      't': 'here', 'device': _ann, 'page': page, 'box': null, 'x': 0.5,
      'y': 0.5, 'sharing': true, 'px': 300, 'py': 120, 'name': 'Ann Lee',
    });
    await _until(() => b.others.isNotEmpty);
    expect(b.others[_ann]!.name, 'Ann Lee');
    await b.stop();
    expect(b.others, isEmpty);
  });

  test('presence: where this device is goes up once it is welcomed', () async {
    const page = '0198f3c2-0000-7000-8000-0000000000a1';
    final b = make();
    b.here(const HereNow(page: page, x: 0.25, y: 0.5, px: 100.04, py: 50));
    await b.pull();
    await _until(() => server.heres.isNotEmpty);
    expect(server.heres.single, {
      't': 'here', 'page': page, 'box': null, 'x': 0.25, 'y': 0.5,
      'sharing': true, 'px': 100.0, 'py': 50.0,
    });
  });

  test('the server holding more of our log than we have: nothing is sent',
      () async {
    store().appendLines(_me, [_line(_me, 1)]);
    server.lastSeq = 5;
    final b = make();
    await b.pull();
    expect(b.problem, ServerProblemKind.takenOver);
    expect((await b.push()).logSent, isFalse);
    expect(server.pushes, isEmpty);
  });

  test('seq_conflict stops sending; nothing is lost from the log', () async {
    store().appendLines(_me, [_line(_me, 1)]);
    server.refuse = (_) => {'error': 'seq_conflict', 'lastSeq': 9};
    final b = make();
    await b.pull();
    await _until(() => b.problem != null);
    expect(b.problem, ServerProblemKind.takenOver);
    expect(store().lastSeq(_me), 1);
    expect(b.canWrite, isFalse);
  });

  test('over the limit stops sending, with the reason', () async {
    store().appendLines(_me, [_line(_me, 1)]);
    server.refuse = (_) => {'error': 'over_limit', 'limit': 1, 'used': 1};
    final b = make();
    await b.pull();
    await _until(() => b.problem != null);
    expect(b.problem, ServerProblemKind.overLimit);
  });

  /// A file of [n] bytes in this device's folder, as `putBlob` leaves it.
  String file(int n, int seed) {
    final bytes = Uint8List.fromList(List.filled(n, seed));
    final h = c.sha256.convert(bytes).toString();
    store().writeBlob(h, bytes);
    return h;
  }

  test('one file too big for the server is held, and the rest goes on: the '
      'other files, the words, and what is typed after', () async {
    final big = file(500, 1), small = file(50, 2);
    server.maxFile = 100;
    store().appendLines(_me, [
      _line(_me, 1, op: 'blob.put', d: {'hash': 'sha256:$big', 'size': 500}),
      _line(_me, 2),
    ]);
    final b = make();
    await b.pull();
    await _until(() => server.lastSeq == 2);
    expect(b.problem, isNull);
    expect(server.uploads, [small]);
    expect(b.heldFiles, {big});
    store().appendLines(_me, [_line(_me, 3)]);
    await b.push();
    await _until(() => server.lastSeq == 3);
    // Not sent again with every edit.
    expect(server.tried.where((h) => h == big), hasLength(1));

    // Remembered: the next start knows the server lacks it, tries it again
    // with nothing new to send, and it goes up once the limit is raised.
    await b.stop();
    server.maxFile = null;
    final again = make();
    expect(again.heldFiles, {big});
    await again.pull();
    await _until(() => again.heldFiles.isEmpty);
    expect(server.files.keys, containsAll([big, small]));
    expect(ServerNotebookState.load(dir.path).held, isEmpty);
  });

  test('no room for a file: smaller ones still go, and no bigger one is '
      'sent only to be refused', () async {
    final sizes = {for (final n in [300, 400, 500, 20]) file(n, n % 251): n};
    server.room = 100;
    store().appendLines(_me, [_line(_me, 1)]);
    final b = make();
    await b.pull();
    await _until(() => server.lastSeq == 1);
    expect(b.problem, isNull);
    expect(server.uploads.map((h) => sizes[h]), [20]);
    expect(b.heldFiles.map((h) => sizes[h]).toSet(), {300, 400, 500});
    final order = [for (final h in server.tried) sizes[h]!]..remove(20);
    expect(order, orderedEquals([...order]..sort((x, y) => y - x)));
  });

  test('a recorder writing under another id sends nothing', () async {
    store().appendLines(_me, [_line(_me, 1)]);
    final b = make(own: _ann);
    await b.pull();
    await b.push();
    expect(server.pushes, isEmpty);
    expect(b.problem, ServerProblemKind.otherId);
  });

  test('read only: nothing is sent', () async {
    store().appendLines(_me, [_line(_me, 1)]);
    server.level = 'read';
    final b = make();
    await b.pull();
    await b.push();
    expect(server.pushes, isEmpty);
    expect(b.canWrite, isFalse);
  });

  test('access taken away: the connection stops and says why', () async {
    server.closeWith = 4403;
    final b = make();
    b.start();
    await _until(() => b.linkState == ServerLinkState.stopped);
    expect(b.problem, ServerProblemKind.noAccess);
  });

  test('pictures on demand are checked against their name', () async {
    final good = Uint8List.fromList([1, 2, 3]);
    final hash = c.sha256.convert(good).toString();
    final wrong = c.sha256.convert([9]).toString();
    server.files[hash] = good;
    server.files[wrong] = Uint8List.fromList([7, 7]);
    final b = make();
    var landed = 0;
    b.want(hash, () => landed++);
    b.want(wrong, () => landed++);
    await _until(() => landed == 1);
    expect(store().hasBlob(hash), isTrue);
    expect(store().hasBlob(wrong), isFalse);
  });

  // Review of 1.0.4 (17 Dec): sends that wait or fail are tried again, a bad
  // message closes its socket, and "sign everyone out" is not a lost notebook.

  test('busy or rate_limited: the batch is sent again without a new edit',
      () async {
    store().appendLines(_me, [_line(_me, 1)]);
    var refused = 0;
    server.refuse = (_) =>
        refused++ == 0 ? {'error': 'rate_limited', 'retryAfter': 1} : null;
    final b = make();
    await b.pull();
    await b.push();
    // No further push() from the app: the retry is the bridge's own.
    await _until(() => server.lastSeq == 1, tries: 2000);
    expect(refused, 2);
    expect(b.problem, isNull);
  });

  test('a push asked for during a reconnect still goes up', () async {
    store().appendLines(_me, [_line(_me, 1)]);
    final b = make();
    await b.pull();
    await _until(() => server.lastSeq == 1, tries: 2000);
    store().appendLines(_me, [_line(_me, 2)]);
    // This push waits out the two seconds between batches; the connection
    // drops and comes back while it waits.
    final first = b.push();
    await server.channels.first.close();
    await _until(() => server.channels.length >= 2 && server.hellos.length >= 2,
        tries: 2000);
    await first;
    await _until(() => server.lastSeq == 2, tries: 2000);
  });

  test('a message that cannot be read closes its socket before reconnecting',
      () async {
    final b = make();
    await b.pull();
    // A level that is not a string: handling it throws.
    server.channels.first.deliver({'t': 'access', 'level': 3});
    await _until(() => server.channels.length >= 2, tries: 2000);
    expect(server.channels.first.closeCode, isNotNull);
    expect(b.problem, isNull);
  });

  test('"sign everyone out" signs in again instead of stopping', () async {
    var dropped = 0;
    server.onDrop = () => dropped++;
    final b = make();
    await b.pull();
    final ch = server.channels.first;
    ch.deliver({'t': 'bye', 'reason': 'revoked'});
    await ch.close(4401);
    await _until(() => server.hellos.length >= 2, tries: 2000);
    expect(dropped, greaterThanOrEqualTo(1));
    expect(b.problem, isNull);
    expect(b.linkState, isNot(ServerLinkState.stopped));
    expect(b.readOnly, isFalse);
  });

  test('the server being updated: the app comes back after the wait and '
      'carries on, with nothing to fix on this device', () async {
    store().appendLines(_me, [_line(_me, 1)]);
    server.updating = true;
    final b = make();
    await b.pull();
    await _until(() => server.hellos.length >= 2, tries: 2000);
    await _until(() => server.lastSeq == 1, tries: 2000);
    expect(b.problem, isNull);
    expect(b.linkState, isNot(ServerLinkState.stopped));
  });

  group('a notebook moved here from a cloud folder this device wrote in', () {
    late int holds;
    late List<int> released;
    late bool holdSays;
    ServerBridge carryOn() => make(hold: () {
          holds++;
          return holdSays;
        }, release: (seq) async {
          released.add(seq);
        });
    setUp(() {
      holds = 0;
      released = [];
      holdSays = true;
      server.selfImported = true;
      server.carryOn = true;
      server.lastSeq = 4;
    });

    test('its earlier edits are written in as its own, and it carries on',
        () async {
      server.catchUp = [_batch(1, _me, 1, 3), _batch(2, _me, 4, 4)];
      final b = carryOn();
      await b.pull();
      await _until(() => released.isNotEmpty);
      expect(holds, 1);
      expect(released, [4]);
      expect(store().lastSeq(_me), 4);
      expect(b.problem, isNull);
      expect(b.state.adopted, 4);
      // The lines are the server's, byte for byte.
      expect(store().readDevice(_me).map((o) => o.seq), [1, 2, 3, 4]);
      // Typed here: seq 5 goes up.
      store().appendLines(_me, [_line(_me, 5)]);
      await b.push();
      await _until(() => server.lastSeq == 5);
      expect(server.pushes.single.h['firstSeq'], 5);
    });

    test('seqs missing inside a batch were missing when it moved: it carries on',
        () async {
      server.catchUp = [
        _batch(1, _me, 1, 4, without: const {1, 3}),
      ];
      final b = carryOn();
      await b.pull();
      await _until(() => released.isNotEmpty);
      expect(store().readDevice(_me).map((o) => o.seq), [2, 4]);
      expect(b.problem, isNull);
      expect(b.state.adopted, 4);
    });

    test('a gap in it: read-only with the moved banner, and nothing is sent',
        () async {
      server.catchUp = [_batch(1, _me, 1, 2), _batch(2, _me, 4, 4)];
      final b = carryOn();
      await b.pull();
      await _until(() => released.isNotEmpty);
      expect(store().lastSeq(_me), 2);
      expect(b.problem, ServerProblemKind.movedHere);
      expect(b.state.adopted, -1);
      expect(b.canWrite, isFalse);
      await b.push();
      expect(server.pushes, isEmpty);
    });

    test('something already typed here: not written over', () async {
      store().appendLines(_me, [_line(_me, 1)]);
      server.catchUp = [_batch(1, _me, 1, 4)];
      final b = carryOn();
      await b.pull();
      expect(holds, 0);
      expect(b.problem, ServerProblemKind.movedHere);
      expect(store().lastSeq(_me), 1);
      expect(server.pushes, isEmpty);
    });

    test('the app cannot hold its recorder off: read-only, moved banner',
        () async {
      holdSays = false;
      server.catchUp = [_batch(1, _me, 1, 4)];
      final b = carryOn();
      await b.pull();
      expect(holds, 1);
      expect(released, isEmpty);
      expect(b.problem, ServerProblemKind.movedHere);
      expect(store().lastSeq(_me), 0);
    });

    test('the server not allowing it: moved banner; not imported: taken over',
        () async {
      server.carryOn = false;
      final b = carryOn();
      await b.pull();
      expect(holds, 0);
      expect(b.problem, ServerProblemKind.movedHere);
      await b.stop();
      bridge = null;
      server.selfImported = false;
      final b2 = carryOn();
      await b2.pull();
      expect(b2.problem, ServerProblemKind.takenOver);
      expect(holds, 0);
    });

    test('already past some of it: reads everything again, then carries on',
        () async {
      ServerNotebookState.load(dir.path)
        ..epoch = 'e1'
        ..have = 2
        ..save();
      server.catchUp = [_batch(1, _me, 1, 3), _batch(2, _me, 4, 4)];
      final b = carryOn();
      await b.pull();
      await _until(() => released.isNotEmpty, tries: 2000);
      expect(server.hellos.length, greaterThanOrEqualTo(2));
      expect(server.hellos.last['have'] ?? 0, 0);
      expect(released, [4]);
      expect(store().lastSeq(_me), 4);
      expect(b.problem, isNull);
    });
  });
}
