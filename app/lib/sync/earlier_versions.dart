/// **Earlier versions** of a page, a section or a group, read from the
/// notebook's history (restore plan, steps B and D).
///
/// The history already holds every change, with when and on which device, and
/// replaying it up to a moment gives the notebook exactly as it was then
/// ([Materializer]). Nothing here writes: it lists the moments, says what is
/// different from now, and plans the edits that would put things back. The
/// app carries those out through its ordinary save path, so a restore reaches
/// other devices and can itself be undone.
///
/// **Refuse rather than guess.** Before anything is offered, the history is
/// replayed to now and compared with what the notebook holds. If the two
/// disagree, or the history holds changes from a newer Openote, nothing is
/// planned and the window says it couldn't rebuild.
///
/// **What exists is the notebook's word, not the history's.** The recycle
/// bin's thirty days run out without writing anything to the history, so only
/// the notebook can say what has been deleted permanently. Anything it no
/// longer has, live or in the bin, is left out of every list and every plan:
/// deleted permanently means gone (owner, 27 November 2026).
///
/// Everything heavy runs off the UI thread and is handed back as plain data.
library;

import '../core/off_thread.dart';
import '../model/models.dart' show NodeKind, PageProps, nodeKindFromWire;
import '../store/fs.dart';
import 'materializer.dart';
import 'op.dart';
import 'op_log.dart';

/// Changes closer together than this, from any device, are one stretch of
/// work.
const Duration versionGap = Duration(minutes: 30);

/// A stretch of work is never longer than this, so two people writing in the
/// same notebook all afternoon still have points to go back to.
const Duration versionLongest = Duration(hours: 1);

/// **A moment in the history**: one change, named by who wrote it and where
/// it falls in the total order ([Op.compare]), never by its position in a
/// list.
///
/// A position shifts whenever another device's changes arrive and slot in
/// before it, which on a shared notebook is all the time; the change itself
/// does not. The notebook *as of* a cut is every change that orders at or
/// before it, including ones that arrive later from a device that was offline
/// — which is what was true at that point.
class VersionCut {
  const VersionCut(this.lamport, this.device, this.seq);
  VersionCut.of(Op op) : this(op.lamport, op.device, op.seq);

  final int lamport;
  final String device;
  final int seq;

  /// Does [op] belong to the notebook as of this cut?
  bool includes(Op op) {
    if (op.lamport != lamport) return op.lamport < lamport;
    final d = op.device.compareTo(device);
    if (d != 0) return d < 0;
    return op.seq <= seq;
  }

  @override
  bool operator ==(Object other) =>
      other is VersionCut &&
      other.lamport == lamport &&
      other.device == device &&
      other.seq == seq;

  @override
  int get hashCode => Object.hash(lamport, device, seq);

  @override
  String toString() => '$lamport/$device/$seq';
}

/// One earlier version: the state at the end of a stretch of work.
class VersionPoint {
  const VersionPoint({
    required this.startMs,
    required this.endMs,
    required this.devices,
    required this.cut,
    required this.pages,
    required this.made,
  });

  final int startMs, endMs;

  /// The devices that worked in this stretch, in the order they joined it.
  /// More than one when people work in the notebook at the same time.
  final List<String> devices;

  /// Where the version ends: the stretch's last change. The version is the
  /// notebook as of it.
  final VersionCut cut;

  /// How many pages the stretch changed.
  final int pages;

  /// Whether this stretch made the thing itself.
  final bool made;
}

/// The list of versions, or why there can't be one.
class VersionList {
  const VersionList(this.points, {this.unsupported = false});

  /// Newest first. The newest stretch of work is *now*, so it is not here.
  final List<VersionPoint> points;

  /// The history holds changes this Openote can't read, so nothing is offered.
  final bool unsupported;
}

/// How a box, page or section differs from now.
enum VersionChange { changed, removed, added, moved }

/// One box on a page that differs from now.
class BoxDiff {
  const BoxDiff(this.id, this.change);
  final String id;
  final VersionChange change;
}

