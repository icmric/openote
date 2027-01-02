// Notebooks in a synced folder: choosing it, noticing what other devices wrote,
// and the copies and backups kept beside it.
part of '../app_state.dart';

extension AppSyncedFolder on AppState {
  /// Points notebook [nb] at a new log directory made by [move], with the
  /// recorder and the folder watcher let go of the old one first and dropped
  /// again after, so nothing is written where nobody reads. The watcher is
  /// left stopped: the caller starts it once the notebook is reloaded.
  Future<String> _relocateLog(String nb, Future<String> Function() move) async {
    await flushSave();
    // **Let a recorder that is still warming finish first.** It was opened with
    // the OLD paths; installed after the removal below, it would write every
    // later edit into a log directory nobody reads, and the notebook would
    // look synced while nothing reached the folder. Found by the v1.0.3
    // "remove from this computer" test: a notebook moved straight after it
    // was made lost its next edit to the old folder.
    final warm = _recorderWarms[nb];
    if (warm != null) {
      try {
        await warm;
      } catch (_) {/* a failed warm installs nothing */}
    }
    // Drop the recorder: it holds the OLD path, and a stale log location would
    // silently write this device's ops somewhere nobody is looking.
    _recorders.remove(nb);
    // AWAITED, unlike everywhere else this is called: `moveNotebookTo` deletes
    // the old log directory, and on Windows that fails while the watcher still
    // holds a handle on it. The failure is swallowed there, which would leave
    // an orphaned `.onotebook` behind to collide with the next free-name
    // search — a silent, cumulative mess rather than an error.
    await _stopWatching();
    final String path;
    try {
      path = await move();
    } catch (_) {
      // Nothing moved: watch the old place again.
      unawaited(_startWatching());
      rethrow;
    }
    // And again now the move is done: a recorder that started warming DURING
    // the move read the old paths too. Whatever is open now is dropped, so
    // the next one is opened from the notebook's new place.
    for (var w = _recorderWarms[nb]; w != null; w = _recorderWarms[nb]) {
      try {
        await w;
      } catch (_) {/* a failed warm installs nothing */}
      if (identical(w, _recorderWarms[nb])) break;
    }
    _recorders.remove(nb);
    return path;
  }

  /// The cloud folder this notebook's **container** is sitting in, or null.
  ///
  /// Non-null only for notebooks an older build moved: until the v0.17 fix,
  /// sharing a notebook copied the `.onote` into the folder along with the
  /// logs, and a WAL SQLite database being replicated by a consumer sync client
  /// is the torn-database hazard ADR-0006 §2 describes. Nothing acts on this
  /// automatically — it is what the sync dialog offers a button for, and the
  /// user decides.
  CloudFolder? containerSyncFolder(String nb) {
    final path = notebookPath(nb);
    if (path == null) return null;
    return cloudFolderContaining(p.dirname(path), also: _syncRoots);
  }

  /// Copy this notebook's container back onto this computer and remove it from
  /// the cloud folder. The notes themselves — the `.onotebook` — do not move
  /// and keep syncing.
  Future<String> moveContainerOutOfSyncFolder(String nb) async {
    await flushSave();
    // The recorder holds the old container path, and `logDirPath` is about to
    // stop being derivable from it. Dropping it means the next mutation opens a
    // recorder that reads the registry fresh.
    _recorders.remove(nb);
    await _stopWatching();
    final path = await _repo.moveContainerOutOfSyncFolder(nb);
    _invalidateSyncStatus();
    if (nb == notebookId) {
      await _loadNotebook();
      _startWatching();
    }
    _changed();
    return path;
  }

  List<MirrorTarget> mirrorsFor(String nb) => _mirrors[nb] ?? const [];

  void addMirror(String nb, MirrorTarget t) {
    _mirrors.putIfAbsent(nb, () => []).add(t);
    _saveMirrors();
    _invalidateSyncStatus();
    // BEFORE the first run: a mirror copies `.onotebook/`, so mirroring a
    // notebook whose blobs were never materialised would produce a copy with no
    // images in it. The backfill is async, so the first run can still beat it —
    // mirrors are incremental and the next run picks up what landed late.
    materialiseBlobsIfShared(nb);
    // Run once immediately: a mirror you have to wait for is one you don't
    // trust yet.
    unawaited(runMirrors(nb));
    _changed();
  }

