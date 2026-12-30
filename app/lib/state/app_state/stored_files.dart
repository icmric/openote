// Deleting a notebook's stored files on purpose: a picture, a PDF, another file,
// or the earlier saves of drawings that no page shows. *Largest files* ▸
// *Delete* (owner, 30 December 2026).
//
// **What makes this safe is the order, and the refusals.**
//
//  1. Every box that shows the file is taken off its page, as an ordinary edit
//     that syncs. A page is never left showing a file that is gone.
//  2. A `blob.forget` is recorded, so every device stops expecting the file.
//  3. Only then are the bytes deleted here. A stop between 2 and 3 leaves bytes
//     nobody needs; a stop before 2 leaves the notebook as it was.
//
// A file named inside a text box's own writing is refused, not guessed at:
// taking it out would mean rewriting someone's sentence.
part of '../app_state.dart';

/// What deleting some files would do, said before it is done.
class FileDeletePlan {
  const FileDeletePlan({
    required this.hashes,
    required this.bytes,
    required this.pages,
    required this.pageNames,
    required this.refusedPages,
    required this.refusedHashes,
  });

  /// The files that can be deleted.
  final List<String> hashes;
  final int bytes;

  /// Pages that lose a box.
  final int pages;

  /// A few of those pages' names, for the question.
  final List<String> pageNames;

  /// Pages whose own writing names a file; the file stays.
  final List<String> refusedPages;
  final Set<String> refusedHashes;

  bool get isEmpty => hashes.isEmpty;
}

/// What a delete did.
class FileDeleteResult {
  const FileDeleteResult(
      {required this.deleted,
      required this.freed,
      required this.pages,
      this.refused = 0,
      this.stuck = 0});

  /// Files forgotten.
  final int deleted;

  /// Bytes freed on this device.
  final int freed;

  /// Pages that lost a box.
  final int pages;

  /// Files left because something still names them.
  final int refused;

  /// Files whose bytes could not be removed (held by a cloud client).
  final int stuck;
}

/// Earlier saves are kept this long before they can be deleted, so a device
/// that was offline, or editing a drawing at the time, still finds the save its
/// edit started from.
const Duration kEarlierSaveAge = Duration(days: 14);

extension AppStoredFiles on AppState {
  /// Whether [nb] syncs through a server, which keeps its own copy of a deleted
  /// file until the server drops it.
  bool storedFilesOnServer(String nb) => _serverBridgeFor(nb) != null;

  /// **A file another device deleted on purpose** (`blob.forget`): delete this
  /// device's bytes too, so the space comes back everywhere, not only where the
  /// button was pressed.
  ///
  /// Only when the log still says it is forgotten (nothing put it back since)
  /// and no page here names it, whatever form the name is in. A cloud folder
  /// has usually deleted the file already; this is for the server's devices.
  void _dropForgottenBlobs(String nb, SyncRecorder r, List<Op> pending) {
    final hashes = <String>{};
    for (final op in pending) {
      if (op.kind != OpKind.blobForget) continue;
      final h = validBlobHash('${op.map['hash'] ?? ''}');
      if (h != null && r.state.forgotten.contains(h)) hashes.add(h);
    }
    if (hashes.isEmpty) return;
    final raw = StringBuffer();
    for (final t in _repo.everyStoredPageText(nb)) {
      raw.write(t);
    }
    for (final pg in r.state.pages.values) {
      raw.write(jsonEncode(pg.blocks));
    }
    final all = raw.toString();
    for (final h in hashes) {
      if (!all.contains(h)) r.store.deleteBlob(h);
    }
  }

  /// The hashes a block shows, in the forms a block can name them.
  static Set<String> _namedBy(Block b) {
    String? bare(Object? v) =>
        v is String && v.isNotEmpty ? v.replaceFirst('sha256:', '') : null;
    return {
      for (final k in const ['blob', 'pdf'])
        if (bare(b.content[k]) != null) bare(b.content[k])!,
      for (final r in InkStorage.refsOf(b.content))
        r.replaceFirst('sha256:', ''),
    };
  }

  /// The box that shows each file, by page id and then hash, so the list can
  /// take the person to the exact spot. A page that cannot be read is left out
  /// (the list then goes to the page).
  Map<String, Map<String, String>> boxesOfFiles(String nb) {
    final out = <String, Map<String, String>>{};
    final pages = <String>{for (final v in _repo.blobOwners(nb).values) ...v};
    for (final id in pages) {
      try {
        final data = _repo.readPage(nb, id);
        for (final b in data.blocks) {
          for (final h in _namedBy(b)) {
            (out[id] ??= {}).putIfAbsent(h, () => b.id);
          }
        }
      } catch (_) {}
    }
    return out;
  }

