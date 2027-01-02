/// **A notebook kept in step through an Openote Server** (spec 15;
/// docs/server/13-app-sync-plan.md §5 to §8).
///
/// The server's [NotebookBridge], beside [FolderBridge]: it keeps one live
/// connection while the notebook is open, writes what other devices sent into
/// the log folder through [ServerInbox], sends this device's own log lines as
/// batches, uploads the pictures those lines name first, and fetches pictures
/// on demand. Everything above it (reading logs, merging, pages) is the app's
/// ordinary sync, unchanged.
///
/// Fail safe throughout: when the bridge does not know something is right it
/// stops sending and says why ([problem]); nothing here deletes anything, and
/// everything this device wrote stays in its own log until the server has it.
library;

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show debugPrint, mapEquals, visibleForTesting;

import '../core/bytes.dart' show sha256Hex;
import 'folder_bridge.dart';
import 'op.dart';
import 'op_log.dart';
import 'server_account.dart';
import 'server_client.dart';
import 'server_inbox.dart';
import 'server_wire.dart';
import 'server_presence.dart';

/// What the bridge needs from a server: [ServerAccount] and its client in the
/// app, a fake in tests.
abstract interface class ServerLink {
  /// Signed in, with a token that will last a while. Throws [ServerProblem].
  Future<void> ensureSession();

  /// The token was refused: the next [ensureSession] signs in again.
  void dropSession();
  Future<LiveChannel> live(String nb);
  Future<List<String>> missing(String nb, List<String> ids);
  Future<List<String>> letGoNow(
      String nb, List<String> ids, String epoch, int pos);
  Future<void> putFile(String nb, String id, Uint8List bytes,
      {required String mime});
  Future<Uint8List?> getFile(String nb, String id);
  Future<Uint8List> segment(String url);
}

/// What a link adds where answers can be written straight to a file.
abstract interface class ServerLinkDownloads {
  bool get canDownload;

  /// True when saved to [toPath], false when the server has no such file.
  Future<bool> getFileTo(String nb, String id, String toPath);
}

/// [ServerLink] over a [ServerAccount].
class AccountLink implements ServerLink, ServerLinkDownloads {
  AccountLink(this.account);
  final ServerAccount account;
  ServerClient get _c => account.client;

  @override
  Future<void> ensureSession() => account.ensureSession();
  @override
  void dropSession() => account.session = null;
  @override
  Future<LiveChannel> live(String nb) => _c.live(nb);
  @override
  Future<List<String>> missing(String nb, List<String> ids) =>
      _c.missing(nb, ids);
  @override
  Future<List<String>> letGoNow(
          String nb, List<String> ids, String epoch, int pos) =>
      _c.letGoNow(nb, ids, epoch, pos);
  @override
  Future<void> putFile(String nb, String id, Uint8List bytes,
      {required String mime}) async {
    if (bytes.length <= WireLimits.singleUpload) {
      return _c.putFile(nb, id, bytes, mime: mime);
    }
    return _c.putLargeFile(nb, id, bytes.length,
        mime: mime,
        read: (o, n) async => Uint8List.sublistView(bytes, o, o + n));
  }

  @override
  Future<Uint8List?> getFile(String nb, String id) => _c.getFile(nb, id);
  @override
  bool get canDownload => _c.canDownload;
  @override
  Future<bool> getFileTo(String nb, String id, String toPath) =>
      _c.getFileTo(nb, id, toPath);
  @override
  Future<Uint8List> segment(String url) => _c.segment(url);
}

/// Where the connection stands, for the sync dot and Details.
enum ServerLinkState {
  /// Not started, or stopped because the notebook closed.
  idle,
  connecting,
  connected,

  /// Not reached for 15 seconds or more; still trying.
  offline,

  /// Stopped for good until something changes: see [ServerBridge.problem].
  stopped,
}

/// Why sending (or the whole connection) stopped. The app words each one.
enum ServerProblemKind {
  /// Another install writes under this device's id, or this device's log is
  /// behind what the server holds of it.
  takenOver,

  /// The recorder writes under an id that is not the one this device joined
  /// with (`DeviceIdentity` forked).
  otherId,

  /// The person's or the server's storage limit. One file that does not fit
  /// is not this: see [ServerBridge.heldFiles].
  overLimit,

  /// Access was taken away, the device was signed out, or the notebook is
  /// gone.
  noAccess,

  /// This app is too old for the server.
  update,

  /// The notebook moved here from a cloud folder this device had written in,
  /// and the server holds this device's earlier edits in a way it cannot
  /// carry on (imported by someone else, or with a gap): read-only here.
  movedHere,

  /// The server moved.
  moved,

  /// The key is gone from this device's credential store.
  noKey,
}

class ServerBridge implements NotebookBridge {
  ServerBridge({
    required this.link,
    required this.notebook,
    required String logDirPath,
    required this.serverDevice,
    required this.ownDevice,
    this.onArrived,
    this.onChanged,
    this.onPresence,
    this.holdOwnLog,
    this.releaseOwnLog,
    @visibleForTesting Duration Function(int attempt, int? retryAfter)? wait,
    @visibleForTesting Duration ackTimeout = const Duration(seconds: 30),
  })  : inbox = ServerInbox(logDirPath, self: serverDevice),
        _wait = wait ??
            ((n, r) => reconnectWait(n, retryAfter: r, random: Random())),
        _ackTimeout = ackTimeout;