/// One row in a section or group: a page with its subpages, or a section or
/// group, that differs from now.
class RowDiff {
  const RowDiff({
    required this.id,
    required this.kind,
    required this.title,
    required this.change,
    this.color,
    this.subpages = 0,
    this.inside = 0,
    this.inBin = false,
    this.movedTo,
  });

  /// The page at the head of the row, or the section or group.
  final String id;
  final NodeKind kind;
  final String title;
  final VersionChange change;
  final String? color;

  /// Subpages under the page, for a page row.
  final int subpages;

  /// Pages that differ inside, for a section or group row.
  final int inside;

  /// Removed since, and still in the recycle bin.
  final bool inBin;

  /// Moved since: where it is now.
  final String? movedTo;
}

// ── The edits a restore is made of ───────────────────────────────────────

/// One edit that puts something back. Plain data, carried out by the app.
sealed class RestoreStep {
  const RestoreStep();
}

/// Write a node (page, section or group) with these fields.
class PutNode extends RestoreStep {
  const PutNode(this.node);

  /// [MatNode.toJson] shape.
  final Map<String, dynamic> node;
}

/// Take a node out of the recycle bin.
class BackFromBin extends RestoreStep {
  const BackFromBin(this.id);
  final String id;
}

/// Write a whole page.
class PutPage extends RestoreStep {
  const PutPage(this.pageId, this.blocks, this.props);
  final String pageId;
  final List<Map<String, dynamic>> blocks;
  final Map<String, dynamic> props;
}

/// Write one box on a page, as it was.
class PutBox extends RestoreStep {
  const PutBox(this.pageId, this.block);
  final String pageId;
  final Map<String, dynamic> block;
}

/// Delete one box, added since.
class DropBox extends RestoreStep {
  const DropBox(this.pageId, this.blockId);
  final String pageId, blockId;
}

/// Move a page, section or group added since to the recycle bin.
class ToBin extends RestoreStep {
  const ToBin(this.id);
  final String id;
}

/// One version, compared with now, with the plans to restore it.
class VersionView {
  const VersionView({
    required this.cut,
    required this.nowCut,
    required this.kind,
    required this.thenNodes,
    required this.thenPages,
    this.boxes = const [],
    this.boxesAdded = 0,
    this.rows = const [],
    this.all = const [],
    this.perItem = const {},
    this.rebuilt = true,
  });

  /// The version, and now, as moments in the history: restoring to [nowCut]
  /// is what Undo does.
  final VersionCut cut;
  final VersionCut? nowCut;

  final NodeKind kind;

  /// Every node in scope as it was ([MatNode.toJson]), for the copy and the
  /// titles.
  final Map<String, Map<String, dynamic>> thenNodes;

  /// Every page in scope as it was: `{'blocks': [...], 'props': {...}}`.
  final Map<String, Map<String, dynamic>> thenPages;

  /// For a page: the boxes that differ, top to bottom.
  final List<BoxDiff> boxes;

  /// For a page: boxes added since, which are not drawn.
  final int boxesAdded;

  /// For a section or group: the rows that differ.
  final List<RowDiff> rows;

  /// Restore all.
  final List<RestoreStep> all;

  /// Restore one box (by block id) or one row (by row id).
  final Map<String, List<RestoreStep>> perItem;

  /// False when the history did not reproduce what is there now: nothing is
  /// offered.
  final bool rebuilt;

  /// How many things differ, for the line at the top.
  int get differences =>
      kind == NodeKind.page ? boxes.length + boxesAdded : rows.length;
}

// ── Reading the history ──────────────────────────────────────────────────

/// The versions of [targetId], newest first. Off the UI thread.
///
/// [gapMs] is [versionGap] unless a test says otherwise: an int, because it
/// crosses to another isolate.
Future<VersionList> listVersions(String logDir, String targetId, {int? gapMs}) {
  final gap = gapMs ?? versionGap.inMilliseconds;
  return offThread(() => _list(logDir, targetId, gap));
}

