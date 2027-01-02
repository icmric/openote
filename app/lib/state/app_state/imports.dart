// What an import uses to write pages, and finishing one that stopped.
part of '../app_state.dart';

extension AppImports on AppState {
  /// Create a node during import. Returns the stored node.
  TreeNode importNode(String nb, TreeNode n) => _putNode(nb, n);

  /// Write a page's blocks during import.
  void importPage(String nb, String pageId, List<Block> blocks, PageProps p) =>
      _writePage(nb, pageId, blocks, p);

  /// Write a whole page to the notebook and its history, for a page that is
  /// not being edited on screen: an import, a restore.
  ///
  /// **Ink goes to its stored shape here, as in [flushSave].** A page read
  /// with [readPage] has each stroke as its own block still pointing at the
  /// whole drawing, and written like that every one of them opens all of it.
  void _writePage(String nb, String pageId, List<Block> blocks, PageProps p) {
    final stored = InkStorage.persistAll(
        blocks, (bytes) => importBlob(nb, bytes, inkMimeType),
        inkVersion: _inkWriteVersion(nb));
    final rec = _recorderFor(nb);
    // The container copy this write replaces is the "before": the change
    // recorded is what this write did to it, never what the container lacks
    // that the replay holds (D1).
    final before = rec == null ? null : _storedSnapshot(nb, pageId);
    _repo.writePage(nb, pageId, stored, p);
    if (rec != null && before != null) {
      rec.recordEdit(before: before, after: PageSnapshot.of(pageId, stored, p));
    }
  }

  /// Store a blob during import (images pulled out of a `.one` file).
  String importBlob(String nb, Uint8List bytes, String mime) {
    final hash = _repo.putBlob(nb, bytes, mime);
    // **Deliberately does NOT say the bytes arrived.** It is the one write
    // that never rescues a placeholder, and the one that would cost most if
    // it tried: every local route stores the bytes BEFORE creating the block
    // that names them — a drop, a paste, the Insert menu and the OneNote
    // importer all do — so no view is ever waiting on one of these.
    //
    // And it runs in bulk. `flushSave` persists every ink stroke through here
    // on the debounce, and an import writes one per picture, so notifying
    // from here would fire a rebuild per blob — during a save, while someone
    // is drawing — and each rebuild would send every missing image back to
    // the disk. Exactly the storm `blobRevision` exists to avoid.
    // The op records only the hash, mime and size; the bytes are written to
    // `blobs/<sha256>` — content-addressed and immutable, so they need no merge
    // logic and can be fetched lazily (ADR-0006 §3). Putting megabytes of image
    // into an append-only log would make it unbounded and unreadable.
    _recorderFor(nb)?.blob(hash, mime, bytes.length, bytes);
    return hash;
  }

  /// Hard-delete a node during import — used to clear a partially seeded
  /// notebook before re-seeding it, never on user data.
  void importPurgeNode(String nb, String id) {
    _repo.purgeNode(nb, id);
    _recorderFor(nb)?.nodePurged(id);
  }

  /// The tree of any notebook, open or not.
  List<TreeNode> importNodes(String nb) => _repo.loadNodes(nb);

  /// Run [body] as ONE transaction. Import writes hundreds of pages; without
  /// this each would pay its own commit.
  T importBatch<T>(String nb, T Function() body) =>
      _repo.runInTransaction(nb, body);

  /// Create the notebook an import targets. Unlike [createNotebook] this does
  /// not switch to it or flush the current page: the importer builds the whole
  /// notebook first and only then calls [selectNotebook], which flushes. The
  /// asymmetry is deliberate — switching mid-import would show the user a
  /// half-built notebook — and it is safe only because of that later switch.
  Future<NotebookRef> importCreateNotebook(String title) =>
      _repo.createNotebook(title);