  final ServerLink link;

  /// The notebook's id on the server.
  final String notebook;

  /// The device id this device joined the server with.
  final String serverDevice;

  /// The id the app's recorder writes this device's log under. Normally the
  /// same as [serverDevice]; when it is not, nothing is sent (plan §6.7).
  final String Function() ownDevice;

  /// Other devices' work was written into the log folder: pull it in.
  final void Function()? onArrived;

  /// The connection's state or [problem] changed.
  final void Function()? onChanged;

  /// Someone else moved, arrived or left ([others]).
  final void Function()? onPresence;

  /// Everyone else on this notebook now, by device (spec 15 §10). Only what
  /// the server lets this person see; never stored.
  Map<String, Presence> get others => Map.unmodifiable(_others);
  final Map<String, Presence> _others = {};

  /// Names by device, from the welcome: a `here` from an older server has
  /// no name of its own.
  final Map<String, String> _names = {};

  /// The person's name a device belongs to, from the welcome.
  String? personNameOf(String device) => _names[device];

  late final HereSender _here = HereSender((m) {
    final ch = _ch;
    if (ch == null || !_welcomed) return false;
    ch.send(m);
    return true;
  });

  /// This device is here now: sent at the pace the spec allows.
  void here(HereNow now) => _here.here(now);

  /// This device left the notebook's pages.
  void away() => _here.away();

  void _clearOthers() {
    if (_others.isEmpty) return;
    _others.clear();
    onPresence?.call();
  }

  /// Stop the app writing this device's log (no recorder open on it), so
  /// the server's imported copy can be written in as this device's own.
  /// Returns false when that is not safe now: something was written here.
  /// Without it, an imported copy is never taken over.
  final bool Function()? holdOwnLog;

  /// Let the app write this device's log again: it now ends at [seq], and
  /// what came from the server is not in the notebook's pages yet.
  final Future<void> Function(int seq)? releaseOwnLog;

  final ServerInbox inbox;
  final Duration Function(int attempt, int? retryAfter) _wait;
  final Duration _ackTimeout;

  OpLogStore get store => inbox.store;
  ServerNotebookState get state => inbox.state;

  ServerLinkState _link = ServerLinkState.idle;
  ServerLinkState get linkState => _link;
  ServerProblemKind? _problem;

  /// Why sending or the connection stopped, or null.
  ServerProblemKind? get problem => _problem;

  /// Whether this device may write here now (level, notebook state, and
  /// nothing has stopped sending).
  bool get canWrite =>
      _problem == null &&
      (state.level == 'write' || state.level == 'manage') &&
      (state.state == 'active' ||
          (state.state == 'paused' && state.level == 'manage'));

  /// Whether the app should treat the notebook as read-only: the person may
  /// only read it, it is paused or archived, or what this device would write
  /// could not be sent without two writers in one log. Over a limit is not
  /// read-only: the writing stays on this device until there is room.
  bool get readOnly =>
      !(state.level == 'write' || state.level == 'manage') ||
      state.state == 'archived' ||
      state.state == 'deleted' ||
      (state.state == 'paused' && state.level != 'manage') ||
      _problem == ServerProblemKind.takenOver ||
      _problem == ServerProblemKind.movedHere ||
      _problem == ServerProblemKind.otherId ||
      _problem == ServerProblemKind.noAccess;

  // ── The connection ────────────────────────────────────────────────────────

  LiveChannel? _ch;
  bool _running = false;
  bool _welcomed = false;
  Completer<void>? _caughtUp = Completer<void>();
  Timer? _offlineTimer;
  Timer? _wakeTimer;
  int _sendEvery = 2000;

  /// The server says no other device has this notebook open, so its slow pace
  /// is only to save work: what waits may go sooner ([_keepPace]).
  bool _alone = false;

  void _setPace(Map<String, dynamic> h) {
    _sendEvery = _paceFrom(h);
    _alone = h['alone'] == true;
    _wakePace();
  }

  /// The server's pace, kept to what the protocol allows: never faster than
  /// [kFastestSend] (a server may ask for half a second while someone types,
  /// spec 15 §6.4), never slower than ten seconds. Two seconds until it says.
  static int _paceFrom(Map<String, dynamic> h) =>
      (h['sendEvery'] as int? ?? 2000).clamp(kFastestSend, 10000);

  /// The shortest gap between two pushes this app keeps to, whatever a
  /// server says. Servers allow five pushes in two seconds.
  static const int kFastestSend = 500;
  Completer<void>? _stopWait;

  /// A send the server asked to wait for (busy, rate_limited) or one that
  /// failed part way: tried again without waiting for the next edit.
  Timer? _retryTimer;

  /// Which run of the connection loop is current: a stop and a quick start
  /// must not leave two loops running.
  int _gen = 0;

  /// Open the live connection and keep it open (reconnecting with waits)
  /// until [stop]. Safe to call again.
  void start() {
    if (_link == ServerLinkState.stopped) return;
    // A stop is still sending what is left: carry on once it is done. Starting
    // now would be ignored (it is still "running") and the stop would then
    // leave the notebook closed for good.
    if (_stopping != null) {
      _startAfterStop = true;
      return;
    }
    if (_running) return;
    _running = true;
    unsentAtStop = false;
    unawaited(_run(++_gen));
  }