/// [targetId] at version [cut], compared with now. Off the UI thread.
///
/// [existing] is every node the notebook holds (live or in the bin) and
/// [inBin] those in the bin. [containerPages] is every page in scope as the
/// notebook holds it now ([containerPageMirror], `canonicalJson`), for the
/// check that the history reproduces it.
Future<VersionView> compareVersion({
  required String logDir,
  required String targetId,
  required VersionCut cut,
  required Set<String> existing,
  required Set<String> inBin,
  required Map<String, String> containerPages,
  Map<String, int> through = const {},
}) =>
    offThread(() => _compare(
        logDir, targetId, cut, existing, inBin, containerPages, through));

List<Op> _readOps(String logDir) => OpLogStore(Directory(logDir)).readAll();

/// The newest moment in the history the container has folded ([through], as
/// for [compareVersion]), or null with none. What `VersionView.nowCut` says
/// when a view is made, asked for again at the moment of a restore.
Future<VersionCut?> historyTip(String logDir,
        {Map<String, int> through = const {}}) =>
    offThread(() {
      final ops = [
        for (final op in _readOps(logDir))
          if (op.seq <= (through[op.device] ?? op.seq)) op
      ];
      return ops.isEmpty ? null : VersionCut.of(ops.last);
    });

VersionList _list(String logDir, String targetId, int gapMs) {
  final ops = _readOps(logDir);
  if (!ops.every((op) => op.envelopeReadable)) {
    return const VersionList([], unsupported: true);
  }
  return VersionList(
      versionPoints(ops, targetId, gap: Duration(milliseconds: gapMs)));
}

/// Every id that was ever inside [targetId], itself included.
Set<String> scopeOf(List<Op> ops, String targetId) {
  final parents = <String, Set<String>>{};
  for (final op in ops) {
    if (op.kind != OpKind.nodeUpsert) continue;
    final id = op.map['id'], parent = op.map['parentId'];
    if (id is String && parent is String) {
      parents.putIfAbsent(id, () => {}).add(parent);
    }
  }
  final scope = {targetId};
  var grew = true;
  while (grew) {
    grew = false;
    parents.forEach((id, ps) {
      if (!scope.contains(id) && ps.any(scope.contains)) {
        scope.add(id);
        grew = true;
      }
    });
  }
  return scope;
}

/// Changes to a node itself (made, renamed, moved, deleted, back): the rest
/// change what is on a page.
bool _isNodeOp(OpKind k) =>
    k == OpKind.nodeUpsert ||
    k == OpKind.nodeDelete ||
    k == OpKind.nodeRestore ||
    k == OpKind.nodePurge;

bool _isPageOp(OpKind k) =>
    k == OpKind.blockSet ||
    k == OpKind.blockPatch ||
    k == OpKind.blockRemove ||
    k == OpKind.inkStrokes ||
    k == OpKind.pageProps;

/// The node in [scope] that [op] changes, or null if it changes none.
String? _touched(Op op, Set<String> scope) {
  final key = _isNodeOp(op.kind)
      ? 'id'
      : _isPageOp(op.kind)
          ? 'pageId'
          : null;
  final id = key == null ? null : op.map[key];
  return id is String && scope.contains(id) ? id : null;
}

/// The stretches of work on [targetId], newest first, without the newest
/// (which is now). Pure, for tests.
List<VersionPoint> versionPoints(List<Op> ops, String targetId,
    {Duration gap = versionGap, Duration longest = versionLongest}) {
  final scope = scopeOf(ops, targetId);
  final out = <VersionPoint>[];
  int? start, end;
  VersionCut? cut;
  var devices = <String>[];
  var pages = <String>{};
  var made = false, makes = false;
  void close() {
    if (cut == null) return;
    out.add(VersionPoint(
        startMs: start!,
        endMs: end!,
        devices: devices,
        cut: cut,
        pages: pages.length,
        made: made));
  }

  for (final op in ops) {
    final id = _touched(op, scope);
    if (id == null) continue;
    final ts = op.timestamp;
    // **One stretch for everyone working at once.** A pause, or an hour gone
    // by, starts the next; another device joining does not. Splitting on
    // the device made two people writing side by side a list of tiny
    // alternating entries, which is what a class notebook would be all day.
    if (cut == null ||
        ts - end! > gap.inMilliseconds ||
        ts - start! > longest.inMilliseconds) {
      close();
      start = ts;
      end = ts;
      devices = [];
      pages = {};
      made = false;
    }
    end = ts > end ? ts : end;
    cut = VersionCut.of(op);
    if (!devices.contains(op.device)) devices.add(op.device);
    // A page counts when its boxes change, or it is made or renamed. A node
    // op on a section or group is not a page.
    if (!_isNodeOp(op.kind) ||
        (op.kind == OpKind.nodeUpsert &&
            nodeKindFromWire('${op.map['kind']}') == NodeKind.page)) {
      pages.add(id);
    }
    if (!makes && op.kind == OpKind.nodeUpsert && id == targetId) {
      made = true;
      makes = true;
    }
  }
  close();
  if (out.isNotEmpty) out.removeLast();
  return out.reversed.toList();
}

