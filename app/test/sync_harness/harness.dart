// The multi-device sync harness (sync-core-rework.md §5, S0).
//
// N simulated devices, each a real `SyncRecorder` on its own temp folder, with
// a stand-in for its container (page mirrors by id) and for its editor (the
// open page's blocks, a dirty flag, and what the user touched). A fake network
// delivers each device's log lines to the others with chosen delays: it
// reorders BETWEEN devices freely but never WITHIN one, which is what a
// cloud-folder client, git and the server all guarantee.
//
// A seeded random driver interleaves typing, adding and removing blocks,
// switching pages, saving, pulling and cold restarts. At every quiescent point
// (everything delivered, every device pulled and saved) the invariants are
// checked:
//
//  * convergence: every device's replayed state equals a fresh sorted replay
//    of all logs, and every container page equals that replay;
//  * no lost acknowledged edit: what a save wrote to the container is in the
//    log it recorded into (checked at each save);
//  * no phantom write: every op a save writes is for a block that device's
//    user touched (added, changed or removed) since the last save. A
//    `block.remove` for a block the user never removed is the data loss the
//    review is about.
//
// Every failure names its seed. The device's save and pull are the app's
// pipeline (`SavePipeline`), so the harness tests the code the app runs.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/sync/page_snapshot.dart';
import 'package:openote/sync/pull_pipeline.dart';
import 'package:openote/sync/server_inbox.dart';
import 'package:openote/sync/server_wire.dart';
import 'package:openote/sync/sync_recorder.dart';

import 'digest.dart';

const _notebookId = 'nb-sim';

/// One simulated device.
class SimDevice {
  SimDevice(this.name, this.root, this.violations, [Map<String, Set<String>>? typed])
      : typed = typed ?? {};

  /// Also the device id.
  final String name;
  final Directory root;
  final List<String> violations;

  String get notebookPath => p.join(root.path, 'nb.onote');
  OpLogStore get store => OpLogStore.forNotebook(notebookPath);

  final Map<String, Object?> settings = {};
  int? _seqRecord;
  late SyncRecorder rec;

  /// The container stand-in: page id → block id → block JSON, and props.
  final Map<String, Map<String, Map<String, dynamic>>> container = {};
  final Map<String, Map<String, dynamic>> containerProps = {};

  /// The editor stand-in.
  String? openPage;
  List<Block> editor = [];
  bool dirty = false;

  /// `AppState.editorBase`: the open page as the editor received it.
  PageSnapshot? base;

  /// What the user did since the last save, by block id.
  final Set<String> touched = {};
  final Set<String> removedByUser = {};

  int _counter = 0;

  /// Token mode (S9): every word typed is a token of its own, typed only
  /// between tokens and never rubbed out, so the end can check that nothing
  /// anyone typed is lost. Each token typed, by the box it went into.
  bool tokens = false;
  final Map<String, Set<String>> typed;

  void open() {
    settings['deviceId'] = name;
    rec = SyncRecorder.open(
      notebookId: _notebookId,
      notebookPath: notebookPath,
      title: 'Sim',
      readSetting: (k) => settings[k],
      writeSetting: (k, v) => settings[k] = v,
      seqOf: () => _seqRecord,
      rememberSeq: (s) => _seqRecord = s,
      materialiseBlobs: false,
    );
  }

  /// A cold start: the recorder is replayed from disk again; the container,
  /// the settings and the open page survive, as they do in the app.
  void restart() {
    save();
    open();
    if (openPage != null) _openPage(openPage!);
  }

  PageSnapshot _containerSnapshot(String pageId) => PageSnapshot.ofJson(
      pageId, container[pageId] ?? const {}, containerProps[pageId]);

  List<Block> _load(String pageId) {
    final page = container[pageId] ?? const {};
    final ids = page.keys.toList()..sort();
    return [
      for (final id in ids)
        Block.fromJson(jsonDecode(jsonEncode(page[id])) as Map<String, dynamic>)
    ];
  }

  void _openPage(String pageId) {
    openPage = pageId;
    editor = _load(pageId);
    base = _containerSnapshot(pageId);
    touched.clear();
    removedByUser.clear();
    // Opening a page marks it dirty in the app (the title-band repair), which
    // is what made the cold-start deletion (#60) reachable without typing.
    dirty = true;
  }

  void openPageAction(String pageId) {
    save();
    _openPage(pageId);
  }

  // ── User actions ────────────────────────────────────────────────────

