// Earlier versions of a page and of a whole notebook, and bringing one back.
part of '../app_state.dart';

extension AppVersions on AppState {
  /// The index as it stands, without going to disk. Null before the first
  /// [refreshHistory] — a caller that needs it fresh awaits that instead.
  NotebookHistory? historyOf(String nb) => _histories[nb];

  String? historyTroubleFor(String? nb) =>
      nb == null ? null : _historyTrouble[nb];

  Future<NotebookHistory?> refreshHistory(String nb) async {
    if (!AppState.syncLogEnabled) return null;
    final store = _bareLog(nb);
    if (store == null || !store.opsDir.existsSync()) return null;
    final inFlight = _historyCatchUps[nb];
    if (inFlight != null) {
      await inFlight;
      return _histories[nb];
    }
    final f = _catchUpHistory(nb, store);
    _historyCatchUps[nb] = f;
    try {
      await f;
    } finally {
      _historyCatchUps.remove(nb);
    }
    return _histories[nb];
  }

  Future<void> _catchUpHistory(String nb, OpLogStore store) async {
    final h = _histories.putIfAbsent(nb, () => _repo.loadHistory(nb));
    try {
      _historyTrouble.remove(nb);
      await HistoryCatchUp.run(
        store: store,
        history: h,
        offsetOf: (dev) =>
            (_repo.getSetting(AppState._historyOffsetKey(nb, dev)) as num?)?.toInt() ?? 0,
        remember: (dev, at) => _repo.setSetting(AppState._historyOffsetKey(nb, dev), at),
      );
      if (h.hasPendingWrites) _repo.flushHistory(nb, h);
      // Free, and only here: the label is what turns a device id into a name,
      // and doing it on the save path means a person never meets a question
      // about it at first run.
      // **A name the person typed follows them to a new device id.** An id is
      // replaced when another installation has been writing as this one (two
      // builds on one notebook, as a developer does), and the name lived in
      // the old id's file, so it came back as the machine's default. It is
      // remembered here, on this installation, and put back.
      final typed = _repo.getSetting(AppState._typedComputerNameKey) as String?;
      if (typed != null &&
          typed.isNotEmpty &&
          DeviceLabels.labelOf(store, localDeviceId()) == null) {
        DeviceLabels.set(store, localDeviceId(), typed);
      }
      DeviceLabels.ensureNamed(store, localDeviceId(), words: strings);
      // And which formats this build reads, so the notebook knows when every
      // device can read a newer one (ADR-0009 §5).
      FormatGate.announce(store, localDeviceId());
    } catch (e) {
      // **Start over rather than limp.** Both tables are derived, so the
      // repair for "we do not know how far we got" is to forget the offsets
      // and re-fold from the beginning — which costs one log read and cannot
      // lose a note. Carrying on from a half-advanced offset is the one
      // outcome that would leave the index permanently missing ops.
      debugPrint('[openote/history] rebuilding the change list: $e');
      for (final dev in store.deviceIds()) {
        _repo.setSetting(AppState._historyOffsetKey(nb, dev), null);
      }
      _histories.remove(nb);
      // **Remembered, so the dialog does not call this "nothing".** With the
      // tables dropped, `pageAuthors()` returns an empty map and
      // `recentDeletions()` an empty list, and the change dialog then told a
      // person "Nothing recorded for this page yet" and offered no way to
      // put back the page they had just deleted. That dialog's own opening
      // comment says an empty list reading as "nothing was recorded" is "the
      // one thing this must never say wrongly", and this was the path that
      // made it say exactly that.
      _historyTrouble[nb] = '$e';
    }
  }

  /// The last ten notable deletions, newest first.
  List<NotableDeletion> recentDeletions() =>
      notebookId == null ? const [] : (_histories[notebookId]?.deletions ?? const []);

  /// The name each device goes by in [nb]'s manifest. Absent means unnamed,
  /// which the interface renders as *"another computer"* and never as an id.
  Map<String, String> deviceLabels(String nb) {
    final store = _bareLog(nb);
    return store == null ? const {} : DeviceLabels.read(store);
  }