/// The notebook as of [cut]: every change that orders at or before it.
Materializer _stateAt(List<Op> ops, VersionCut cut) {
  final m = Materializer();
  for (final op in ops) {
    if (!cut.includes(op)) break; // ops are in total order
    m.apply(op);
  }
  return m;
}

// ── Comparing ─────────────────────────────────────────────────────────────

/// A box as it compares: without the times, which change on every save and
/// say nothing about what it looks like.
String _boxSig(Map<String, dynamic> b) => canonicalJson({...b}
  ..remove('updatedAt')
  ..remove('createdAt'));

class _Ctx {
  _Ctx(this.then, this.now, this.existing, this.inBin);
  final Materializer then, now;
  final Set<String> existing, inBin;

  /// Live now: the notebook has it and it is not in the bin.
  bool live(String id) => existing.contains(id) && !inBin.contains(id);
  bool gone(String id) => !existing.contains(id);

  MatNode? thenNode(String id) {
    final n = then.nodes[id];
    return n != null && n.deletedAt == null ? n : null;
  }

  /// Every node, ordered as the sidebar orders them: then (live then), and
  /// now (all of them; [live] says which still count). Sorted once each.
  late final List<MatNode> _thenOrdered = then.liveNodes();
  late final List<MatNode> _nowOrdered = now.nodes.values.toList()
    ..sort((a, b) {
      final p = a.position.compareTo(b.position);
      return p != 0 ? p : a.id.compareTo(b.id);
    });

  /// Live children of [parent], then and now, in sidebar order.
  List<MatNode> childrenThen(String parent) => [
        for (final n in _thenOrdered)
          if (n.parentId == parent) n
      ];
  List<MatNode> childrenNow(String parent) => [
        for (final n in _nowOrdered)
          if (n.parentId == parent && live(n.id)) n
      ];

  NodeKind kindOf(MatNode n) => nodeKindFromWire(n.kind) ?? NodeKind.page;

  /// A page, compared whole: its name, its indent and every box.
  String pageSig(Materializer m, String id) {
    final n = m.nodes[id];
    final page = m.pages[id];
    final ids = (page?.blocks.keys.toList() ?? <String>[])..sort();
    return canonicalJson({
      'title': n?.title,
      'level': n?.level,
      'props': page?.props ?? const {},
      'blocks': [for (final b in ids) _boxSig(page!.blocks[b]!)],
    });
  }

  bool pageDiffers(String id) => pageSig(then, id) != pageSig(now, id);

  Map<String, dynamic> pageJson(String id) {
    final page = then.pages[id];
    final ids = (page?.blocks.keys.toList() ?? <String>[])..sort();
    return {
      'blocks': [for (final b in ids) page!.blocks[b]!],
      'props': page?.props ?? <String, dynamic>{},
    };
  }

  PutPage putPage(String id) {
    final j = pageJson(id);
    return PutPage(id, [for (final b in j['blocks'] as List) (b as Map).cast()],
        (j['props'] as Map).cast());
  }

  /// The node as it was, keeping where it is now unless it is coming back.
  PutNode putNode(String id, {bool place = false}) {
    final was = then.nodes[id]!.toJson();
    final current = now.nodes[id]?.toJson();
    return PutNode({
      ...was,
      if (!place && current != null) ...{
        'parentId': current['parentId'],
        'position': current['position'],
      },
      'deletedAt': null,
    });
  }
}