  void addBlock(Random rng) {
    final id = '$name-b${_counter++}';
    editor.add(Block(
        id: id,
        type: BlockType.text,
        x: 0,
        y: rng.nextInt(40) * 20.0,
        content: {'text': tokens ? _token(id) : _word(rng)}));
    touched.add(id);
    removedByUser.remove(id);
    dirty = true;
  }

  void typeInto(Random rng) {
    if (editor.isEmpty) return addBlock(rng);
    final b = editor[rng.nextInt(editor.length)];
    final text = (b.content['text'] as String?) ?? '';
    final String next;
    if (tokens) {
      // Only between tokens: at the start or after the space ending one.
      final gaps = [
        0,
        for (var i = 0; i < text.length; i++)
          if (text[i] == ' ') i + 1
      ];
      final at = gaps[rng.nextInt(gaps.length)];
      next = text.substring(0, at) + _token(b.id) + text.substring(at);
    } else if (text.isNotEmpty && rng.nextInt(3) == 0) {
      final at = rng.nextInt(text.length);
      next = text.substring(0, at) + text.substring(at + 1);
    } else {
      final at = text.isEmpty ? 0 : rng.nextInt(text.length + 1);
      next = text.substring(0, at) + _word(rng) + text.substring(at);
    }
    b.content = {...b.content, 'text': next};
    touched.add(b.id);
    dirty = true;
  }

  void removeBlock(Random rng) {
    if (editor.isEmpty) return;
    final b = editor.removeAt(rng.nextInt(editor.length));
    touched.remove(b.id);
    removedByUser.add(b.id);
    dirty = true;
  }

  String _token(String box) {
    final t = '[$name.${_counter++}]';
    (typed[box] ??= {}).add(t);
    return '$t ';
  }

  static String _word(Random rng) =>
      String.fromCharCodes([for (var i = 0; i < 1 + rng.nextInt(4); i++) 97 + rng.nextInt(26)]);

  // ── The pipeline, as AppState runs it ───────────────────────────────

  /// `AppState._flushSaveOnce`: the container first, then the recorder.
  void save() {
    final pageId = openPage;
    if (!dirty || pageId == null) return;
    final (blocks, props) = _editorPage(pageId);
    container[pageId] = {
      for (final b in blocks) b.id: jsonDecode(canonicalJson(b.toJson())) as Map<String, dynamic>
    };
    containerProps[pageId] = jsonDecode(canonicalJson(props.toJson())) as Map<String, dynamic>;
    _record(pageId, blocks, props);
  }

  (List<Block>, PageProps) _editorPage(String pageId) => (
        [
          for (final b in editor)
            Block.fromJson(
                jsonDecode(canonicalJson(b.toJson())) as Map<String, dynamic>)
        ],
        PageProps.fromJson(containerProps[pageId]),
      );

  /// `SyncRecorder.recordEdit` as the save and the pull's step 1 call it,
  /// with the invariants checked.
  void _record(String pageId, List<Block> blocks, PageProps props) {
    final seqBefore = rec.lastWritten.seq;
    final before = base?.pageId == pageId ? base! : PageSnapshot.empty(pageId);
    // A save first puts back my edits the replay hides (S9), then merges
    // against that.
    rec.repairHiddenOn(pageId);
    // What the replay held for the blocks the user touched, before this save:
    // where another device changed one too, the log gets the merge.
    final theirs = {
      for (final id in {...touched, ...removedByUser})
        id: rec.state.pages[pageId]?.blocks[id] == null
            ? null
            : canonicalJson(rec.state.pages[pageId]!.blocks[id])
    };
    final after = PageSnapshot.of(pageId, blocks, props);
    rec.recordEdit(before: before, after: after);
    base = after;
    dirty = false;
    _checkSave(pageId, seqBefore, before, theirs, {
      for (final b in blocks)
        b.id: jsonDecode(canonicalJson(b.toJson())) as Map<String, dynamic>
    });
    touched.clear();
    removedByUser.clear();
  }