  /// True when [device] is another of this person's own devices on [nb]'s
  /// server (by the server's own list of their devices). Their edits are the
  /// person's own, not somebody else's (owner, 25 Dec 2026).
  bool isMyOtherDevice(String nb, String device) {
    if (device == localDeviceId()) return false;
    final raw = _repo.getSetting(AppState._serverKey(nb));
    final org = raw is Map ? raw['org'] : null;
    if (org is! String) return false;
    // The ids come from the server's own list of this person's devices, never
    // from names: two people can share a name.
    final devices = _serverAccount(org)?.session?.raw['devices'];
    final mine = devices is Map ? devices['mine'] : null;
    if (mine is! List) return false;
    return mine.any((d) => d is Map && d['id'] == device && d['this'] != true);
  }

  /// What other people in this notebook see this computer called.
  String thisComputerLabel(String nb) {
    final store = _bareLog(nb);
    if (store == null) return DeviceLabels.defaultLabel(strings);
    return DeviceLabels.labelOf(store, localDeviceId()) ??
        DeviceLabels.defaultLabel(strings);
  }

  /// This computer's name, as the notebook you are in has it (they all have
  /// the same one once it is set from Settings).
  String get thisComputerName => notebookId == null
      ? DeviceLabels.defaultLabel(strings)
      : thisComputerLabel(notebookId!);

  /// Name this computer in every notebook here. False when any notebook's
  /// manifest could not be written; the others keep the new name.
  bool setThisComputerName(String label) {
    _repo.setSetting(AppState._typedComputerNameKey, label.trim());
    var ok = true;
    for (final n in _repo.notebooks) {
      if (_bareLog(n.id) == null) continue;
      ok = setThisComputerLabel(n.id, label) && ok;
    }
    return ok;
  }

  /// Rename this computer. False when the manifest could not be written.
  bool setThisComputerLabel(String nb, String label) {
    final store = _bareLog(nb);
    if (store == null) return false;
    final ok = DeviceLabels.set(store, localDeviceId(), label);
    if (ok) _changed();
    return ok;
  }

  /// The versions of [id] in the open notebook, newest first, or null when it
  /// has no history to read.
  ///
  /// [gap] splits the stretches of work; only a test changes it.
  Future<VersionList?> earlierVersionsOf(String id,
      {@visibleForTesting Duration? gap}) async {
    final nb = notebookId;
    final store = nb == null ? null : _bareLog(nb);
    if (nb == null || store == null || !store.opsDir.existsSync()) return null;
    await flushSave();
    return listVersions(store.dir.path, id, gapMs: gap?.inMilliseconds);
  }

  /// [id] as it was at [cut], compared with now, or null with no history.
  Future<VersionView?> earlierVersion(String id, VersionCut cut) async {
    final nb = notebookId;
    final store = nb == null ? null : _bareLog(nb);
    if (nb == null || store == null || !store.opsDir.existsSync()) return null;
    await flushSave();
    // Every page in scope as the notebook holds it, for the check that the
    // history reproduces it before anything is offered. **As stored**: read
    // with its strokes opened out, no page with handwriting ever matched.
    final pages = <String, String>{};
    for (final pid in _livePagesUnder(id)) {
      final data = _repo.readPageStored(nb, pid);
      pages[pid] =
          canonicalJson(containerPageMirror(pid, data.blocks, data.props));
    }
    return compareVersion(
      logDir: store.dir.path,
      targetId: id,
      cut: cut,
      existing: _repo.nodeIdsIn(nb),
      inBin: {for (final d in _repo.loadDeletedNodes(nb)) d.id},
      containerPages: pages,
      // What the container has folded, not a replay to now: otherwise any
      // other device's op not written through yet makes the check refuse.
      through: _foldedThrough(nb, store),
    );
  }

  /// [id] if it is a page, and every live page under it.
  Iterable<String> _livePagesUnder(String id) sync* {
    final kids = <String, List<TreeNode>>{};
    for (final n in nodes) {
      if (n.parentId != null) kids.putIfAbsent(n.parentId!, () => []).add(n);
    }
    if (node(id)?.kind == NodeKind.page) yield id;
    final stack = [id];
    while (stack.isNotEmpty) {
      for (final c in kids[stack.removeLast()] ?? const <TreeNode>[]) {
        if (c.kind == NodeKind.page) yield c.id;
        stack.add(c.id);
      }
    }
  }