  /// Point a freshly imported notebook's own cross-references at itself.
  ///
  /// Returns how many pages were changed. Run once, after the whole import,
  /// for the reason in `onenote/graph_links.dart`: a link on the first page
  /// routinely points at the last one.
  ///
  /// Only pages that actually contain a `onenote:` link are read and written —
  /// on a real notebook that is a handful out of hundreds, and reading every
  /// page back to change nothing would cost more than the import did.
  int relinkImportedPages(String nb, Map<String, String> pageIdsByOneNoteId) {
    if (pageIdsByOneNoteId.isEmpty) return 0;
    var changed = 0;
    for (final pageId in pageIdsByOneNoteId.values) {
      final data = _repo.readPage(nb, pageId);
      var touched = false;
      final blocks = <Block>[];
      for (final b in data.blocks) {
        final text = b.content['text'] as String?;
        if (text == null || !hasOneNoteLink(text)) {
          blocks.add(b);
          continue;
        }
        final next = relinkMarkdown(text, pageIdsByOneNoteId);
        if (next == text) {
          blocks.add(b);
          continue;
        }
        touched = true;
        blocks.add(b..content['text'] = next);
      }
      if (!touched) continue;
      importPage(nb, pageId, blocks, data.props);
      changed++;
    }
    return changed;
  }

  /// Settle the OneNote page links of a freshly imported `.one` notebook:
  /// `[label](onenote:…)` in the pages named by [linkPages] becomes a link to the
  /// page it was imported as (`[[label|id]]`), or the label with its address.
  /// Run once, after every page exists, for the reason given on
  /// [relinkImportedPages]. Returns how many pages changed.
  int settleImportedLinks(
      String nb, Map<String, String> pageGuids, List<String> linkPages) {
    var changed = 0;
    for (final pageId in linkPages) {
      final data = _repo.readPage(nb, pageId);
      var touched = false;
      final blocks = <Block>[];
      String settle(String t) => settleOneNoteLinks(t, pageGuids)
          .replaceAll(kMissingPictureToken, '*${strings.pictureMissing}*');
      for (final b in data.blocks) {
        final text = b.content['text'] as String?;
        final next = text == null ? null : settle(text);
        if (text != null && next != text) {
          touched = true;
          blocks.add(b..content['text'] = next);
          continue;
        }
        final cells = b.content['cells'];
        if (cells is List) {
          final settled = [
            for (final row in cells)
              [for (final c in (row as List)) c is String ? settle(c) : c]
          ];
          if (jsonEncode(settled) != jsonEncode(cells)) {
            touched = true;
            blocks.add(b..content['cells'] = settled);
            continue;
          }
        }
        blocks.add(b);
      }
      if (!touched) continue;
      importPage(nb, pageId, blocks, data.props);
      changed++;
    }
    return changed;
  }

  /// Bring a notebook over from OneNote, over the internet.
  ///
  /// Starts a background job and returns immediately: the import writes a
  /// section at a time, so the notebook fills in on screen while the person
  /// carries on. Everything difficult lives in `onenote/` — this is the seam
  /// the UI presses, and it exists so a dialog never has to hold a Graph
  /// client or a token.
  /// Start bringing [notebook] in. Returns the job, or null when another
  /// import is still running. [queueIndex] and [queueTotal] say which of
  /// several ticked notebooks this is (`export/onenote_queue.dart`), for the
  /// card's title.
  Future<ImportJob?> importFromOneNoteCloud({
    required GraphAuth auth,
    required GraphNotebook notebook,
    int queueIndex = 0,
    int queueTotal = 1,
  }) async {
    final job = ImportJob.startFromCloud(this, notebook.name,
        (sink, onProgress, shouldCancel) async {
      final client = GraphClient(token: auth.accessToken, words: strings);
      try {
        return await importNotebookFromGraph(
          client: client,
          notebookId: notebook.id,
          sink: sink,
          onProgress: onProgress,
          shouldCancel: shouldCancel,
        );
      } finally {
        client.close();
      }
    }, graphNotebookId: notebook.id);
    job
      ?..queueIndex = queueIndex
      ..queueTotal = queueTotal;
    return job;
  }

  // ── An import that stopped before it finished ──────────────────────────

  String _unfinishedKey(String nb) => 'onenote.unfinished:$nb';

  /// What is left of an import that stopped early, or null.
  UnfinishedImport? unfinishedImportFor(String nb) =>
      UnfinishedImport.fromJson(_repo.getSetting(_unfinishedKey(nb)));