/// [through]: per other device, the seq the container has folded to (its
/// watermark). Ops above it are left out of "now", so the comparison is with
/// what the notebook holds, not with a replay that has other devices' newest
/// work the container has not been given yet (transport review P2). A device
/// not named counts as folded in full, as before.
VersionView _compare(String logDir, String targetId, VersionCut cut,
    Set<String> existing, Set<String> inBin, Map<String, String> container,
    [Map<String, int> through = const {}]) {
  final ops = [
    for (final op in _readOps(logDir))
      if (op.seq <= (through[op.device] ?? op.seq)) op
  ];
  final now = Materializer()..applyAll(ops);
  final then = _stateAt(ops, cut);
  final scope = scopeOf(ops, targetId);
  final nowCut = ops.isEmpty ? null : VersionCut.of(ops.last);
  final target = now.nodes[targetId] ?? then.nodes[targetId];
  final kind = target == null
      ? NodeKind.page
      : nodeKindFromWire(target.kind) ?? NodeKind.page;
  final c = _Ctx(then, now, existing, inBin);
  // Anything deleted permanently is left out, even of a copy.
  final thenNodes = {
    for (final id in scope)
      if (then.nodes[id] != null && !c.gone(id)) id: then.nodes[id]!.toJson()
  };
  final thenPages = {
    for (final id in scope)
      if (then.pages[id] != null && !c.gone(id)) id: c.pageJson(id)
  };
  VersionView refuse() => VersionView(
      cut: cut,
      nowCut: nowCut,
      kind: kind,
      thenNodes: const {},
      thenPages: const {},
      rebuilt: false);

  // Refuse rather than guess: the history must reproduce what is there now.
  if (now.unsupported.isNotEmpty) return refuse();
  for (final e in container.entries) {
    final fromLog = now.pageMirror(e.key);
    // A page nobody has written to yet has nothing in the history, and the
    // notebook holds it with the default settings. That is not a difference.
    if (now.pages[e.key] == null) fromLog['page'] = PageProps().toJson();
    if (canonicalJson(fromLog) != e.value) return refuse();
  }

  final view = switch (kind) {
    NodeKind.page => _comparePage(c, targetId),
    NodeKind.section => _compareSection(c, targetId),
    NodeKind.sectionGroup => _compareGroup(c, targetId),
  };
  return VersionView(
    cut: cut,
    nowCut: nowCut,
    kind: kind,
    thenNodes: thenNodes,
    thenPages: thenPages,
    boxes: view.boxes,
    boxesAdded: view.boxesAdded,
    rows: view.rows,
    all: view.all,
    perItem: view.perItem,
  );
}

typedef _Part = ({
  List<BoxDiff> boxes,
  int boxesAdded,
  List<RowDiff> rows,
  List<RestoreStep> all,
  Map<String, List<RestoreStep>> perItem,
});

_Part _comparePage(_Ctx c, String pid) {
  final t = c.then.pages[pid]?.blocks ?? const <String, Map<String, dynamic>>{};
  final n = c.now.pages[pid]?.blocks ?? const <String, Map<String, dynamic>>{};
  final boxes = <(num, BoxDiff)>[];
  final per = <String, List<RestoreStep>>{};
  var added = 0;
  for (final e in t.entries) {
    final y = (e.value['y'] as num?) ?? 0;
    final nowBox = n[e.key];
    if (nowBox == null) {
      boxes.add((y, BoxDiff(e.key, VersionChange.removed)));
    } else if (_boxSig(nowBox) != _boxSig(e.value)) {
      boxes.add((y, BoxDiff(e.key, VersionChange.changed)));
    } else {
      continue;
    }
    per[e.key] = [PutBox(pid, e.value)];
  }
  for (final id in n.keys) {
    if (t.containsKey(id)) continue;
    added++;
    per[id] = [DropBox(pid, id)];
  }
  boxes.sort((a, b) => a.$1.compareTo(b.$1));
  return (
    boxes: [for (final b in boxes) b.$2],
    boxesAdded: added,
    rows: const [],
    // The page's name, indent and settings count too, so "differs" is the
    // whole page, not only the boxes listed.
    all: c.pageDiffers(pid) && c.thenNode(pid) != null
        ? [c.putNode(pid), c.putPage(pid)]
        : const [],
    perItem: per,
  );
}