  /// **Carry out a restore** planned by [earlierVersion]: all of it, or one
  /// row or box. Returns the moment just before it and where it ended in the
  /// history, for [undoRestore], or null when nothing could be written (a
  /// read-only notebook).
  ///
  /// **[plannedAt] is the `nowCut` of the view the steps came from.** A restore
  /// writes whole pages, so steps made against an older "now" would write over
  /// whatever arrived since (a card synced while the window was open). When the
  /// history has moved on, nothing is written and [RestoreStale] is thrown: the
  /// caller shows the person the comparison again. `before` is read here, after
  /// the pending edit is flushed, never taken from the view: undoing back to
  /// the view's moment would take everything since with it.
  ///
  /// No undo step is pushed: the notice's Undo restores the same things to
  /// how they were just before ([undoRestore]), which works across pages
  /// where the page-scoped undo stack can't.
  Future<({VersionCut before, VersionCut after})?> applyRestore(
      List<RestoreStep> steps,
      {VersionCut? plannedAt}) async {
    final nb = notebookId;
    if (nb == null || notebookIsReadOnly(nb) || steps.isEmpty) return null;
    await flushSave();
    final store = _bareLog(nb);
    final tip = store == null
        ? null
        : await historyTip(store.dir.path, through: _foldedThrough(nb, store));
    if (tip == null) return null;
    if (plannedAt != null && tip != plannedAt) throw const RestoreStale();
    // Box edits on one page are gathered, so the page is written once.
    // As stored, because a box in the history is a box as stored.
    final edited = <String, (List<Block>, PageProps)>{};
    (List<Block>, PageProps) pageOf(String pid) {
      final hit = edited[pid];
      if (hit != null) return hit;
      final data = _repo.readPageStored(nb, pid);
      return edited[pid] = (List<Block>.of(data.blocks), data.props);
    }

    // Opened out and put back by the save, as any page is, which also rights
    // handwriting an older version saved twice over (see [InkStorage]).
    void write(String pid, List<Block> blocks, PageProps props) => _writePage(
        nb,
        pid,
        InkStorage.workingAll(blocks, (h) => _repo.getBlob(nb, h)),
        props);

    final touched = <String>{};
    for (final s in steps) {
      switch (s) {
        case BackFromBin(:final id):
          _recordRestored(nb, _repo.restoreNode(nb, id));
        case PutNode(:final node):
          // A kind this build doesn't know is left as it is.
          if (AppState._nodeFromHistory(node) case final n?) _putNode(nb, n);
        case PutPage(:final pageId, :final blocks, :final props):
          write(pageId, [for (final b in blocks) Block.fromJson(b)],
              PageProps.fromJson(props));
          edited.remove(pageId);
          touched.add(pageId);
        case PutBox(:final pageId, :final block):
          final (list, _) = pageOf(pageId);
          list.removeWhere((b) => b.id == block['id']);
          list.add(Block.fromJson(block));
          touched.add(pageId);
        case DropBox(:final pageId, :final blockId):
          final (list, _) = pageOf(pageId);
          list.removeWhere((b) => b.id == blockId);
          touched.add(pageId);
        case ToBin(:final id):
          // Added since: to the recycle bin, never away.
          final at = nowMs();
          _repo.softDeleteNode(nb, id, at: at);
          _recorderFor(nb)?.nodeDeleted(id, at: at);
      }
    }
    for (final e in edited.entries) {
      write(e.key, e.value.$1, e.value.$2);
    }
    _binItems = null;
    reloadNodes();
    final open = pageId;
    if (open != null && !nodes.any((n) => n.id == open)) {
      await selectPage(
          nodes.where((n) => n.kind == NodeKind.page).firstOrNull?.id);
    } else if (open != null && touched.contains(open)) {
      await selectPage(open); // read back what was just written
    }
    _changed();
    final w = _recorderFor(nb)?.lastWritten;
    return w == null
        ? null
        : (before: tip, after: VersionCut(w.lamport, w.device, w.seq));
  }