  /// Every notebook holding a half-finished import.
  ///
  /// Read at startup so a notebook that was mid-import when the app was closed
  /// still says so when it comes back — which is most of the point. An import
  /// interrupted by quitting is exactly the case somebody would otherwise
  /// never be told about.
  List<(String, UnfinishedImport)> unfinishedImports() => [
        for (final n in _repo.notebooks)
          if (unfinishedImportFor(n.id) case final u?) (n.id, u),
      ];

  void recordUnfinishedImport(String nb, UnfinishedImport u) {
    _repo.setSetting(_unfinishedKey(nb), u.toJson());
    _changed();
  }

  /// Forget it. Called when the import finishes, and when somebody dismisses
  /// the reminder for good.
  void clearUnfinishedImport(String nb) {
    _repo.setSetting(_unfinishedKey(nb), null);
    _changed();
  }

  /// **Finish an unfinished import without being asked, when it is safe to.**
  ///
  /// Four conditions, all of which have to hold, and each of which is there
  /// because the alternative is worse than not finishing at all:
  ///
  ///   * **Nobody stopped it.** [UnfinishedImport.mayRetryAt] refuses for ever
  ///     on a record somebody cancelled. An app that quietly restarts the
  ///     thing you just stopped is worse than one that forgets.
  ///   * **Long enough has passed.** An hour — see [kUnfinishedRetryAfter].
  ///     Trying again straight away is how a throttled account stays
  ///     throttled.
  ///   * **Nothing else is importing.** Two imports at once would halve each
  ///     other's speed and confuse every surface that reports on them.
  ///   * **There is still a sign-in.** Resuming must never pop a Microsoft
  ///     login window at somebody who is in the middle of writing; if the
  ///     credential has gone, the reminder stays and waits to be pressed.
  ///
  /// Returns the notebook it started on, or null if it did nothing — which is
  /// the ordinary case and is not a failure.
  Future<String?> maybeResumeUnfinishedImport({DateTime? now}) async {
    if (ImportJob.current != null && !ImportJob.current!.isFinished) {
      return null;
    }
    final at = now ?? DateTime.now();
    for (final (nb, u) in unfinishedImports()) {
      if (!u.mayRetryAt(at)) continue;
      final auth = GraphAuth(words: strings);
      if (!auth.hasStoredSignIn) continue;
      await resumeOneNoteImport(auth: auth, nb: nb);
      return nb;
    }
    return null;
  }

  /// Pick up where an unfinished import left off.
  ///
  /// Writes into the notebook that already exists rather than making another,
  /// and skips every page the earlier run wrote — so a page somebody has since
  /// edited is left exactly as they left it.
  Future<void> resumeOneNoteImport({
    required GraphAuth auth,
    required String nb,
  }) async {
    final u = unfinishedImportFor(nb);
    if (u == null) return;
    ImportJob.startFromCloud(this, u.notebookName,
        (sink, onProgress, shouldCancel) async {
      final client = GraphClient(token: auth.accessToken, words: strings);
      try {
        return await importNotebookFromGraph(
          client: client,
          notebookId: u.graphNotebookId,
          sink: sink,
          onProgress: onProgress,
          shouldCancel: shouldCancel,
          skipPageIds: u.donePageIds.toSet(),
          seedLinks: u.linkMap,
          // The notebook is the person's already; its sections are not a
          // starter to clear away (#58).
          purgeStarter: false,
        );
      } finally {
        client.close();
      }
    }, graphNotebookId: u.graphNotebookId, intoNotebook: nb, resuming: u);
  }

  /// Call after mutating a [TreeNode] in place (rename, indent) — those don't
  /// replace the list, so the setter above wouldn't notice.
  void bumpNodes() => nodesRevision++;

  /// **Which page is open, as a value to carry across an `await`.**
  ///
  /// Anything that reads, picks or copies something slowly and then writes it
  /// into "the open page" took the page it started on for granted. Capture
  /// this before the first await and ask [stillOpen] before writing: the same
  /// notebook and the same page, by exact id.
  ({String? notebook, String? page}) get openKey =>
      (notebook: notebookId, page: pageId);

  /// Whether the page [key] named is still the open one.
  bool stillOpen(({String? notebook, String? page}) key) =>
      key.page != null && key == openKey;

  TreeNode? get activeSection => node(activeSectionId);
}