/// What restoring one page needs, by how it differs.
List<RestoreStep> _pageSteps(_Ctx c, String id, VersionChange change) =>
    switch (change) {
      VersionChange.changed => [c.putNode(id), c.putPage(id)],
      VersionChange.removed => [
          BackFromBin(id),
          c.putNode(id, place: true),
          c.putPage(id),
        ],
      VersionChange.added => [ToBin(id)],
      VersionChange.moved => const [],
    };

_Part _compareSection(_Ctx c, String sid) {
  final thenList =
      c.childrenThen(sid).where((n) => c.kindOf(n) == NodeKind.page).toList();
  final nowList =
      c.childrenNow(sid).where((n) => c.kindOf(n) == NodeKind.page).toList();
  final nowIds = {for (final n in nowList) n.id};
  final thenIds = {for (final n in thenList) n.id};

  final change = <String, VersionChange>{};
  final movedTo = <String, String?>{};
  for (final n in thenList) {
    if (c.gone(n.id)) continue;
    if (nowIds.contains(n.id)) {
      if (c.pageDiffers(n.id)) change[n.id] = VersionChange.changed;
    } else if (c.inBin.contains(n.id)) {
      change[n.id] = VersionChange.removed;
    } else if (c.live(n.id)) {
      change[n.id] = VersionChange.moved;
      movedTo[n.id] = c.now.nodes[n.id]?.parentId;
    }
  }
  for (final n in nowList) {
    if (!thenIds.contains(n.id)) change[n.id] = VersionChange.added;
  }

  // A page with its subpages is one row, headed by the page they sit under.
  String headIn(List<MatNode> list, String id) {
    final at = list.indexWhere((n) => n.id == id);
    for (var i = at; i >= 0; i--) {
      if (list[i].level == 0) return list[i].id;
    }
    return id;
  }

  int subpagesOf(List<MatNode> list, String head) {
    final at = list.indexWhere((n) => n.id == head);
    var k = 0;
    for (var i = at + 1; i < list.length && list[i].level > 0; i++) {
      k++;
    }
    return k;
  }

  final order = <String>[];
  final members = <String, List<String>>{};
  for (final id in change.keys) {
    final list = thenIds.contains(id) ? thenList : nowList;
    final head = headIn(list, id);
    if (!members.containsKey(head)) order.add(head);
    members.putIfAbsent(head, () => []).add(id);
  }
  // Rows in the order the section had them, with pages added since after.
  int rank(String id) {
    final t = thenList.indexWhere((n) => n.id == id);
    if (t >= 0) return t;
    return thenList.length + nowList.indexWhere((n) => n.id == id);
  }

  order.sort((a, b) => rank(a).compareTo(rank(b)));

  final rows = <RowDiff>[];
  final per = <String, List<RestoreStep>>{};
  final all = <RestoreStep>[];
  final own = c.thenNode(sid);
  if (own != null &&
      (own.title != c.now.nodes[sid]?.title ||
          own.color != c.now.nodes[sid]?.color ||
          (own.icon ?? '') != (c.now.nodes[sid]?.icon ?? ''))) {
    all.add(c.putNode(sid));
  }
  for (final head in order) {
    final ids = members[head]!;
    final headChange = change[head] ?? VersionChange.changed;
    final fromThen = thenIds.contains(head);
    final node = fromThen
        ? thenList.firstWhere((n) => n.id == head)
        : nowList.firstWhere((n) => n.id == head);
    if (headChange == VersionChange.moved && ids.length == 1) {
      rows.add(RowDiff(
          id: head,
          kind: NodeKind.page,
          title: node.title,
          change: VersionChange.moved,
          subpages: subpagesOf(thenList, head),
          movedTo: movedTo[head]));
      continue;
    }
    final steps = [
      for (final id in ids) ..._pageSteps(c, id, change[id]!),
    ];
    rows.add(RowDiff(
      id: head,
      kind: NodeKind.page,
      title: node.title,
      change: headChange,
      subpages: subpagesOf(fromThen ? thenList : nowList, head),
      inBin: headChange == VersionChange.removed,
    ));
    per[head] = steps;
    all.addAll(steps);
  }
  return (
    boxes: const [],
    boxesAdded: 0,
    rows: rows,
    all: _ordered(all),
    perItem: {for (final e in per.entries) e.key: _ordered(e.value)},
  );
}