  /// Which pages show each of [hashes] as a box, and which only in writing.
  ///
  /// Reads every page that `blob_refs` says shows one of them, and then checks
  /// the raw text of **every** page for the hash, so a page the index missed
  /// (a locked page, an index not yet filled) still stops the delete.
  FileDeletePlan planFileDelete(String nb, Map<String, int> sizes) {
    final owners = _repo.blobOwners(nb);
    final wanted = sizes.keys.toSet();
    final boxPages = <String, Set<String>>{}; // page id -> hashes shown by box
    final refusedHashes = <String>{};
    final refusedPages = <String>{};
    final names = <String, String>{
      for (final n in _repo.spaceNodes(nb).values) n.id: n.title
    };

    // The pages the index names, read properly.
    final candidatePages = <String>{
      for (final h in wanted) ...?owners[h],
    };
    for (final id in candidatePages) {
      PageData page;
      try {
        page = _repo.readPage(nb, id);
      } catch (_) {
        // A page that cannot be read (locked) keeps every file it names.
        for (final h in wanted) {
          if (owners[h]?.contains(id) ?? false) {
            refusedHashes.add(h);
            refusedPages.add(names[id] ?? id);
          }
        }
        continue;
      }
      for (final b in page.blocks) {
        final named = _namedBy(b).intersection(wanted);
        if (named.isNotEmpty) {
          (boxPages[id] ??= <String>{}).addAll(named);
        }
        // Writing that names a file: not ours to rewrite.
        final text = b.content['text'];
        if (text is String && text.contains('sha256:')) {
          for (final h in wanted) {
            if (text.contains(h)) {
              refusedHashes.add(h);
              refusedPages.add(names[id] ?? id);
            }
          }
        }
      }
    }
    // The raw text of every page, for what the index missed.
    final raw = StringBuffer();
    for (final t in _repo.everyStoredPageText(nb)) {
      raw.write(t);
    }
    final all = raw.toString();
    for (final h in wanted) {
      if (!all.contains(h)) continue;
      final shown = boxPages.values.any((s) => s.contains(h));
      if (!shown) refusedHashes.add(h); // named somewhere we cannot read as a box
    }
    // **A file no page shows must also be old.** A picture's bytes can reach a
    // device before the page edit that shows it does; deleting it in that gap
    // would leave the page pointing at a file that was thrown away.
    final store = _recorderFor(nb)?.store;
    final cutoff = DateTime.now().subtract(kEarlierSaveAge);
    for (final h in wanted) {
      if (refusedHashes.contains(h) || boxPages.values.any((s) => s.contains(h))) {
        continue;
      }
      try {
        final f = store?.blobFile(h);
        if (f == null || !f.existsSync() || f.lastModifiedSync().isAfter(cutoff)) {
          refusedHashes.add(h);
        }
      } catch (_) {
        refusedHashes.add(h);
      }
    }
    final ok = [
      for (final h in sizes.keys)
        if (!refusedHashes.contains(h)) h
    ];
    final pageIds = {
      for (final e in boxPages.entries)
        if (e.value.any((h) => !refusedHashes.contains(h))) e.key
    };
    return FileDeletePlan(
      hashes: ok,
      bytes: ok.fold(0, (a, h) => a + (sizes[h] ?? 0)),
      pages: pageIds.length,
      pageNames: [for (final id in pageIds.take(4)) names[id] ?? id],
      refusedPages: refusedPages.toList(),
      refusedHashes: refusedHashes,
    );
  }