  /// True when the connection was closed with changes the server does not
  /// hold yet. The sync dot must not say synced for it (it is sent next time
  /// the notebook is opened).
  bool unsentAtStop = false;

  /// Close the connection. What was received is on disk; what was not sent
  /// is in this device's log, sent next time.
  Future<void> stop() {
    _startAfterStop = false;
    return _stopping ??= _stop().whenComplete(() {
      _stopping = null;
      if (_startAfterStop) {
        _startAfterStop = false;
        start();
      }
    });
  }

  Future<void>? _stopping;
  bool _startAfterStop = false;

  /// Sends everything there is now, for closing the notebook or the app: also
  /// what a push that is running waits to send, or came after it read.
  Future<PushReport> sendAll() async {
    while (_pushing) {
      _hurryNow();
      await _sending;
    }
    final last = push();
    _hurryNow();
    return last;
  }

  Future<void> _stop() async {
    // Send what is left first, so closing a notebook straight after typing
    // does not leave the last edits on this device only. Bounded: a dead
    // connection must not hold the switch up.
    if (_running && _welcomed && canWrite) {
      try {
        await sendAll().timeout(const Duration(seconds: 5));
      } catch (_) {/* what is left is sent next time; the dot says so */}
    }
    try {
      unsentAtStop =
          (await _ownAfter(_welcomed ? _sent : state.sent)).isNotEmpty;
    } catch (_) {
      unsentAtStop = true; // unsure is not "synced"
    }
    _running = false;
    _gen++;
    // Closed: what the server held and "caught up" are not known again until
    // the next welcome, so a later wait for them waits for a real answer.
    _welcomed = false;
    _caughtUp ??= Completer<void>();
    _adoptCutShort();
    unawaited(_release(store.lastSeq(serverDevice)));
    final w = _stopWait;
    if (w != null && !w.isCompleted) w.complete();
    _offlineTimer?.cancel();
    _wakeTimer?.cancel();
    _retryTimer?.cancel();
    _limitTimer?.cancel();
    _heldTimer?.cancel();
    await _ch?.close();
    _ch = null;
    _here.away();
    _clearOthers();
    if (_link != ServerLinkState.stopped) _set(ServerLinkState.idle);
  }

  void _set(ServerLinkState s) {
    if (_link == s) return;
    _link = s;
    onChanged?.call();
  }

  void _stopFor(ServerProblemKind why) {
    _problem = why;
    _running = false;
    _set(ServerLinkState.stopped);
    unawaited(_ch?.close());
  }

  Future<void> _run(int gen) async {
    var attempt = 0;
    _set(ServerLinkState.connecting);
    _offlineTimer = Timer(const Duration(seconds: 15), () {
      if (_link == ServerLinkState.connecting) _set(ServerLinkState.offline);
    });
    var signedInAgain = false;
    while (_running && gen == _gen) {
      int? retryAfter;
      LiveChannel? opened;
      DateTime? openedAt;
      try {
        await link.ensureSession();
        final ch = await link.live(notebook);
        if (!_running || gen != _gen) {
          await ch.close();
          break;
        }
        opened = ch;
        openedAt = DateTime.now();
        _ch = ch;
        _welcomed = false;
        ch.send({
          't': 'hello',
          'have': state.have,
          'epoch': state.epoch,
          // Presence: other people's carets and pointers (style guide §7m).
          'live': true,
        });
        await for (final f in ch.messages) {
          final r = await _onMessage(f);
          if (r != null) retryAfter = r;
        }
        _adoptCutShort();
        _ch = null;
        _clearOthers();
        _failPending();
        switch (ch.closeCode) {
          case 4401:
            // The token was refused: sign in once more, then give up.
            link.dropSession();
            if (signedInAgain) _stopFor(ServerProblemKind.noAccess);
            signedInAgain = true;
          case 4403 || 4404:
            _stopFor(ServerProblemKind.noAccess);
        }
      } on ServerProblem catch (e) {
        retryAfter = e.retryAfter;
        switch (e.code) {
          case 'no_key':
            _stopFor(ServerProblemKind.noKey);
          case 'upgrade_required':
            _stopFor(ServerProblemKind.update);
          case 'moved' || 'org_moved':
            _stopFor(ServerProblemKind.moved);
          case 'device_revoked' ||
                'person_suspended' ||
                'unknown_device' ||
                'wrong_server':
            _stopFor(ServerProblemKind.noAccess);
        }
      } on Object catch (e) {
        debugPrint('[openote/server] connection: $e');
      }
      // A message that could not be handled ends the loop above with the
      // socket still open: close it, or every retry leaves one more behind.
      if (opened != null && _ch == opened) {
        try {
          await opened.close(4000);
        } on Object catch (_) {}
      }
      // Start the waits again only after a connection that stayed up: a
      // server that answers and then drops at once must not be called back
      // every second. The same for the one fresh sign-in a refused token
      // gets: a second refusal much later is a new one.
      if (openedAt != null &&
          DateTime.now().difference(openedAt) >= const Duration(seconds: 30)) {
        attempt = 0;
        signedInAgain = false;
      }
      if (gen != _gen) break;
      _ch = null;
      _failPending();
      if (!_running) break;
      if (_link == ServerLinkState.connected) {
        _set(ServerLinkState.connecting);
        _offlineTimer?.cancel();
        _offlineTimer = Timer(const Duration(seconds: 15), () {
          if (_link == ServerLinkState.connecting) {
            _set(ServerLinkState.offline);
          }
        });
      }
      final w = _wait(attempt++, retryAfter);
      _stopWait = Completer<void>();
      await Future.any([Future<void>.delayed(w), _stopWait!.future]);
      _stopWait = null;
    }
  }