  void _checkSave(String pageId, int seqBefore, PageSnapshot before,
      Map<String, String?> theirs, Map<String, Map<String, dynamic>> saved) {
    final state = rec.state.pages[pageId];
    bool changedElsewhere(String id) =>
        theirs[id] != null &&
        before.blocks[id] != null &&
        theirs[id] != before.blocks[id];
    // No lost acknowledged edit: what the container now holds for each block
    // the user changed is what the log says, merged with the other device's
    // change where there was one.
    for (final id in touched) {
      final b = saved[id];
      if (b == null) continue;
      final want = changedElsewhere(id)
          ? canonicalJson(mergeJson(jsonDecode(before.blocks[id]!), b,
              jsonDecode(theirs[id]!)))
          : canonicalJson(b);
      if (canonicalJson(state?.blocks[id]) != want) {
        violations.add('$name: lost edit to block $id on $pageId '
            '(saved to the container, not recorded in the log)');
      }
    }
    for (final id in removedByUser) {
      // A removal of a block someone else has changed since keeps their work.
      if (changedElsewhere(id)) continue;
      if (state?.blocks.containsKey(id) ?? false) {
        violations.add('$name: lost removal of block $id on $pageId');
      }
    }
    // No phantom write: every op this save produced is for a block the user
    // touched.
    // Repairs (S9) are written for boxes the user did not touch, on purpose.
    final written = store.readDevice(name).where(
        (o) => o.seq > seqBefore && !rec.debugRepairSeqs.contains(o.seq));
    for (final op in written) {
      final Object? bid;
      if (op.kind == OpKind.blockSet) {
        bid = (op.map['block'] as Map?)?['id'];
      } else {
        bid = op.map['blockId'];
      }
      switch (op.kind) {
        case OpKind.blockRemove:
          if (!removedByUser.contains(bid)) {
            violations.add('$name: phantom removal of block $bid on '
                '${op.map['pageId']} (the user never removed it)');
          }
        case OpKind.blockSet:
        case OpKind.blockPatch:
        case OpKind.inkStrokes:
          if (!touched.contains(bid)) {
            violations.add('$name: phantom write of block $bid on '
                '${op.map['pageId']} (the user never touched it)');
          }
        default:
          break;
      }
    }
  }

  /// `AppState.syncPull` / `_syncPullLocked`, through the shared per-page
  /// step (`PageWriteThrough`): the open page's unsaved edits are recorded
  /// in the same turn as the page is rewritten, not saved first.
  Future<int> pull() async {
    final pending = await rec.pendingForeignOps((k) => settings[k]);
    if (pending.isEmpty && rec.containerBehind.isEmpty) return 0;
    final changed = rec.applyForeign(pending);
    // The author's repair (S9), as `_syncPullLocked` runs it: before any
    // page is written.
    await rec.repairHidden();
    final toWrite = {...changed.pages, ...rec.containerBehind};
    PageWriteThrough(
      recorder: rec,
      openPage: () => openPage,
      recordOpenEdits: () {
        final pageId = openPage!;
        if (dirty) {
          final (blocks, props) = _editorPage(pageId);
          _record(pageId, blocks, props);
        }
        return true;
      },
      write: (pid) {
        final mirror = rec.materialisedPage(pid);
        container[pid] = {
          for (final b in (mirror['blocks'] as List))
            (b as Map)['id'] as String:
                jsonDecode(canonicalJson(b)) as Map<String, dynamic>
        };
        containerProps[pid] =
            jsonDecode(canonicalJson(mirror['page'])) as Map<String, dynamic>;
        return true;
      },
      receiveOpen: (pid) {
        editor = _load(pid);
        base = _containerSnapshot(pid);
      },
    ).slice(toWrite);
    rec.commitPulled((k, v) => settings[k] = v);
    return pending.length;
  }
}

/// The fake network: delivers each device's own log, line by line and in
/// order, into the other devices' folders.
class SimNet {
  SimNet(this.devices);
  final List<SimDevice> devices;
  final Map<(String, String), int> _delivered = {};

  List<String> _lines(SimDevice src) {
    final f = src.store.logFor(src.name);
    if (!f.existsSync()) return const [];
    return f.readAsLinesSync().where((l) => l.isNotEmpty).toList();
  }

  /// Deliver up to [max] more of [src]'s lines to [dst] (all when null).
  /// Returns how many were delivered.
  int deliver(SimDevice src, SimDevice dst, {int? max}) {
    if (src == dst) return 0;
    final lines = _lines(src);
    final done = _delivered[(src.name, dst.name)] ?? 0;
    if (done >= lines.length) return 0;
    final end = max == null ? lines.length : min(lines.length, done + max);
    final f = dst.store.logFor(src.name)..parent.createSync(recursive: true);
    f.writeAsStringSync('${lines.sublist(done, end).join('\n')}\n',
        mode: FileMode.append, flush: true);
    _delivered[(src.name, dst.name)] = end;
    return end - done;
  }

