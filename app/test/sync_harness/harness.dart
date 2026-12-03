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
import 'package:openote/sync/sync_recorder.dart';

import 'digest.dart';

const _notebookId = 'nb-sim';

/// One simulated device.
class SimDevice {
  SimDevice(this.name, this.root, this.violations);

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

  /// What the user did since the last save, by block id.
  final Set<String> touched = {};
  final Set<String> removedByUser = {};

  int _counter = 0;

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
        content: {'text': _word(rng)}));
    touched.add(id);
    removedByUser.remove(id);
    dirty = true;
  }

  void typeInto(Random rng) {
    if (editor.isEmpty) return addBlock(rng);
    final b = editor[rng.nextInt(editor.length)];
    final text = (b.content['text'] as String?) ?? '';
    final String next;
    if (text.isNotEmpty && rng.nextInt(3) == 0) {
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

  static String _word(Random rng) =>
      String.fromCharCodes([for (var i = 0; i < 1 + rng.nextInt(4); i++) 97 + rng.nextInt(26)]);

  // ── The pipeline (today's, as AppState runs it) ─────────────────────

  /// `AppState._flushSaveOnce`: the container first, then the recorder.
  void save() {
    final pageId = openPage;
    if (!dirty || pageId == null) return;
    final blocks = [
      for (final b in editor)
        Block.fromJson(jsonDecode(canonicalJson(b.toJson())) as Map<String, dynamic>)
    ];
    container[pageId] = {
      for (final b in blocks) b.id: jsonDecode(canonicalJson(b.toJson())) as Map<String, dynamic>
    };
    final props = PageProps.fromJson(containerProps[pageId]);
    containerProps[pageId] = jsonDecode(canonicalJson(props.toJson())) as Map<String, dynamic>;
    final seqBefore = rec.lastWritten.seq;
    rec.page(pageId, blocks, props);
    dirty = false;
    _checkSave(pageId, seqBefore);
    touched.clear();
    removedByUser.clear();
  }

  void _checkSave(String pageId, int seqBefore) {
    final state = rec.state.pages[pageId];
    // No lost acknowledged edit: what the container now holds for each block
    // the user changed is what the log says.
    for (final id in touched) {
      final b = container[pageId]![id];
      if (b == null) continue;
      if (canonicalJson(state?.blocks[id]) != canonicalJson(b)) {
        violations.add('$name: lost edit to block $id on $pageId '
            '(saved to the container, not recorded in the log)');
      }
    }
    for (final id in removedByUser) {
      if (state?.blocks.containsKey(id) ?? false) {
        violations.add('$name: lost removal of block $id on $pageId');
      }
    }
    // No phantom write: every op this save produced is for a block the user
    // touched.
    final written = store.readDevice(name).where((o) => o.seq > seqBefore);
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

  /// `AppState.syncPull` / `_syncPullLocked`.
  Future<int> pull() async {
    final pending = await rec.pendingForeignOps((k) => settings[k]);
    if (pending.isEmpty) return 0;
    save(); // the pull flushes first
    final changed = rec.applyForeign(pending);
    for (final pid in changed.pages) {
      final mirror = rec.materialisedPage(pid);
      container[pid] = {
        for (final b in (mirror['blocks'] as List))
          (b as Map)['id'] as String:
              jsonDecode(canonicalJson(b)) as Map<String, dynamic>
      };
      containerProps[pid] =
          jsonDecode(canonicalJson(mirror['page'])) as Map<String, dynamic>;
    }
    final highest = <String, int>{};
    for (final op in pending) {
      if (op.seq > (highest[op.device] ?? 0)) highest[op.device] = op.seq;
    }
    highest.forEach(
        (dev, seq) => rec.markForeignSeen(dev, seq, (k, v) => settings[k] = v));
    final open = openPage;
    if (open != null && changed.pages.contains(open)) {
      editor = _load(open);
    }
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

/// One seeded run.
class SimRun {
  SimRun(this.seed, {this.deviceCount = 3, this.pageCount = 3, this.steps = 40});
  final int seed;
  final int deviceCount;
  final int pageCount;
  final int steps;
  final List<String> violations = [];
  late final Directory root;
  late final List<SimDevice> devices;
  late final SimNet net;
  late final List<String> pages;

  Future<void> setUp() async {
    root = Directory.systemTemp.createTempSync('onote_sim_');
    devices = [
      for (var i = 0; i < deviceCount; i++)
        SimDevice('dev${String.fromCharCode(97 + i)}',
            Directory(p.join(root.path, 'd$i'))..createSync(), violations)
    ];
    for (final d in devices) {
      d.open();
    }
    net = SimNet(devices);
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
      var moved = 0;
      for (final d in devices) {
        d.save();
        moved += await d.pull();
      }
      if (moved == 0 && net.allDelivered && devices.every((d) => !d.dirty)) {
        return;
      }
    }
    violations.add('did not quiesce in 20 rounds');
  }

  /// The random interleaving.
  Future<void> drive({bool restarts = true}) async {
    final rng = Random(seed);
    for (var i = 0; i < steps; i++) {
      final d = devices[rng.nextInt(devices.length)];
      final roll = rng.nextInt(100);
      if (d.openPage == null || roll < 8) {
        d.openPageAction(pages[rng.nextInt(pages.length)]);
      } else if (roll < 40) {
        d.typeInto(rng);
      } else if (roll < 50) {
        d.addBlock(rng);
      } else if (roll < 56) {
        d.removeBlock(rng);
      } else if (roll < 68) {
        d.save();
      } else if (roll < 80) {
        await d.pull();
      } else if (roll < 95) {
        final src = devices[rng.nextInt(devices.length)];
        net.deliver(src, d, max: 1 + rng.nextInt(3));
      } else if (restarts) {
        d.restart();
      }
    }
    await quiesce();
    checkConvergence();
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
        if (canonicalJson(have) != canonicalJson(ref.pageMirror(pid))) {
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
    {int devices = 3, int steps = 40, bool restarts = true}) async {
  final failures = <String>[];
  for (final seed in seeds) {
    final run = SimRun(seed, deviceCount: devices, steps: steps);
    try {
      await run.setUp();
      await run.drive(restarts: restarts);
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