  /// Resolves once the first catch-up of this connection is in the log
  /// folder, or after [timeout]. For opening a notebook that is new here.
  Future<void> caughtUp({Duration timeout = const Duration(seconds: 20)}) {
    final c = _caughtUp;
    if (c == null) return Future.value();
    return c.future.timeout(timeout, onTimeout: () {});
  }

  /// One message. Returns a `retryAfter` when the server asked for a wait.
  Future<int?> _onMessage(Frame f) async {
    final h = f.header;
    switch (f.type) {
      case 'welcome':
        // The first read of this device's own log after a start is the slow one; it is done away from
        // the screen, so the sync below finds the answer ready.
        final gen = _gen;
        await store.primeLastSeq(serverDevice);
        if (gen != _gen || !_running) return null;
        final r = inbox.welcome(h);
        _setPace(h);
        _welcomed = true;
        _offlineTimer?.cancel();
        _set(ServerLinkState.connected);
        _caughtUp ??= Completer<void>();
        _names
          ..clear()
          ..addAll({
            for (final p in (h['people'] as List? ?? const []))
              if (p is Map && p['device'] is String && p['name'] is String)
                p['device'] as String: p['name'] as String
          });
        _afterWelcome(r);
        _here.connected();
      case 'batch':
        if (inbox.batch(f)) _wakeSoon();
      case 'segment':
        await _segment(h);
      case 'device':
        if (inbox.device(h)) _wakeSoon();
      case 'caughtUp':
        if (inbox.adopting) await _adoptDone();
        inbox.caughtUp();
        _wake();
        final c = _caughtUp;
        _caughtUp = null;
        if (c != null && !c.isCompleted) c.complete();
      case 'ack' || 'nack':
        _answered(h);
      case 'access':
        state.level = h['level'] as String? ?? state.level;
        state.save();
        if (state.level == 'none') _stopFor(ServerProblemKind.noAccess);
        onChanged?.call();
      case 'state':
        state.state = h['state'] as String? ?? state.state;
        state.save();
        if (state.state == 'deleted') _stopFor(ServerProblemKind.noAccess);
        onChanged?.call();
      case 'pace':
        _setPace(h);
      case 'bye':
        final reason = h['reason'];
        // "Sign everyone out" ends this token, not this device: the close
        // that follows (4401) signs in again with the device key, and a
        // device that really was revoked is refused at that sign-in.
        if (reason == 'revoked') link.dropSession();
        if (reason == 'moved') _stopFor(ServerProblemKind.moved);
        // `update`: the server itself is being updated. Come back after the
        // wait it gives (spec 03 §5), never a reason to stop: it is not this
        // app that is too old (that is `upgrade_required`).
        if (reason == 'update') return h['retryAfter'] as int? ?? 30;
        return h['retryAfter'] as int?;
      case 'here':
        final d = h['device'];
        if (d is! String || d == serverDevice) break;
        final now = DateTime.now();
        final p = Presence.fromMessage(h, knownName: _names[d], now: now);
        if (p == null) break;
        final was = _others[d];
        // A repeat in the same place is not a move: it keeps the time, so
        // the name tag still fades (style guide §7m).
        _others[d] = was != null && was.samePlace(p)
            ? Presence.fromMessage(h, knownName: _names[d], now: was.at)!
            : p;
        onPresence?.call();
      case 'gone':
        if (_others.remove(h['device']) != null) onPresence?.call();
      case 'log.withdrawn':
        // Not acted on in this step (plan §5.8): nothing is deleted until the
        // erase flow and its rebuild are built and tested.
        debugPrint('[openote/server] a log was withdrawn: ${h['log']}');
      case 'error':
        debugPrint('[openote/server] refused: ${h['error']}');
    }
    return null;
  }

  Future<void> _segment(Map<String, dynamic> h) async {
    final url = h['url'];
    final digest = h['digest'];
    if (url is! String || digest is! String) return;
    final frames = decodeSegment(await link.segment(url), digest);
    var any = false;
    for (final b in frames) {
      if (inbox.batch(b)) any = true;
    }
    if (any) _wakeSoon();
  }

  void _wake() {
    _wakeTimer?.cancel();
    inbox.save();
    onArrived?.call();
  }

  /// A burst of batches is one pull, not one per batch.
  void _wakeSoon() {
    _wakeTimer?.cancel();
    _wakeTimer = Timer(const Duration(milliseconds: 300), _wake);
  }

  /// The seq this device's own log should reach from the server's imported
  /// copy, while [ServerInbox.adopting].
  int _adoptTo = 0;

  /// Tell the server to drop its copy of files deleted here on purpose.
  /// Kept and tried again on the next connection when the server cannot be
  /// reached; forgotten once it has answered, whatever it let go (it leaves a
  /// file a later edit still uses).
  Future<void> dropFromServer(Iterable<String> hashes) async {
    state.dropLater.addAll(hashes);
    if (hashes.isNotEmpty) state.save();
    await _sendDrops();
  }