  /// Change how often a backup copies and how many copies it keeps. Takes
  /// effect at its next run; copies already over the new number are thinned
  /// then, not now.
  void updateMirror(String nb, String path,
      {int? keepVersions, Duration? every}) {
    final list = _mirrors[nb];
    if (list == null) return;
    final i = list.indexWhere((t) => t.path == path);
    if (i < 0) return;
    list[i] = list[i].copyWith(keepVersions: keepVersions, every: every);
    _saveMirrors();
    _changed();
  }

  void removeMirror(String nb, String path) {
    _mirrors[nb]?.removeWhere((t) => t.path == path);
    _saveMirrors();
    _invalidateSyncStatus();
    _changed();
  }

  /// Where default backups go, or null when that folder would be inside a
  /// cloud folder (a workspace kept in a synced Documents folder): then there
  /// is no default, rather than one that isn't what it says.
  String? get defaultBackupFolder {
    final dir = p.join(_repo.workspaceDir.path, '.backups');
    return cloudFolderContaining(dir, also: _syncRoots) == null ? dir : null;
  }

  /// Whether [nb] backs up on this device.
  bool backsUpOnThisDevice(String nb) => mirrorsFor(nb).any((t) => t.isDefault);

  /// Turn [nb]'s backup on this device on (five copies, one a day) or off.
  /// Off keeps the copies already made: they can still be restored.
  void setBackupOnThisDevice(String nb, bool on) {
    if (!on) {
      for (final t in mirrorsFor(nb).where((t) => t.isDefault).toList()) {
        removeMirror(nb, t.path);
      }
      return;
    }
    if (backsUpOnThisDevice(nb)) return;
    if (!_repo.notebooks.any((n) => n.id == nb)) return;
    final folder = defaultBackupFolder;
    if (folder == null) return;
    _mirrors.putIfAbsent(nb, () => []).add(MirrorTarget(
        path: folder,
        keepVersions: MirrorTarget.defaultBackupKeep,
        label: MirrorTarget.defaultLabel));
    _saveMirrors();
    _changed();
    unawaited(runMirrors(nb, force: true));
  }

  /// Take the Git history out of every backup this device knows of (backups
  /// copied it until 1 Dec 2026). Marked done only when every folder was
  /// reached, so an unplugged drive is tried again next start.
  Future<void> _dropGitFromBackups() async {
    if (_disposed) return;
    final holders = <String>{};
    for (final n in [..._repo.notebooks, ..._repo.trashedNotebooks]) {
      for (final b in _backupPlacesOf(n.id)) {
        holders.add(backupHolderOf(b.target, b.notebookDir));
      }
    }
    // The default folder is Openote's own: anything in it is a backup,
    // including those of notebooks this device no longer lists.
    final own = defaultBackupFolder;
    if (own != null) {
      try {
        for (final d in Directory(own).listSync().whereType<Directory>()) {
          holders.add(d.path);
        }
      } catch (_) {}
    }
    var failed = false;
    for (final h in holders) {
      if (_disposed) return;
      final r = await dropGitFromBackups(h);
      failed = failed || r.failed;
    }
    if (!failed && !_disposed) _repo.setSetting(AppState._backupsGitDroppedKey, true);
  }

  void _saveMirrors() => _repo.setSetting('mirrors', {
        for (final e in _mirrors.entries)
          e.key: [for (final t in e.value) t.toJson()]
      });

  /// Copy [nb] out to its mirrors, at most once a minute.
  ///
  /// Callers usually fire and forget, so the run is also parked in
  /// [_mirrorRuns] where [awaitMirrorRun] can find it. Not bookkeeping for its
  /// own sake: a mirror run is file I/O against two directories, and one still
  /// in flight when a test's fixture is torn down throws a `PathNotFound` that
  /// gets charged to whichever test is running next. That exact shape produced
  /// an intermittent Windows CI failure once already.
  Future<void> runMirrors(String nb, {bool force = false}) {
    final f = _runMirrors(nb, force: force);
    _mirrorRuns[nb] = f;
    unawaited(f.whenComplete(() {
      if (identical(_mirrorRuns[nb], f)) _mirrorRuns.remove(nb);
    }));
    return f;
  }

  /// Wait for any mirror run in flight for [nb]. Cheap when there is none.
  Future<void> awaitMirrorRun(String nb) async {
    final f = _mirrorRuns[nb];
    if (f != null) await f;
  }

