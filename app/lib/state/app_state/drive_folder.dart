// A notebook in a cloud folder that the device cannot open as a folder
// (Google Drive on Android): fetching from it and sending to it.
part of '../app_state.dart';

extension AppDriveFolder on AppState {
  /// Send this device's changes: to a Drive folder a few seconds after the
  /// writing stops (many edits move the timer out; one send follows), and to
  /// a server **while** the writing goes on.
  ///
  /// A server notebook sends a moment after the first edit and then as often
  /// as the server's pace allows, so the other person sees words arrive as
  /// they are typed (owner, 17 Dec 2026: "not sending an update while typing
  /// at all"). The timer is not moved out by later edits; they ride along.
  void scheduleFolderPush() {
    final nb = notebookId;
    if (nb == null) return;
    final server = isServerNotebook(nb);
    if (!server && !isFolderNotebook(nb)) return;
    if (server) {
      if (_folderPushTimer?.isActive ?? false) return;
      _folderPushTimer = Timer(AppState.kServerSendAfter, () => unawaited(pushFolderNow(nb)));
      return;
    }
    _folderPushTimer?.cancel();
    // A Drive folder is slow to write: wait for a pause.
    _folderPushTimer =
        Timer(const Duration(seconds: 8), () => unawaited(pushFolderNow(nb)));
  }

  /// Send now. Never throws; a failure is remembered, shown quietly, and tried
  /// again on the next change or tick. Does nothing for a notebook that is not
  /// in a Drive folder, or that this build cannot safely write to. [leaving]:
  /// the app is being left, so what waits for its turn goes at once.
  Future<void> pushFolderNow([String? notebook, bool leaving = false]) async {
    final nb = notebook ?? notebookId;
    if (nb == null || _disposed) return;
    final bridge = _bridgeFor(nb);
    if (bridge == null || notebookIsReadOnly(nb)) return;
    // Nothing is sent from a notebook that has not been read in all the way: what
    // this device would send is a diff against an old page.
    if (_needsFirstFold(nb)) return;
    try {
      // What is in memory goes to the log first; then the log goes up.
      if (nb == notebookId) await flushSave();
      final r = leaving && bridge is ServerBridge
          ? await bridge.sendAll()
          : await bridge.push();
      folderPushSummary = r.toString();
      _folderCheckedAt[nb] = DateTime.now();
      if (r.anything) debugPrint('[openote/folder] pushed: $r');
      if (_folderSendFailed.remove(nb) == true) _changed();
    } catch (e) {
      debugPrint('[openote/folder] push failed: $e');
      if (_folderSendFailed[nb] != true) {
        _folderSendFailed[nb] = true;
        _changed();
      }
    }
  }

  /// Look for the other devices' changes in the open notebook's Drive folder
  /// now (on coming back to the app). Never throws.
  Future<void> pullFolderNow() async {
    final nb = notebookId;
    if (nb == null || !isFolderNotebook(nb)) return;
    await _pullFolder(nb, force: true);
  }