  bool _dropping = false;
  Future<void> _sendDrops() async {
    if (_dropping || state.dropLater.isEmpty) return;
    final epoch = state.epoch;
    if (epoch == null) return;
    _dropping = true;
    try {
      final ids = state.dropLater.toList();
      await link.ensureSession();
      for (var i = 0; i < ids.length; i += 500) {
        final slice = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
        await link.letGoNow(notebook, slice, epoch, state.have);
        state.dropLater.removeAll(slice);
        state.save();
      }
    } catch (_) {
      // Out of reach or refused: stays listed, tried again after the next
      // welcome.
    } finally {
      _dropping = false;
    }
  }

  void _afterWelcome(WelcomeResult r) {
    unawaited(_sendDrops());
    final local = store.lastSeq(serverDevice);
    if (r.serverSeq > local && _mayAdopt(r, local)) {
      // **A notebook moved here from a cloud folder** this device had written
      // in: the server holds this device's earlier edits as imported, and
      // lets it carry that log on. Written in as this device's own, checked
      // op by op, before anything is typed (read-only until then).
      if (state.have > 0) {
        // Its batches went by unwritten: read everything again (the rest is
        // skipped as already here). Nothing more from this connection.
        inbox.restartFromZero();
        unawaited(_ch?.close(4000));
      } else {
        inbox.startAdopting();
        _adoptTo = r.serverSeq;
      }
      _problem = ServerProblemKind.takenOver;
      onChanged?.call();
      _sent = r.serverSeq;
      return;
    }
    if (r.serverSeq > local) {
      // The server holds more of this device's log than this device does:
      // another install writes under this id, or this one lost its log, or
      // it came in with a notebook moved from a cloud folder. Sending more
      // would interleave two writers in one log.
      _problem = inbox.selfImported
          ? ServerProblemKind.movedHere
          : ServerProblemKind.takenOver;
      onChanged?.call();
    }
    _sent = r.serverSeq;
    state.sent = r.serverSeq;
    state.save();
    unawaited(push());
  }

  /// Whether this device's own log may be written from the server's
  /// imported copy now: the server allows it, everything here came that way
  /// (nothing typed), it has not stopped at a gap before, and the app's
  /// recorder is held off it.
  bool _mayAdopt(WelcomeResult r, int local) {
    if (!r.carryOn || state.adopted < 0 || local != state.adopted) return false;
    if (holdOwnLog == null || releaseOwnLog == null) return false;
    if (ownDevice() != serverDevice) return false;
    if (_holding) return true;
    if (!holdOwnLog!()) return false;
    _holding = true;
    return true;
  }

  /// [holdOwnLog] said yes and [releaseOwnLog] has not been called yet.
  bool _holding = false;

  /// The first catch-up of an adopting connection is in: carry on if this
  /// device's log is all here, or stay read-only for good if not.
  Future<void> _adoptDone() async {
    inbox.adopting = false;
    final got = store.lastSeq(serverDevice);
    final whole = !inbox.adoptHeld && got == _adoptTo;
    state.adopted = whole ? got : -1;
    if (whole) state.sent = got;
    state.save();
    await _release(got);
    if (whole) {
      _problem = null;
      onChanged?.call();
      unawaited(push());
    } else {
      debugPrint('[openote/server] own log stopped at $got of $_adoptTo');
      _problem = ServerProblemKind.movedHere;
      onChanged?.call();
    }
  }

  Future<void> _release(int seq) async {
    if (!_holding) return;
    _holding = false;
    try {
      await releaseOwnLog?.call(seq);
    } on Object catch (e) {
      debugPrint('[openote/server] after writing in this device\'s log: $e');
    }
  }

  /// A connection that ended part way through [ServerInbox.adopting]: what
  /// came in is this device's and stays; the next connection goes on from it.
  void _adoptCutShort() {
    if (!inbox.adopting) return;
    inbox.adopting = false;
    if (!inbox.adoptHeld) {
      state.adopted = store.lastSeq(serverDevice);
      state.save();
    }
  }

  // ── Sending ───────────────────────────────────────────────────────────────

  /// The highest seq of this device's log the server holds.
  int _sent = 0;
  bool _pushing = false;

  /// A push was asked for while one was running: the running one looks once
  /// more before it stops, so the last words typed are not left behind, and
  /// one that ended early (a reconnect during a send) runs again.
  bool _pushAgain = false;

  /// Since the last batch went out; null before the first. Not the time of
  /// day, which a person may change.
  Stopwatch? _lastPush;

  /// The push that is running, for [_stop] to wait for.
  Future<PushReport>? _sending;

  /// The notebook is being closed or the app left: what waits goes now.
  bool _hurry = false;
  Completer<void>? _paceWait;

  void _wakePace() {
    final w = _paceWait;
    if (w != null && !w.isCompleted) w.complete();
  }

  void _hurryNow() {
    if (!_pushing) return;
    _hurry = true;
    _wakePace();
  }