  bool get allDelivered {
    for (final s in devices) {
      final n = _lines(s).length;
      for (final d in devices) {
        if (s != d && (_delivered[(s.name, d.name)] ?? 0) < n) return false;
      }
    }
    return true;
  }
}

/// The same network through an Openote Server (docs/server/13 §11): each
/// device's new lines go up as batches that the server numbers in arrival
/// order, and each device takes them back in that order through the app's
/// own [ServerInbox] into its log folder. Deliveries interleave devices
/// freely, as a server does.
class ServerNet extends SimNet {
  ServerNet(super.devices);

  /// Stored batches, position = index + 1.
  final List<Frame> _stored = [];
  final Map<String, int> _uploaded = {};
  final Map<String, ServerInbox> _inboxes = {};

  ServerInbox _inbox(SimDevice d) => _inboxes.putIfAbsent(d.name, () {
        final i = ServerInbox(d.store.dir.path, self: d.name);
        i.welcome({'epoch': 'e1', 'level': 'write', 'state': 'active',
            'lastPos': 0, 'logs': const []});
        return i;
      });

  void _upload(SimDevice src, int? max) {
    final lines = _lines(src);
    final done = _uploaded[src.name] ?? 0;
    if (done >= lines.length) return;
    final end = max == null ? lines.length : min(lines.length, done + max);
    final part = lines.sublist(done, end);
    final first = Op.decode(part.first)!.seq;
    final last = Op.decode(part.last)!.seq;
    final b = encodeBatch(part);
    _stored.add(Frame({
      't': 'batch',
      'pos': _stored.length + 1,
      'log': src.name,
      'device': src.name,
      'firstSeq': first,
      'lastSeq': last,
      'size': b.body.length,
      'codec': b.codec,
    }, b.body));
    _uploaded[src.name] = end;
  }

  @override
  int deliver(SimDevice src, SimDevice dst, {int? max}) {
    _upload(src, max);
    if (src == dst) return 0;
    final inbox = _inbox(dst);
    var n = 0;
    for (final f in _stored) {
      if ((f.header['pos'] as int) <= inbox.state.have) continue;
      if (max != null && n >= max) break;
      inbox.batch(f);
      n++;
    }
    inbox.save();
    if (inbox.held) {
      throw StateError('${dst.name} held a batch: ${inbox.problems}');
    }
    return n;
  }

  @override
  bool get allDelivered {
    for (final s in devices) {
      if ((_uploaded[s.name] ?? 0) < _lines(s).length) return false;
    }
    for (final d in devices) {
      if (_inbox(d).state.have < _stored.length) return false;
    }
    return true;
  }
}

/// One seeded run.
class SimRun {
  SimRun(this.seed,
      {this.deviceCount = 3,
      this.pageCount = 3,
      this.steps = 40,
      this.tokens = false,
      this.server = false});
  final bool tokens;

  /// Through an Openote Server ([ServerNet]) instead of a folder.
  final bool server;
  final Map<String, Set<String>> typed = {};
  final int seed;
  final int deviceCount;
  final int pageCount;
  final int steps;
  final List<String> violations = [];
  late final Directory root;
  late final List<SimDevice> devices;
  late final SimNet net;
  late final List<String> pages;

  // ── Conflict copies (owner, 3 December) ──────────────────────────────
  //
  // A device "ghost" that no simulated device runs: two installs wrote as it,
  // so its log and a cloud client's copy of it share some ops, hold different
  // ops under one stamp for others, and the same seq under another Lamport
  // for the rest. Each device receives the two files at its own pace, so
  // every arrival order is met. And stale copies of the real devices' logs
  // (a prefix, as a cloud client leaves when it keeps the older side).
  final List<String> _ghostLog = [], _ghostCopy = [];
  final Map<(String, String), int> _ghostDone = {};
  final Map<String, List<String>> _stale = {};
  final Set<(String, String)> _staleDone = {};