  /// Wait for every background job this state has started — log replays, blob
  /// materialisations, mirror runs — to finish.
  ///
  /// These are all fire-and-forget by design: the UI must never wait on them.
  /// But "nobody waits" and "nobody can wait" are different, and the second is
  /// how late file I/O ends up landing after the directory it wants is gone —
  /// a log line at shutdown in the app, and in tests a failure charged to
  /// whichever test runs next.
  Future<void> settleBackgroundWork() async {
    // **A blob retry is dropped, not waited for.** It is a timer that has not
    // fired: nothing is in flight, so there is nothing to be consistent with,
    // and whoever is about to purge or move this folder should not wait
    // twenty seconds to find that out. Dropping it costs nothing — the next
    // open proves the notebook again — while keeping it would let a repair
    // write a blob, and `writeBlob` recreate `blobs/`, inside a directory
    // that is in the middle of being deleted. That is the recreated-husk
    // hazard `discardImportedNotebook` already warns about, by another door.
    for (final nb in _blobRetries.keys.toList()) {
      _cancelBlobRetry(nb);
    }
    // Each pass can start more work (a warm installs, which starts a
    // backfill), so drain until a pass finds nothing.
    for (var pass = 0; pass < 8; pass++) {
      final pending = <Future<void>>[
        ..._recorderWarms.values,
        ..._blobBackfills.values,
        ..._mirrorRuns.values,
        ..._autoPulls.values,
        ..._foldRuns,
        if (_housekeepingRun != null) _housekeepingRun!,
        if (_cardUpgradeRun != null) _cardUpgradeRun!,
      ];
      if (pending.isEmpty) return;
      await Future.wait(pending).catchError((_) => const <void>[]);
    }
  }

  Future<void> _runMirrors(String nb, {bool force = false}) async {
    final targets = mirrorsFor(nb);
    if (targets.isEmpty) return;
    final now = nowMs();
    if (!force && now - (_lastMirrorRun[nb] ?? 0) < AppState._mirrorMinGapMs) return;
    _lastMirrorRun[nb] = now;
    // A mirror copies `.onotebook/`, so it must not start while that directory
    // is still being filled with the notebook's images.
    await awaitBlobBackfill(nb);
    final src = notebookLogDir(nb);
    if (src == null) return;
    final trouble = _mirrorTrouble.putIfAbsent(nb, () => <String, String>{});
    for (final t in targets) {
      try {
        // A backup decides for itself whether a copy is due (from the dates
        // in its folder); [force] is "Copy now".
        await mirrorNotebook(src, t,
            containerPath: notebookPath(nb),
            snapshot: (dest) => _repo.snapshotContainer(nb, dest),
            force: force);
        trouble.remove(t.path);
      } catch (e) {
        // A mirror is a convenience; a failing one (USB stick unplugged,
        // network share down) must never interfere with editing. It must,
        // however, be ADMITTED: this used to be a `debugPrint` and nothing
        // else, and the notebook went on wearing a "Backed up" badge for a
        // term of notes that were never copied anywhere.
        debugPrint('[openote/mirror] ${t.path} failed: $e');
        trouble[t.path] = '$e';
      }
    }
    lastMirrorAt = nowMs();
    // The badge is derived from this, and the status is cached.
    _syncStatusCache.remove(nb);
    _changed();
  }

  Map<String, String> mirrorTroubleFor(String nb) =>
      _mirrorTrouble[nb] ?? const {};

  /// The `.onotebook` directory for a notebook, which is what gets mirrored.
  String? notebookLogDir(String nb) =>
      _repo.notebooks.where((n) => n.id == nb).firstOrNull?.logDirPath;

  /// Turn the folder watcher on or off.
  ///
  /// **Returns the Future, and turning it OFF is only true once that Future
  /// completes.** [OpFolderWatcher.stop] says so in bold and explains why: a
  /// `StreamSubscription.cancel()` is asynchronous, and on Windows the
  /// underlying `ReadDirectoryChangesW` handle is not released until it
  /// finishes — so between the call and the completion the watch is still
  /// live and can still deliver one more event, which re-arms the debounce
  /// and runs a pull.
  ///
  /// This used to discard that Future, which made "auto-sync is off" a
  /// statement about intent rather than about the operating system. It is
  /// what made `cloud_sync_test.dart`'s purge test flake **on Windows only**:
  /// the test turned both devices' watchers off, photographed the shared
  /// folder, purged, and photographed again — and on a starved runner the
  /// still-open watch fired in between, pulled, and appended to a log in that
  /// folder, so the purge was blamed for bytes it never wrote.
  ///
  /// The user-facing version of the same bug is worse than a flaky test: turn
  /// auto-sync off and immediately move or delete the notebook, and the delete
  /// races a handle that is still open. That is the exact failure the doc
  /// comment on `stop()` was written about.
  ///
  /// [_changed] fires first, so a toggle in the UI still moves at once.
  Future<void> setAutoSync(bool v) {
    autoSync = v;
    _repo.setSetting('autoSync', v);
    final settled = v ? _startWatching() : _stopWatching();
    _changed();
    return settled;
  }