  /// Waits until the next batch may go (spec 15 §6.4), or sooner when the
  /// pace changes meanwhile: someone opened this notebook, or it is being
  /// closed. [more]: this is not all there is to send. Returns whether it
  /// waited at all.
  Future<bool> _keepPace(LiveChannel ch, {required bool more}) async {
    var waited = false;
    while (_ch == ch) {
      final every =
          _alone && (_hurry || more) ? kFastestSend : _sendEvery;
      final left = every - (_lastPush?.elapsedMilliseconds ?? every);
      if (left <= 0) break;
      waited = true;
      final w = _paceWait = Completer<void>();
      final t = Timer(Duration(milliseconds: left), _wakePace);
      await w.future;
      t.cancel();
      _paceWait = null;
    }
    return waited;
  }
  int _ref = 0;
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};

  /// Where the last read of this device's log ended: offset, seq and lamport
  /// of the last op read, checked before it is trusted.
  ResumeHintOwn? _hint;

  /// Pictures the server is known to have.
  final Set<String> _serverHas = {};

  void _answered(Map<String, dynamic> h) {
    final c = _pending.remove(h['ref']);
    if (c != null && !c.isCompleted) c.complete(h);
  }

  void _failPending() {
    _wakePace(); // the connection it waits for is gone
    for (final c in _pending.values) {
      if (!c.isCompleted) c.completeError(ServerProblem('offline'));
    }
    _pending.clear();
  }

  @override
  Future<PushReport> push() {
    if (_pushing) {
      _pushAgain = true;
      return Future.value(PushReport());
    }
    return _sending = _push();
  }

  Future<PushReport> _push() async {
    final report = PushReport();
    final ch = _ch;
    if (ch == null || !_welcomed || !canWrite) return report;
    if (ownDevice() != serverDevice) {
      _problem = ServerProblemKind.otherId;
      onChanged?.call();
      return report;
    }
    _pushing = true;
    final sw = Stopwatch()..start();
    try {
      if (_heldDue) report.blobs += await _uploadPictures(const []);
      while (_ch == ch && canWrite) {
        _pushAgain = false;
        var ops = await _ownAfter(_sent);
        if (ops.isNotEmpty &&
            await _keepPace(ch, more: groupOps(ops).length < ops.length)) {
          // What was typed during the wait goes along.
          if (_ch != ch) break;
          _pushAgain = false;
          ops = await _ownAfter(_sent);
        }
        if (ops.isEmpty) {
          // A push asked for since the read began may have saved more.
          if (_pushAgain) continue;
          break;
        }
        if (ops.first.seq != _sent + 1) {
          // A hole in this device's own log after what the server holds:
          // nothing to send that the server would take.
          _problem = ServerProblemKind.takenOver;
          onChanged?.call();
          break;
        }
        final group = groupOps(ops);
        report.blobs += await _uploadPictures(group);
        if (_ch != ch) break;
        final ok = await _send(ch, group);
        if (!ok) break;
        report.logSent = true;
      }
    } on ServerProblem catch (e) {
      if (!e.offline) {
        debugPrint('[openote/server] send: $e');
        // A picture that did not go up, or a refusal that is not about this
        // device: try again soon rather than at the next edit.
        _retrySoon(e.retryAfter);
      }
    } finally {
      _pushing = false;
      _hurry = false;
      report.milliseconds = sw.elapsedMilliseconds;
    }
    if (_pushAgain) {
      _pushAgain = false;
      if (_ch != null) unawaited(push());
    }
    return report;
  }

  /// This device's ops after [seq], read from where the last read ended when
  /// that is still the same op.
  Future<List<Op>> _ownAfter(int seq) async {
    final own = serverDevice;
    var from = 0;
    final h = _hint;
    if (h != null && h.seq <= seq) {
      final at = store.opEndingAt(own, h.offset);
      if (at != null && at.seq == h.seq && at.lamport == h.lamport) {
        from = h.offset;
      }
    }
    // Only the ops past [seq] are kept, so a long log is never held whole.
    final r = await store.readDeviceFrom(own, from,
        withEnds: true,
        keep: (op) => op.seq > seq,
        dropped: (op, end) =>
            _hint = (offset: end, seq: op.seq, lamport: op.lamport));
    return r.ops;
  }

  /// Every picture this notebook has that the server lacks, sent before the
  /// ops that go with it: see [sendPictures].
  ///
  /// **A file the server will not take is held, and the rest goes on.** One
  /// video too big for the server used to stop every word typed after it.
  /// Held files are tried again every half hour (space freed, a limit
  /// raised), and the first time after a start.
  Future<int> _uploadPictures(List<Op> ops) async {
    final again = _heldDue;
    if (again) _heldTried = DateTime.now();
    final before = {...state.held};
    final held = again ? <String, String>{} : {...before};
    try {
      return await sendPictures(store, notebook,
          missing: link.missing,
          putFile: link.putFile,
          mimes: picturesIn(ops),
          known: _serverHas,
          held: held);
    } catch (_) {
      // Cut short: the ones not reached are still held.
      for (final e in before.entries) {
        if (!_serverHas.contains(e.key)) held.putIfAbsent(e.key, () => e.value);
      }
      rethrow;
    } finally {
      if (!mapEquals(before, held)) {
        state.held = held;
        state.save();
        onChanged?.call();
      }
      if (held.isNotEmpty) {
        _heldTried ??= DateTime.now();
        _heldTimer?.cancel();
        _heldTimer = Timer(_heldWait, () => unawaited(push()));
      }
    }
  }

  static const _heldWait = Duration(minutes: 30);
  DateTime? _heldTried;
  Timer? _heldTimer;

  bool get _heldDue {
    if (state.held.isEmpty) return false;
    final t = _heldTried;
    return t == null || DateTime.now().difference(t) >= _heldWait;
  }

  /// Files on this device that the server would not take, by hash. Everything
  /// else is still sent.
  Set<String> get heldFiles => state.held.keys.toSet();

  void _stopSending(ServerProblemKind why) {
    _problem = why;
    onChanged?.call();
    // A full server may have room later (space freed, a limit raised): try
    // again every half hour instead of waiting for the app to restart.
    if (why == ServerProblemKind.overLimit) {
      _limitTimer?.cancel();
      _limitTimer = Timer(const Duration(minutes: 30), () {
        if (_problem != ServerProblemKind.overLimit) return;
        _problem = null;
        onChanged?.call();
        unawaited(push());
      });
    }
  }

  Timer? _limitTimer;

  /// One batch, and its answer. Returns whether it was stored.
  Future<bool> _send(LiveChannel ch, List<Op> ops) async {
    final b = encodeBatch([for (final o in ops) o.line]);
    if (b.body.length > WireLimits.batchBody) {
      // One op over the limit even deflated: the server cannot take it.
      _stopSending(ServerProblemKind.overLimit);
      return false;
    }
    final ref = ++_ref;
    final answer = Completer<Map<String, dynamic>>();
    _pending[ref] = answer;
    _lastPush = Stopwatch()..start();
    ch.sendFrame({
      't': 'push',
      'ref': ref,
      'log': serverDevice,
      'firstSeq': ops.first.seq,
      'lastSeq': ops.last.seq,
      'codec': b.codec,
      'digest': b.digest,
      'refs': picturesIn(ops).keys.toList(),
      'keyId': null,
      'nonce': null,
      'import': false,
    }, b.body);
    final Map<String, dynamic> a;
    try {
      a = await answer.future.timeout(_ackTimeout);
    } on TimeoutException {
      _pending.remove(ref);
      // No answer: the connection is not working. Closing it resends from
      // what the server says it holds when it opens again.
      unawaited(ch.close(4000));
      return false;
    }
    if (a['t'] == 'ack') {
      _sent = ops.last.seq;
      state.sent = _sent;
      state.save();
      return true;
    }
    switch (a['error']) {
      case 'seq_conflict':
        _stopSending(ServerProblemKind.takenOver);
      case 'over_limit' || 'file_too_large' || 'too_large':
        _stopSending(ServerProblemKind.overLimit);
      case 'forbidden':
        onChanged?.call(); // the level changed; `access` says to what
      default:
        // busy, rate_limited: wait as asked, then try again.
        debugPrint('[openote/server] push refused: ${a['error']}');
        _retrySoon((a['retryAfter'] as num?)?.toInt());
    }
    return false;
  }

  void _retrySoon(int? seconds) {
    if (!_running) return;
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: (seconds ?? 5).clamp(1, 300)), () {
      if (_running) unawaited(push());
    });
  }

  /// When this device's document changed, send it (spec 15 §7.5).
  Future<void> sendDeviceDoc(Map<String, dynamic> doc) async {
    final ch = _ch;
    if (ch == null || !_welcomed) return;
    ch.send({'t': 'device.put', 'ref': ++_ref, 'doc': doc});
  }

  /// **Whether everything written on this device is on the server**, for
  /// Remove from this device: connects, sends what is left when it may, and
  /// answers true only when the server has said it holds every op of this
  /// device's log. Unsure (offline, read-only with ops left, still sending)
  /// is false, so nothing is removed on a guess.
  Future<bool> everythingSent() async {
    start();
    await caughtUp(timeout: const Duration(seconds: 10));
    // A send already going out answers a new push at once without waiting
    // for it, so wait for it to finish and look again (bounded).
    final until = DateTime.now().add(const Duration(seconds: 10));
    while (true) {
      while (_pushing && DateTime.now().isBefore(until)) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
      if (_welcomed && canWrite) await push();
      final held = _welcomed ? _sent : state.sent;
      final left = await _ownAfter(held);
      if (left.isEmpty) return true;
      if (!_pushing || !DateTime.now().isBefore(until)) return false;
    }
  }

  // ── Receiving, for the app ────────────────────────────────────────────────

  /// Starts the connection if it is not running, and waits a little for the
  /// first catch-up so a notebook opened now shows what is already there.
  /// Everything after that arrives on its own and calls [onArrived].
  @override
  Future<PullReport> pull({bool includeOwn = false}) async {
    final sw = Stopwatch()..start();
    start();
    await caughtUp(timeout: const Duration(seconds: 10));
    return PullReport(milliseconds: sw.elapsedMilliseconds);
  }

  // ── Pictures ──────────────────────────────────────────────────────────────

  /// A picture the server does not have yet (its writer has not sent it)
  /// is asked for again after ten seconds, not at every redraw.
  late final BlobFetchQueue _pictures = BlobFetchQueue(
      fetch: _fetch, has: store.hasBlob, retry: const Duration(seconds: 10));

  @override
  void want(String hash, void Function() arrived) =>
      _pictures.want(hash, arrived);

  Future<bool> _fetch(String hash) async {
    final ServerLinkDownloads? l =
        link is ServerLinkDownloads ? link as ServerLinkDownloads : null;
    if (l != null && l.canDownload) {
      // Written to a file as it arrives and checked from there, so a large
      // file is never held in memory and no size limit on answers reaches it.
      final part = store.downloadTarget(hash);
      if (part == null) return true;
      if (!await l.getFileTo(notebook, hash, part.path)) {
        throw ServerProblem('not_found', status: 404);
      }
      if (!await store.takeDownloadedBlob(hash, part)) {
        throw StateError('picture $hash did not match its name');
      }
      return true;
    }
    final bytes = await link.getFile(notebook, hash);
    if (bytes == null) throw ServerProblem('not_found', status: 404);
    if (sha256Hex(bytes) != hash) {
      throw StateError('picture $hash did not match its name');
    }
    store.writeBlob(hash, bytes);
    return true;
  }
}