  void ghostWrite(Random rng) {
    final pid = pages[rng.nextInt(pages.length)];
    final have = devices.first.container[pid]?.keys.toList() ?? const [];
    final bid = have.isNotEmpty && rng.nextBool()
        ? have[rng.nextInt(have.length)]
        : 'ghost-b${rng.nextInt(3)}';
    final seq = _ghostLog.length + 1;
    final lc = max(1, devices.first.store.highestLamport() + rng.nextInt(5) - 3);
    String line(String text, int l) => Op(
            device: 'ghost',
            seq: seq,
            lamport: l,
            timestamp: 1,
            kind: OpKind.blockSet,
            data: {
              'pageId': pid,
              'block': Block(
                      id: bid,
                      type: BlockType.text,
                      x: 0,
                      y: 0,
                      content: {'text': text})
                  .toJson()
            }).encode();
    _ghostLog.add(line('ghost $seq', lc));
    switch (rng.nextInt(3)) {
      case 0:
        _ghostCopy.add(_ghostLog.last);
      case 1:
        _ghostCopy.add(line('ghost $seq, the other install', lc));
      default:
        _ghostCopy.add(line('ghost $seq, later', lc + 1));
    }
  }

  void staleCopy(Random rng) {
    final src = devices[rng.nextInt(devices.length)];
    final lines = net._lines(src);
    _stale['${src.name} (${_stale.length + 1})'] =
        lines.sublist(0, rng.nextInt(lines.length + 1));
  }

  /// Deliver some of the ghost's files and the stale copies to [d] (all of
  /// them when [rng] is null).
  void deliverCopies(SimDevice d, Random? rng) {
    for (final (file, lines) in [('ghost', _ghostLog), ('ghost (1)', _ghostCopy)]) {
      if (rng != null && rng.nextBool()) continue;
      final done = _ghostDone[(file, d.name)] ?? 0;
      if (done >= lines.length) continue;
      final end =
          rng == null ? lines.length : min(lines.length, done + 1 + rng.nextInt(3));
      final f = d.store.logFor(file)..parent.createSync(recursive: true);
      f.writeAsStringSync('${lines.sublist(done, end).join('\n')}\n',
          mode: FileMode.append, flush: true);
      _ghostDone[(file, d.name)] = end;
    }
    for (final e in _stale.entries) {
      if (rng != null && rng.nextBool()) continue;
      if (!_staleDone.add((e.key, d.name))) continue;
      d.store.logFor(e.key)
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(e.value.map((l) => '$l\n').join(), flush: true);
    }
  }

  bool get _copiesDelivered => devices.every((d) =>
      (_ghostDone[('ghost', d.name)] ?? 0) == _ghostLog.length &&
      (_ghostDone[('ghost (1)', d.name)] ?? 0) == _ghostCopy.length &&
      _stale.keys.every((k) => _staleDone.contains((k, d.name))));

  Future<void> setUp() async {
    root = Directory.systemTemp.createTempSync('onote_sim_');
    devices = [
      for (var i = 0; i < deviceCount; i++)
        SimDevice('dev${String.fromCharCode(97 + i)}',
            Directory(p.join(root.path, 'd$i'))..createSync(), violations, typed)
          ..tokens = tokens
    ];
    for (final d in devices) {
      d.open();
    }
    net = server ? ServerNet(devices) : SimNet(devices);
    // Device 0 makes the notebook's tree; everyone receives it first.
    final first = devices.first;
    final section = TreeNode(id: 'sec', kind: NodeKind.section, title: 'S');
    first.rec.node(section);
    pages = [for (var i = 0; i < pageCount; i++) 'page$i'];
    for (final id in pages) {
      first.rec.node(TreeNode(id: id, kind: NodeKind.page, parentId: 'sec'));
    }
    await quiesce();
  }