  /// Per other device, the seq the container has folded to (see
  /// [earlierVersion]).
  Map<String, int> _foldedThrough(String nb, OpLogStore store) => {
        for (final dev in store.deviceIds())
          if (_repo.getSetting(SyncRecorder.foreignSeqKey(nb, dev))
              case final num seen)
            dev: seen.toInt(),
      };

  /// **Undo a restore**: put back what [applyRestore] changed, as it was at
  /// [before] (the moment before it). [after] is where the restore ended, and
  /// [item] the row or box that was restored, or null for all.
  ///
  /// **Refuses when anyone has changed those things since** (the result is
  /// [UndoRestore.changedSince], and nothing is written). On a notebook
  /// several people write in, a classmate may have edited the page after you
  /// restored it, and putting it back to before your restore would quietly
  /// take their edit away too.
  Future<UndoRestore> undoRestore(
      String targetId, VersionCut before, VersionCut after,
      {String? item}) async {
    final since = await earlierVersion(targetId, after);
    if (since == null || !since.rebuilt) return UndoRestore.failed;
    final touched = item == null ? since.all : since.perItem[item];
    if (touched != null && touched.isNotEmpty) return UndoRestore.changedSince;
    final view = await earlierVersion(targetId, before);
    if (view == null || !view.rebuilt) return UndoRestore.failed;
    final steps = item == null ? view.all : view.perItem[item];
    if (steps == null || steps.isEmpty) return UndoRestore.failed;
    try {
      return await applyRestore(steps, plannedAt: view.nowCut) == null
          ? UndoRestore.failed
          : UndoRestore.done;
    } on RestoreStale {
      return UndoRestore.changedSince;
    }
  }

  /// **Restore as a copy**: [targetId] as it was in [view], beside the
  /// original under [name], with new ids throughout. Nothing that is there
  /// now changes. Returns the copy's id.
  Future<String?> restoreVersionAsCopy(
      String targetId, VersionView view, String name) async {
    final nb = notebookId;
    final root = view.thenNodes[targetId];
    final original = node(targetId);
    if (nb == null || notebookIsReadOnly(nb) || root == null || original == null) {
      return null;
    }
    await flushSave();
    final live = {
      for (final e in view.thenNodes.entries)
        if (e.value['deletedAt'] == null) e.key: e.value
    };
    // Parents before children, in the order they had.
    final order = <String>[targetId];
    for (var i = 0; i < order.length; i++) {
      final kids = [
        for (final e in live.entries)
          if (e.value['parentId'] == order[i]) e.key
      ]..sort((a, b) =>
          '${live[a]!['position']}'.compareTo('${live[b]!['position']}'));
      order.addAll(kids);
    }
    final ids = {for (final id in order) id: newId()};
    // At the end of where the original is, everything inside it in its order.
    var seq = nowMs();
    String? firstPage;
    for (final id in order) {
      final n = live[id]!;
      final copy = AppState._nodeFromHistory({
        ...n,
        'id': ids[id],
        'parentId': id == targetId ? original.parentId : ids[n['parentId']],
        if (id == targetId) 'title': name,
        'position': 'a${(seq++).toString().padLeft(15, '0')}',
        'createdAt': null,
      }, copy: true);
      if (copy == null) continue;
      _putNode(nb, copy);
      if (copy.kind != NodeKind.page) continue;
      firstPage ??= copy.id;
      final page = view.thenPages[id];
      final oldToNew = <String, String>{};
      final blocks = [
        for (final b in (page?['blocks'] as List?) ?? const [])
          // A new id for every box, as Duplicate gives: a box's id is what a
          // reminder or a flashcard's history holds it by.
          Block.fromJson({
            ...(b as Map).cast<String, dynamic>(),
            'id': oldToNew['${b['id']}'] = newId(),
          })
      ];
      // Graphs and arrows name other boxes on the page by id.
      AppState.relinkGraphsIn(blocks, oldToNew);
      _writePage(nb, copy.id, blocks,
          PageProps.fromJson((page?['props'] as Map?)?.cast<String, dynamic>()));
    }
    _copyOwnProtection(targetId, ids[targetId]!);
    reloadNodes();
    if (firstPage != null) await selectPage(firstPage);
    _changed();
    return ids[targetId];
  }
}