/// Where a read of this device's own log ended.
typedef ResumeHintOwn = ({int offset, int seq, int lamport});

/// The first batch of [ops]: at most 10,000 ops and about 900 KiB of lines
/// (deflated, well under the 1 MiB a batch may be), always at least one.
List<Op> groupOps(List<Op> ops) {
  final out = <Op>[];
  var bytes = 0;
  for (final op in ops) {
    final n = op.line.length + 1;
    if (out.isNotEmpty &&
        (out.length >= WireLimits.opsPerBatch || bytes + n > 900 * 1024)) {
      break;
    }
    out.add(op);
    bytes += n;
  }
  return out;
}

/// The pictures the `blob.put` ops in [ops] name, with their types.
Map<String, String> picturesIn(List<Op> ops) {
  final out = <String, String>{};
  for (final op in ops) {
    if (op.kind != OpKind.blobPut) continue;
    final d = op.data;
    if (d is! Map) continue;
    final hash = d['hash'];
    final bare = hash is String ? hash.replaceFirst('sha256:', '') : null;
    if (bare == null || !blobHashPattern.hasMatch(bare)) continue;
    final mime = d['mime'];
    out[bare] =
        mime is String && mime.isNotEmpty ? mime : 'application/octet-stream';
  }
  return out;
}