  void tearDown() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  }

  /// Deliver everything, then save and pull everywhere until nothing moves.
  Future<void> quiesce() async {
    for (var round = 0; round < 20; round++) {
      for (final s in devices) {
        for (final d in devices) {
          net.deliver(s, d);
        }
      }
      for (final d in devices) {
        deliverCopies(d, null);
      }
      var moved = 0;
      for (final d in devices) {
        d.save();
        moved += await d.pull();
      }
      if (moved == 0 &&
          net.allDelivered &&
          _copiesDelivered &&
          devices.every((d) => !d.dirty)) {
        return;
      }
    }
    violations.add('did not quiesce in 20 rounds');
  }

  /// The random interleaving.
  ///
  /// [coldStarts] makes restarts as common as deliveries, which is how a
  /// device comes to replay another's change to a block before its editor
  /// has received it: the three-way merge's case.
  Future<void> drive(
      {bool restarts = true, bool coldStarts = false, bool copies = false}) async {
    final rng = Random(seed);
    for (var i = 0; i < steps; i++) {
      final d = devices[rng.nextInt(devices.length)];
      if (copies && rng.nextInt(100) < 25) {
        switch (rng.nextInt(4)) {
          case 0:
          case 1:
            ghostWrite(rng);
          case 2:
            staleCopy(rng);
          default:
            deliverCopies(d, rng);
        }
        continue;
      }
      final roll = rng.nextInt(100);
      if (d.openPage == null || roll < 8) {
        d.openPageAction(pages[rng.nextInt(pages.length)]);
      } else if (roll < 40) {
        d.typeInto(rng);
      } else if (roll < 50) {
        d.addBlock(rng);
      } else if (roll < 56) {
        if (!tokens) d.removeBlock(rng);
      } else if (roll < 68) {
        d.save();
      } else if (roll < 80) {
        await d.pull();
      } else if (roll < (coldStarts ? 88 : 95)) {
        final src = devices[rng.nextInt(devices.length)];
        net.deliver(src, d, max: 1 + rng.nextInt(3));
      } else if (restarts) {
        // A device that starts with other devices' lines already in its
        // folder replays them before its editor has received them.
        if (coldStarts) {
          for (final src in devices) {
            net.deliver(src, d);
          }
        }
        d.restart();
      }
    }
    await quiesce();
    checkConvergence();
    if (tokens) checkNothingLost();
  }

  /// Token mode: every token anyone typed is in its box in the sorted
  /// replay. Two people typing in one box before either saw the other lost
  /// one person's words before S9.
  void checkNothingLost() {
    final ref = replaySorted(devices.first.store.readAll());
    final text = <String, String>{
      for (final page in ref.pages.values)
        for (final b in page.blocks.values)
          b['id'] as String: ((b['content'] as Map?)?['text'] as String?) ?? ''
    };
    final copies = text.values.join();
    typed.forEach((box, words) {
      for (final w in words) {
        // A copy put beside the box holds it too.
        if (!(text[box] ?? '').contains(w) && !copies.contains(w)) {
          violations.add('$w typed into $box is lost');
        }
      }
    });
  }

  /// Every device's state, and every container page, equals a fresh sorted
  /// replay of all logs.
  void checkConvergence() {
    final all = devices.first.store.readAll();
    final ref = replaySorted(all);
    final want = stateDigest(ref);
    for (final d in devices) {
      final diff = digestDiff(stateDigest(d.rec.state), want);
      if (diff.isNotEmpty) {
        violations.add('${d.name}: replayed state differs from a sorted '
            'replay at ${diff.take(5).join(', ')}');
      }
      for (final pid in ref.pages.keys) {
        final have = containerPageMirror(
            pid,
            [
              for (final b in (d.container[pid] ?? const {}).values)
                Block.fromJson(jsonDecode(jsonEncode(b)) as Map<String, dynamic>)
            ],
            PageProps.fromJson(d.containerProps[pid]));
        // The replay's props through the same defaults the container's
        // went through: a page only another device's ops ever touched (the
        // ghost's) has no props op, and its container copy has the defaults.
        final want = ref.pageMirror(pid);
        want['page'] = PageProps.fromJson(
                (want['page'] as Map?)?.cast<String, dynamic>())
            .toJson();
        if (canonicalJson(have) != canonicalJson(want)) {
          violations.add('${d.name}: container page $pid differs from the '
              'sorted replay');
        }
      }
    }
  }

  String report() => 'seed $seed: ${violations.toSet().take(6).join('; ')}';
}

/// Run [seeds] and return the reports of the runs that broke an invariant.
Future<List<String>> runSeeds(Iterable<int> seeds,
    {int devices = 3,
    int steps = 40,
    bool restarts = true,
    bool coldStarts = false,
    bool copies = false,
    bool tokens = false,
    bool server = false}) async {
  final failures = <String>[];
  for (final seed in seeds) {
    final run =
        SimRun(seed,
            deviceCount: devices, steps: steps, tokens: tokens, server: server);
    try {
      await run.setUp();
      await run.drive(
          restarts: restarts, coldStarts: coldStarts, copies: copies);
    } catch (e, st) {
      run.violations.add('threw $e\n$st');
    } finally {
      run.tearDown();
    }
    if (run.violations.isNotEmpty) failures.add(run.report());
  }
  return failures;
}

/// Used by tests that build a materialiser from a list of ops.
Materializer stateOf(List<Op> ops) => Materializer()..applyAll(ops);