_Part _compareGroup(_Ctx c, String gid) {
  final thenKids =
      c.childrenThen(gid).where((n) => c.kindOf(n) != NodeKind.page).toList();
  final nowKids =
      c.childrenNow(gid).where((n) => c.kindOf(n) != NodeKind.page).toList();
  final nowIds = {for (final n in nowKids) n.id};
  final thenIds = {for (final n in thenKids) n.id};
  final rows = <RowDiff>[];
  final per = <String, List<RestoreStep>>{};
  final all = <RestoreStep>[];
  final own = c.thenNode(gid);
  if (own != null && own.title != c.now.nodes[gid]?.title) {
    all.add(c.putNode(gid));
  }

  _Part inner(MatNode n) => c.kindOf(n) == NodeKind.section
      ? _compareSection(c, n.id)
      : _compareGroup(c, n.id);

  // Pages that differ inside a section or group: one per page row, and the
  // count inside each group row.
  int pagesIn(_Part p) =>
      p.rows.fold(0, (s, r) => s + (r.kind == NodeKind.page ? 1 : r.inside));

  for (final n in thenKids) {
    if (c.gone(n.id)) continue;
    final kind = c.kindOf(n);
    if (nowIds.contains(n.id)) {
      final part = inner(n);
      final renamed = n.title != c.now.nodes[n.id]?.title ||
          n.color != c.now.nodes[n.id]?.color ||
          (n.icon ?? '') != (c.now.nodes[n.id]?.icon ?? '');
      if (part.rows.isEmpty && !renamed) continue;
      final steps =
          _ordered(part.all.isEmpty && renamed ? [c.putNode(n.id)] : part.all);
      rows.add(RowDiff(
          id: n.id,
          kind: kind,
          title: n.title,
          color: n.color,
          change: VersionChange.changed,
          inside: pagesIn(part)));
      per[n.id] = steps;
      all.addAll(steps);
    } else if (c.inBin.contains(n.id)) {
      final part = inner(n);
      final steps = _ordered([
        BackFromBin(n.id),
        c.putNode(n.id, place: true),
        ...part.all,
      ]);
      rows.add(RowDiff(
          id: n.id,
          kind: kind,
          title: n.title,
          color: n.color,
          change: VersionChange.removed,
          inBin: true));
      per[n.id] = steps;
      all.addAll(steps);
    } else if (c.live(n.id)) {
      rows.add(RowDiff(
          id: n.id,
          kind: kind,
          title: n.title,
          color: n.color,
          change: VersionChange.moved,
          movedTo: c.now.nodes[n.id]?.parentId));
    }
  }
  for (final n in nowKids) {
    if (thenIds.contains(n.id)) continue;
    rows.add(RowDiff(
        id: n.id,
        kind: c.kindOf(n),
        title: n.title,
        color: n.color,
        change: VersionChange.added));
    per[n.id] = [ToBin(n.id)];
    all.add(ToBin(n.id));
  }
  return (
    boxes: const [],
    boxesAdded: 0,
    rows: rows,
    all: _ordered(all),
    perItem: per,
  );
}

/// The order the edits must run in: things come out of the bin and get their
/// place before anything is written into them, and nothing goes to the bin
/// until the rest is done.
List<RestoreStep> _ordered(List<RestoreStep> steps) => [
      ...steps.whereType<BackFromBin>(),
      ...steps.whereType<PutNode>(),
      ...steps.whereType<PutPage>(),
      ...steps.whereType<PutBox>(),
      ...steps.whereType<DropBox>(),
      ...steps.whereType<ToBin>(),
    ];