  /// Whether the folder watcher is armed for the open notebook.
  bool get watchingForChanges => _watcher?.isWatching ?? false;

  /// Why it is not armed, or null when it is. The Sync dialog puts it into
  /// words in the reader's language.
  ///
  /// Each of these is a real reason it has been off in practice, and none of
  /// them said anything to the user.
  NotWatchingReason? get notWatchingReason {
    if (watchingForChanges) return null;
    if (!AppState.syncLogEnabled) return NotWatchingReason.logDisabled;
    if (!autoSync) return NotWatchingReason.switchedOff;
    if (notebookId == null) return NotWatchingReason.noNotebook;
    final store = _bareLog(notebookId!);
    if (store == null) return NotWatchingReason.noLog;
    if (!store.opsDir.existsSync()) return NotWatchingReason.noOpsFolder;
    return NotWatchingReason.unwatchable;
  }

  /// Start watching, having first stopped whatever was watching before.
  ///
  /// Returns the Future the stop half needs — see [setAutoSync] for why a
  /// discarded one is not merely untidy.
  Future<void> _startWatching() {
    final stopped = _stopWatching();
    if (!autoSync || notebookId == null || !AppState.syncLogEnabled) return stopped;
    // Paths and a device id — NOT a recorder. Opening a recorder here replayed
    // the whole log on the UI thread during startup's first frame, which was
    // most of "the app is locked up for the first few seconds after
    // launching". The watcher only needs to know where the logs live and which
    // one is ours; the recorder is opened (in the background) when a foreign
    // change actually arrives, which is the earliest moment its replayed state
    // is needed.
    final store = _bareLog(notebookId!);
    if (store == null) return stopped;
    final nb = notebookId!;
    final generation = _watchGeneration;
    // A test asks in order and has no drive to wait for.
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      if (!store.opsDir.existsSync()) return stopped;
      _armWatcher(store);
      return stopped;
    }
    // The log folder is often on a cloud drive, where even asking whether it
    // is there can wait for the network. It is asked without holding the
    // window, and the watcher is armed only if nothing has stopped or moved it
    // in the meantime.
    return stopped.then<void>((_) async {
      if (!await store.opsDir.exists()) return;
      if (_disposed || generation != _watchGeneration || notebookId != nb) {
        return;
      }
      _armWatcher(store);
    });
  }

  void _armWatcher(OpLogStore store) {
    _watcher = OpFolderWatcher(
      opsDir: store.opsDir,
      ownDevice: localDeviceId(),
      onForeignChange: () {
        final nb = notebookId!;
        lastForeignSignalAt = DateTime.now();
        debugPrint('[openote/sync] a foreign log changed — pulling');
        // Fire-and-forget: a failed pull must not take down the watcher, and
        // the next change (or the manual button) retries anyway.
        //
        // **But parked in [_autoPulls], for the same reason [runMirrors]
        // parks its run.** Fire-and-forget is about who WAITS, not about who
        // CAN wait, and a pull is the longest-running writer into the shared
        // folder there is. Without this, stopping the watcher stopped future
        // events and said nothing about the pull already in flight — so
        // `settleBackgroundWork()` could report everything quiet while a pull
        // was still folding ops and advancing a watermark. That is a real
        // hazard on the two paths that ask precisely that question before
        // touching the folder (purge and move), and it is what failed the
        // purge test on windows-latest even after the watcher stop itself
        // was already being awaited.
        final Future<void> f = syncPull(nb).then<void>((n) async {
          lastPullAt = DateTime.now();
          debugPrint('[openote/sync] auto-pull folded $n op(s)');
          _changed();
          // A pull is how the missing bytes ARRIVE. Without this, a notebook
          // that was told a picture was missing went on saying so until it
          // was closed and opened again, long after the file had landed.
          // Gated on there being something to clear, because the proof
          // re-hashes every blob in the notebook and no pull should pay that
          // when nothing is wrong.
          if (!_disposed && _blobHole.containsKey(nb)) {
            try {
              await proveBlobsPatiently(nb);
            } catch (_) {
              // The notebook left, the folder went away. The next pull or the
              // next open asks again.
            }
          }
        }).catchError((Object e) {
          debugPrint('[openote/sync] auto-pull failed: $e');
        });
        _autoPulls[nb] = f;
        unawaited(f.whenComplete(() {
          if (identical(_autoPulls[nb], f)) _autoPulls.remove(nb);
        }));
      },
    )..start();
  }

  /// Stop the folder watcher, and wait for the work it already started.
  ///
  /// **Whoever is about to touch that directory must await this.** The rule
  /// was written for `moveNotebookToFolder`, which deletes the old log
  /// directory next — but it is the same rule for anything that is about to
  /// assert the folder did not change, or to delete a notebook out of it, and
  /// [setAutoSync] dropping this future is what made the shared-folder purge
  /// test flake on Windows. See `FolderWatch.stop` for why the cancel is
  /// asynchronous, and why Windows is where it shows.
  ///
  /// **Two things have to settle, not one.** Stopping the watch ends future
  /// events; it says nothing about a pull the watch has ALREADY fired, and
  /// that pull is the actual writer — it folds foreign ops and advances a
  /// watermark, both inside the folder the caller is about to move, purge or
  /// photograph. Awaiting only the handle release left that hole, and the
  /// purge test went on failing on windows-latest until [_autoPulls] closed
  /// it.
  ///
  /// `dispose` is the one place that legitimately cannot wait: it is
  /// synchronous by signature, and the process is going anyway.
  Future<void> _stopWatching() async {
    _watchGeneration++;
    final w = _watcher;
    _watcher = null;
    await w?.stop();
    final pulls = _autoPulls.values.toList();
    if (pulls.isNotEmpty) {
      await Future.wait(pulls).catchError((_) => const <void>[]);
    }
  }

  /// Where this notebook lives, for the sync surface.
  String? notebookPath(String nb) =>
      _repo.notebooks.where((n) => n.id == nb).firstOrNull?.file;

  /// Devices that have written to this notebook, for the status surface.
  ///
  /// **Cached with a short TTL.** This is a synchronous directory listing, and
  /// the status bar that shows it rebuilds on every notify — i.e. every
  /// keystroke. Worse, once the notebook is in a cloud folder that listing hits
  /// a sync-client-backed (sometimes network) path, so uncached it cost
  /// milliseconds *per character typed*. The count changes only when another
  /// device appears, which is not a per-frame event.
  int syncDeviceCount(String nb) {
    final now = nowMs();
    final hit = _deviceCountCache[nb];
    if (hit != null && now - hit.at < 5000) return hit.count;
    // A bare store, NOT `_recorderFor`. The count is a directory listing
    // (0.24 ms); a recorder open replays the whole log (~0.5 s for a big
    // imported notebook) — and this is called from every sync dot's first
    // paint, which made launching the app and finishing an import freeze for
    // as long as the replay took. A status read must never pay a writer's
    // setup cost. (A side effect goes with it: painting a dot no longer
    // *creates* `.onotebook` directories for notebooks that had none.)
    // `activeDeviceIds`, NOT `deviceIds`. A listing of `ops/` counts every
    // identity that ever wrote, and nothing deletes a log — so a reinstall, a
    // restored backup or an identity fork each add one for ever and the number
    // only ever climbs. See `OpLogStore.activeDeviceIds`.
    final me = _repo.getSetting(DeviceIdentity.settingsKey) as String?;
    final n = _bareLog(nb)?.activeDeviceIds(alsoCount: me).length ?? 0;
    _deviceCountCache[nb] = (count: n, at: now);
    return n;
  }

  /// Read-only view of a notebook's log directory. No replay, no directory
  /// creation, no identity check — safe to call from paint.
  OpLogStore? _bareLog(String nb) {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) return null;
    return OpLogStore.forNotebook(ref.file, logDir: ref.logDir);
  }

  /// Drop [nb]'s cached device count, for a test that changes the logs under it.
  ///
  /// The cache holds for five seconds so that painting a dot does not list a
  /// directory on every frame, which means a test writing a log and asking again
  /// gets the stale answer and passes for the wrong reason.
  @visibleForTesting
  void invalidateDeviceCountForTest(String nb) => _deviceCountCache.remove(nb);

  void _startSyncStatusPolling() {
    _syncStatusPoll?.cancel();
    _syncStatusPoll =
        Timer.periodic(const Duration(seconds: 20), (_) => _pollSyncStatus());
  }

  /// Run one poll now — what the timer does, exposed so a test can drive it
  /// without waiting twenty seconds.
  @visibleForTesting
  void debugPollSyncStatus() => _pollSyncStatus();

  void _pollSyncStatus() {
    final nb = notebookId;
    if (nb == null) return;
    final before = syncStatus(nb);
    _invalidateSyncStatus();
    final after = syncStatus(nb);
    if (before.isSynced == after.isSynced &&
        before.devices == after.devices &&
        before.mirrors == after.mirrors &&
        before.folder?.path == after.folder?.path) {
      return;
    }
    _changed();
  }

  /// Drop the cached count after something that can change it.
  void _invalidateSyncStatus() {
    _deviceCountCache.clear();
    _syncStatusCache.clear();
    _classInfo.clear();
  }

  List<CloudFolder> get syncRoots => List.unmodifiable(_syncRoots);

  /// Record [dir] as a sync location. Idempotent.
  void rememberSyncRoot(String dir) {
    if (dir.trim().isEmpty) return;
    if (_syncRoots.any((f) => p.equals(f.path, dir))) return;
    _syncRoots.add(describeChosenFolder(dir));
    _persistSyncRoots();
    _invalidateSyncStatus();
    // Calling a folder a sync location can make notebooks already inside it
    // shared. Only the ones with a recorder open are re-checked here — the rest
    // get the right answer when theirs is opened, which the notebook list does
    // for all of them the moment it draws their sync dots.
    for (final nb in _recorders.keys.toList()) {
      materialiseBlobsIfShared(nb);
    }
    _changed();
  }

  void _persistSyncRoots() => _repo.setSetting('syncRoots', [
        for (final f in _syncRoots)
          {'path': f.path, 'name': f.name, 'kind': f.kind.name}
      ]);

  /// Restore the remembered roots. Public and standalone, like `study.load()`
  /// and `planner.load()` — `init()` needs a widgets binding, and a test of
  /// what survives a restart should not need a whole application to ask.
  void loadSyncRoots() {
    final raw = _repo.getSetting('syncRoots');
    if (raw is! List) return;
    for (final e in raw) {
      if (e is! Map) continue;
      final path = e['path'];
      if (path is! String || path.isEmpty) continue;
      if (_syncRoots.any((f) => p.equals(f.path, path))) continue;
      _syncRoots.add(CloudFolder(
        name: e['name'] as String? ?? p.basename(path),
        path: path,
        kind: CloudKind.values.asNameMap()[e['kind']] ?? CloudKind.other,
      ));
    }
  }

  /// What to show the user about this notebook's sync state.
  ///
  /// Answers "where does this notebook live", not "how many devices have
  /// touched it" — those differ for the entire period between setting sync up
  /// and a second device appearing, which is precisely when the user is
  /// looking for confirmation that it worked.
  SyncStatus syncStatus(String nb) {
    final now = nowMs();
    final hit = _syncStatusCache[nb];
    if (hit != null && now - hit.at < 5000) return hit.status;

    // The LOG directory, not the container: a device that joined a shared
    // notebook keeps its container in the local workspace, so asking where the
    // container is told that device it wasn't syncing — while it was.
    final path = notebookLogDir(nb);
    final folder =
        path == null ? null : cloudFolderContaining(path, also: _syncRoots);
    final devices = syncDeviceCount(nb);
    final status = SyncStatus(
      folder: folder,
      devices: devices,
      // **Copies that WORKED**, not copies that were configured. A backup
      // pointed at an unplugged USB stick used to count here, and the dot,
      // the notebook list and the status bar all said "Backed up".
      // Not the default backup: it is on this same device, so it is no
      // protection against losing the device, and the dot must not say
      // "Backed up" for it.
      mirrors: mirrorsFor(nb)
          .where((t) =>
              !t.isDefault && !mirrorTroubleFor(nb).containsKey(t.path))
          .length,
      // Per notebook, not [gitRemote] — this is asked about every notebook in
      // the list, and the open one's remote is not their answer.
      gitRemote: gitRemoteFor(nb),
      driveFolder: isFolderNotebook(nb),
    );
    _syncStatusCache[nb] = (status: status, at: now);
    return status;
  }

  /// Where this notebook's container and logs actually are, with sizes.
  ///
  /// Cached for five minutes; pass [fresh] after anything that changes what
  /// the notebook takes (tidying, moving, deleting a video).
  Future<NotebookStorage> storageFor(String nb, {bool fresh = false}) {
    final hit = _storageCache[nb];
    if (!fresh && hit != null && nowMs() - hit.at < 300000) return hit.future;
    if (fresh) _storageDone.remove(nb);
    final f = _measureStorage(nb);
    _storageCache[nb] = (future: f, at: nowMs());
    f.then((v) {
      if (_storageCache[nb]?.future == f) _storageDone[nb] = v;
    }, onError: (_) {});
    return f;
  }

  /// The last finished measurement, if there is a recent one — so a screen can
  /// paint its figures on the first frame rather than after a "measuring…".
  NotebookStorage? storageIfReady(String nb) {
    final hit = _storageCache[nb];
    if (hit == null || nowMs() - hit.at >= 300000) return null;
    return _storageDone[nb];
  }

  /// Start measuring [nb] in the background and forget the answer to nobody.
  /// Called when a notebook's details open or change, a beat after the first
  /// frame, so it never delays what the person asked to see.
  void preloadStorage(String nb) {
    storageFor(nb).ignore();
  }

  Future<NotebookStorage> _measureStorage(String nb) async {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull ??
        _repo.trashedNotebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) {
      return const NotebookStorage(
          containerPath: '',
          containerBytes: 0,
          logPath: '',
          logBytes: 0,
          filesBytes: 0,
          mediaBytes: 0,
          logExists: false,
          containerCloud: null,
          logCloud: null);
    }
    final logPath = ref.logDirPath;
    final logDir = Directory(logPath);
    // What the blobs are, by their first bytes. Off the main isolate: a
    // notebook with a thousand files opens a thousand files to size them up.
    final blobsDir = p.join(logPath, 'blobs');
    final kinds = await offThreadUnlessTesting(
        () => SpaceTotals.of(scanBlobsFolder(blobsDir)));
    return NotebookStorage(
      containerPath: ref.file,
      containerBytes: _fileBytes(ref.file),
      logPath: logPath,
      logBytes: await _dirBytes(logDir),
      filesBytes: await _dirBytes(Directory(blobsDir)),
      drawingBytes: kinds.drawingBytes,
      gitBytes: await _dirBytes(Directory(p.join(logPath, '.git'))),
      mediaBytes: MediaStore.totalBytes(ref),
      logExists: logDir.existsSync(),
      containerCloud: cloudFolderContaining(ref.file, also: _syncRoots),
      logCloud: cloudFolderContaining(logPath, also: _syncRoots),
    );
  }

  /// Every file in [nb]'s notebook folder, placed on a page or in a group, for
  /// *Largest files*. Reads only.
  Future<List<LargestRow>> largestFiles(String nb) async {
    final ref = _repo.notebooks.where((n) => n.id == nb).firstOrNull ??
        _repo.trashedNotebooks.where((n) => n.id == nb).firstOrNull;
    if (ref == null) return const [];
    final blobsDir = p.join(ref.logDirPath, 'blobs');
    final entries =
        await offThreadUnlessTesting(() => scanBlobsFolder(blobsDir));
    final refs = _repo.blobOwners(nb);
    // Drawings no page shows: which page each was saved on, from the logs.
    final loose = {
      for (final e in entries)
        if (e.kind == SpaceKind.drawing && !refs.containsKey(e.hash)) e.hash
    };
    final opsDir = p.join(ref.logDirPath, 'ops');
    final earlierPage = await offThreadUnlessTesting(
        () => pagesOfSavedHashes(opsDir, loose));
    return buildLargestFiles(
        entries: entries,
        refs: refs,
        nodes: _repo.spaceNodes(nb),
        boxes: boxesOfFiles(nb),
        earlierPage: earlierPage);
  }

  /// How many of [nb]'s pages still hold handwriting as inline JSON.
  ///
  /// Zero for a notebook that has none, or one already converted — which is
  /// what lets the UI offer the conversion only when there is something to
  /// gain, and say how much.
  int inlineInkPageCount(String nb) {
    try {
      return _repo.pageIdsWithInlineInk(nb).length;
    } catch (_) {
      return 0;
    }
  }
}