  /// Earlier saves of drawings that can go: no page names them, none is in any
  /// page's raw text, and the file is older than [kEarlierSaveAge].
  Future<Map<String, int>> deletableEarlierSaves(String nb) async {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) return const {};
    final blobsDir = p.join(ref.logDirPath, 'blobs');
    final entries =
        await offThreadUnlessTesting(() => scanBlobsFolder(blobsDir));
    final owners = _repo.blobOwners(nb);
    final raw = StringBuffer();
    for (final t in _repo.everyStoredPageText(nb)) {
      raw.write(t);
    }
    final rec = await warmRecorder(nb);
    if (rec == null) return const {};
    // The log's own copy of every page too: it can hold other devices' work the
    // container has not been given yet.
    for (final pg in rec.state.pages.values) {
      raw.write(jsonEncode(pg.blocks));
    }
    final all = raw.toString();
    final cutoff = DateTime.now().subtract(kEarlierSaveAge);
    final out = <String, int>{};
    for (final e in entries) {
      if (e.kind != SpaceKind.drawing) continue;
      if (owners.containsKey(e.hash)) continue;
      if (all.contains(e.hash)) continue;
      final f = rec.store.blobFile(e.hash);
      try {
        if (f == null || f.lastModifiedSync().isAfter(cutoff)) continue;
      } catch (_) {
        continue;
      }
      out[e.hash] = e.bytes;
    }
    return out;
  }

  /// Delete [hashes] (from [planFileDelete] or [deletableEarlierSaves]).
  ///
  /// Refuses on a read-only notebook, and re-plans just before it acts, so a
  /// page that changed since the question was asked is still safe.
  Future<FileDeleteResult> deleteStoredFiles(
      String nb, Map<String, int> sizes) async {
    if (notebookIsReadOnly(nb) || sizes.isEmpty) {
      return const FileDeleteResult(deleted: 0, freed: 0, pages: 0);
    }
    await flushSave();
    // Catch up with the other devices first, or a pull would write the boxes
    // back over what is done here.
    await syncPull(nb);
    final rec = await warmRecorder(nb);
    if (rec == null || rec.containerBehind.isNotEmpty) {
      return const FileDeleteResult(deleted: 0, freed: 0, pages: 0);
    }

    final plan = planFileDelete(nb, sizes);
    final doomed = plan.hashes.toSet();

    // Leave the page being edited, so nothing in memory writes the boxes back.
    // Selecting another page also clears undo, which could otherwise bring back
    // a box whose file is gone.
    final owners = _repo.blobOwners(nb);
    final open = notebookId == nb ? pageId : null;
    if (open != null &&
        doomed.any((h) => owners[h]?.contains(open) ?? false)) {
      await selectPage(null);
    }

    await _stopWatching();
    var pages = 0;
    try {
      final pageIds = {
        for (final h in doomed) ...?owners[h],
      };
      for (final id in pageIds) {
        final data = _repo.readPage(nb, id);
        final kept = [
          for (final b in data.blocks)
            if (AppStoredFiles._namedBy(b).intersection(doomed).isEmpty) b
        ];
        if (kept.length == data.blocks.length) continue;
        importBatch(nb, () => importPage(nb, id, kept, data.props));
        pages++;
      }
      // Recorded, then deleted.
      final freed = rec.forgetBlobs(doomed);
      // A server keeps its own copy unless it is told: say so now, and again
      // on the next connection if it cannot be reached.
      final bridge = _serverBridgeFor(nb);
      if (bridge != null) unawaited(bridge.dropFromServer(doomed));
      final left = [for (final h in doomed) if (rec.store.hasBlob(h)) h];
      _invalidateSyncStatus();
      if (!_disposed) _changed();
      return FileDeleteResult(
          deleted: doomed.length,
          freed: freed,
          pages: pages,
          refused: sizes.length - doomed.length,
          stuck: left.length);
    } finally {
      _startWatching();
    }
  }

  // ── Tidy up by itself ─────────────────────────────────────────────────

  /// What pressing Tidy up could give back, for the question's last line.
  int tidyEstimate(String nb) {
    final e = _repo.tidyEstimate(nb);
    return e.empty + e.copies;
  }

  /// Compact a notebook's working file without holding up the window, and
  /// hand back what it gave back.
  Future<SpaceReclaim> reclaimFreeSpaceInBackground(String nb) async {
    await flushSave();
    final r = await _repo.reclaimFreeSpaceInBackground(nb);
    if (r.freed > 0) _changed();
    return r;
  }


  /// The tidy up that needs no button, run once the notebook is quiet.
  ///
  /// Two jobs: compact a working file that is mostly empty space, and remove
  /// the older second copies of pictures and drawings that only legacy
  /// notebooks carry. The second needs every safety check Tidy up has, and one
  /// more: for a notebook in a cloud drive folder the files must be known to be
  /// on this device already (only OneDrive on Windows can say; any other drive leaves it to the button), because
  /// checking them would otherwise make the drive download them. Anything that
  /// refuses, refuses quietly and the Tidy up button is still there.
  Future<void> _autoTidy(String nb) async {
    if (_autoTidying || _disposed) return;
    if (_dirty || _pulling || _importingNotebooks.contains(nb)) return;
    if (notebookIsReadOnly(nb)) return;
    _autoTidying = true;
    try {
      final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
      if (ref == null) return;
      var est = _repo.tidyEstimate(nb);
      // A cloud drive's files are only checked when they are known to be on
      // this device already: asking would otherwise make the drive download them.
      final cloud = cloudFolderContaining(ref.logDirPath, also: _syncRoots);
      // Only a provider whose "online only" mark is documented is trusted:
      // OneDrive shows it in the file attributes. Google Drive's streaming
      // drive is a virtual drive of its own and is not known to mark anything,
      // so for it (and Dropbox and the rest) nothing is read: the button does
      // it. Syncthing keeps every file on the device.
      final blobsLocal = switch (cloud?.kind) {
        null || CloudKind.syncthing => true,
        CloudKind.oneDrive => await filesAllOnDevice(
                '${ref.logDirPath}${Platform.pathSeparator}blobs') ==
            true,
        _ => false,
      };
      if (est.copies > 0 && blobsLocal) {
        final r = await reclaimContainerBlobs(nb, vacuum: false);
        if (r.done) est = _repo.tidyEstimate(nb);
      }
      if (_dirty || _pulling || _disposed) return;
      final size = File(ref.file).existsSync() ? File(ref.file).lengthSync() : 0;
      if (est.empty >= (1 << 20) && est.empty * 4 >= size) {
        await reclaimFreeSpaceInBackground(nb);
      }
    } catch (_) {
      // Never the person's problem: the button is still there.
    } finally {
      _autoTidying = false;
    }
  }
}