/// **Every picture in this notebook's `blobs/` that the server lacks**,
/// sent before the ops that go with it, so no other device reads an op whose
/// picture is not there to fetch. All of them, as [FolderBridge.push] does,
/// and not only those a `blob.put` in [ops] names: a page names its pictures
/// in its blocks, and a picture whose op went up earlier (or never) must not
/// be left behind. Only bytes that are what their name says leave this
/// device. The server is asked once per picture per [known].
///
/// With [held], a file refused for its size (`file_too_large`, `over_limit`)
/// is put there and the others still go; those already in it are left out.
/// Without it, a refusal is thrown, and so is `over_limit` when [holdWhenFull]
/// is false.
Future<int> sendPictures(OpLogStore store, String notebook,
    {required Future<List<String>> Function(String nb, List<String> ids)
        missing,
    required Future<void> Function(String nb, String id, Uint8List bytes,
            {required String mime})
        putFile,
    Map<String, String> mimes = const {},
    required Set<String> known,
    Map<String, String>? held,
    bool holdWhenFull = true}) async {
  final local = store.blobHashes()..removeAll(known);
  if (held != null) local.removeAll(held.keys);
  if (local.isEmpty) return 0;
  final ids = local.toList()..sort();
  final lacking = <String>{};
  for (var i = 0; i < ids.length; i += WireLimits.missingIds) {
    lacking.addAll(await missing(
        notebook, ids.sublist(i, min(i + WireLimits.missingIds, ids.length))));
  }
  var sent = 0;
  // The smallest file there was no room for: a bigger one is not tried.
  int? noRoomFor;
  for (final h in ids) {
    if (!lacking.contains(h)) {
      known.add(h);
      continue;
    }
    final bytes = store.readBlob(h);
    if (bytes == null || sha256Hex(bytes) != h) {
      // Unreadable, or not what its name says: not sent, and asked about
      // again next time (a picture still being written lands later).
      debugPrint('[openote/server] picture $h not ready to send');
      continue;
    }
    if (noRoomFor != null && bytes.length >= noRoomFor) {
      held![h] = 'over_limit';
      continue;
    }
    try {
      await putFile(notebook, h, bytes,
          mime: mimes[h] ?? 'application/octet-stream');
    } on ServerProblem catch (e) {
      final full = e.code == 'over_limit';
      if (held == null || !(full ? holdWhenFull : e.code == 'file_too_large')) {
        rethrow;
      }
      debugPrint('[openote/server] file $h not taken: ${e.code}');
      held[h] = e.code;
      if (full) noRoomFor = bytes.length;
      continue;
    }
    known.add(h);
    sent++;
  }
  return sent;
}

/// Not used by the bridge itself: a convenience for tests and the app to
/// make a bridge for a notebook of an account.
ServerBridge bridgeFor(ServerAccount account, String notebook,
        {required String Function() ownDevice,
        void Function()? onArrived,
        void Function()? onChanged}) =>
    ServerBridge(
        link: AccountLink(account),
        notebook: notebook,
        logDirPath: account.notebookDir(notebook),
        serverDevice: account.device,
        ownDevice: ownDevice,
        onArrived: onArrived,
        onChanged: onChanged);