  /// While a Drive-folder notebook is open: look for the other devices' changes
  /// and send ours, every half minute. Started once, by the first pull, and it
  /// follows whichever notebook is open then: it used to be tied to the first one
  /// it was started for, so with two Drive notebooks the second was never looked
  /// at between edits.
  void _startFolderTicker() {
    if (_folderTicker != null || _disposed) return;
    _folderTicker = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (_disposed) return;
      final nb = notebookId;
      if (nb == null || !isFolderNotebook(nb)) return;
      await _pullFolder(nb, force: true);
      await pushFolderNow(nb);
    });
  }

  /// Whether the last send of [nb]'s changes to its Drive folder failed.
  bool folderSendFailed(String nb) => _folderSendFailed[nb] == true;

  /// When [nb]'s Drive folder was last reached and found to have everything this
  /// phone has (or was given it). Null until the first time.
  DateTime? folderCheckedAt(String nb) => _folderCheckedAt[nb];

  /// What the Drive folder is called, when it is known (a notebook made here and
  /// put in Drive), for the sync card.
  String? folderName(String nb) {
    final raw = _repo.getSetting(AppState._folderKey(nb));
    final n = raw is Map ? raw['name'] : null;
    return n is String && n.isNotEmpty ? n : null;
  }

  /// **Put the open notebook, which lives on this phone, into a Drive folder.**
  ///
  /// [tree] is what Android's folder picker returned. A folder for the notebook
  /// is made inside it and filled (see `folder_publish.dart`), the notebook is
  /// recorded as living there, and from then on it is kept up to date the same
  /// way a notebook opened from Drive is. Returns null on success, or a message
  /// to show. Never throws. The notebook on this phone is not changed.
  Future<String?> putNotebookInFolder(
    String tree, {
    void Function(String stage)? onProgress,
    @visibleForTesting FolderApi? pickedForTest,
    @visibleForTesting FolderApi Function(String root)? atRootForTest,
  }) async {
    if (pickedForTest == null && !safAvailable) {
      return 'This is only on Android.'; // stays-english: no screen reaches it
    }
    final nb = notebookId;
    final ref = nb == null
        ? null
        : _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (nb == null || ref == null) {
      return strings.driveOpenFirst;
    }
    if (isFolderNotebook(nb)) return strings.driveAlready;
    try {
      onProgress?.call(strings.driveSaving);
      await flushSave();
      final logDir = Directory(ref.logDirPath);
      final store = OpLogStore(logDir)
        ..ensureInitialised(
            notebookId: nb, title: ref.title, words: strings);
      final local = store.readManifest();
      final shared = local['notebookId'] is String &&
              (local['notebookId'] as String).isNotEmpty
          ? local['notebookId'] as String
          : nb;
      final published = await publishNotebookToFolder(
        words: strings,
        pickedForTest ?? SafFolder(tree),
        logDir: logDir,
        title: ref.title,
        notebookId: shared,
        // The notebook's current name, in case it was renamed since the folder
        // for it was first made on this phone.
        manifest: {...local, 'notebookId': shared, 'title': ref.title},
        onStage: onProgress,
      );
      _repo.setSetting(AppState._folderKey(nb), {
        'tree': tree,
        'root': published.root,
        'notebookId': shared,
        'name': published.name,
        // Made here: there is no one else's history to read in first.
        'folded': true,
      });
      _folderBridges[nb] = FolderBridge(
          folder: atRootForTest != null
              ? atRootForTest(published.root)
              : SafFolder(tree, root: published.root),
          logDirPath: ref.logDirPath,
          ownDevice: localDeviceId());
      _folderPulledAt[nb] = DateTime.now();
      _folderSendFailed.remove(nb);
      _folderCheckedAt[nb] = DateTime.now();
      _startFolderTicker();
      _invalidateSyncStatus();
      _changed();
      return null;
    } on PublishProblem catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('[openote/folder] could not publish: $e');
      return strings.driveAddFailed;
    }
  }

  bool isFolderNotebook(String nb) => _repo.getSetting(AppState._folderKey(nb)) is Map;

  /// **A Drive-folder notebook whose history has not yet been folded in all the
  /// way.** Until it has, its pages in this device's container are only what the
  /// first part of the fold got to, and a page opened then is an OLD page: the
  /// open-time repairs (a table block becoming a table in its paragraph) run on
  /// it and write the result with a newer clock than the real, later edits, which
  /// then lose to it everywhere. So while this is true nothing is opened for
  /// editing and nothing is sent: see [selectPage] and [pushFolderNow].
  bool _needsFirstFold(String nb) {
    final raw = _repo.getSetting(AppState._folderKey(nb));
    return raw is Map && raw['folded'] != true;
  }

  void _markFolded(String nb) {
    final raw = _repo.getSetting(AppState._folderKey(nb));
    if (raw is Map && raw['folded'] != true) {
      _repo.setSetting(AppState._folderKey(nb), {...raw.cast<String, dynamic>(), 'folded': true});
    }
  }

  /// A pull that actually ran. [syncPull] answers "0" at once, without folding
  /// anything, when another pull (of any notebook) is running; for a first fold
  /// that answer is a lie by omission, so wait for the lane and then pull.
  Future<int> _syncPullComplete(String nb) async {
    for (var i = 0; i < 1200 && _pulling && !_disposed; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return syncPull(nb);
  }

  NotebookBridge? _bridgeFor(String nb) {
    final have = _folderBridges[nb];
    if (have != null) return have;
    if (isServerNotebook(nb)) return _serverBridgeFor(nb);
    final raw = _repo.getSetting(AppState._folderKey(nb));
    if (raw is! Map || !safAvailable) return null;
    final tree = raw['tree'];
    final dir = _repo.notebooks.where((n) => n.id == nb).firstOrNull?.logDir;
    if (tree is! String || dir == null) return null;
    final root = raw['root'];
    return _folderBridges[nb] = FolderBridge(
        folder: SafFolder(tree, root: root is String ? root : null),
        logDirPath: dir,
        ownDevice: localDeviceId());
  }

  /// Bring the folder's logs down, at most every twenty seconds. Never throws:
  /// a provider that is slow or away must not stop the notebook opening.
  Future<void> _pullFolder(String nb, {bool force = false}) async {
    final bridge = _bridgeFor(nb);
    if (bridge == null) return;
    final last = _folderPulledAt[nb];
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 20)) {
      return;
    }
    _folderPulledAt[nb] = DateTime.now();
    _startFolderTicker();
    try {
      // A time limit: a provider that never answers must not keep a notebook
      // "opening" for ever, nor hold up every pull that comes after it.
      final r = await bridge.pull().timeout(const Duration(seconds: 90));
      debugPrint('[openote/folder] pulled: $r');
    } catch (e) {
      debugPrint('[openote/folder] pull failed: $e');
    }
  }

  /// Open a notebook that lives in a Drive folder the person has chosen.
  ///
  /// The same shape as [joinNotebookFromGit]: pull into this device's own log
  /// directory, adopt it, select it, replay. Returns null on success, or a
  /// message to show. Never throws. **Reads only: nothing is written to the
  /// folder.**
  Future<String?> joinNotebookFromFolder(String tree,
      {String? rootDoc,
      void Function(String stage)? onProgress,
      @visibleForTesting FolderApi? folderForTest}) async {
    if (folderForTest == null && !safAvailable) {
      return 'This is only on Android.'; // stays-english: no screen reaches it
    }
    final FolderApi folder = folderForTest ?? SafFolder(tree, root: rootDoc);
    onProgress?.call(strings.openFolderLooking);
    final List<SafEntry> root;
    try {
      root = await folder.list();
    } catch (e) {
      return strings.openFolderUnreadable;
    }
    if (!root.any((e) => e.dir && e.name == 'ops')) {
      return strings.openFolderNotNotebook;
    }
    var title = strings.defaultNotebookName;
    String? knownId;
    final mf = root.where((e) => !e.dir && e.name == 'manifest.json').firstOrNull;
    if (mf != null) {
      try {
        final j = jsonDecode(utf8.decode(await folder.read(mf.id)));
        if (j is Map) {
          final t = j['title'];
          if (t is String && t.trim().isNotEmpty) title = t.trim();
          final i = j['notebookId'];
          if (i is String && i.isNotEmpty) knownId = i;
        }
      } catch (_) {
        // The name is cosmetic; the logs are the notebook.
      }
    }
    // Already here? Open that one rather than read a second copy.
    if (knownId != null) {
      for (final n in _repo.notebooks) {
        final raw = _repo.getSetting(AppState._folderKey(n.id));
        if (raw is Map && raw['notebookId'] == knownId) {
          await selectNotebook(n.id);
          return null;
        }
      }
    }

    final into = _repo.freeLogDirPath(title);
    final bridge = FolderBridge(
        folder: folder, logDirPath: into, ownDevice: localDeviceId());
    onProgress?.call(strings.openFolderReading);
    try {
      Directory(into).createSync(recursive: true);
      final r = await bridge.pull(includeOwn: true);
      debugPrint('[openote/folder] first pull: $r');
    } catch (e) {
      try {
        final d = Directory(into);
        if (d.existsSync()) d.deleteSync(recursive: true);
      } catch (_) {}
      return strings.openFolderReadFailed('$e');
    }

    onProgress?.call(strings.navOpening);
    final ref = await _repo.adoptLogDirectory(into, title: title);
    _repo.setSetting(
        AppState._folderKey(ref.id), {'tree': tree, 'root': rootDoc, 'notebookId': knownId});
    _folderBridges[ref.id] = bridge;
    _folderPulledAt[ref.id] = DateTime.now();
    // **The whole history is folded in BEFORE the notebook is shown.** Selecting
    // it first started the open-time fold in the background and let the page
    // load while that was half done, so the page opened was an old one, was
    // repaired, and was written back with a newer clock than the real edits (nine
    // tables went back to where they were first imported). The person is looking
    // at a progress dialog anyway; the work is the same, only the order is safe.
    _startOpening(ref.id);
    try {
      await _syncPullComplete(ref.id);
      _markFolded(ref.id);
      await selectNotebook(ref.id);
      reloadNodes();
      await _loadNotebook();
    } finally {
      _doneOpening(ref.id);
    }
    _changed();
    return null;
  }
}
